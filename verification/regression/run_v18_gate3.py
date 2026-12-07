#!/usr/bin/env python3
"""Run independently seeded AXI-Lite product workloads with the frozen bit-true oracle."""

import argparse
import concurrent.futures
import hashlib
import json
import random
import re
import subprocess
import sys
import tempfile
import threading
from pathlib import Path

from run_v18_product_refresh import CONFIG, COVERAGE, MODEL, ROOT, run, vectors

SEEDS = {"smoke": (180000, 10, 1024), "standard": (180010, 50, 10240),
         "stress": (180060, 10, 102400), "lifecycle": (180070, 30, None)}
RANDOM_RESULT = re.compile(
    r"THERMO5_TX_RANDOM_PACKET_PASS source=(\d+) PA=(\d+) TLAST=(\d+) "
    r"source_stall=(\d+) PA_stall=(\d+) FIFO_full=(\d+)")


def digest(path):
    with path.open("rb") as file:
        return hashlib.file_digest(file, "sha256").hexdigest()


def lifecycle(seed, sku, case):
    rng = random.Random(seed)
    scenario = (seed - SEEDS["lifecycle"][0]) % 5
    phase = f"+AXIL_CLOCK_PHASE_PS={rng.randrange(1, 8) * 250}"
    # Vary only knobs supported by each existing checked sequence.
    variants = [
        ("boundary_phase", "multi", ("+AXIL_COMMIT_ON_RUN", phase)),
        ("boundary_phase", "multi", ("+AXIL_BOUNDARY_OFFSET=2",
          f"+AXIL_BOUNDARY_{rng.choice(('AW', 'W'))}_GAP=1", phase)),
        ("reset_pending_commit", "multi", (phase,
          f"+THERMO5_RESET_PREFIX_BEATS={rng.choice((4, 12))}",
          f"+THERMO5_PENDING_C1_RE_Q14={rng.choice((12288, 20480))}")),
        ("stop_restart", "restart", ("+THERMO5_RESTART_AFTER_IDENTITY_COMMIT", phase)),
        ("graceful_stop", "wide", ("+THERMO5_STOP_WITH_IDENTITY_COMMIT", phase)),
    ]
    name, profile, extra = variants[scenario]
    _, order, step, model = CONFIG[sku]
    data, words, packet = vectors(case, profile, seed, order, step, model)
    packet_args = (f"+PACKET_BEATS={packet}",) if profile == "restart" else ()
    return name, data, words, (*packet_args, *extra)


def random_packet(tier, seed, sku, case, *, beats=None):
    if beats is None:
        beats = SEEDS[tier][2]
    blocks = beats // 32
    words = blocks * 56
    _, order, step, model = CONFIG[sku]
    rng = random.Random(seed)
    starts = ",".join(str(packet * 56 + offset) for packet in range(blocks) for offset in (1, 15, 36))
    gains = ",".join(str(rng.choice((12288, 14336, 16384))) for _ in range(blocks * 3))
    data = case / "vectors"
    generator = [sys.executable, MODEL / "generate_thermo5_frontend_vectors.py",
                 "--output-dir", data, "--words", str(words), "--seed", str(seed),
                 "--step", str(step), "--tidsm-order", str(order), "--dsm-mode", model,
                 "--frame-start-words", starts, "--frame-gains", gains]
    if run(generator, case / "vectors.log"):
        raise RuntimeError("vector generator failed")
    return "random_packet", data, words, (
        f"+THERMO5_RANDOM_SOURCE_GAP_MAX={rng.choice((2, 4, 8))}",
        f"+THERMO5_RANDOM_PA_STALL_PERCENT={rng.choice((25, 35, 45))}")


