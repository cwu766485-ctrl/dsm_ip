#!/usr/bin/env python3
"""Run product tests that sit outside the 78-case base suite.

These classes passed in earlier campaigns but had no current runner. The
early-restart reproducer is an expected-negative diagnostic: raw RUN while
DRAINING with a partially filled ingress FIFO must make the PA scoreboard
report a [BITTRUE] mismatch, which shows the data effect of that misuse
(the V1.9 misuse tests hold PA, so they never see the data). The cases use
the base product builds, so pass --build-root <base output> to reuse
them; without it the four builds are made here. Coverage is merged per
build into a separate native report and never into the signed base report.
"""

import argparse
import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path

from run_v18_product_refresh import CONFIG, COVERAGE, MODEL, build_product, run

# test, AXI-Lite, seed, words, frame-start words, frame gains, packet beats, plusargs, expectation
CASES = (
    ("thermo5_sku_axil_cdc_end_remaining_test", 1, 610811, 56, "1", "16384", 32, (), "pass"),
    ("thermo5_sku_axil_product_identity_interframe_gap_test", 1, 610810, 112, "1,57", "16384,16384", 32,
     (), "pass"),
    ("thermo5_sku_cdc_end_remaining_generic_test", 0, 610812, 56, "1", "16384", 32, (), "pass"),
    ("thermo5_sku_axil_early_restart_reproducer_test", 1, 610900, 112, "1,57", "16384,16384", 32,
     ("+RESTART_FIFO_TARGET=partial",), "bittrue_mismatch"),
)
SCOREBOARD_MISMATCH = re.compile(r"^UVM_FATAL \S*thermo5_pa_scoreboard\.svh\(\d+\) .*\[BITTRUE\]", re.M)


def run_case(simv, case, sku, test, seed, words, starts, gains, packet, extra, expect):
    _, order, step, model = CONFIG[sku]
    case.mkdir(parents=True)
    data = case / "vectors"
    if run([sys.executable, MODEL / "generate_thermo5_frontend_vectors.py",
            "--output-dir", data, "--words", str(words), "--seed", str(seed),
            "--interp-mode", "centered_cubic", "--dpd-profile", "identity",
            "--step", str(step), "--tidsm-order", str(order), "--dsm-mode", model,
            "--frame-start-words", starts, "--frame-gains", gains], case / "vectors.log"):
        raise RuntimeError(f"vector generation failed in {case}")
    log, vdb = case / "sim.log", case / "case.vdb"
    command = [simv, f"+UVM_TESTNAME={test}", f"+VEC_DIR={data}", f"+ntb_random_seed={seed}",
               f"+CORE_WORDS={words}", f"+PACKET_BEATS={packet}", *extra, "-cm", COVERAGE, "-cm_dir", vdb]
    try:
        with (case / "console.log").open("w") as stream:
            status = subprocess.run([*command, "-l", log], cwd=case, stdout=stream,
                                    stderr=subprocess.STDOUT, timeout=300, check=False).returncode
    except subprocess.TimeoutExpired:
        status = 124
    text = log.read_text(errors="replace") if log.is_file() else ""
    counts = {kind: (int(m[1]) if (m := re.search(rf"^UVM_{kind}\s*:\s*(\d+)\s*$", text, re.M)) else None)
              for kind in ("ERROR", "FATAL")}
    markers = sorted(set(re.findall(r"THERMO5_[A-Z0-9_]+_PASS", text)))
    rtl_error = re.search(r'^Error: "rtl/', text, re.M)
    if expect == "bittrue_mismatch":
        # Exactly one fatal, raised by the PA scoreboard; no coverage is kept.
        accepted = (counts == {"ERROR": 0, "FATAL": 1} and not rtl_error
                    and len(SCOREBOARD_MISMATCH.findall(text)) == 1)
        markers = ["PA_SCOREBOARD_BITTRUE_MISMATCH"] if accepted else []
        keep_vdb = False
    else:
        accepted = (status == 0 and all(v == 0 for v in counts.values()) and markers and not rtl_error)
        keep_vdb = accepted
    return dict(test=test, seed=seed, words=words, frame_starts=starts, packet_beats=packet,
                plusargs=list(extra), expectation=expect,
                status="PASS" if accepted else "FAIL", sim_exit=status, uvm_counts=counts,
                markers=markers, vdb=str(vdb) if keep_vdb and vdb.is_dir() else None,
                vectors={p.name: hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted(data.glob("*.mem"))})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--build-root", type=Path, help="base output holding <sku>/uvm/axil_<n>/simv")
    parser.add_argument("--urg", default="urg")
    args = parser.parse_args()
    output = args.output.resolve()
    failures = 0
    summary = {}
    for sku in CONFIG:
        for axil in (0, 1):
            cases = [c for c in CASES if c[1] == axil]
            if not cases:
                continue
            if args.build_root:
                build = args.build_root.resolve() / sku / "uvm" / f"axil_{axil}"
            else:
                build = build_product(output / "build", sku, axil)
            target = output / sku / f"axil_{axil}"
            records = [run_case(build / "simv", target / "cases" / f"{test}_{seed}", sku,
                                test, seed, words, starts, gains, packet, extra, expect)
                       for test, _, seed, words, starts, gains, packet, extra, expect in cases]
            vdbs = [r["vdb"] for r in records if r["vdb"]]
            urg = run([args.urg, "-full64", "-dir", build / "simv.vdb", *vdbs,
                       "-report", target / "urg_raw", "-format", "both"], target / "urg.log") if vdbs else None
            (target / "cases.json").write_text(json.dumps(
                dict(sku=sku, axil=bool(axil), build=str(build), urg_exit=urg, cases=records), indent=2) + "\n")
            for r in records:
                summary[f"{sku}/{r['test']}"] = r["status"]
                failures += r["status"] != "PASS"
            failures += urg not in (0, None)
    (output / "summary.json").write_text(json.dumps(summary, indent=2) + "\n")
    for key, value in summary.items():
        print(f"{value} {key}")
    return int(failures > 0)


if __name__ == "__main__":
    sys.exit(main())
