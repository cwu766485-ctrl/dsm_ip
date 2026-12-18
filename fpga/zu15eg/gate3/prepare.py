"""Audit the signed Gate 2 images and freeze a local, portable Gate 3 deployment directory."""
import argparse
import hashlib
import json
import re
import shutil
import subprocess
import sys
import xml.etree.ElementTree as ET
from io import BytesIO
from pathlib import Path
from zipfile import ZipFile

import pymupdf

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
PART = "xczu15eg-ffvb1156-2-i"
SKUS = {"ef1": "build-e3", "mash11": "build-m3"}


def digest(data):
    return hashlib.sha256(data).hexdigest()


def require(condition, message):
    if not condition:
        raise ValueError(message)


def sha(path):
    return digest(path.read_bytes())


def verify_sources(manifest):
    for relative, expected in manifest["sources_sha256"].items():
        require(sha(ROOT / relative) == expected, f"Source identity mismatch: {relative}")


def aarch64(data):
    return data[:6] == b"\x7fELF\x02\x01" and int.from_bytes(data[18:20], "little") == 183


def audit_xsa(data, bit, vendor):
    with ZipFile(BytesIO(data)) as z:
        require(z.testzip() is None, "XSA ZIP CRC failure")
        require(z.read("gate2.bit") == bit, "XSA embeds a different bitstream")
        sysdef = ET.fromstring(z.read("sysdef.xml"))
        info = sysdef.find("SYSTEMINFO")
        require(info.get("PART") == PART, "Wrong XSA part")
        require(sysdef.find("TOOL_VERSION").get("Version") == "2026.1", "Wrong Vivado version")
        hwh = ET.fromstring(z.read("soc.hwh"))
        ps = next(m for m in hwh.findall(".//MODULE") if m.get("MODTYPE") == "zynq_ultra_ps_e")
        ps_params = {x.get("NAME"): x.get("VALUE") for x in ps.findall("./PARAMETERS/PARAMETER")}
        check = {"PSU__DDRC__BUS_WIDTH": "64 Bit", "PSU__DDRC__MEMORY_TYPE": "DDR 4",
                 "PSU__DDRC__SPEED_BIN": "DDR4_2400P", "PSU__DDRC__DRAM_WIDTH": "16 Bits",
                 "PSU__DDRC__ROW_ADDR_COUNT": "16", "PSU__UART0__PERIPHERAL__IO": "MIO 38 .. 39",
                 "PSU__UART0__BAUD_RATE": "115200"}
        for k, v in check.items():
            require(ps_params[k] == v and str(vendor[k]["value"]) == v, f"Board vendor/XSA mismatch for {k}")
        for k, v in {"PSU__MAXIGP0__DATA_WIDTH": "32", "PSU__SAXIGP2__DATA_WIDTH": "128",
                     "PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ": "100"}.items():
            require(ps_params[k] == v, f"XSA mismatch for {k}")
        ranges = {(m.get("INSTANCE"), m.get("BASEVALUE"), m.get("HIGHVALUE")) for m in hwh.findall(".//MEMRANGE")}
        for expected in [("DSM", "0xA0000000", "0xA0000FFF"), ("BOARD", "0xA0010000", "0xA0010FFF"),
                         ("dma", "0xA0020000", "0xA002FFFF"), ("ps", "0x00000000", "0x7FFFFFFF")]:
            require(expected in ranges, f"Missing address map {expected}")
        init = z.read("psu_init.tcl")
        for proc in ("psu_init", "psu_ps_pl_isolation_removal", "psu_ps_pl_reset_config"):
            require(re.search(rb"(?m)^proc " + proc.encode() + rb"\s", init), f"Missing {proc}")
    return init, {"part": PART, "vivado": "2026.1", "xsa_metadata_mode": sysdef.find("MODE").get("Name"),
                  "ddr_speed_bin": check["PSU__DDRC__SPEED_BIN"],
                  "ddr_bus_bits": 64, "ddr_actual_mhz_configured": ps_params["PSU__ACT_DDR_FREQ_MHZ"],
                  "uart": "UART0, MIO38/39, 115200", "pl0_mhz": 100, "hp0_width_bits": 128}


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--gate2-runs", required=True, type=Path)
    p.add_argument("--vendor-bd", required=True, type=Path)
    p.add_argument("--schematic", required=True, type=Path)
    p.add_argument("--output", required=True, type=Path)
    p.add_argument("--ef1-fw", required=True, type=Path)
    p.add_argument("--mash11-fw", required=True, type=Path)
    a = p.parse_args()
    out = a.output.resolve()
    require(not out.exists(), "Use a fresh deployment directory")
    evidence_path = ROOT / "docs/verification/v111-gate2/evidence.json"
    evidence = json.loads(evidence_path.read_text())
    require(evidence["offline_gate"] == "PASS", "Gate 2 release is not qualified")
    require(evidence["gate1b_evidence"]["matched_artifacts"] == 114, "Baseline evidence mismatch")
    subprocess.run(["git", "diff", "--quiet", "2c81f4b", "--", "rtl", "asic", "syn", "filelists",
                    "configs", "sw", "verification", "docs/asic", "docs/evidence"], cwd=ROOT, check=True)
    subprocess.run(["git", "diff", "--quiet", "8cd311de", "--", "fpga/zu15eg/gate2", "fpga/zu15eg/gate1b",
                    "fpga/zu15eg/ZU15EG_PIN_MAPPING.xdc", "docs/verification/v111-gate2"], cwd=ROOT, check=True)
    vendor_components = json.loads(a.vendor_bd.read_text(encoding="utf-8"))["design"]["components"]
    vendor = next(v["parameters"] for v in vendor_components.values() if ":zynq_ultra_ps_e:" in v["vlnv"])
    with pymupdf.open(a.schematic) as doc:
        for page, tokens in {1: ("xczu9eg", "33.3333", "PS_JTAG"), 3: ("MIO38_PS_UART_RX", "MIO39_PS_UART_TX"),
                             4: ("PS_DDR4_SODIMM",), 5: ("AL5", "AL6"), 25: ("SI5341B", "PL_DDR4_CLK"),
                             26: ("USB TO JTAG", "MIO38_PS_UART_RX")}.items():
            content = doc[page-1].get_text().lower()
            require(all(token.lower() in content for token in tokens), f"Schematic page {page} mismatch")
    xdc = (HERE.parent / "ZU15EG_PIN_MAPPING.xdc").read_text()
    require(all(x in xdc for x in ("PACKAGE_PIN AL6 IOSTANDARD LVDS", "PACKAGE_PIN AL5 IOSTANDARD LVDS", "-period 5.000")), "Gate 0 XDC changed")
    top = HERE.parent / "gate2/thermo5_gate2_top.sv"
    epoch = HERE.parent / "gate2/thermo5_gate2_epoch.sv"
    require(all(x in top.read_text() for x in (".DIVCLK_DIVIDE(8)", ".CLKFBOUT_MULT_F(35.0)", ".CLKOUT0_DIVIDE_F(14.0)", ".CLKOUT1_DIVIDE(8)")), "MMCM configuration changed")
    require("locked && ps_reset_n" in epoch.read_text(), "Reset qualification changed")
    release = a.gate2_runs / "gate2_handoff.zip"
    out.mkdir(parents=True)
    audit = {"status": "OFFLINE_MATCH", "physical": "BLOCKED", "schematic_sha256": sha(a.schematic),
             "vendor_bd_sha256": sha(a.vendor_bd), "xdc_sha256": sha(HERE.parent / "ZU15EG_PIN_MAPPING.xdc"),
             "top_sha256": sha(top), "reset_epoch_sha256": sha(epoch),
             "schematic_pages": [1,3,4,5,25,26], "legacy_symbol": "XCZU9EG FFVB1156",
             "physical_part_and_live_clocks": "NOT_RUN", "skus": {}}
    with ZipFile(release) as archive:
        require(archive.testzip() is None, "Gate 2 archive CRC failed")
        require(json.loads(archive.read("evidence.json")) == evidence, "Gate 2 archive evidence differs from Git")
        for sku, build in SKUS.items():
            target = out / sku
            target.mkdir()
            item = evidence["skus"][sku]
            require(item["route"]["status"] == "PASS" and item["route"]["image"] == "GENERATED" and
                    item["firmware"]["status"] == "LINKED_A53_RELEASE", "Gate 2 SKU is not released")
            for name in ("gate2.bit", "gate2.ltx", "gate2.xsa", "gate2_tx.elf", "firmware_manifest.json"):
                data = archive.read(f"{sku}/image/{name}")
                if name in ("gate2.bit", "gate2.ltx", "gate2.xsa"):
                    require(digest(data) == item["route"]["sha256"][name], f"{sku}/{name} hash mismatch")
                elif name.endswith(".elf"):
                    require(aarch64(data) and digest(data) == item["firmware"]["sha256"], "Gate 2 ELF mismatch")
                (target / name).write_bytes(data)
            firmware = json.loads((target / "firmware_manifest.json").read_text())
            verify_sources(firmware)
            require(firmware["xsa_sha256"] == sha(target / "gate2.xsa") and firmware["elf_sha256"] == sha(target / "gate2_tx.elf"), "Gate 2 firmware binding mismatch")
            bit = (target / "gate2.bit").read_bytes()
            require(b"\xaa\x99\x55\x66" in bit[:65536], "Missing FPGA bitstream sync")
            init, info = audit_xsa((target / "gate2.xsa").read_bytes(), bit, vendor)
            (target / "psu_init.tcl").write_bytes(init)
            ltx = json.loads((target / "gate2.ltx").read_text())
            names = {core["name"] for entry in ltx["ltx_root"]["ltx_data"] for core in entry["debug_cores"]}
            require({"core_ila", "source_ila"} <= names, "Missing signed ILA probes")
            placed_io = a.gate2_runs / build / "project/gate2.runs/impl_1/thermo5_gate2_top_io_placed.rpt"
            for pin, port in (("AL6", "refclk_p"), ("AL5", "refclk_n")):
                require(re.search(rf"\|\s*{pin}\s*\|\s*{port}\s*\|[^\n]*LVDS", placed_io.read_text()), "Incorrect routed PL clock pin")
            clocks = archive.read(f"{sku}/route/clocks.rpt").decode()
            for name, period in (("board_refclk", "5.000"), ("clk_pl_0", "10.000"), ("core_raw", "9.143"), ("src_raw", "16.000")):
                require(re.search(rf"(?m)^{name}\s+{re.escape(period)}\s", clocks), f"Missing routed clock {name}")
            probe_fw = a.ef1_fw if sku == "ef1" else a.mash11_fw
            probe = json.loads((probe_fw / "firmware_manifest.json").read_text())
            verify_sources(probe)
            probe_elf = (probe_fw / probe["elf"]).read_bytes()
            require(aarch64(probe_elf) and digest(probe_elf) == probe["elf_sha256"] and
                    probe["xsa_sha256"] == sha(target / "gate2.xsa") and probe["gate2_elf_sha256"] == sha(target / "gate2_tx.elf"),
                    "Gate 3 probe firmware identity mismatch")
            bsp = probe_fw / "gate3_a53/psu_cortexa53_0/a53_standalone/bsp/include/bspconfig.h"
            require(re.search(r"STDOUT_BASEADDRESS\s+0xff000000", bsp.read_text()), "Probe UART stdout mismatch")
            (target / "gate3_board_test.elf").write_bytes(probe_elf)
            shutil.copyfile(probe_fw / "firmware_manifest.json", target / "probe_manifest.json")
            subprocess.run([sys.executable, str(HERE / "oracle.py"), sku, str(target / "golden.json")], check=True)
            audit["skus"][sku] = {**info, "pin_pair": "AL6/AL5 LVDS bank64", "core_mhz": 109.375,
                                  "axis_mhz": 62.5, "stdout": "UART0", "image": "HASH_VERIFIED"}
    (out / "board_audit.json").write_text(json.dumps(audit, indent=2)+"\n", encoding="utf-8")
    shutil.copyfile(evidence_path, out / "gate2_evidence.json")
    for name in ("deploy.py", "jtag.tcl", "uart_check.py", "capture_uart.ps1", "ila_metrics.py", "BRINGUP.md", "VPLAN.md"):
        shutil.copyfile(HERE / name, out / name)
    files = {p.relative_to(out).as_posix(): sha(p) for p in sorted(out.rglob("*")) if p.is_file()}
    manifest = {"schema": 1, "part": PART, "sku": list(SKUS), "gate2_release": "8cd311de",
                "gate2_archive_sha256": sha(release), "physical_tests": "NOT_RUN", "files": files}
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2)+"\n", encoding="utf-8")
    print("GATE3_PACKAGE_PREPARED", out)


if __name__ == "__main__":
    main()
