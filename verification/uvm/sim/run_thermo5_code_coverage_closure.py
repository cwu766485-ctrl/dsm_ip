#!/usr/bin/env python3.12
"""Thermo5 TX product code-coverage closure regression (single source revision).

Compiles the frozen AXI-Lite product configuration (Centered-Cubic x2+x2,
EF2 ORDER=2 / STEP=5120, DPD_MAX_TAPS=1, Generic FIFO) with DUT-scoped code
coverage, runs every legal product suite, merges only legal VDBs into one Raw
URG report, and exports the exact open-bin inventory.

Suites:
  axil_product   - thermo5-axil-product-vcs-regression plus reset-release,
                   reset-sweep, STOP/restart, long-packet and EF2-corner runs,
                   and the two checker-confirmed error-injection tests (their
                   code coverage counts; their expected assertion failures are
                   reported only in the separate negative assertion report)
  system_random  - 100 random + 10 long-stream packets
  dpd_matrix     - 60 legal one-tap DPD / gain / input-profile cases
  control        - 24 reset-pending-COMMIT + 24 COMMIT-boundary cases
  closure        - directed code-coverage closure tests
  cadence        - deterministic source-gap cadence sweep (two-frame stream;
                   passing runs merged, starvation-only failures excluded)

No exclusions or waivers are applied; Raw is reported as measured.
"""
from __future__ import annotations

import argparse
import concurrent.futures as futures
import json
import os
from pathlib import Path
import re
import shlex
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[3]
SIM = ROOT / "dv/uvm/sim"
GEN = ROOT / "dv/uvm/refmodel/python/generate_thermo5_frontend_vectors.py"
HIER = SIM / "thermo5_product_dut_coverage.hier"
PY = os.environ.get("PYTHON", "python3.12")
URG = os.environ.get("URG", "urg")
PRODUCT = ["THERMO5_USE_AXIL=1", "THERMO5_DPD_MAX_TAPS=1", "THERMO5_CENTERED_CUBIC=1",
           "THERMO5_TIDSM_ORDER=2", "THERMO5_STEP=5120", "THERMO5_COVERAGE=1",
           f"THERMO5_COV_HIER={HIER}", f"PYTHON={PY}"]
VEC_COMMON = ["--interp-mode", "centered_cubic", "--dpd-profile", "identity",
              "--step", "5120", "--tidsm-order", "2"]

CORNER_GEN = ROOT / "dv/uvm/refmodel/python/generate_thermo5_tx_corner_vectors.py"
TRACE_CHECKER = ROOT / "dv/uvm/refmodel/python/check_thermo5_monitor_trace.py"
CORNER_PATTERNS = ("zero", "positive_fullscale", "negative_fullscale", "alternating",
                   "impulse", "ramp", "prbs", "quantizer_tie")
# Directed code-coverage closure cases: (name, generator, generator args).
# Every case runs the AXI-Lite random-packet test (random source gaps and PA
# stalls), its four-plane bit-true scoreboard, and the independent trace
# oracle, exactly like the system-random suite.
#  - corner_*: full-scale/structured payloads with Q2.14 gains 1.0, +max, -2.0
#  - gain_bits_*: random payloads whose frame gains toggle every gain bit
#    in both directions (0x5555/0xAAAA, +/-1, +max/-2.0)
CLOSURE_CASES: list[tuple[str, str, list[str]]] = (
    [(f"corner_{p}", "corner", ["--pattern", p, "--seed", "610701"]) for p in CORNER_PATTERNS] +
    [("gain_bits_a", "frontend", ["--words", "56", "--seed", "1047101", "--profile", "random",
                                  *VEC_COMMON, "--frame-start-words", "1,15,36",
                                  "--frame-gains", "21845,-21846,1"]),
     ("gain_bits_b", "frontend", ["--words", "56", "--seed", "1047102", "--profile", "extreme",
                                  *VEC_COMMON, "--frame-start-words", "1,15,36",
                                  "--frame-gains=-1,32767,-32768"])])

