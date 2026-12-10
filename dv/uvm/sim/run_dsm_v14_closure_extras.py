#!/usr/bin/env python3
"""Run legal AXI-Lite product tests that the V1.4 merge set lacked.

Each case runs on an existing EF1 or MASH 1-1 AXI-Lite Product Top build
(same design database as the merged closure run). A case contributes
coverage only when the simulator exits cleanly, UVM_ERROR and UVM_FATAL are
both zero, no RTL assertion error was printed, and the test's own PASS marker
is present. Every PASS marker states the test's bit-true or protocol check.

Usage:
  run_dsm_v14_closure_extras.py --build RUN/build --out RUN/extras
"""
from __future__ import annotations

from argparse import ArgumentParser
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[3]
GEN = ROOT / "dv/uvm/refmodel/python/generate_thermo5_frontend_vectors.py"
CONFIGS = {"ef1_axil": (1, 7168, "tidsm"), "mash11_axil": (2, 5120, "mash11")}
COV = ["-cm", "line+cond+fsm+tgl+branch+assert"]


def frames(words: int) -> str:
    """One DSP frame per 56-word (32-beat) packet quantum."""
    return ",".join(str(1 + 56 * k) for k in range(words // 56))


# Tests that use the base contract expect three DSP frames per 56 words.
THREE_FRAMES_56 = ["--frame-start-words", "1,15,36", "--frame-gains", "16384,14336,12288"]
THREE_FRAMES_112 = ["--frame-start-words", "1,15,36,57,71,92"]


# (name, test, seed, words, generator args, plusargs, PASS marker)
# thermo5_sku_axil_early_restart_reproducer_test is deliberately absent: its
# header documents a known four-plane mismatch for RUN reassertion before the
# STOP drain completes, so it is a diagnostic, not a passing legal case.
CASES = [
    ("starvation", "thermo5_sku_axil_starvation_test", 1047203, 56,
     ["--profile", "random", "--frame-start-words", "1", "--frame-gains", "16384"],
     ["+CORE_WORDS=56"], "THERMO5_AXIL_STARVATION_PASS"),
    ("outstanding_bounds", "thermo5_sku_axil_outstanding_bounds_test", 930901, 2072,
     ["--profile", "random", "--frame-start-words", frames(2072), "--frame-gains", "16384"],
     ["+CORE_WORDS=2072", "+PACKET_BEATS=32"], "THERMO5_AXIL_OUTSTANDING_BOUNDS_UVM_PASS"),
    ("dpd_saturation", "thermo5_sku_axil_dpd_saturation_bittrue_test", 1047201, 56,
     ["--profile", "extreme", "--dpd-profile", "custom_1tap", "--dpd-c1-re-q14", "32767",
      "--frame-start-words", "1", "--frame-gains", "16384"],
     ["+CORE_WORDS=56", "+PACKET_BEATS=32"], "THERMO5_AXIL_DPD_SATURATION_BITTRUE_UVM_PASS"),
    ("dpd_saturation_random", "thermo5_sku_axil_dpd_saturation_bittrue_test", 1047202, 112,
     ["--profile", "random", "--dpd-profile", "custom_1tap", "--dpd-c1-re-q14", "32767",
      "--frame-start-words", "1,57", "--frame-gains", "32767,32767"],
     ["+CORE_WORDS=112", "+PACKET_BEATS=32"], "THERMO5_AXIL_DPD_SATURATION_BITTRUE_UVM_PASS"),
    ("reset_sweep", "thermo5_sku_axil_reset_sweep_test", 610802, 56,
     ["--profile", "random", *THREE_FRAMES_56],
     ["+CORE_WORDS=56"], "THERMO5_AXIL_RESET_SWEEP_UVM_PASS"),
    ("stop_restart", "thermo5_sku_axil_stop_restart_test", 610215, 112,
     ["--profile", "random", "--frame-start-words", "1,57", "--frame-gains", "16384,16384"],
     ["+CORE_WORDS=112", "+PACKET_BEATS=32"], "THERMO5_AXIL_STOP_RESTART_UVM_PASS"),

    ("reset_pending_commit", "thermo5_sku_axil_reset_pending_commit_test", 610217, 56,
     ["--profile", "random", *THREE_FRAMES_56],
     ["+CORE_WORDS=56"], "THERMO5_AXIL_RESET_PENDING_COMMIT_UVM_PASS"),
] + [
    (f"random_packet_{profile}_{seed}", "thermo5_sku_axil_random_packet_test", seed, 112,
     ["--profile", profile, *THREE_FRAMES_112, f"--frame-gains={gains}"],
     ["+CORE_WORDS=112", "+PACKET_BEATS=32", "+THERMO5_RANDOM_SOURCE_GAP_MAX=2",
      "+THERMO5_RANDOM_PA_STALL_PERCENT=25"], "THERMO5_TX_RANDOM_PACKET_PASS")
    for profile, seed, gains in (("random", 1047401, "21845,-21846,1,16384,14336,12288"),
                                 ("extreme", 1047402, "-1,32767,-32768,16384,1,-21846"),
                                 ("random", 1047403, "-32768,1,32767,21845,-1,16384"),
                                 ("extreme", 1047404, "16384,14336,12288,16384,14336,12288"))
]


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def run_case(build: Path, out: Path, sku: str, case: tuple) -> dict:
    name, test, seed, words, gen_args, plusargs, marker = case
    order, step, mode = CONFIGS[sku]
    path = out / sku / name
    path.mkdir(parents=True)
    vectors = path / "vectors"
    generated = subprocess.run(
        [sys.executable, str(GEN), "--output-dir", str(vectors), "--words", str(words),
         "--seed", str(seed), "--interp-mode", "centered_cubic", "--step", str(step),
         "--tidsm-order", str(order), "--dsm-mode", mode,
         *([] if "--dpd-profile" in gen_args else ["--dpd-profile", "identity"]), *gen_args],
        cwd=ROOT, capture_output=True, text=True)
    (path / "vectors.log").write_text(generated.stdout + generated.stderr)
    if generated.returncode:
        return dict(sku=sku, case=name, status="VECTOR_FAIL", log=str(path / "vectors.log"))
    log, vdb = path / "sim.log", path / "coverage.vdb"
    argv = [str(build / sku / "simv"), f"+UVM_TESTNAME={test}", f"+VEC_DIR={vectors}",
            f"+ntb_random_seed={seed}", *plusargs, *COV, "-cm_dir", str(vdb),
            "-no_save", "-l", str(log)]
    with (path / "console.log").open("w") as stream:
        result = subprocess.run(argv, cwd=ROOT, stdout=stream, stderr=subprocess.STDOUT,
                                timeout=3600)
    text = log.read_text(errors="replace") if log.is_file() else ""
    passed = (result.returncode == 0 and vdb.is_dir() and marker in text
              and not re.search(r'^Error: "rtl/', text, re.M)
              and all(re.search(rf"UVM_{k}\s*:\s*0\b", text) for k in ("ERROR", "FATAL")))
    print(sku, name, "PASS" if passed else f"FAIL {log}", flush=True)
    return dict(sku=sku, case=name, test=test, status="PASS" if passed else "FAIL",
                marker=marker, argv=argv, vdb=str(vdb), log=str(log),
                log_sha256=sha256(log) if log.is_file() else None)


def main() -> int:
    ap = ArgumentParser(description=__doc__)
    ap.add_argument("--build", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--jobs", type=int, default=6)
    args = ap.parse_args()
    out = args.out.resolve()
    if out.exists():
        ap.error("output directory must not exist")
    jobs = [(args.build.resolve(), out, sku, case) for sku in CONFIGS for case in CASES]
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        rows = list(pool.map(lambda job: run_case(*job), jobs))
    (out / "results.json").write_text(json.dumps(rows, indent=2) + "\n")
    failed = [r for r in rows if r["status"] != "PASS"]
    print(f"cases={len(rows)} pass={len(rows) - len(failed)} fail={len(failed)}")
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
