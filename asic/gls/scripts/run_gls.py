#!/usr/bin/env python3
"""Run UVM GLS against the two frozen Post-DFT candidates.

Zero-delay by default. With --sdf FILE and --delay max|min the netlist is
back-annotated from that SDF and specify blocks and timing checks stay on.
Each timing-check violation is classified:
  sync_first_stage  on a CDC/reset synchronizer first flop listed in
                    config/cdc_sync_first_stage.txt (metastability window);
  reset_flop        within one core-clock period after the common reset
                    falls, on a flop with an asynchronous clear or set pin
                    (the reset overwrites whatever it captured);
  rdc_destination   in the same window, on a non-reset flop that is an
                    accepted RDC destination (config/rdc_destinations.txt,
                    groups RDC-01 to RDC-05, rewritten before use);
  icg_gating        in the same window, on the enable of a clock gate whose
                    gated registers are reset flops or RDC destinations;
  scan_shift        a check on the scan-in pin SI, armed only while scan
                    enable is high: the TB shifts at the asynchronous
                    functional clocks, shift timing is signed off by the
                    V1.7 shift-mode STA at the test clock;
  other             anything else, which fails the case.
Either way the case must stay bit-true with zero UVM errors.
"""

import argparse
import json
import re
import shlex
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from audit_baseline import model_digest, selected_inputs
from release_inputs import GLS_MANIFEST, ROOT, file_hash

SKUS = {"ef1": 48, "mash11": 32}
SCENARIOS = ("config", "starvation", "reset_stream", "scan_switch", "backpressure", "gated_wakeup")
TOP = "thermo5_asic_gls_tb"
GLS_DIR = ROOT / "asic/gls"
TB = GLS_DIR / "tb" / f"{TOP}.sv"
TEST = GLS_DIR / "tests" / "thermo5_asic_gls_test.svh"
VECTORS = ROOT / "integration/tests/make_qam_smoke_vectors.py"
SYNC_FIRST_STAGE = GLS_DIR / "config" / "cdc_sync_first_stage.txt"
RDC_DESTINATIONS = GLS_DIR / "config" / "rdc_destinations.txt"
NETLIST_TOP = "thermo5_asic_tx_top"
CORE_PERIOD_FS = 4_571_000
VIOLATION = re.compile(r"Timing violation in (\S+)\s*\n\s*\$(\w+)\(\s*\w+edge \w+[^:]*:(\d+),\s*\w+edge (\w+)")


def reset_falls(vcd):
    """Times (fs) at which the TB common reset axil_rst_n falls after time 0."""
    code, time, falls = None, 0, []
    with vcd.open(errors="replace") as stream:
        for line in stream:
            if code is None:
                fields = line.split()
                if fields[:1] == ["$var"] and fields[4:5] == ["axil_rst_n"]:
                    code = fields[3]
            elif line.startswith("#"):
                time = int(line[1:])
            elif line.strip() == "0" + code and time > 0:
                falls.append(time)
    return falls


def signature(path):
    """Normalized register name, shared with extract_rdc_destinations.py."""
    text = re.sub(r"\[[^\]]*\]", "", path.lower())
    text = re.sub(r"_\d+_", "", text)
    return re.sub(r"[^a-z]", "", text)


def async_reset_cells(cell_model):
    """Library cells with an asynchronous clear or set pin."""
    text = Path(cell_model).read_text(errors="replace")
    return {name for name, ports in re.findall(r"^\s*module\s+(\w+)\s*\(([^)]*)\)", text, re.M)
            if re.search(r"\b(CDN|SDN)\b", ports)}


def netlist_index(netlist):
    """Map each leaf instance path below the top (dot separated) to its cell."""
    modules, current = {}, None
    instance = re.compile(r"^\s*([A-Za-z_]\w*)\s+(\\\S+|[A-Za-z_][\w$]*)\s*\(")
    header = re.compile(r"^\s*module\s+([A-Za-z_][\w$]*)")
    with Path(netlist).open(errors="replace") as stream:
        for line in stream:
            opened = header.match(line)
            if opened:
                current = opened.group(1)
                modules[current] = []
            elif line.lstrip().startswith("endmodule"):
                current = None
            elif current is not None:
                match = instance.match(line)
                if match and match.group(1) not in ("input", "output", "inout", "wire", "assign"):
                    modules[current].append((match.group(1), match.group(2)))
    index, stack = {}, [(NETLIST_TOP, "")]
    while stack:
        module, prefix = stack.pop()
        for cell, name in modules.get(module, []):
            path = f"{prefix}{name.lstrip(chr(92))}"
            if cell in modules:
                stack.append((cell, path + "."))
            else:
                index[path] = cell
    return index