# Existing legal product tests not previously in the coverage set:
# (name, test, seed, vector-generator args, plusargs).
DIRECT_CASES: list[tuple[str, str, int, list[str], str]] = [
    # Legal one-tap C1=+1.99994 image: both DPD saturation rails, bit-true.
    ("dpd_saturation", "thermo5_sku_axil_dpd_saturation_bittrue_test", 1047201,
     ["--words", "56", "--seed", "1047201", "--profile", "extreme", "--interp-mode",
      "centered_cubic", "--dpd-profile", "custom_1tap", "--dpd-c1-re-q14", "32767",
      "--step", "5120", "--tidsm-order", "2", "--frame-start-words", "1",
      "--frame-gains", "16384"], "+CORE_WORDS=56 +PACKET_BEATS=32"),
    # Same image on random payloads: I-only and Q-only saturation per lane.
    ("dpd_saturation_random", "thermo5_sku_axil_dpd_saturation_bittrue_test", 1047202,
     ["--words", "112", "--seed", "1047202", "--profile", "random", "--interp-mode",
      "centered_cubic", "--dpd-profile", "custom_1tap", "--dpd-c1-re-q14", "32767",
      "--step", "5120", "--tidsm-order", "2", "--frame-start-words", "1,57",
      "--frame-gains", "32767,32767"], "+CORE_WORDS=112 +PACKET_BEATS=32"),
    # Long legal stream with sustained PA backpressure (counter stress).
    ("outstanding_bounds", "thermo5_sku_axil_outstanding_bounds_test", 930901,
     ["--words", "2072", "--seed", "930901", "--profile", "random", *VEC_COMMON,
      # one frame per 32-beat (56-word) packet quantum
      "--frame-start-words", ",".join(str(1 + 56 * k) for k in range(37)),
      "--frame-gains", "16384"],
     "+CORE_WORDS=2072 +PACKET_BEATS=32"),
    # Expected starvation after one legal packet (sticky underflow checked).
    ("starvation", "thermo5_sku_axil_starvation_test", 1047203, [], "+CORE_WORDS=56"),
    # Round 17 legal timing witnesses:
    # 1. Stage-1 queue pop/bubble leaving q1_start=1 with q_count=1 (u_interp_1:66:0/1).
    ("r17_interp1_q1start", "thermo5_sku_axil_frame_replacement_test", 1061113,
     ["--words", "112", "--seed", "610215", *VEC_COMMON,
      "--frame-start-words", "1,57", "--frame-gains", "16384,16384"],
     "+CORE_WORDS=112 +PACKET_BEATS=32 +THERMO5_SOURCE_GAP_BEAT=33 "
     "+THERMO5_SOURCE_GAP_CYCLES=11 +THERMO5_RUN_PHASE_CYCLES=3"),
    # 2. Graceful STOP with legal mid-packet source gap (u_cdc:127:1/1/0/1, 0 underflow).
    ("r17_cdc_drain_rem_empty", "thermo5_sku_axil_graceful_stop_test", 1073520, [],
     "+CORE_WORDS=56 +PACKET_BEATS=32 +THERMO5_SOURCE_GAP_BEAT=25 "
     "+THERMO5_SOURCE_GAP_CYCLES=20"),
    # 3. COMMIT request sync rising on exact DPD frame-start cycle (u_cfg:333:1/0/1).
    ("r17_cfg_req_on_boundary", "thermo5_sku_axil_boundary_phase_test", 1077024,
     ["--words", "112", "--seed", "1070002", *VEC_COMMON,
      "--frame-start-words", "1,29,57", "--frame-gains", "16384,14336,12288"],
     "+CORE_WORDS=112 +PACKET_BEATS=64 +AXIL_START_AFTER_BEATS=10 "
     "+AXIL_BOUNDARY_OFFSET=24"),
]

# Cover all four gearbox phases and recovery through two legal TLASTs.
EARLY_TLAST_CASES = ((11, 56), (12, 56), (13, 56), (14, 56), (12, 112))


def run(cmd: list[str], log: Path, cwd: Path = ROOT) -> None:
    log.parent.mkdir(parents=True, exist_ok=True)
    with log.open("w") as handle:
        handle.write("$ " + shlex.join(cmd) + "\n")
        handle.flush()
        rc = subprocess.run(cmd, cwd=cwd, stdout=handle, stderr=subprocess.STDOUT).returncode
    if rc:
        raise RuntimeError(f"command failed ({rc}); see {log}")


