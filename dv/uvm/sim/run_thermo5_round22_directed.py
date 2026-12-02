#!/usr/bin/env python3.12
"""Run exact Round 22 public-interface phase cases on a fresh EF2 build."""
from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import re
import subprocess
import sys

from run_thermo5_code_coverage_closure import GEN, ROOT, VEC_COMMON

PHASES = ((0, 0), (500, 0), (1900, 1100), (3600, 3100),
          (5900, 4700), (7900, 9900))


def logged(command, log):
    with log.open("w") as handle:
        return subprocess.run(command, cwd=ROOT, stdout=handle,
                              stderr=subprocess.STDOUT, check=False).returncode


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--jobs", type=int, default=4)
    args = parser.parse_args()
    out = args.out.resolve()
    build = args.build.resolve()
    out.mkdir(parents=True, exist_ok=False)
    simulator = build / "simv"
    design = build / "simv.vdb"
    if not simulator.is_file() or not design.is_dir():
        parser.error("expected simv and simv.vdb from the current EF2 product build")
    cases = []
    for beats in (32, 64, 96):
        for source, axil in PHASES:
            for gap in (0, 8):
                cases.append(("graceful_stop", beats, source, axil, gap))
    for source, axil in PHASES:
        for gap in (0, 8):
            cases.append(("stop_restart", 32, source, axil, gap))
            cases.append(("frame_replacement", 32, source, axil, gap))

    for beats in (32, 64, 96):
        for source, axil in PHASES:
            for gap in (0, 8):
                cases.append(("round22_restarts", beats, source, axil, gap))

    vectors = {}
    keys = {(test, beats) for test, beats, *_ in cases}
    for test, beats in sorted(keys):
        if test == "round22_restarts":
            words = 3 * beats * 7 // 4
        elif test == "graceful_stop":
            words = beats * 7 // 4
        else:
            words = 112
        markers = (
            ",".join(str(word) for word in range(1, words, 7))
            if test in ("graceful_stop", "round22_restarts") else "1,57"
        )
        directory = out / f"vectors_{test}_{beats}"
        command = [sys.executable, str(GEN), "--output-dir", str(directory),
                   "--words", str(words), "--seed", "612220",
                   "--frame-start-words", markers, *VEC_COMMON]
        if logged(command, out / f"vectors_{test}_{beats}.log"):
            raise RuntimeError(f"vector generation failed for {test}, {beats} beats")
        vectors[test, beats] = (words, directory)

    def replay(item):
        index, (test, beats, source, axil, gap) = item
        words, directory = vectors[test, beats]
        name = f"{test}_{beats}_s{source}_a{axil}_g{gap}"
        log = out / f"{name}.log"
        trace = out / f"{name}.jsonl"
        vdb = out / f"{name}.vdb"
        gap_beat = 33 if test == "frame_replacement" else 25
        command = [str(simulator), f"+UVM_TESTNAME=thermo5_sku_axil_{test}_test",
                   f"+ntb_random_seed={122200+index}", f"+VEC_DIR={directory}",
                   f"+CORE_WORDS={words}", f"+PACKET_BEATS={beats}",
                   f"+SOURCE_CLOCK_PHASE_PS={source}", f"+AXIL_CLOCK_PHASE_PS={axil}",
                   f"+THERMO5_SOURCE_GAP_BEAT={gap_beat}",
                   f"+THERMO5_SOURCE_GAP_CYCLES={gap}", f"+THERMO5_TRACE_JSONL={trace}",
                   "-cm", "line+cond+fsm+tgl+branch+assert", "-cm_dir", str(vdb)]
        if test == "round22_restarts":
            command.extend([f"+ROUND22_PREFILL_BEATS={2 + index % 3}",
                            f"+ROUND22_PA_STALL_CYCLES={5 + index % 11}",
                            f"+ROUND22_PA_STALL_OFFSET={index % 8}"])
        status = logged(command, log)
        text = log.read_text(errors="replace")
        markers = {
            "graceful_stop": "THERMO5_AXIL_GRACEFUL_STOP_UVM_PASS",
            "stop_restart": "THERMO5_AXIL_STOP_RESTART_UVM_PASS",
            "frame_replacement": "THERMO5_AXIL_FRAME_TAIL_UVM_PASS",
            "round22_restarts": "THERMO5_ROUND22_RESTARTS_UVM_PASS",
        }
        passed = (status == 0 and vdb.is_dir() and markers[test] in text and
                  all(re.search(rf"^UVM_{level}\s*:\s*0\s*$", text, re.M)
                      for level in ("WARNING", "ERROR", "FATAL")))
        return {"name": name, "status": "PASS" if passed else "EXCLUDED",
                "command": command, "log": log.name, "trace": trace.name,
                "vdb": vdb.name, "exit_status": status}

    with ThreadPoolExecutor(args.jobs) as pool:
        results = list(pool.map(replay, enumerate(cases)))
    passed = [str(out / case["vdb"]) for case in results if case["status"] == "PASS"]
    merge = [os.environ.get("URG", "urg"), "-full64", "-dir", str(design), *passed,
             "-format", "both", "-report", str(out / "raw_urg")]
    merged = bool(passed) and logged(merge, out / "urg.log") == 0
    (out / "run_manifest.json").write_text(json.dumps(
        {"cases": results, "pass_count": len(passed), "merge_command": merge,
         "raw_urg_merged": merged}, indent=2) + "\n")
    print(f"Round 22 directed cases passed {len(passed)}/{len(results)}; URG merged={merged}")
    return 0 if merged else 1


if __name__ == "__main__":
    sys.exit(main())
