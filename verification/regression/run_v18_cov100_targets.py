#!/usr/bin/env python3
"""Run targeted legal VCS/UVM scenarios to close remaining reachable code bins."""

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import re
import subprocess
import sys

from run_v18_product_refresh import CONFIG, COVERAGE, MODEL, ROOT, run, vectors


def generate_vectors(case_dir, sku, words, frame_starts, frame_gains, seed):
    _, order, step, model = CONFIG[sku]
    vec_dir = case_dir / "vectors"
    vec_dir.mkdir(parents=True, exist_ok=True)
    status = run(
        [
            sys.executable,
            MODEL / "generate_thermo5_frontend_vectors.py",
            "--output-dir",
            vec_dir,
            "--words",
            str(words),
            "--seed",
            str(seed),
            "--step",
            str(step),
            "--tidsm-order",
            str(order),
            "--dsm-mode",
            model,
            "--frame-start-words",
            frame_starts,
            f"--frame-gains={frame_gains}",
        ],
        case_dir / "vectors.log",
    )
    if status:
        raise RuntimeError(f"Vector generation failed in {case_dir}")
    return vec_dir


def build_jobs(out_dir):
    jobs = []
    # 1. Parallel interpolator_gap & cdc_127: use product_random (fills FIFO to full before core_on)
    #    and bittrue with 3-frame 112-word vectors + shorter gap / PA stall
    for sku in CONFIG:
        for seed_idx in range(12):
            jobs.append((sku, False, f"prod_rand_gap_{seed_idx}", "thermo5_sku_product_random_test", 112,
                         "1,29,57", "16384,16384,16384", 199200 + seed_idx,
                         ("+THERMO5_RANDOM_SOURCE_GAP_MAX=8", "+THERMO5_RANDOM_PA_STALL_PERCENT=25",
                          f"+SOURCE_CLOCK_PHASE_PS={(seed_idx % 4) * 2000}")))
        for gap in (1, 2, 3, 4, 5, 6):
            jobs.append((sku, False, f"par_b32_g{gap}", "thermo5_sku_bittrue_test", 112,
                         "1,29,57", "16384,16384,16384", 199220 + gap,
                         ("+THERMO5_SOURCE_GAP_BEAT=32", f"+THERMO5_SOURCE_GAP_CYCLES={gap}")))

    # 2. Parallel prestart_empty: hits u_cdc:231:0/1/1 in parallel
    for sku in CONFIG:
        jobs.append((sku, False, "prestart_empty", "thermo5_sku_prestart_empty_test", 112,
                     "1,29,57", "16384,16384,16384", 199501, ()))

    # 3. Mid-packet beat 25 gap in AXI-Lite graceful_stop (NO PACKET_BEATS=32 so 1 packet of 64 beats)
    for sku in CONFIG:
        for gap in (16, 18, 20, 22):
            jobs.append((sku, True, f"gs_b25_g{gap}", "thermo5_sku_axil_graceful_stop_test", 112,
                         "1,29,57", "16384,16384,16384", 199600 + gap,
                         ("+THERMO5_SOURCE_GAP_BEAT=25", f"+THERMO5_SOURCE_GAP_CYCLES={gap}")))

    # 4. AXI-Lite boundary phase (hits u_cfg:333:1/0/1; NO PACKET_BEATS=32 so 1 packet of 64 beats)
    for sku in CONFIG:
        for offset in (0, 8, 16, 20, 24, 28):
            jobs.append((sku, True, f"bp_s10_o{offset}", "thermo5_sku_axil_boundary_phase_test", 112,
                         "1,29,57", "16384,16384,16384", 199700 + offset,
                         ("+AXIL_START_AFTER_BEATS=10", f"+AXIL_BOUNDARY_OFFSET={offset}")))
        jobs.append((sku, True, "bp_commit_on_run", "thermo5_sku_axil_boundary_phase_test", 112,
                     "1,29,57", "16384,16384,16384", 199750,
                     ("+AXIL_START_AFTER_BEATS=10", "+AXIL_COMMIT_ON_RUN")))
    return jobs


def run_job(job, build_root, out_dir):
    sku, axil, label, test, words, starts, gains, seed, extra_args = job
    mode = "axi_lite" if axil else "parallel"
    case = out_dir / mode / sku / label
    case.mkdir(parents=True, exist_ok=True)
    vec_dir = generate_vectors(case, sku, words, starts, gains, seed)
    simv = build_root / sku / "uvm" / f"axil_{int(axil)}" / "simv"
    vdb, log = case / "case.vdb", case / "sim.log"
    cmd = [
        str(simv),
        f"+UVM_TESTNAME={test}",
        f"+VEC_DIR={vec_dir}",
        f"+ntb_random_seed={seed}",
        f"+CORE_WORDS={words}",
        "-cm",
        COVERAGE,
        "-cm_dir",
        str(vdb),
        "-l",
        str(log),
        *extra_args,
    ]
    if axil:
        cmd.append("+THERMO5_SOFTWARE_LIFECYCLE_COV")
    with (case / "console.log").open("w") as stream:
        rc = subprocess.run(cmd, cwd=case, stdout=stream, stderr=subprocess.STDOUT, timeout=180, check=False).returncode
    content = log.read_text(errors="replace") if log.is_file() else ""
    markers = re.findall(r"\[SKU_PASS\]\s*([^\n]*?PASS[^\n]*)", content)
    clean = all(re.search(rf"^UVM_{kind}\s*:\s*0\s*$", content, re.M) for kind in ("ERROR", "FATAL"))
    accepted = (
        rc == 0
        and vdb.is_dir()
        and clean
        and bool(markers)
        and not re.search(r"^\s*(?:Error|Fatal):|Assertion .* failed", content, re.M | re.I)
    )
    row = {
        "sku": sku,
        "mode": mode,
        "label": label,
        "test": test,
        "seed": seed,
        "status": "PASS" if accepted else "FAIL",
        "expected_negative": False,
        "vdb": str(vdb),
        "sim_exit": rc,
        "markers": markers,
    }
    (case / "result.json").write_text(json.dumps(row, indent=2) + "\n")
    print(f"{sku}/{mode}/{label}: {row['status']}", flush=True)
    return row


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("output", type=Path)
    ap.add_argument("--build-root", required=True, type=Path)
    ap.add_argument("--jobs", type=int, default=8)
    args = ap.parse_args()
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=True)
    jobs = build_jobs(out)
    with ThreadPoolExecutor(args.jobs) as pool:
        results = list(pool.map(lambda j: run_job(j, args.build_root.resolve(), out), jobs))
    (out / "results.json").write_text(json.dumps({"cases": results}, indent=2) + "\n")
    passed = sum(1 for r in results if r["status"] == "PASS")
    print(f"DONE: {passed}/{len(results)} PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
