#!/usr/bin/env python3
"""Fill the named AXI-Lite DPD arithmetic cross holes on the two product SKUs."""

import argparse
from concurrent.futures import ThreadPoolExecutor
import itertools
import json
from pathlib import Path
import random
import re
import subprocess
import sys

from run_v18_gate3 import digest
from run_v18_product_refresh import CONFIG, COVERAGE, MODEL

CLASSES = ("attenuation", "identity", "boost", "cubic", "quintic")
GAINS = (8192, 16384, 20480)
PROFILES = ("random", "extreme", "range_stress", "ef2_saturation")
# Native 14114ba URG reports contain the same four hits in the two AXI-Lite populations.
BASELINE_HITS = {(2, 2, 1), (3, 2, 2), (4, 2, 1), (4, 2, 2)}
COEFFICIENTS = ((13312, 0, 0), (16384, 0, 0), (18944, 0, 0),
                (16384, 1536, 0), (16384, 0, -4096))
RAIL_COEFFICIENTS = (-32768, -32767, -24577, -16385, -1, 1, 16385, 24577, 32766, 32767)
PASS = "THERMO5_AXIL_RANDOM_DPD_BITTRUE_UVM_PASS"
KEYS = ("C1_RE", "C1_IM", "C3_RE", "C3_IM", "C5_RE", "C5_IM")


def run(command, log, cwd):
    with log.open("w") as stream:
        return subprocess.run(command, cwd=cwd, stdout=stream, stderr=subprocess.STDOUT,
                              timeout=120, check=False).returncode


def execute(sku, output, build, index, kind, coefficient_class, gain_index, profile_index,
            *, seed=None, coefficient_override=None):
    _, order, step, model = CONFIG[sku]
    seed = 187000 + index if seed is None else seed
    case = output / sku / str(seed)
    case.mkdir(parents=True)
    vector_dir = case / "vectors"
    log = case / "sim.log"
    vdb = case / "case.vdb"
    c1, c3, c5 = COEFFICIENTS[coefficient_class]
    coeffs = (c1, 0, c3, 0, c5, 0) if coefficient_override is None else coefficient_override
    extra = ()
    starts = "1"
    gain_text = str(GAINS[gain_index])
    if kind in {"before_run", "after_first_boundary"}:
        starts = "1,15,36"
        gain_text = ",".join([gain_text] * 3)
        extra = ("+THERMO5_REQUIRE_COMMIT_BOUNDARY_STALL",)
        if kind == "after_first_boundary":
            extra += ("+THERMO5_COMMIT_AFTER_FIRST_BOUNDARY",)
    elif kind == "complex":
        if coefficient_override is None:
            coeffs = ((15421,-4093,721,2611,-1813,-733) if profile_index == 0
                      else (-18543,7135,-2305,-1059,3379,9121))
        extra = ("+THERMO5_COMPLEX_DPD_COVERAGE",)
    generator = [sys.executable, MODEL / "generate_thermo5_frontend_vectors.py",
                 "--output-dir", vector_dir, "--words", "56", "--seed", str(seed),
                 "--profile", PROFILES[profile_index], "--step", str(step),
                 "--tidsm-order", str(order), "--dsm-mode", model,
                 "--frame-start-words", starts, "--frame-gains", gain_text,
                 "--dpd-profile", "custom_1tap"]
    for key, value in zip(KEYS, coeffs):
        generator.extend((f"--dpd-{key.lower().replace('_', '-')}-q14", str(value)))
    if run(generator, case / "vectors.log", case):
        raise RuntimeError(f"Vector generation failed in {case}")
    command = [build, "+UVM_TESTNAME=thermo5_sku_axil_random_dpd_bittrue_test",
               f"+VEC_DIR={vector_dir}", f"+ntb_random_seed={seed}", "+CORE_WORDS=56",
               "+PACKET_BEATS=32", f"+THERMO5_EXPECT_FRAME_STARTS={len(starts.split(','))}",
               f"+THERMO5_DPD_CLASS_ID={coefficient_class}", f"+THERMO5_GAIN_CLASS_ID={gain_index}",
               f"+THERMO5_INPUT_PROFILE_ID={profile_index}", *extra,
               *(f"+THERMO5_DPD_{key}_Q14={value}" for key, value in zip(KEYS, coeffs)),
               "-cm", COVERAGE, "-cm_dir", vdb, "-l", log]
    status = run(command, case / "console.log", case)
    text = log.read_text(errors="replace") if log.exists() else ""
    clean = all(re.search(rf"^UVM_{kind}\s*:\s*0\s*$", text, re.MULTILINE)
                for kind in ("ERROR", "FATAL"))
    passed = status == 0 and clean and PASS in text and vdb.is_dir() and not re.search(r"^\s*Error:", text, re.MULTILINE)
    result = dict(sku=sku, seed=seed, kind=kind, status="PASS" if passed else "FAIL",
                  cross_tuple=[CLASSES[coefficient_class], GAINS[gain_index], PROFILES[profile_index]],
                  coefficients_q14=list(coeffs), expected_pa_words=56,
                  sim_sha256=digest(build), log_sha256=digest(log) if log.exists() else None,
                  vector_sha256={path.name:digest(path) for path in sorted(vector_dir.glob("*.mem"))})
    (case / "result.json").write_text(json.dumps(result,indent=2)+"\n")
    print(sku, seed, kind, result["status"], flush=True)
    return result


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output",type=Path)
    parser.add_argument("--build-root",type=Path,required=True)
    parser.add_argument("--jobs",type=int,default=8)
    parser.add_argument("--all-arithmetic-bins", action="store_true",
                        help="also run four bins from the frozen baseline for a fresh VDB")
    parser.add_argument("--boundary-seeds", type=int, choices=range(1, 101), metavar="1..100",
                        help="run only signed rail-biased complex DPD cases per SKU")
    args=parser.parse_args()
    output=args.output.resolve()
    output.mkdir(parents=True,exist_ok=False)
    cases=[("arithmetic", *point) for point in itertools.product(range(5),range(3),range(4))
           if point not in BASELINE_HITS]
    cases += [("before_run",1,1,0), ("after_first_boundary",1,1,0),
              ("complex",1,1,0), ("complex",1,2,2)]
    if args.all_arithmetic_bins:
        cases.extend(("arithmetic", *point) for point in sorted(BASELINE_HITS))
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        builds = {sku: args.build_root.resolve()/sku/"uvm/axil_1/simv" for sku in CONFIG}
        if args.boundary_seeds:
            futures = []
            for index in range(args.boundary_seeds):
                seed = 198000 + index
                rng = random.Random(seed)
                coeffs = tuple(rng.choice(RAIL_COEFFICIENTS) if rng.randrange(4)
                               else rng.randrange(-32768, 32768) for _ in KEYS)
                gain = index % len(GAINS)
                profile = (1, 2, 3)[index % 3]
                futures.extend(pool.submit(execute, sku, output, build, index, "complex",
                                           1, gain, profile, seed=seed, coefficient_override=coeffs)
                               for sku, build in builds.items())
        else:
            futures=[pool.submit(execute,sku,output,build,index,*case)
                     for index,case in enumerate(cases) for sku,build in builds.items()]
        rows=[future.result() for future in futures]
    (output/"results.json").write_text(json.dumps(rows,indent=2)+"\n")
    return int(any(row["status"]!="PASS" for row in rows))


if __name__=="__main__":
    sys.exit(main())
