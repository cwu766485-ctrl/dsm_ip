#!/usr/bin/env python3
"""Qualify the stimulus checker with real sequencers, drivers, and pins."""
import argparse
import json
import os
from pathlib import Path
import re
import shlex
import subprocess

from thermo5_regression_lib import ROOT

CASES = (
    "clean", "axis_reset", "axil_reset", "axil_reset_response",
    "source_payload", "source_sideband", "source_drop",
    "source_duplicate", "source_never_launch", "source_withdraw", "source_pending", "source_early",
    "axil_payload", "axil_wdata", "axil_drop_w", "axil_duplicate",
    "pa_ready_random_clean", "pa_ready_mask", "pa_ready_unknown", "pa_ready_stale",
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("--vcs", default=os.environ.get("VCS", "vcs"))
    args = parser.parse_args()
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    command = [
        *shlex.split(args.vcs), "-full64", "-sverilog", "-timescale=1ns/1ps", "-ntb_opts", "uvm",
        "-f", "verification/uvm/sim/thermo5_sku_filelist.f",
        "verification/uvm/tb/thermo5_stimulus_integrity_tb.sv",
        "-top", "thermo5_stimulus_integrity_tb", f"-Mdir={out / 'csrc'}",
        "-o", str(out / "simv"),
    ]
    with (out / "compile.log").open("w") as log:
        subprocess.run(command, cwd=ROOT, stdout=log, stderr=subprocess.STDOUT,
                       check=True, timeout=300)
    result = {}
    for case in CASES:
        case_dir = out / case
        case_dir.mkdir(exist_ok=True)
        with (case_dir / "sim.log").open("w") as log:
            completed = subprocess.run(
                [out / "simv", "+UVM_TESTNAME=thermo5_stimulus_integrity_test",
                 "+ntb_random_seed=20261214", f"+STIM_QUAL={case}"],
                cwd=case_dir, stdout=log, stderr=subprocess.STDOUT, timeout=60,
            )
        text = (case_dir / "sim.log").read_text(errors="replace")
        passed = (
            completed.returncode == 0
            and f"[STIM_QUAL_PASS] mode={case}" in text
            and all(re.search(rf"^UVM_{severity}\s*:\s*0\s*$", text, re.M)
                    for severity in ("ERROR", "FATAL"))
        )
        result[case] = {
            "status": "PASS" if passed else "FAIL",
            "reports_caught": re.findall(r"\[STIM_QUAL_CAUGHT\] ([A-Z_]+)", text),
        }
    (out / "summary.json").write_text(json.dumps(result, indent=2) + "\n")
    passed = sum(row["status"] == "PASS" for row in result.values())
    print(f"{passed}/{len(CASES)} stimulus integrity cases passed")
    return int(passed != len(CASES))


if __name__ == "__main__":
    raise SystemExit(main())