def make(target: str, out: Path, log: Path, *extra: str) -> None:
    run(["make", "-C", str(SIM), "--no-print-directory", target, f"THERMO5_OUT={out}",
         *PRODUCT, *extra], log)


def gen_vectors(out: Path, log: Path, words: int, seed: int, *extra: str) -> Path:
    run([PY, str(GEN), "--output-dir", str(out), "--words", str(words),
         "--seed", str(seed), *extra], log)
    return out


def run_only(build: Path, log_dir: Path, test: str, seed: int, vectors: Path,
             plusargs: str = "") -> Path:
    make("thermo5-vcs-run-only", build, log_dir / f"{test}_seed{seed}.command.log",
         f"THERMO5_VECTORS={vectors}", f"THERMO5_TESTNAME={test}", f"UVM_SEED={seed}",
         f"THERMO5_EXTRA_ARGS={plusargs}")
    return build / f"cov_{test}_seed{seed}.vdb"


def suite_axil_product(out: Path) -> list[Path]:
    build = out / "axil_product"
    logs = build / "suite_logs"
    make("thermo5-axil-product-vcs-regression", build, logs / "product_regression.log")
    vdbs = [build / f"cov_thermo5_sku_axil_{n}.vdb" for n in (
        "register_access_test_seed420100", "config_test_seed420101",
        "graceful_stop_test_seed420108", "coeff_transport_test_seed420104",
        "nonlinear_dpd_test_seed420105", "boundary_phase_test_seed420107",
        "frame_replacement_test_seed420113", "boundary_phase_test_seed420110")]
    base = ROOT / "runs/uvm_thermo5_i2_d1/vectors"
    vdbs.append(run_only(build, logs, "thermo5_sku_axil_reset_release_source_test", 610713,
                         base, "+CORE_WORDS=56 +THERMO5_SOURCE_START_AFTER_SRC_RESET"))
    vdbs.append(run_only(build, logs, "thermo5_sku_axil_reset_sweep_test", 610802, base,
                         f"+CORE_WORDS=56 +THERMO5_TRACE_JSONL={build}/reset_sweep_trace.jsonl"))
    stop = gen_vectors(build / "stop_restart_vectors", logs / "stop_restart_vectors.log",
                       112, 610215, "--interp-mode", "centered_cubic",
                       "--frame-start-words", "1,57", "--frame-gains", "16384,16384",
                       "--tidsm-order", "2", "--step", "5120")
    vdbs.append(run_only(build, logs, "thermo5_sku_axil_stop_restart_test", 610215, stop,
                         "+CORE_WORDS=112 +PACKET_BEATS=32"))
    long_packet = gen_vectors(build / "long_packet_vectors", logs / "long_packet_vectors.log",
                              112, 1046112, "--profile", "random", *VEC_COMMON,
                              "--frame-start-words", "1", "--frame-gains", "16384")
    vdbs.append(run_only(build, logs, "thermo5_sku_axil_graceful_stop_test", 1046112,
                         long_packet, "+CORE_WORDS=112 +PACKET_BEATS=64"))
    ef2 = gen_vectors(build / "ef2_corner_vectors", logs / "ef2_corner_vectors.log",
                      2072, 271028, "--profile", "ef2_saturation", "--interp-mode",
                      "centered_cubic", "--tidsm-order", "2", "--step", "5120",
                      "--frame-start-words", ",".join(str(word) for word in range(1, 2073, 56)),
                      "--frame-gains", "16384")
    vdbs.append(run_only(build, logs, "thermo5_sku_axil_ef2_corner_test", 271031, ef2,
                         "+CORE_WORDS=2072 +PACKET_BEATS=32"))
    # Error-injection tests (illegal frame, mailbox fault). Their checker-
    # confirmed expected assertion failures stay out of the legal assertion
    # status, but their code coverage of the error-detection RTL counts.
    vdbs += [build / "cov_axil_illegal_frame_seed420102.vdb",
             build / "cov_axil_mailbox_fault_seed420103.vdb"]
    return vdbs


