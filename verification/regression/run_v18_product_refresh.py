#!/usr/bin/env python3
"""Build and measure independent current EF1 and pipelined MASH11 simulations."""

import argparse
import concurrent.futures
import hashlib
import json
import os
import re
import subprocess
import sys
from pathlib import Path

from thermo5_regression_lib import (  # noqa: F401  (re-exported for older callers)
    CONFIG, COVERAGE, MODEL, ROOT, SIM, TOP, build_product, run, vectors)


def suite(axil, sku):
    if not axil:
        return [
            ("bittrue", 1, "multi", ("+STRESS_PA_READY",)),
            ("bubble_backpressure", 2, "multi", ()),
            ("fifo_boundary", 2, "multi", ()),
            ("fifo_empty", 5, "short", ()),
            ("reset", 3, "multi", ()),
            ("reset_sweep", 6, "multi", ()),
            ("fifo_full_reset", 239, "multi", ()),
            ("fifo_full_reset", 240, "multi", ("+THERMO5_FULL_FIFO_RESET_CORE_EDGE",)),
            ("illegal_frame", 4, "multi", ()),
            ("bittrue", 101, "long", ("+STRESS_PA_READY",)),
            ("product_random", 102, "multi", ("+THERMO5_RANDOM_SOURCE_GAP_MAX=4",)),
        ]
    return [
        ("config", 201, "multi", ()),
        ("random_packet", 211, "multi", ("+THERMO5_RANDOM_SOURCE_GAP_MAX=4",)),
        ("random_packet", 212, "multi", ("+THERMO5_RANDOM_SOURCE_GAP_MAX=8",)),
        ("random_packet", 213, "multi", ("+THERMO5_RANDOM_PA_STALL_PERCENT=50",)),
        ("stop_restart", 215, "restart", ()),
        ("graceful_stop", 216, "drain", ()),
        ("register_access", 217, "multi", ()),
        ("coeff_transport", 218, "multi", ()),
        ("reset_sweep", 219, "multi", ()),
        ("reset_pending_commit", 220, "multi", ()),
        ("reset_pending_commit", 225, "multi",
         ("+THERMO5_RESET_PREFIX_BEATS=4", "+THERMO5_PENDING_C1_RE_Q14=12288")),
        ("reset_pending_commit", 226, "multi",
         ("+THERMO5_RESET_PREFIX_BEATS=4", "+THERMO5_PENDING_C1_RE_Q14=20480")),
        ("reset_pending_commit", 227, "multi",
         ("+THERMO5_RESET_PREFIX_BEATS=12", "+THERMO5_PENDING_C1_RE_Q14=20480")),
        ("starvation", 221, "multi", ()),
        ("early_tlast", 222, "multi", ()),
        ("illegal_frame", 223, "multi", ()),
        ("virtual_sequence_smoke", 224, "multi", ()),
        ("boundary_phase", 228, "multi", ("+AXIL_COMMIT_ON_RUN",)),
        ("boundary_phase", 229, "multi", ("+AXIL_BOUNDARY_OFFSET=2", "+AXIL_BOUNDARY_AW_GAP=1")),
        ("stop_restart", 230, "restart", ("+THERMO5_RESTART_AFTER_IDENTITY_COMMIT",)),
        ("reset_sweep", 231, "multi", ("+THERMO5_RESET_DURING_PA_STALL",)),
        ("reset_pending_commit", 232, "multi",
         ("+THERMO5_RESET_PREFIX_BEATS=15", "+THERMO5_RESET_AT_MAILBOX_ACK")),
        ("reset_sweep", 233, "multi", ("+THERMO5_STOP_BEFORE_TRAFFIC",)),
        ("reset_sweep", 234, "multi",
         ("+THERMO5_RESET_DURING_PA_STALL", "+THERMO5_RESET_STALL_OCCUPANCY=0")),
        ("reset_sweep", 235, "multi",
         ("+THERMO5_RESET_DURING_PA_STALL", "+THERMO5_RESET_STALL_PREFIX=24",
          "+THERMO5_RESET_STALL_OCCUPANCY=1")),
        ("reset_sweep", 236, "wide",
         ("+THERMO5_RESET_DURING_PA_STALL",
          f"+THERMO5_RESET_STALL_PREFIX={33 if sku == 'ef1' else 41}",
          "+THERMO5_RESET_STALL_OCCUPANCY=2")),
        ("graceful_stop", 237, "wide", ("+THERMO5_STOP_WITH_IDENTITY_COMMIT",)),
        ("reset_pending_commit", 238, "multi",
         ("+THERMO5_RESET_AT_MAILBOX_REQUEST", "+AXIL_CLOCK_PHASE_PS=1500")),
    ]


