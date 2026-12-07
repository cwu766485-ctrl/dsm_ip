#!/usr/bin/env python3
"""Qualify the pin-sample-to-scoreboard path on both frozen product SKUs."""

import argparse
import concurrent.futures
import json
import os
import re
import subprocess
import sys
from pathlib import Path

from run_v18_gate3 import digest
from run_v18_product_refresh import CONFIG, SIM, TOP, run, vectors


def qualify(output, sku):
    target = output / sku
    target.mkdir(parents=True)
    arch, order, step, model = CONFIG[sku]
    status = run([
        "make", "-C", SIM, "thermo5-vcs", "THERMO5_CHECK_VECTORS=0",
        "THERMO5_FIFO_IMPL=generic", "THERMO5_CENTERED_CUBIC=1", "THERMO5_LOW_POWER=0",
        f"THERMO5_OUT={target}", "THERMO5_USE_AXIL=1",
        f"THERMO5_TIDSM_ORDER={order}", f"THERMO5_STEP={step}", "THERMO5_DPD_MAX_TAPS=1",
        f"THERMO5_TOP={TOP}", f"THERMO5_TOP_ARGS=-pvalue+{TOP}.DSM_ARCH={arch}",
        f"THERMO5_COV_HIER={SIM}/dsm_v13_product_dut_coverage.hier",
    ], target / "build.log")
    if status:
        raise RuntimeError(f"VCS build failed for {sku}")
    data, words, _ = vectors(target, "multi", 211, order, step, model)
    vector_hashes = {path.name: digest(path) for path in sorted(data.glob("*.mem"))}
    outcomes = []
    for mutation in (False, True):
        case = target / ("mutated" if mutation else "clean")
        case.mkdir()
        log = case / "sim.log"
        command = [target / "simv", "+UVM_TESTNAME=thermo5_sku_axil_random_packet_test",
                   f"+VEC_DIR={data}", "+ntb_random_seed=211", f"+CORE_WORDS={words}",
                   "+THERMO5_RANDOM_SOURCE_GAP_MAX=4", "-l", log]
        if mutation:
            command.append("+THERMO5_PA_SAMPLE_BIT_FLIP")
        with (case / "console.log").open("w") as stream:
            process = subprocess.run(command, cwd=case, stdout=stream, stderr=subprocess.STDOUT,
                                     check=False, timeout=120)
        content = log.read_text(errors="replace") if log.exists() else ""
        injection_count = content.count("Injected bit flip in accepted plane 0, lane 0")
        mismatch = re.findall(r"^UVM_FATAL[^\n]+\[BITTRUE\] epoch=(\d+) word=(\d+) plane=(\d+) got=(\w+) expected=(\w+)",
                              content, re.MULTILINE)
        clean_pass = "THERMO5_TX_RANDOM_PACKET_PASS source=32 PA=56 TLAST=1" in content
        uvm = {}
        for kind in ("ERROR", "FATAL"):
            match = re.search(rf"^UVM_{kind}\s*:\s*(\d+)\s*$", content, re.MULTILINE)
            uvm[kind] = int(match[1]) if match else None
        error_ids = re.findall(r"^UVM_ERROR[^\n]*?\[([A-Z0-9_]+)\]", content, re.MULTILINE)
        if mutation:
            exact_flip = (len(mismatch) == 1 and mismatch[0][1:3] == ("0", "0")
                          and int(mismatch[0][3], 16) ^ int(mismatch[0][4], 16) == 1)
            expected_errors = ["MASH_PA_CODE"] if sku == "mash11" else []
            passed = (injection_count == 1 and exact_flip and not clean_pass
                      and uvm == {"ERROR": len(expected_errors), "FATAL": 1}
                      and error_ids == expected_errors)
        else:
            passed = (process.returncode == 0 and injection_count == 0 and clean_pass
                      and uvm == {"ERROR": 0, "FATAL": 0})
        passed = passed and not re.search(r"^\s*Error:", content, re.MULTILINE)
        outcomes.append({"sku": sku, "mutation_enabled": mutation,
                         "status": "PASS" if passed else "FAIL", "sim_exit": process.returncode,
                         "uvm": uvm, "error_ids": error_ids, "injections": injection_count,
                         "bittrue_diagnostics": mismatch, "log_sha256": digest(log) if log.exists() else None,
                         "vectors_sha256": vector_hashes, "simv_sha256": digest(target / "simv")})
    return outcomes


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=False)
    with concurrent.futures.ThreadPoolExecutor(max_workers=min(2, len(os.sched_getaffinity(0)))) as pool:
        results = [record for sku_records in pool.map(lambda sku: qualify(output, sku), CONFIG)
                   for record in sku_records]
    (output / "results.json").write_text(json.dumps(results, indent=2) + "\n")
    print(json.dumps([{key: case[key] for key in ("sku", "mutation_enabled", "status", "uvm")}
                      for case in results], indent=2))
    return int(any(case["status"] != "PASS" for case in results))


if __name__ == "__main__":
    sys.exit(main())
