#!/usr/bin/env python3
"""Run the five Thermo5 randomized scenario families with separate native URG evidence."""

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import random
import re
import subprocess
import sys

from run_v18_dpd_gap_targets import execute as run_dpd
from thermo5_regression_lib import CONFIG, COVERAGE, MODEL, ROOT, digest, run, vectors
from run_v18_gate3 import lifecycle, random_packet


FAMILIES = {"dataflow": 191000, "control": 192000, "reset": 193000,
            "dsp_bittrue": 194000, "boundary": 195000}


def get_scenario(family, sku, seed, case):
    rng = random.Random(seed)
    if family == "dataflow":
        return random_packet("smoke", seed, sku, case, beats=rng.choice((64, 96, 128, 256)))
    if family == "control":
        return lifecycle(seed, sku, case)

    _, order, step, model = CONFIG[sku]
    if family == "mash11_fsm_reset":
        data, words, _ = vectors(case, "multi", seed, order, step, model)
        return "reset_sweep", data, words, ("+THERMO5_RESET_MASH11_FIFO_SINGLE",)
    if family == "interpolator_gap":
        data, words, _ = vectors(case, "restart", 610901, order, step, model)
        gap = 7 + (seed - 199200)
        return "frame_replacement", data, words, (
            "+PACKET_BEATS=32", "+THERMO5_SOURCE_GAP_BEAT=32",
            f"+THERMO5_SOURCE_GAP_CYCLES={gap}",
        )
    if family in {"interpolator", "signed_gain"}:
        offsets = ((1, 8, 15), (1, 43, 50), (1, 8, 50), (1, 22, 29))
        layout = offsets[seed % len(offsets)]
        words = 224
        starts = ",".join(str(packet * 56 + offset) for packet in range(4) for offset in layout)
        if family == "signed_gain":
            positive = (1, 8192, 16384, 32767)
            negative = (-32768, -16385, -8192, -1)
            gain_values = [rng.choice(positive if i % 2 else negative) for i in range(12)]
        else:
            gain_values = [rng.choice((4096, 8192, 16384, 24576, 32767)) for _ in range(12)]
        gains = ",".join(map(str, gain_values))
        data = case / "vectors"
        status = run([sys.executable, MODEL / "generate_thermo5_frontend_vectors.py",
                      "--output-dir", data, "--words", str(words), "--seed", str(seed),
                      "--step", str(step), "--tidsm-order", str(order), "--dsm-mode", model,
                      "--profile", rng.choice(("extreme", "range_stress")),
                      "--frame-start-words", starts, f"--frame-gains={gains}"], case / "vectors.log")
        if status:
            raise RuntimeError(f"Vector generation failed in {case}")
        return "random_packet", data, words, (
            f"+THERMO5_RANDOM_SOURCE_GAP_MAX={rng.choice((2, 5, 8))}",
            f"+THERMO5_RANDOM_PA_STALL_PERCENT={rng.choice((35, 50, 65, 75))}",
            f"+SOURCE_CLOCK_PHASE_PS={rng.randrange(16) * 250}",
        )
    if family == "reset":
        phase = (f"+AXIL_CLOCK_PHASE_PS={rng.randrange(8) * 250}",
                 f"+SOURCE_CLOCK_PHASE_PS={rng.randrange(8) * 250}")
        if rng.randrange(2):
            args = ("+THERMO5_RESET_DURING_PA_STALL",)
            occupancy = rng.randrange(3)
            prefix = (16, 24, 33 if sku == "ef1" else 41)[occupancy]
            args += (f"+THERMO5_RESET_STALL_PREFIX={prefix}",
                     f"+THERMO5_RESET_STALL_OCCUPANCY={occupancy}")
            data, words, _ = vectors(case, "wide" if occupancy == 2 else "multi", seed, order, step, model)
            return "reset_sweep", data, words, phase + args
        data, words, _ = vectors(case, "multi", seed, order, step, model)
        return "reset_pending_commit", data, words, phase + (
            f"+THERMO5_RESET_PREFIX_BEATS={rng.choice((4, 12))}",
            f"+THERMO5_PENDING_C1_RE_Q14={rng.choice((12288, 20480))}")
    # Boundary cases deliberately distinguish an expected sticky-underflow
    # diagnostic from a legal FIFO-full or full-FIFO-reset scenario.
    name = rng.choice(("fifo_boundary", "fifo_full_reset", "fifo_empty"))
    data, words, _ = vectors(case, "short" if name == "fifo_empty" else "multi", seed, order, step, model)
    args = (f"+SOURCE_CLOCK_PHASE_PS={rng.randrange(8) * 250}",)
    if name=="fifo_full_reset" and rng.randrange(2):
        args += ("+THERMO5_FULL_FIFO_RESET_CORE_EDGE",)
    return name, data, words, args