def run_matrix(output, sku, axil, urg):
    target = build_product(output, sku, axil)
    _, order, step, model = CONFIG[sku]
    executable = target / "simv"
    records, databases = [], []
    for name, seed, profile, extra in suite(axil, sku):
        if axil:
            extra = (*extra, "+THERMO5_SOFTWARE_LIFECYCLE_COV")
        test = f"thermo5_sku_{'axil_' if axil else ''}{name}_test"
        case = target / "cases" / f"{name}_{seed}"
        case.mkdir(parents=True)
        data, words, packet = vectors(case, profile, seed, order, step, model)
        log = case / "sim.log"
        vdb = case / "case.vdb"
        packet_arg = [f"+PACKET_BEATS={packet}"] if profile in ("restart", "drain", "long") else []
        command = [executable, f"+UVM_TESTNAME={test}", f"+VEC_DIR={data}",
                   f"+ntb_random_seed={seed}", f"+CORE_WORDS={words}", *packet_arg,
                   "-cm", COVERAGE, "-cm_dir", vdb, *extra]
        try:
            with (case / "console.log").open("w") as stream:
                status = subprocess.run([*command, "-l", log], cwd=case, stdout=stream,
                                        stderr=subprocess.STDOUT, timeout=180, check=False).returncode
        except subprocess.TimeoutExpired:
            status = 124
        content = log.read_text(errors="replace") if log.is_file() else ""
        uvm_counts = {}
        for kind in ("ERROR", "FATAL"):
            match = re.search(rf"^UVM_{kind}\s*:\s*(\d+)\s*$", content, re.MULTILINE)
            uvm_counts[kind] = int(match[1]) if match else None
        markers = sorted(set(re.findall(r"(?:THERMO5|DSM_V13)_[A-Z0-9_]+(?:PASS|OBSERVED)", content)))
        illegal = "DSM frame_start was not aligned to a 56-sample boundary"
        rtl_errors = re.findall(r'^Error: "rtl/', content, re.MULTILINE)
        expected_marker = "THERMO5_AXIL_ILLEGAL_FRAME_OBSERVED" if axil else "THERMO5_ILLEGAL_FRAME_OBSERVED"
        clean = all(value == 0 for value in uvm_counts.values())
        if name == "illegal_frame":
            accepted = (clean and len(rtl_errors) == 1 and content.count(illegal) == 1
                        and expected_marker in markers)
            if axil:
                accepted = (accepted and "THERMO5_AXIL_ILLEGAL_FRAME_UVM_PASS" in markers
                            and re.search(r"UVM_WARNING\s*:\s*0", content) is not None
                            and subprocess.run([sys.executable, ROOT / "tools/hw/check_thermo5_axil_illegal_frame.py",
                                                log], capture_output=True, check=False).returncode == 0)
            else:
                accepted = accepted and "THERMO5_PROTOCOL_ERROR_RESET_PASS" in markers
        else:
            accepted = clean and status == 0 and not rtl_errors and illegal not in content and any(
                marker.endswith("_PASS") for marker in markers)
        if accepted and vdb.is_dir():
            databases.append(vdb)
        records.append({"test": test, "seed": seed, "profile": profile,
                        "extra": list(extra), "status": "PASS" if accepted else "FAIL",
                        "expected_negative": name == "illegal_frame", "sim_exit": status,
                        "uvm_counts": uvm_counts, "markers": markers,
                        "log_sha256": hashlib.sha256(log.read_bytes()).hexdigest() if log.is_file() else None,
                        "vectors": {path.name: hashlib.sha256(path.read_bytes()).hexdigest()
                                    for path in sorted(data.glob("*.mem"))}})
    report = target / "urg_raw"
    urg_status = run([urg, "-full64", "-dir", target / "simv.vdb", *databases,
                      "-report", report, "-format", "both"], target / "urg.log") if databases else None
    (target / "cases.json").write_text(json.dumps({
        "sku": sku, "axil": bool(axil), "urg_exit": urg_status,
        "merged_accepted_vdb_count": len(databases), "cases": records,
    }, indent=2) + "\n")
    return sum(record["status"] == "FAIL" for record in records) + (urg_status != 0)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--urg", default=str(Path(os.environ["VCS_HOME"]) / "bin/urg")
                        if "VCS_HOME" in os.environ else "urg")
    args = parser.parse_args()
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        results = [pool.submit(run_matrix, args.output.resolve(), sku, axil, args.urg)
                   for sku in CONFIG for axil in (0, 1)]
        return int(sum(result.result() for result in results) > 0)


if __name__ == "__main__":
    sys.exit(main())
