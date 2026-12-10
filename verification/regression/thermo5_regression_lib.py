#!/usr/bin/env python3
"""Shared helpers for the Thermo5 product regression runners.

Paths, the two product SKU configurations, the coverage metric set, the
logged subprocess call, the frontend vector generator, the product VCS
build and the SHA-256 file digest. The runners import these names from
here; run_v18_product_refresh and run_v18_gate3 re-export them for older
callers.
"""

import hashlib
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SIM = ROOT / "verification/uvm/sim"
MODEL = ROOT / "verification/uvm/refmodel/python"
TOP = "dsm_v13_multi_sku_uvm_tb"
CONFIG = {"ef1": (1, 1, 7168, "tidsm"), "mash11": (3, 2, 5120, "mash11")}
COVERAGE = "line+cond+fsm+tgl+branch+assert"


def run(command, log):
    with log.open("w") as stream:
        return subprocess.run(command, cwd=ROOT, stdout=stream, stderr=subprocess.STDOUT,
                              check=False).returncode


def digest(path):
    with path.open("rb") as file:
        return hashlib.file_digest(file, "sha256").hexdigest()


def vectors(case_dir, profile, seed, order, step, model):
    words, starts, gains, packet = {
        "multi": (56, "1,15,36", "16384,14336,12288", 32),
        "short": (56, "1,15,36", "16384,14336,12288", 32),
        "restart": (112, "1,57", "16384,16384", 32),
        "drain": (112, "1", "16384", 64),
        "long": (1232, "1,449,897", "16384,16384,16384", 704),
        "wide": (112, "1,15,36", "16384,14336,12288", 64),
    }[profile]
    parent = case_dir / "vectors"
    status = run([
        sys.executable, MODEL / "generate_thermo5_frontend_vectors.py",
        "--output-dir", parent, "--words", str(words), "--seed", str(seed),
        "--interp-mode", "centered_cubic", "--dpd-profile", "identity",
        "--step", str(step), "--tidsm-order", str(order), "--dsm-mode", model,
        "--frame-start-words", starts, "--frame-gains", gains,
    ], case_dir / "vectors.log")
    if status:
        raise RuntimeError(f"vector generation failed in {case_dir}")
    if profile == "short":
        short = case_dir / "short"
        status = run([
            sys.executable, MODEL / "generate_thermo5_fifo_empty_vectors.py",
            "--input-dir", parent, "--output-dir", short, "--step", str(step),
            "--tidsm-order", str(order), "--dsm-mode", model,
        ], case_dir / "short.log")
        if status:
            raise RuntimeError(f"short vector generation failed in {case_dir}")
        parent = short
    return parent, words, packet


def build_product(output, sku, axil):
    target = output / sku / "uvm" / f"axil_{axil}"
    target.mkdir(parents=True)
    arch, order, step, _ = CONFIG[sku]
    status = run([
        "make", "-C", SIM, "thermo5-vcs", "THERMO5_CHECK_VECTORS=0",
        "THERMO5_FIFO_IMPL=generic", "THERMO5_CENTERED_CUBIC=1", "THERMO5_LOW_POWER=0",
        f"THERMO5_OUT={target}", f"THERMO5_USE_AXIL={axil}",
        f"THERMO5_TIDSM_ORDER={order}", f"THERMO5_STEP={step}",
        "THERMO5_DPD_MAX_TAPS=1", f"THERMO5_TOP={TOP}",
        f"THERMO5_TOP_ARGS=-pvalue+{TOP}.DSM_ARCH={arch}",
        f"THERMO5_COV_HIER={SIM}/dsm_v13_product_dut_coverage.hier",
    ], target / "build.log")
    if status:
        raise RuntimeError(f"VCS build failed in {target}")
    return target