def execute(sku, tier, seed, executable, output, coverage):
    case = output / sku / tier / str(seed)
    case.mkdir(parents=True)
    record = {"sku": sku, "tier": tier, "seed": seed, "coverage_enabled": coverage,
              "status": "ERROR"}
    try:
        workload = lifecycle(seed, sku, case) if tier == "lifecycle" else random_packet(tier, seed, sku, case)
        name, data, words, plusargs = workload
        log = case / "sim.log"
        command = [str(executable), f"+UVM_TESTNAME=thermo5_sku_axil_{name}_test",
                   f"+VEC_DIR={data}", f"+ntb_random_seed={seed}", f"+CORE_WORDS={words}",
                   "+THERMO5_SOFTWARE_LIFECYCLE_COV", *plusargs, "-l", str(log)]
        if coverage:
            command.extend(("-cm", COVERAGE, "-cm_dir", str(case / "case.vdb")))
        record.update(test=name, plusargs=list(plusargs), oracle_words=words)
        with (case / "console.log").open("w") as stream:
            completed = subprocess.run(command, cwd=case, stdout=stream,
                                       stderr=subprocess.STDOUT, timeout=3600, check=False)
        content = log.read_text(errors="replace")
        counts = {}
        for kind in ("ERROR", "FATAL"):
            match = re.search(rf"^UVM_{kind}\s*:\s*(\d+)\s*$", content, re.MULTILINE)
            counts[kind] = int(match[1]) if match else None
        markers = re.findall(r"\[SKU_PASS\]\s*(THERMO5_[^\n]+)", content)
        assertions = len(re.findall(r"^\s*Error:|^\s*Fatal:|Assertion .* failed",
                                    content, re.MULTILINE | re.IGNORECASE))
        passed = completed.returncode == 0 and counts == {"ERROR": 0, "FATAL": 0} and assertions == 0
        passed = passed and len(markers) == 1
        record.update(sim_exit=completed.returncode, uvm=counts, unexpected_assertions=assertions,
                      markers=markers, log_sha256=digest(log),
                      vectors_sha256={path.name: digest(path) for path in sorted(data.glob("*.mem"))})
        if tier != "lifecycle":
            match = RANDOM_RESULT.search(content)
            if match:
                beats, compared, tlast, source_stall, pa_stall, fifo_full = map(int, match.groups())
                passed = passed and (beats, compared, tlast) == (SEEDS[tier][2], words, beats // 32)
                record.update(accepted_source_beats=beats, compared_pa_words=compared,
                              compared_pa_bits=compared * 256, source_stall_cycles=source_stall,
                              pa_stall_cycles=pa_stall, fifo_full_cycles=fifo_full)
            else:
                passed = False
            if passed:
                record.update(mismatches=0, pending_expected_transactions=0)
        record["status"] = "PASS" if passed else "FAIL"
    except (OSError, RuntimeError, subprocess.TimeoutExpired) as error:
        record["error"] = str(error)
    (case / "result.json").write_text(json.dumps(record, indent=2) + "\n")
    return record


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--build-root", required=True, type=Path,
                        help="run_v18_product_refresh.py output containing the two AXI-Lite builds")
    parser.add_argument("--tiers", nargs="+", choices=SEEDS, default=list(SEEDS))
    parser.add_argument("--jobs", type=int, default=4)
    parser.add_argument("--stress-jobs", type=int, default=4,
                        help="limit concurrent high-memory stress vector generators and simulations")
    parser.add_argument("--resume", action="store_true",
                        help="reuse validated completed cases and archive interrupted attempts")
    parser.add_argument("--seed", type=int, action="append",
                        help="run selected campaign seeds only (repeatable)")
    parser.add_argument("--coverage", nargs="*", choices=SEEDS, default=["smoke", "lifecycle"])
    args = parser.parse_args()
    planned = [(tier, seed) for tier in args.tiers
               for seed in range(SEEDS[tier][0], SEEDS[tier][0] + SEEDS[tier][1])
               if args.seed is None or seed in args.seed]
    if not planned or args.seed and set(args.seed) - {seed for _, seed in planned}:
        parser.error("--seed must reference a seed in the selected tiers")
    if args.jobs < 1 or args.stress_jobs < 1:
        parser.error("--jobs and --stress-jobs must be positive")
    if len(set(args.tiers)) != len(args.tiers):
        parser.error("--tiers must list each campaign tier only once")
    args.output = args.output.resolve()
    executables = {sku: (args.build_root / sku / "uvm" / "axil_1" / "simv").resolve() for sku in CONFIG}
    metadata = {
        "checkout_commit": subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip(),
        "builds": {sku: {"simv_sha256": digest(path), "compile_log_sha256": digest(path.parent / "compile.log")}
                   for sku, path in executables.items()},
        "tiers": {tier: SEEDS[tier] for tier in args.tiers},
        "coverage_tiers": args.coverage,
        "selected_seeds": [seed for _, seed in planned],
    }
    manifest = args.output / "manifest.json"
    records = []
    scheduled = []
    if args.resume:
        previous = json.loads(manifest.read_text())
        for key in ("builds", "coverage_tiers"):
            if previous[key] != metadata[key]:
                parser.error(f"--resume requires the original {key}")
        for tier, seed in planned:
            if previous["tiers"].get(tier) != list(SEEDS[tier]):
                parser.error("--resume requires the original campaign tier definitions")
            if "selected_seeds" in previous and seed not in previous["selected_seeds"]:
                parser.error("--resume selected a seed outside the original manifest")
    else:
        args.output.mkdir(parents=True, exist_ok=False)
        manifest.write_text(json.dumps(metadata, indent=2) + "\n")
    for tier, seed in planned:
        for sku, executable in executables.items():
            case = args.output / sku / tier / str(seed)
            if case.is_dir():
                result = case / "result.json"
                if result.exists():
                    try:
                        record = json.loads(result.read_text())
                    except json.JSONDecodeError:
                        record = {}
                    sim_log = case / "sim.log"
                    if (record.get("status") == "PASS" and record.get("sku") == sku
                            and record.get("tier") == tier and record.get("seed") == seed
                            and sim_log.is_file() and digest(sim_log) == record.get("log_sha256")
                            and (tier not in args.coverage or (case / "case.vdb").is_dir())):
                        records.append(record)
                        continue
                interrupted = args.output / "interrupted"
                interrupted.mkdir(exist_ok=True)
                attempt = Path(tempfile.mkdtemp(prefix=f"{sku}-{tier}-{seed}-", dir=interrupted))
                case.rename(attempt / "case")
            scheduled.append((sku, tier, seed, executable))
    stress_slots = threading.BoundedSemaphore(args.stress_jobs)

    def run_case(sku, tier, seed, executable):
        if tier == "stress":
            with stress_slots:
                return execute(sku, tier, seed, executable, args.output, tier in args.coverage)
        return execute(sku, tier, seed, executable, args.output, tier in args.coverage)

    with concurrent.futures.ThreadPoolExecutor(max_workers=args.jobs) as pool:
        jobs = [pool.submit(run_case, sku, tier, seed, executable)
                for sku, tier, seed, executable in scheduled]
        for job in concurrent.futures.as_completed(jobs):
            record = job.result()
            records.append(record)
            print(record["sku"], record["tier"], record["seed"], record["status"], flush=True)
    records.sort(key=lambda record: (record["sku"], record["seed"]))
    (args.output / "results.json").write_text(json.dumps(records, indent=2) + "\n")
    return int(any(record["status"] != "PASS" for record in records))


if __name__ == "__main__":
    sys.exit(main())
