"""Offline-only package, JTAG sequence, UART and ILA positive/negative checks."""
import argparse
import json
import subprocess
import sys
import tempfile
import tkinter
from pathlib import Path

from deploy import verify, sha
from uart_check import check, smoke
from ila_metrics import measure, compare_window

HERE = Path(__file__).resolve().parent


def reject(call):
    try:
        call()
    except (ValueError, tkinter.TclError):
        return
    raise AssertionError("Negative test was accepted")


def mock_jtag(sku, mode, fault="none"):
    with tempfile.TemporaryDirectory() as temp:
        folder = Path(temp)
        (folder / "gate2.bit").write_bytes(b"mock")
        (folder / "gate2_tx.elf").write_bytes(b"mock")
        (folder / "gate3_board_test.elf").write_bytes(b"mock")
        (folder / "psu_init.tcl").write_text('''set init_value 1
proc psu_init {} {global init_value; if {$init_value != 1} {error scope}; lappend ::events init}
proc psu_ps_pl_isolation_removal {} {lappend ::events isolate}
proc psu_ps_pl_reset_config {} {lappend ::events reset_pl}
''')
        t = tkinter.Tcl()
        t.eval('''set events {}
set scratch 0x11223344
proc connect {} {lappend ::events connect}
proc jtag {args} {
    if {[lsearch -exact $args -target-properties] >= 0} {
        if {$::fault eq "zero"} {return {}}
        if {$::fault eq "multiple"} {return [list [dict create name xczu15eg] [dict create name xczu15eg]]}
        return [list [dict create name xczu15eg]]
    }
    return "mock JTAG listing"
}
proc targets {args} {
    if {[lsearch -exact $args -target-properties] >= 0} {return [list [dict create name mock]]}
    if {[lsearch -exact $args -set] >= 0} {lappend ::events select}
    return "mock target listing"
}
proc fpga {args} {lappend ::events fpga}
proc after {args} {}
proc mrd {flag addr count} {
    switch [format %08x $addr] {
        01000000 {
            if {$::fault eq "ddr" && $::scratch != 0x11223344} {return [list 0]}
            return [list $::scratch]
        }
        a0010000 {return [list 0x47415432]}
        a000000c {return [list 0x54483501]}
        a0010014 {return [list [expr {$::fault eq "wrong_sku" ? 9 : ($::sku eq "mash11" ? 9 : 1)}]]}
        a0010004 {return [list 0]}
        default {error "unexpected mock address"}
    }
}
proc mwr {addr value} {set ::scratch $value; lappend ::events write}
proc rst {args} {lappend ::events reset_a53}
proc dow {args} {lappend ::events download}
proc con {} {lappend ::events run}
''')
        t.setvar("fault", fault)
        t.setvar("sku", sku)
        t.call("source", str(HERE / "jtag.tcl"))
        if fault != "none":
            reject(lambda: t.call("gate3_deploy", sku, mode, str(folder)))
            assert "download" not in t.splitlist(t.getvar("events"))
            if fault in ("zero", "multiple"):
                assert "fpga" not in t.splitlist(t.getvar("events"))
            if fault == "ddr":
                assert int(t.getvar("scratch")) == 0x11223344
        else:
            t.call("gate3_deploy", sku, mode, str(folder))
            events = t.splitlist(t.getvar("events"))
            if mode == "probe":
                assert "fpga" not in events and "download" not in events
            else:
                ordered = [events.index(k) for k in ("fpga", "init", "isolate", "reset_pl", "write", "reset_a53", "download", "run")]
                assert ordered == sorted(ordered)
                assert int(t.getvar("scratch")) == 0x11223344