def suite_script(out: Path, name: str, script: str, *args: str) -> list[Path]:
    target = out / name
    run([PY, str(SIM / script), "--out", str(target), *args], out / "logs" / f"{name}.log")
    return sorted(p for p in target.rglob("*.vdb") if p.parent.name != "build"
                  and p.name != "simv.vdb" and "urg" not in p.parent.name)


def suite_closure(out: Path) -> list[Path]:
    build = out / "closure"
    logs = build / "suite_logs"
    base = ROOT / "runs/uvm_thermo5_i2_d1/vectors"
    make("thermo5-vcs", build, logs / "compile.log", f"THERMO5_VECTORS={base}")
    vdbs = []
    for index, (name, generator, gen_args) in enumerate(CLOSURE_CASES):
        seed = 1047000 + index
        vectors = build / "vectors" / name
        if generator == "corner":
            # Corner payload/gain pattern, then the canonical frontend oracle
            # (PA planes and EF2 inputs) recomputed from those source words.
            source = build / "vectors" / f"{name}_source"
            run([PY, str(CORNER_GEN), "--output-dir", str(source), *gen_args,
                 "--step", "5120"], logs / f"{name}_source.log")
            run([PY, str(GEN), "--output-dir", str(vectors), "--input-dir", str(source),
                 *VEC_COMMON], logs / f"{name}_vectors.log")
        else:
            run([PY, str(GEN), "--output-dir", str(vectors), *gen_args],
                logs / f"{name}_vectors.log")
        words = 56
        trace = build / "traces" / f"{name}.jsonl"
        trace.parent.mkdir(parents=True, exist_ok=True)
        vdb = build / "vdb" / f"{name}.vdb"
        log = logs / f"{name}.log"
        run([str(build / "simv"), "+UVM_TESTNAME=thermo5_sku_axil_random_packet_test",
             f"+VEC_DIR={vectors}", f"+ntb_random_seed={seed}", f"+CORE_WORDS={words}",
             "+PACKET_BEATS=32", "+THERMO5_RANDOM_SOURCE_GAP_MAX=2",
             "+THERMO5_RANDOM_PA_STALL_PERCENT=25", f"+THERMO5_TRACE_JSONL={trace}",
             "-cm", "line+cond+fsm+tgl+branch+assert", "-cm_dir", str(vdb), "-no_save",
             "-l", str(log)], logs / f"{name}.stdout.log")
        text = log.read_text(errors="replace")
        if ("THERMO5_TX_RANDOM_PACKET_PASS" not in text or
                not all(f"UVM_{k} :    0" in text for k in ("ERROR", "FATAL"))):
            raise RuntimeError(f"closure case {name} did not pass; see {log}")
        run([PY, str(TRACE_CHECKER), str(trace), "--step", "5120", "--tidsm-order", "2",
             "--max-taps", "1"], logs / f"{name}_oracle.log")
        if "TRACE_CLASSIFICATION=PASS_NO_UNDERFLOW" not in (logs / f"{name}_oracle.log").read_text():
            raise RuntimeError(f"trace oracle did not pass for {name}")
        vdbs.append(vdb)
    for name, test, seed, gen_args, plusargs in DIRECT_CASES:
        vectors = base
        if gen_args:
            vectors = build / "vectors" / name
            run([PY, str(GEN), "--output-dir", str(vectors), *gen_args],
                logs / f"{name}_vectors.log")
        vdbs.append(run_only(build, logs, test, seed, vectors, plusargs))
    two_packets = gen_vectors(build / "early_tlast_vectors112", logs / "early_tlast_vectors112.log",
                              112, 610215, *VEC_COMMON, "--frame-start-words", "1,57",
                              "--frame-gains", "16384,16384")
    for beat, words in EARLY_TLAST_CASES:
        name = f"early_tlast_beat{beat}_words{words}"
        vdb = build / "vdb" / f"{name}.vdb"
        log = logs / f"{name}.log"
        vectors = two_packets if words == 112 else base
        run([str(build / "simv"), "+UVM_TESTNAME=thermo5_sku_axil_early_tlast_test",
             f"+VEC_DIR={vectors}", f"+ntb_random_seed={1047300 + beat}",
             f"+CORE_WORDS={words}", "+PACKET_BEATS=32", f"+THERMO5_EARLY_TLAST_BEAT={beat}",
             "-cm", "line+cond+fsm+tgl+branch+assert", "-cm_dir", str(vdb), "-no_save"], log)
        text = log.read_text(errors="replace")
        if ("THERMO5_AXIL_EARLY_TLAST_UVM_PASS" not in text or
                any(line.startswith('Error: "rtl/') for line in text.splitlines()) or
                not all(f"UVM_{k} :    0" in text for k in ("ERROR", "FATAL"))):
            raise RuntimeError(f"early-TLAST case {name} failed; see {log}")
        vdbs.append(vdb)
    return vdbs