def dsp_scenario(sku, seed, build, directory):
    rng = random.Random(seed)
    cls = rng.randrange(5)
    c1 = rng.randint(8192, 16383) if cls == 0 else rng.randint(16385, 20480) if cls == 2 else 16384
    c3 = rng.choice((-1, 1)) * rng.randint(1, 2048) if cls == 3 else 0
    c5 = rng.choice((-1, 1)) * rng.randint(1, 8192) if cls == 4 else 0
    row = run_dpd(sku, directory, build, 0, "arithmetic", cls, rng.randrange(3),
                  rng.randrange(4), seed=seed, coefficient_override=(c1, 0, c3, 0, c5, 0))
    row.update(family="dsp_bittrue", mode="axi_lite", expected_negative=False,
               test="thermo5_sku_axil_random_dpd_bittrue_test")
    return row


def execute(sku, family, seed, builds, output, *, axil=None):
    axil = family != "boundary" if axil is None else axil
    mode = "axi_lite" if axil else "parallel"
    directory = output / family
    if family in {"interpolator", "signed_gain", "mash11_fsm_reset"}:
        directory /= mode
    build = builds[sku, axil]
    if family == "dsp_bittrue":
        return dsp_scenario(sku, seed, build, directory)
    case = directory / sku / str(seed)
    case.mkdir(parents=True)
    name, data, words, args = get_scenario(family, sku, seed, case)
    if family in {"interpolator", "signed_gain"} and not axil:
        name = "product_random"
    if family == "mash11_fsm_reset" and not axil:
        name = "fifo_reset_phase"
    test = f"thermo5_sku_{'axil_' if axil else ''}{name}_test"
    vdb, log = case / "case.vdb", case / "sim.log"
    command = [build, f"+UVM_TESTNAME={test}", f"+VEC_DIR={data}", f"+ntb_random_seed={seed}",
               f"+CORE_WORDS={words}", "-cm", COVERAGE, "-cm_dir", vdb, "-l", log, *args]
    if axil:
        command.append("+THERMO5_SOFTWARE_LIFECYCLE_COV")
    with (case / "console.log").open("w") as stream:
        exit_code = subprocess.run(command, cwd=case, stdout=stream, stderr=subprocess.STDOUT,
                                   timeout=180, check=False).returncode
    content = log.read_text(errors="replace") if log.is_file() else ""
    markers = re.findall(r"\[SKU_PASS\]\s*([^\n]*?PASS[^\n]*)", content)
    clean = all(re.search(rf"^UVM_{kind}\s*:\s*0\s*$", content, re.M) for kind in ("ERROR", "FATAL"))
    accepted = exit_code == 0 and vdb.is_dir() and clean and bool(markers) and not re.search(
        r"^\s*(?:Error|Fatal):|Assertion .* failed", content, re.M | re.I)
    if name == "fifo_empty":
        accepted = accepted and any("THERMO5_FIFO_EMPTY_UVM_PASS" in marker for marker in markers)
    row = dict(sku=sku, family=family, mode=mode, seed=seed, test=test,
               expected_negative=name == "fifo_empty", status="PASS" if accepted else "FAIL",
               vdb=str(vdb),
               command=[str(arg) for arg in command], sim_exit=exit_code, markers=markers,
               log_sha256=digest(log) if log.is_file() else None,
               vectors_sha256={f.name: digest(f) for f in sorted(data.glob("*.mem"))})
    (case / "result.json").write_text(json.dumps(row, indent=2)+"\n")
    print(sku, family, seed, row["status"], flush=True)
    return row


