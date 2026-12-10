#!/usr/bin/env python3
"""Run the V1.9 C reference-driver suite on both product SKUs.

Legal family: thermo5_sku_axil_sw_driver_test drives the stateful two-epoch
lifecycle through the C driver (DPI-C) against fresh bit-true vectors.
random_fw: the same lifecycle with constrained-random driver calls inserted
at five points per packet; a C reference model predicts every result.
restart_gap: characterization of source gaps right after a drained restart.
example/recover: the example application (examples/tx_basic.c) on the RTL.
bus_fault: the example application with lost/landed bus errors, CPU gaps and
slow handshakes injected in the DPI HAL; every fault must be absorbed.
reset_midcall: one common reset between two driver accesses; the application
must report it (or be unaffected), recover and run a strict epoch.
Misuse family: thermo5_sku_axil_sw_misuse_test runs each software-misuse
scenario, then requires recovery and a bit-true replay.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import random
import re
import subprocess
import sys

from thermo5_regression_lib import CONFIG, COVERAGE, MODEL, ROOT, SIM, TOP, digest, run


sys.path.insert(0, str(MODEL))
from dsm_refmodel.thermo5 import (generate_source_vectors, one_tap_complex_coefficients,  # noqa: E402
    run_centered_cubic_ef2_inputs, run_centered_cubic_frontend, write_vectors)

MISUSE = ("hw_rejects", "driver_guards", "raw_run_toggle", "raw_run_toggle_noreset",
          "raw_restart_empty", "raw_restart_partial", "raw_restart_full")


def build(output, sku):
    target = output / sku
    target.mkdir(parents=True)
    arch, order, step, _ = CONFIG[sku]
    status = run([
        "make", "-C", SIM, "thermo5-vcs", "THERMO5_CHECK_VECTORS=0",
        "THERMO5_FIFO_IMPL=generic", "THERMO5_CENTERED_CUBIC=1", "THERMO5_LOW_POWER=0",
        f"THERMO5_OUT={target}", "THERMO5_USE_AXIL=1",
        f"THERMO5_TIDSM_ORDER={order}", f"THERMO5_STEP={step}",
        "THERMO5_DPD_MAX_TAPS=1", f"THERMO5_TOP={TOP}",
        f"THERMO5_TOP_ARGS=-pvalue+{TOP}.DSM_ARCH={arch}",
        f"THERMO5_COV_HIER={SIM}/dsm_v13_product_dut_coverage.hier",
        "THERMO5_SW_DRIVER=1",
    ], target / "build.log")
    if status:
        raise RuntimeError(f"VCS build failed in {target}")
    return target


def vectors(case, sku, rng, seed):
    """Two-packet, four-frame oracle; same construction as the V1.8 stateful runner."""
    _, order, step, mode = CONFIG[sku]
    packet = rng.choice((128, 160))
    words = 2 * (packet * 7 // 4)
    starts = tuple(1 + n * ((packet * 7 // 4) // 2) for n in range(4))
    gains = rng.choices((12288, 14336, 16384), k=4)
    coefficients = [rng.randint(lo, hi) for lo, hi in ((12300, 14500), (16500, 19000),
                                                        (14600, 16100), (19100, 20800))]
    configs = [dict(active_taps=1, coefficients=one_tap_complex_coefficients(c, 0, 0, 0, 0, 0))
               for c in coefficients]
    inputs = generate_source_vectors(words=words, seed=seed, frame_start_words=starts,
                                     frame_gains=tuple(gains))
    data = case / "vectors"
    pa = run_centered_cubic_frontend(*inputs, step=step, tidsm_order=order, dsm_mode=mode,
                                     dpd_configs_by_frame=configs)
    pre_dsm = run_centered_cubic_ef2_inputs(*inputs, dpd_configs_by_frame=configs)
    write_vectors(data, *inputs, pa, ef2_words=pre_dsm)
    return data, packet, words, coefficients, gains


def execute(output, family, sku, seed, binary):
    rng = random.Random(seed)
    case = output / family / sku / str(seed)
    case.mkdir(parents=True)
    data, packet, words, coefficients, gains = vectors(case, sku, rng, seed)
    log = case / "sim.log"
    if family == "legal":
        test, extra = "thermo5_sku_axil_sw_driver_test", []
        marker = (f"THERMO5_SW_DRIVER_LIFECYCLE_PASS source={4*packet} PA={2*words} "
                  "applied=8 epochs=2")
    elif family == "random_fw":
        # Constrained-random firmware calls around the legal flow (step 3).
        test, extra = "thermo5_sku_axil_sw_driver_test", ["+SW_RANDOM_FW"]
        marker = (f"THERMO5_SW_DRIVER_LIFECYCLE_PASS source={4*packet} PA={2*words} "
                  "applied=8 epochs=2")
    elif family == "example":
        # examples/tx_basic.c drives both epochs (doc-driven application).
        test, extra = "thermo5_sku_axil_sw_driver_test", ["+SW_EXAMPLE"]
        marker = (f"THERMO5_SW_DRIVER_LIFECYCLE_PASS source={4*packet} PA={2*words} "
                  "applied=8 epochs=2")
    elif family == "recover":
        # A real core_underflow after a drained restart; the application reads
        # the fault pin, calls thermo5_recover() and runs a clean epoch.
        test, extra = "thermo5_sku_axil_sw_driver_test", ["+SW_RECOVER"]
        marker = (f"THERMO5_SW_DRIVER_LIFECYCLE_PASS source={4*packet} PA={2*words} "
                  "applied=8 epochs=2")
    elif family == "bus_fault":
        # HAL bus-error, gap and slow-handshake injection (V19-SW-18).
        test, extra = "thermo5_sku_axil_sw_driver_test", ["+SW_BUS_FAULT"]
        marker = (f"THERMO5_SW_DRIVER_LIFECYCLE_PASS source={4*packet} PA={2*words} "
                  "applied=8 epochs=2")
    elif family == "reset_midcall":
        # One common reset between two driver accesses (V19-SW-20); the
        # interrupted epoch is not counted, epoch 1 runs after recovery.
        test, extra = "thermo5_sku_axil_sw_driver_test", ["+SW_RESET_MIDCALL"]
        marker = (f"THERMO5_SW_DRIVER_LIFECYCLE_PASS source={2*packet} PA={words} "
                  "applied=4 epochs=2")
    elif family == "restart_gap":
        # Characterization: legal software, random 1-2 cycle source gaps on the
        # first 8 beats after each drained restart (packet 1).
        test = "thermo5_sku_axil_sw_driver_test"
        extra = ["+SW_RECORD_UNDERFLOW", "+SW_SOURCE_GAP_MAX=2",
                 f"+SW_SOURCE_GAP_FIRST={packet}", f"+SW_SOURCE_GAP_LIMIT={packet + 8}"]
        marker = (f"THERMO5_SW_DRIVER_LIFECYCLE_PASS source={4*packet} PA={2*words} "
                  "applied=8 epochs=2")
    else:
        test, extra = "thermo5_sku_axil_sw_misuse_test", [f"+SW_MISUSE={family}"]
        if family == "raw_run_toggle_noreset":
            extra.append("+SW_SOURCE_GAP_MAX=0")
        marker = f"THERMO5_SW_MISUSE_PASS kind={family}"
    command = [binary, f"+UVM_TESTNAME={test}", f"+VEC_DIR={data}",
               f"+ntb_random_seed={seed}", f"+CORE_WORDS={words}",
               f"+AXIL_CLOCK_PHASE_PS={rng.randrange(10000)}",
               f"+SOURCE_CLOCK_PHASE_PS={rng.randrange(8000)}",
               f"+STATEFUL_PA_STALL={rng.randrange(22, 41)}",
               "+THERMO5_SOFTWARE_LIFECYCLE_COV", "+UVM_VERBOSITY=UVM_LOW",
               *(f"+STATEFUL_C1_{n}={value}" for n, value in enumerate(coefficients)),
               *extra, "-cm", COVERAGE, "-cm_dir", case / "case.vdb", "-l", log]
    with (case / "console.log").open("w") as stream:
        process = subprocess.run(command, cwd=case, stdout=stream, stderr=subprocess.STDOUT,
                                 timeout=600, check=False)
    content = log.read_text(errors="replace") if log.is_file() else ""
    diagnostics = re.findall(r"^(?:\s*Error:|\s*Fatal:|UVM_(?:ERROR|FATAL) [^: \t])[^\n]*",
                             content, re.MULTILINE)
    clean = all(re.search(rf"^UVM_{kind}\s*:\s*0\s*$", content, re.MULTILINE)
                for kind in ("ERROR", "FATAL"))
    passed = (process.returncode == 0 and marker in content and clean and not diagnostics)
    pass_line = next((line for line in content.splitlines() if marker in line), "")
    perf = [{key: int(value) for key, value in re.findall(r"(\w+)=(-?\d+)", line)}
            for line in re.findall(r"THERMO5_SW_PERF ([^\n]*)", content)]
    return dict(family=family, sku=sku, seed=seed, status="PASS" if passed else "FAIL",
                test=test, packet_beats=packet, coefficient_q14=coefficients,
                frame_gains=gains, pass_line=pass_line.strip(), perf=perf,
                command=list(map(str, command)), sim_exit=process.returncode,
                log_sha256=digest(log) if log.is_file() else None,
                diagnostics=diagnostics[:10])


PERF_METRICS = ("start", "parked_commit", "runtime_commit", "drain")


def performance(rows):
    """Distribution of each wait over the legal family (packets with no
    random firmware calls in between), in ns and in STATUS polls."""
    def stats(values):
        values = sorted(values)
        if not values:
            return None
        pick = lambda q: values[min(len(values) - 1, int(q * (len(values) - 1) + 0.5))]
        return dict(n=len(values), min=values[0], median=pick(0.5), p95=pick(0.95),
                    max=values[-1])
    result = {}
    for row in rows:
        if row["family"] != "legal" or row["status"] != "PASS":
            continue
        for sample in row["perf"]:
            kind = "first_start" if sample["packet"] == 0 else "drained_restart"
            for metric in PERF_METRICS:
                slot = result.setdefault(row["sku"], {}).setdefault(kind, {})
                slot.setdefault(metric, {"ns": [], "polls": []})
                slot[metric]["ns"].append(sample[f"{metric}_ns"])
                polls_key = "start_polls" if metric == "start" else (
                    "parked_polls" if metric == "parked_commit" else
                    "runtime_polls" if metric == "runtime_commit" else "drain_polls")
                slot[metric]["polls"].append(sample[polls_key])
    return {sku: {kind: {metric: {unit: stats(values) for unit, values in data.items()}
                         for metric, data in kinds.items()}
                  for kind, kinds in by_kind.items()}
            for sku, by_kind in result.items()}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--build-root", type=Path, help="reuse <root>/<sku>/simv")
    parser.add_argument("--legal-count", type=int, default=20)
    parser.add_argument("--random-count", type=int, default=10,
                        help="seeds per SKU for the random_fw family")
    parser.add_argument("--misuse-count", type=int, default=3,
                        help="seeds per misuse kind and SKU")
    parser.add_argument("--bus-fault-count", type=int, default=12,
                        help="seeds per SKU for the bus_fault family")
    parser.add_argument("--reset-count", type=int, default=8,
                        help="seeds per SKU for the reset_midcall family")
    parser.add_argument("--families", default="legal,random_fw,example,recover,bus_fault,"
                        "reset_midcall,restart_gap," + ",".join(MISUSE))
    parser.add_argument("--seed-start", type=int, default=190000)
    parser.add_argument("--jobs", type=int, default=6)
    args = parser.parse_args()
    families = [f for f in args.families.split(",") if f]
    unknown = set(families) - {"legal", "random_fw", "example", "recover", "bus_fault",
                            "reset_midcall", "restart_gap", *MISUSE}
    if unknown or args.jobs < 1:
        parser.error(f"unknown families {sorted(unknown)} or bad job count")
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=False)
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        if args.build_root:
            builds = {sku: args.build_root.resolve() / sku for sku in CONFIG}
        else:
            builds = dict(zip(CONFIG, pool.map(lambda sku: build(output / "build", sku), CONFIG)))
        binaries = {sku: path / "simv" for sku, path in builds.items()}
        jobs = []
        for family in families:
            count = {"legal": args.legal_count, "random_fw": args.random_count,
                     "bus_fault": args.bus_fault_count,
                     "reset_midcall": args.reset_count}.get(family, args.misuse_count)
            for seed in range(args.seed_start, args.seed_start + count):
                for sku in CONFIG:
                    jobs.append(pool.submit(execute, output, family, sku, seed, binaries[sku]))
        rows = [job.result() for job in jobs]
    summary = {}
    for row in rows:
        key = f"{row['family']}/{row['sku']}"
        summary.setdefault(key, {"PASS": 0, "FAIL": 0})[row["status"]] += 1
    sources = {name: digest(ROOT / name) for name in subprocess.check_output(
        ["git", "ls-files", "rtl", "filelists", "configs/sku", "sw"], cwd=ROOT,
        text=True).splitlines() if (ROOT / name).is_file()}
    (output / "results.json").write_text(json.dumps({
        "builds": {sku: {"simv_sha256": digest(b)} for sku, b in binaries.items()},
        "summary": summary, "performance": performance(rows),
        "sources_sha256": sources, "cases": rows}, indent=2) + "\n")
    for key, value in sorted(summary.items()):
        print(f"{key}: {value['PASS']} PASS, {value['FAIL']} FAIL")
    return int(any(row["status"] != "PASS" for row in rows))


if __name__ == "__main__":
    sys.exit(main())