class Classifier:
    """Violation classes, fixed before any timed run (see module docstring)."""

    def __init__(self, netlist, cell_model):
        self.sync = [re.compile(line) for line in SYNC_FIRST_STAGE.read_text().splitlines()
                     if line.strip() and not line.startswith("#")]
        self.rdc = {line.split("\t")[0] for line in RDC_DESTINATIONS.read_text().splitlines()
                    if line.strip() and not line.startswith("#")}
        self.cells = netlist_index(netlist)
        self.reset_cells = async_reset_cells(cell_model)

    def is_reset_flop(self, path):
        return self.cells.get(path) in self.reset_cells

    def is_rdc(self, path):
        return signature(re.sub(r"_reg(_\d+_)*$", "", path)) in self.rdc

    def window_class(self, path):
        gate = re.match(r"^(.*)\.clk_gate_(\w+?)_reg\w*\.latch$", path)
        if gate:
            module, base = gate.groups()
            gated = [p for p in self.cells
                     if p.startswith(f"{module}.{base}_reg")]
            if gated and all(self.is_reset_flop(p) or self.is_rdc(p) for p in gated):
                return "icg_gating"
            return None
        if self.is_reset_flop(path):
            return "reset_flop"
        if self.is_rdc(path):
            return "rdc_destination"
        return None

    def classify(self, log, vcd):
        falls = reset_falls(vcd) if vcd.is_file() else []
        counts = {"sync_first_stage": 0, "scan_shift": 0, "reset_flop": 0,
                  "rdc_destination": 0, "icg_gating": 0, "other": 0}
        others = []
        for instance, check, time, data_pin in VIOLATION.findall(log):
            time = int(time)
            path = instance.split(".dut.", 1)[-1]
            in_window = any(0 <= time - fall <= CORE_PERIOD_FS for fall in falls)
            label = None
            if data_pin == "SI":
                label = "scan_shift"
            elif any(p.search(instance) for p in self.sync):
                label = "sync_first_stage"
            elif in_window:
                label = self.window_class(path)
            if label is None:
                label = "other"
                others.append(f"{check} {instance} @{time}")
            counts[label] += 1
        return counts, others[:20]


def source_list():
    """Reuse the UVM source of truth and leave the RTL DUT out of GLS."""
    filelist = ROOT / "verification/uvm/sim/thermo5_sku_filelist.f"
    for line in filelist.read_text().splitlines():
        if line.startswith("+incdir+"):
            yield f"+incdir+{ROOT / line.removeprefix('+incdir+')}"
        elif line.startswith(("verification/uvm/agent/interfaces/", "verification/uvm/env/")):
            yield str(ROOT / line)


def run(command, out, log):
    with (out / log).open("w") as stream:
        result = subprocess.run(command, cwd=out, stdout=stream, stderr=subprocess.STDOUT)
    return result.returncode