def fixture(oracle):
    lines = [f"G3_BEGIN sku={oracle['sku']} tick_hz=100000000"]
    for name, case in oracle["cases"].items():
        if name == "dma_recovery": lines.append("G3_FAULT dma status=00005021 board=00000018")
        if name == "underflow_recovery": lines.append("G3_FAULT underflow board=00000001")
        lines.extend(f"G3_PA {name} {i} {word}" for i, word in enumerate(case["capture"]))
        if name == "benchmark":
            lines.append("G3_METRIC beats=32768 words=57344 packets=8 fill_ticks=131100 run_ticks=52450 e2e_ticks=185000")
        lines.append(f"G3_CASE {name} beats={case['beats']} words={case['words']} capture={len(case['capture'])}")
    return "\n".join(lines + ["G3_COMPLETE", ""])


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("bundle", type=Path)
    p.add_argument("output", type=Path)
    a = p.parse_args()
    bundle = a.bundle.resolve(strict=True)
    manifest = verify(bundle)
    for name in ("deploy.py", "jtag.tcl", "uart_check.py", "ila_metrics.py", "capture_uart.ps1"):
        assert (bundle / name).read_bytes() == (HERE / name).read_bytes(), name
    # A deliberately corrupt manifest/file pair must fail before deployment.
    with tempfile.TemporaryDirectory() as temp:
        broken = Path(temp)
        (broken / "jtag.tcl").write_text("tampered")
        (broken / "manifest.json").write_text(json.dumps({"part":manifest["part"], "physical_tests":"NOT_RUN",
                                  "files":{"jtag.tcl":manifest["files"]["jtag.tcl"]}}))
        reject(lambda: verify(broken))
    results = {"classification": "OFFLINE_ONLY", "hardware_tests": "NOT_RUN",
               "prepared_manifest_sha256": sha(bundle / "manifest.json"), "skus": {}}
    for sku in ("ef1", "mash11"):
        subprocess.run([sys.executable, str(bundle / "deploy.py"), "--sku", sku], check=True)
        mock_jtag(sku, "board_test")
        mock_jtag(sku, "gate2")
        mock_jtag(sku, "probe")
        mock_jtag(sku, "board_test", "zero")
        mock_jtag(sku, "board_test", "multiple")
        mock_jtag(sku, "board_test", "ddr")
        if sku == "ef1": mock_jtag(sku, "board_test", "wrong_sku")
        oracle = json.loads((bundle / sku / "golden.json").read_text())
        uart = fixture(oracle)
        report = check(uart, oracle)
        first = oracle["cases"]["normal"]["capture"][0]
        wrong = first[:-1] + format(int(first[-1],16)^1,"x")
        reject(lambda: check(uart.replace(first, wrong, 1), oracle))
        reject(lambda: check(uart.replace("G3_COMPLETE", "G3_FAIL"), oracle))
        reject(lambda: check(uart.replace("fill_ticks=131100", "fill_ticks=200000"), oracle))
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "commit.csv"
            words = oracle["ila_runtime_commit"]["capture"]
            path.write_text("Sample in Buffer,fire,word\n" + "\n".join(f"{i},4,{w}" for i,w in enumerate(words)))
            assert compare_window(path, "fire", "word", 16, oracle)["runtime_commit_window_words"] == 96
            path.write_text(path.read_text().replace(words[0], format(int(words[0],16)^1,"064x"), 1))
            reject(lambda: compare_window(path, "fire", "word", 16, oracle))
            path.write_text("Sample in Buffer,fire,word\n" + "\n".join(f"{i},1,{w}" for i,w in enumerate(words)))
            assert compare_window(path, "fire", "word", 16, oracle, True)["runtime_commit_window_words"] == 96
        results["skus"][sku] = dict(jtag_mock="PASS", oracle_fixture="PASS", negative="PASS",
                                      words=report["golden_words"], cases=report["cases"])
    smoke("Gate 2 input beats 1024, output words 1792\n"*2 + "tx_basic: thermo5_get_faults(dev, &faults) -> OK\n")
    with tempfile.TemporaryDirectory() as temp:
        path = Path(temp) / "ila.csv"
        path.write_text("Sample in Buffer,probe\nRadix,HEX\n0,18\n1,00\n2,18\n3,00\n")
        assert measure(path,"source","probe",16)["bytes_per_s"] == 1750000000
        path.write_text("Sample in Buffer,probe\n0,4\n1,0\n2,4\n3,0\n")
        assert measure(path,"core","probe",16)["bytes_per_s"] == 1750000000
        path.write_text("Sample in Buffer,valid,ready\n0,1,1\n1,1,0\n2,1,1\n3,0,1\n")
        assert measure(path,"source","valid",16,True,"ready")["bytes_per_s"] == 1750000000
        path.write_text("Sample in Buffer,fire\n0,1\n1,0\n2,1\n3,0\n")
        assert measure(path,"core","fire",16,True)["bytes_per_s"] == 1750000000
        path.write_text("Sample in Buffer,probe\n0,4\n2,4\n")
        reject(lambda: measure(path,"core","probe",16))
    results.update(package_hashes="PASS", gate2_uart_fixture="PASS", ila_fixture="PASS", status="PASS")
    a.output.write_text(json.dumps(results, indent=2)+"\n", encoding="utf-8")
    print("GATE3_OFFLINE_CHECKS_PASS")


if __name__ == "__main__":
    main()