def suite_cadence(out: Path) -> list[Path]:
    """Deterministic source-gap cadence sweep over a legal two-frame stream.

    One source gap of 8..12 source cycles is inserted before each beat 2..63
    of a 112-word, two-packet AXI-Lite product stream (frame_replacement test:
    four-plane bit-true scoreboard and tail checks). Short gaps leave at most
    a single-cycle gearbox bubble, which is legal; longer gaps legitimately
    starve the FIFO and the test reports sticky underflow. Only passing runs
    are merged. A failing run must fail only through that underflow; any
    other failure fails the suite. The beat-32 / 11-cycle schedule is the
    legal witness for the single-entry pop+push interpolator event and must
    pass and hit both stages.
    """
    build = out / "cadence"
    logs = build / "logs"
    base = ROOT / "runs/uvm_thermo5_i2_d1/vectors"
    make("thermo5-vcs", build, logs / "compile.log", f"THERMO5_VECTORS={base}")
    vectors = gen_vectors(build / "vectors", logs / "vectors.log", 112, 1048002,
                          "--profile", "random", *VEC_COMMON,
                          "--frame-start-words", "1,57", "--frame-gains", "16384,14336")
    test = "thermo5_sku_axil_frame_replacement_test"

    def one(beat: int, cycles: int) -> tuple[str, Path, str]:
        name = f"g{beat}_c{cycles}"
        vdb = build / "vdb" / f"{name}.vdb"
        log = logs / f"{name}.log"
        subprocess.run([str(build / "simv"), f"+UVM_TESTNAME={test}", f"+VEC_DIR={vectors}",
                        f"+ntb_random_seed={1048200 + beat * 100 + cycles}", "+CORE_WORDS=112",
                        "+PACKET_BEATS=32", f"+THERMO5_SOURCE_GAP_BEAT={beat}",
                        f"+THERMO5_SOURCE_GAP_CYCLES={cycles}",
                        "-cm", "line+cond+fsm+tgl+branch+assert", "-cm_dir", str(vdb),
                        "-no_save", "-l", str(log)], cwd=ROOT, stdout=subprocess.DEVNULL,
                       stderr=subprocess.STDOUT)
        text = log.read_text(errors="replace")
        passed = ("THERMO5_AXIL_FRAME_TAIL_UVM_PASS" in text and "UVM_ERROR :    0" in text
                  and "UVM_FATAL :    0" in text)
        if passed:
            return name, vdb, text
        fatals = [l for l in text.splitlines() if l.startswith(("UVM_FATAL dv", "UVM_ERROR dv"))]
        starvation = (len(fatals) == 1 and "FRAME_REPLACEMENT_STREAM" in fatals[0]
                      and "underflow=1" in fatals[0] and "protocol=0" in fatals[0])
        if not starvation:
            raise RuntimeError(f"cadence {name} failed for a reason other than source starvation; see {log}")
        return name, None, text

    schedules = [(b, c) for b in range(2, 64) for c in range(8, 13)]
    with futures.ThreadPoolExecutor(max_workers=12) as pool:
        results = list(pool.map(lambda bc: one(*bc), schedules))
    passed = {name: (vdb, text) for name, vdb, text in results if vdb is not None}
    witness = passed.get("g32_c11")
    if witness is None or not re.search(r"POP_PUSH_HITS i1=[1-9]\d* i2=[1-9]", witness[1]):
        raise RuntimeError("cadence witness g32_c11 did not pass or did not hit both stages")
    (build / "summary.json").write_text(json.dumps({
        "schedules": len(schedules), "passed": len(passed),
        "starvation_excluded": len(schedules) - len(passed),
        "witness": "g32_c11"}, indent=2) + "\n")
    return [vdb for vdb, _ in passed.values()]


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--suites", nargs="+",
                    default=["axil_product", "system_random", "dpd_matrix", "control", "closure",
                             "cadence"])
    ap.add_argument("--jobs", type=int, default=5)
    args = ap.parse_args()
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    started = time.time()
    jobs = {
        "axil_product": lambda: suite_axil_product(out),
        "system_random": lambda: suite_script(out, "system_random", "run_thermo5_system_random.py",
                                              "--seed-base", "1044100", "--random-seeds", "100",
                                              "--long-seeds", "10"),
        "dpd_matrix": lambda: suite_script(out, "dpd_matrix", "run_thermo5_product_dpd_matrix.py",
                                           "--seed-base", "1043100"),
        "control": lambda: suite_script(out, "control", "run_thermo5_randomized_control.py",
                                        "--seed-base", "1045100", "--schedule-seed", "20261106"),
        "closure": lambda: suite_closure(out),
        "cadence": lambda: suite_cadence(out),
    }
    results: dict[str, list[str]] = {}
    failures: dict[str, str] = {}
    with futures.ThreadPoolExecutor(max_workers=args.jobs) as pool:
        pending = {pool.submit(jobs[s]): s for s in args.suites}
        for fut in futures.as_completed(pending):
            suite = pending[fut]
            try:
                results[suite] = [str(p) for p in fut.result()]
                print(f"SUITE_PASS {suite} vdbs={len(results[suite])}", flush=True)
            except Exception as exc:  # report every failing suite
                failures[suite] = str(exc)
                print(f"SUITE_FAIL {suite}: {exc}", flush=True)
    vdbs = [v for s in args.suites for v in results.get(s, [])]
    missing = [v for v in vdbs if not Path(v).is_dir()]
    manifest = {"source_head": subprocess.run(["git", "rev-parse", "HEAD"], cwd=ROOT,
                                              capture_output=True, text=True).stdout.strip(),
                "worktree_dirty": bool(subprocess.run(["git", "status", "--porcelain", "rtl", "dv"],
                                                      cwd=ROOT, capture_output=True,
                                                      text=True).stdout.strip()),
                "suites": results, "failures": failures, "missing_vdbs": missing,
                "elapsed_s": round(time.time() - started, 1)}
    if failures or missing or not vdbs:
        (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
        print("THERMO5_CODE_COVERAGE_CLOSURE_FAIL")
        return 1
    design = out / "axil_product" / "simv.vdb"
    report = out / "raw_urg"
    run([URG, "-full64", "-dir", str(design), *vdbs, "-format", "both", "-report",
         str(report), "-dbname", "thermo5_tx_closure_raw", "-log", str(out / "raw_urg.log")],
        out / "logs" / "urg.log")
    run([PY, str(ROOT / "tools/hw/thermo5_coverage_open_inventory.py"), str(report),
         str(out / "open_bins.csv"), "--summary", str(out / "open_summary.json")],
        out / "logs" / "inventory.log")
    manifest["vdb_count"] = len(vdbs)
    manifest["urg_report"] = str(report)
    manifest["open_summary"] = json.loads((out / "open_summary.json").read_text())
    manifest["elapsed_s"] = round(time.time() - started, 1)
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    s = manifest["open_summary"]
    print(json.dumps({"vdbs": len(vdbs), "open_bins": s["open_bins"],
                      "open_by_metric": s["open_by_metric"],
                      "metric_totals": s["metric_totals"]}, indent=1))
    print("THERMO5_CODE_COVERAGE_CLOSURE_DONE")
    return 0


if __name__ == "__main__":
    sys.exit(main())
