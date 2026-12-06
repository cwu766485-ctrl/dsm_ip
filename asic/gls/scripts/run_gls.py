#!/usr/bin/env python3
"""Run zero-delay UVM GLS against the two frozen Post-DFT candidates."""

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
SCENARIOS = ("config", "starvation", "reset_stream", "scan_switch")
TOP = "thermo5_asic_gls_tb"
GLS_DIR = ROOT / "asic/gls"
TB = GLS_DIR / "tb" / f"{TOP}.sv"
TEST = GLS_DIR / "tests" / "thermo5_asic_gls_test.svh"
VECTORS = ROOT / "integration/tests/make_qam_smoke_vectors.py"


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
    compile_command = [
        *shlex.split(args.vcs), "-full64", "-sverilog", "-ntb_opts", "uvm",
        "-timescale=1ns/1ps", "+nospecify", "+define+THERMO5_AXIL_CONTROL",
        "+define+THERMO5_CENTERED_CUBIC", "+define+THERMO5_DPD_MAX_TAPS=1",
        f"+incdir+{out}", f"+incdir+{TEST.parent}", *source_list(), "-v", str(args.cell_model),
        str(frozen["netlist"]), str(TB), "-top", TOP, "-o", str(out / "simv"),
    ]
    summary = {
        "netlist_sha256": file_hash(frozen["netlist"]),
        "cell_model_sha256": expected_model,
        "mode": "zero-delay",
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
            passed = (exit_code == 0 and len(marker) == 1 and errors == ["0", "0"]
                      and waveform.is_file() and waveform.stat().st_size > 0)
            case = {
                "status": "PASS" if passed else "FAIL",
                "exit": exit_code,
                "result": marker[0] if marker else None,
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
    args = parser.parse_args()
    manifest = json.loads(GLS_MANIFEST.read_text())
    try:
        return 0 if all([run_sku(args, sku, manifest) for sku in SKUS if args.sku in (sku, "all")]) else 1
    except (OSError, ValueError, KeyError, subprocess.SubprocessError) as exc:
        parser.exit(2, f"GLS input or tool failure: {exc}\n")


if __name__ == "__main__":
    raise SystemExit(main())