def report(output, builds, rows, urg):
    reports = []
    for family in FAMILIES:
        for sku in CONFIG:
            accepted = [r for r in rows if r["family"] == family and r["sku"] == sku and r["status"] == "PASS"]
            if not accepted:
                continue
            directory = output / family / sku
            build = builds[sku, family != "boundary"]
            command = [urg, "-full64", "-dir", build.parent / "simv.vdb",
                       *(directory / str(r["seed"]) / "case.vdb" for r in accepted),
                       "-report", directory / "urg_raw", "-format", "both"]
            status = run(command, directory / "urg.log")
            reports.append(dict(sku=sku, family=family, accepted_vdb=len(accepted), urg_exit=status))
    return reports


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--build-root", required=True, type=Path)
    parser.add_argument("--seeds-per-family", type=int, default=100, choices=range(1, 101), metavar="1..100")
    interp = parser.add_mutually_exclusive_group()
    interp.add_argument("--interpolator-seeds", type=int, choices=range(1, 101), metavar="1..100",
                        help="run only biased frame-boundary and backpressure cases in all four scopes")
    interp.add_argument("--interpolator-gap", action="store_true",
                        help="sweep a directed inter-packet gap around the 11-cycle witness")
    interp.add_argument("--mash11-fsm-reset", action="store_true",
                        help="assert common reset with one entry in the observed MASH11 output FIFO")
    interp.add_argument("--signed-gain-seeds", type=int, choices=range(1, 101), metavar="1..100",
                        help="alternate positive and negative frame gain in all four product scopes")
    parser.add_argument("--jobs", type=int, default=8)
    parser.add_argument("--urg", default=str(Path(os.environ["VCS_HOME"])/"bin/urg") if "VCS_HOME" in os.environ else "urg")
    args = parser.parse_args()
    if args.jobs < 1:
        parser.error("--jobs must be positive")
    args.output = args.output.resolve()
    skus = ("mash11",) if args.mash11_fsm_reset else CONFIG
    builds = {(sku, axil):args.build_root.resolve() / sku / "uvm" / f"axil_{int(axil)}" / "simv"
              for sku in skus for axil in (False, True)}
    for binary in builds.values():
        if not binary.is_file() or not (binary.parent / "simv.vdb").is_dir():
            parser.error(f"Missing coverage-enabled build at {binary}")
    args.output.mkdir(parents=True, exist_ok=False)
    if args.interpolator_seeds or args.interpolator_gap or args.mash11_fsm_reset or args.signed_gain_seeds:
        if args.mash11_fsm_reset:
            plans = [("mash11", "mash11_fsm_reset", 199300, axil) for _, axil in builds]
        elif args.interpolator_gap:
            plans = [(sku, "interpolator_gap", seed, True)
                     for sku in CONFIG for seed in range(199200, 199209)]
        elif args.signed_gain_seeds:
            plans = [(sku, "signed_gain", 199400 + index, axil)
                     for sku, axil in builds for index in range(args.signed_gain_seeds)]
        else:
            plans = [(sku, "interpolator", 199000 + index, axil)
                     for sku, axil in builds for index in range(args.interpolator_seeds)]
        with ThreadPoolExecutor(args.jobs) as pool:
            pending = [pool.submit(execute, sku, family, seed, builds, args.output, axil=axil)
                       for sku, family, seed, axil in plans]
            results = [result.result() for result in pending]
        (args.output / "results.json").write_text(json.dumps({"cases": results}, indent=2) + "\n")
        return int(any(row["status"] != "PASS" for row in results))
    planned = [(sku, family, start + index) for family, start in FAMILIES.items()
               for sku in CONFIG for index in range(args.seeds_per_family)]
    manifest = dict(commit=subprocess.check_output(["git","rev-parse","HEAD"],cwd=ROOT, text=True).strip(),
                    builds={f"{sku}/{int(axil)}":digest(binary) for (sku,axil),binary in builds.items()},
                    planned=len(planned), seeds_per_family_per_sku=args.seeds_per_family)
    (args.output / "manifest.json").write_text(json.dumps(manifest, indent=2)+"\n")
    with ThreadPoolExecutor(args.jobs) as pool:
        results = list(pool.map(lambda job: execute(*job, builds, args.output), planned))
    reports = report(args.output, builds, results, args.urg)
    (args.output / "results.json").write_text(json.dumps(dict(cases=results, reports=reports), indent=2)+"\n")
    return int(any(r["status"] != "PASS" for r in results) or any(r["urg_exit"] for r in reports))


if __name__ == "__main__":
    sys.exit(main())
