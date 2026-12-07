#!/usr/bin/env python3
"""Reproduce the two legacy AXI-Lite commit cases from the archived wrapper."""

import argparse
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
ARCHIVE_REV = "ec2f5bc1"
FILELIST = "dv/uvm/formal/dsm_formal_filelist.f"
BENCH = "dv/uvm/tb/tb_dsm_commit_bug_repro.sv"
RUNNER = "dv/uvm/sim/run_commit_bug_repro.py"


def archived(path):
    return subprocess.check_output(["git", "show", f"{ARCHIVE_REV}:{path}"], cwd=ROOT)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    out = args.out.resolve()
    if ROOT / "runs" not in out.parents or out.exists():
        parser.error("choose a new directory under runs/")
    sources = [line for line in archived(FILELIST).decode().splitlines() if line.startswith("rtl/")]
    for source in (FILELIST, BENCH, RUNNER, *sources):
        path = out / source
        path.parent.mkdir(parents=True, exist_ok=True)
        content = archived(source)
        if source == BENCH:
            marker = b'  initial begin\n    if(!$value$plusargs("CASE=%s",scenario))'
            if content.count(marker) != 1:
                raise ValueError("historical testbench has an unexpected initial block")
            content = content.replace(marker, b"  initial begin\n" +
                b'    $dumpfile("commit.vcd");\n'
                b'    $dumpvars(1, tb_dsm_commit_bug_repro.dut);\n' + marker.split(b'\n', 1)[1])
        path.write_bytes(content)
    subprocess.run([sys.executable, RUNNER, "--simulator", "vcs", "--out-dir", "runs/vcs"],
                   cwd=out, check=True)
    cases = (
        ("fixed", "stale_reject"),
        ("fixed", "reset_completion"),
        ("stale_reject", "stale_reject"),
        ("reset_completion", "reset_completion"),
    )
    for variant, scenario in cases:
        work = out / "runs/vcs" / variant
        trace_path = work / f"{scenario}.timeline.log"
        with trace_path.open("w") as trace:
            replay = subprocess.run([work / "simv", f"+CASE={scenario}", "+DEBUG_COMMIT"],
                                    cwd=work, stdout=trace, stderr=subprocess.STDOUT, check=False)
        content = trace_path.read_text()
        if variant == "fixed":
            if replay.returncode or f"COMMIT_BUG_REPRO_PASS case={scenario}" not in content:
                raise RuntimeError(f"fixed waveform replay failed for {scenario}")
        else:
            expected = {"stale_reject": "BUG_STALE_REJECTION", "reset_completion": "BUG_RESET_COMPLETION"}
            if expected[scenario] not in content or "COMMIT_BUG_REPRO_PASS" in content:
                raise RuntimeError(f"historical waveform failed to reproduce {scenario}")
        (work / "commit.vcd").rename(work / f"{scenario}.vcd")


if __name__ == "__main__":
    main()