def run_sku(args, sku, manifest):
    frozen = selected_inputs(manifest, sku, args.handoff)
    expected_model = model_digest(manifest, args.cell_model)

    out = args.out_dir / sku
    out.mkdir(parents=True)
    (out / "scan_inputs.svh").write_text(
        ",\n".join(f".test_si{number}(1'b0), .test_so{number}()" for number in range(1, SKUS[sku] + 1)) + "\n"
    )
    vector_command = [sys.executable, str(VECTORS), sku, str(out / "vectors")]
    words = int(subprocess.check_output(vector_command, cwd=out, text=True).strip())
    if args.sdf:
        timing = ["+neg_tchk", "-negdelay", "+sdfverbose",
                  "-sdf", f"{args.delay}:{TOP}.dut:{args.sdf}"]
        mode = f"sdf-{args.delay}"
    else:
        timing = ["+nospecify"]
        mode = "zero-delay"
    compile_command = [
        *shlex.split(args.vcs), "-full64", "-sverilog", "-ntb_opts", "uvm",
        "-timescale=1ns/1ps", *timing, "+define+THERMO5_AXIL_CONTROL",
        "+define+THERMO5_CENTERED_CUBIC", "+define+THERMO5_DPD_MAX_TAPS=1",
        f"+incdir+{out}", f"+incdir+{TEST.parent}", *source_list(), "-v", str(args.cell_model),
        str(frozen["netlist"]), str(TB), "-top", TOP, "-o", str(out / "simv"),
    ]
    summary = {
        "netlist_sha256": file_hash(frozen["netlist"]),
        "cell_model_sha256": expected_model,
        "mode": mode,
        "sdf_sha256": file_hash(args.sdf) if args.sdf else None,
        "testbench_sha256": file_hash(TB),
        "test_sha256": file_hash(TEST),
        "vectors": {path.name: file_hash(path) for path in sorted((out / "vectors").glob("*.mem"))},
        "compile_exit": None,
        "cases": {},
    }
    (out / "commands.json").write_text(json.dumps({
        "vectors": vector_command, "compile": compile_command, "simulations": {
            scenario: [str(out / "simv"), "+ntb_random_seed=281001",
                       f"+VECTORS={out / 'vectors'}", f"+WORDS={words}",
                       f"+SCENARIO={scenario}", "+WAVE"]
            for scenario in SCENARIOS
        },
    }, indent=2) + "\n")
    commands = json.loads((out / "commands.json").read_text())
    summary["compile_exit"] = run(compile_command, out, "compile.log")
    classifier = Classifier(frozen["netlist"], args.cell_model) if args.sdf else None
    summary["classifier_inputs"] = {
        "cdc_sync_first_stage_sha256": file_hash(SYNC_FIRST_STAGE),
        "rdc_destinations_sha256": file_hash(RDC_DESTINATIONS),
    }
    for scenario, command in commands["simulations"].items():
        case = {"status": "NOT_RUN"}
        if summary["compile_exit"] == 0:
            case_dir = out / scenario
            case_dir.mkdir()
            exit_code = run(command, case_dir, "simulation.log")
            log = (case_dir / "simulation.log").read_text(errors="replace")
            marker = re.findall(r"THERMO5_GLS_PASS scenario=" + scenario + r" .*", log)
            errors = re.findall(r"^UVM_(?:ERROR|FATAL)\s*:\s*(\d+)", log, re.MULTILINE)
            waveform = case_dir / "boundary.vcd"
            violations = len(re.findall(r"Timing violation in", log))
            if classifier:
                classes, others = classifier.classify(log, waveform)
            else:
                classes = {"other": violations}
                others = ["timing violation in a zero-delay run"] if violations else []
            parsed = sum(classes.values()) == violations
            passed = (exit_code == 0 and len(marker) == 1 and errors == ["0", "0"]
                      and parsed and classes["other"] == 0
                      and waveform.is_file() and waveform.stat().st_size > 0)
            case = {
                "status": "PASS" if passed else "FAIL",
                "exit": exit_code,
                "result": marker[0] if marker else None,
                "timing_violations": violations,
                "timing_violation_classes": classes,
                "unexplained_violations": others,
                "observed_oracle_mismatches": len(re.findall(r"\[(?:BITTRUE|SOURCE_META|SOURCE_DATA|EXTRA_WORD|EXTRA_INPUT)\]", log)),
                "wave_sha256": file_hash(waveform) if waveform.is_file() else None,
                "log_sha256": file_hash(case_dir / "simulation.log"),
            }
        summary["cases"][scenario] = case
    (out / "summary.json").write_text(json.dumps(summary, indent=2) + "\n")
    print(f"{sku}: " + ", ".join(f"{name}={case['status']}" for name, case in summary["cases"].items()), flush=True)
    return all(case["status"] == "PASS" for case in summary["cases"].values())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sku", choices=[*SKUS, "all"], default="all")
    parser.add_argument("--cell-model", required=True, type=lambda path: Path(path).resolve())
    parser.add_argument("--out-dir", required=True, type=lambda path: Path(path).resolve())
    parser.add_argument("--vcs", default="vcs")
    parser.add_argument("--handoff", type=lambda path: Path(path).resolve())
    parser.add_argument("--sdf", type=lambda path: Path(path).resolve(),
                        help="back-annotate this SDF (needs a single --sku)")
    parser.add_argument("--delay", choices=("max", "min"), default="max",
                        help="SDF triplet field used with --sdf")
    args = parser.parse_args()
    if args.sdf and args.sku == "all":
        parser.error("--sdf needs a single --sku: each SKU has its own SDF")
    manifest = json.loads(GLS_MANIFEST.read_text())
    try:
        return 0 if all([run_sku(args, sku, manifest) for sku in SKUS if args.sku in (sku, "all")]) else 1
    except (OSError, ValueError, KeyError, subprocess.SubprocessError) as exc:
        parser.exit(2, f"GLS input or tool failure: {exc}\n")


if __name__ == "__main__":
    raise SystemExit(main())
