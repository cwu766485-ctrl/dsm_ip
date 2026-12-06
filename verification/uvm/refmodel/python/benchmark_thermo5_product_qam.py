#!/usr/bin/env python3
"""Compare the current product vector models with a common ideal receiver."""

import argparse
from concurrent.futures import ProcessPoolExecutor
import hashlib
import json
from pathlib import Path
import platform
import statistics
import subprocess
import numpy as np

from benchmark_thermo5_tid_receiver import (
    RAW_FS_HZ, RX_CUTOFF_RATIO_OF_OCCUPIED_BW, RX_FIR_TAPS, TID_LATENCY_AFTER_FRONTEND_TRIM,
    _blackman_lowpass, _linear_fir_decimate, demodulate_metrics, make_256qam_ofdm,
    receive_filter_decimate,
)
from dsm_refmodel.thermo5 import run_centered_cubic_frontend
from dsm_refmodel.thermo5_receiver import serialize_thermo5_plane_words

ROOT = Path(__file__).resolve().parents[4]
HELD_OUT_SEEDS = (281001, 281003, 281005, 281007)
# Product oracle inserts 34 words for stage alignment and 32 for EFM startup.
# The reference model emits 32 complex samples per word.
MASH11_ALIGNMENT = (34 + 32) * 32
PRODUCTS = {
    "EF1": (1, 7168, "tidsm", TID_LATENCY_AFTER_FRONTEND_TRIM, None),
    "EF1 STEP 5120 sensitivity": (1, 5120, "tidsm", TID_LATENCY_AFTER_FRONTEND_TRIM, None),
    "Pipelined MASH11": (2, 5120, "mash11", MASH11_ALIGNMENT, (-3, -1, 1, 3)),
}


def raw_levels(planes, weights):
    if weights is None:
        return serialize_thermo5_plane_words(planes)
    return [sum(weight for plane, weight in zip(word, weights) if (plane >> bit) & 1)
            for word in planes for bit in range(64)]


def reconstruct(raw, bandwidth):
    phases = (1.0 + 0.0j, -1.0j, -1.0 + 0.0j, 1.0j)
    mixed = [2.0 * value * phases[index & 3] for index, value in enumerate(raw)]
    cutoff = RX_CUTOFF_RATIO_OF_OCCUPIED_BW * bandwidth
    taps = _blackman_lowpass(cutoff, RAW_FS_HZ, RX_FIR_TAPS)
    return _linear_fir_decimate(mixed, taps, 2, phase=0)


def adjacent_leakage(raw, stimulus):
    """Integrate each equal-width adjacent band at the ideal raw Fs/4 output."""
    # Source-rate 1.75 GS/s to real serializer 14 GS/s is an 8x ratio.
    start = 8 * stimulus["data_start"]
    stop = start + 8 * stimulus["data_samples"]
    nfft = 16384
    samples = np.asarray(raw[start:stop], dtype=float)
    if len(samples) != stop - start or len(samples) < nfft:
        raise ValueError("insufficient data window for the RF leakage integral")
    window = np.blackman(nfft)
    segments = np.lib.stride_tricks.sliding_window_view(samples, nfft)[::nfft // 2]
    power = np.mean(np.abs(np.fft.rfft(segments * window)) ** 2, axis=0)
    offset = np.fft.rfftfreq(nfft, 1 / RAW_FS_HZ) - RAW_FS_HZ / 4
    half = stimulus["actual_bandwidth_hz"] / 2
    main = power[(-half <= offset) & (offset < half)].sum()
    return {
        "lower_dbc": float(10 * np.log10(power[(-3 * half <= offset) & (offset < -half)].sum() / main)),
        "upper_dbc": float(10 * np.log10(power[(half <= offset) & (offset < 3 * half)].sum() / main)),
    }


def compare_seed(seed, symbols, drive):
    stimulus = make_256qam_ofdm(seed, symbols=symbols, rms_drive=drive)
    samples = list(stimulus["source_iq"])
    samples.extend([(0, 0)] * (-len(samples) % 56))
    words = [samples[pos:pos + 8] for pos in range(0, len(samples), 8)]
    i_words = [[i for i, _ in word] for word in words]
    q_words = [[q for _, q in word] for word in words]
    starts = [1] + [0] * (len(words) - 1)
    gains = [16384] * len(words)
    bandwidth = stimulus["actual_bandwidth_hz"]
    results = {}
    for name, (order, step, mode, alignment, weights) in PRODUCTS.items():
        planes = run_centered_cubic_frontend(
            i_words, q_words, starts, gains, step=step, tidsm_order=order, dsm_mode=mode,
        )
        raw = raw_levels(planes, weights)[2 * alignment:]
        stream = reconstruct(raw, bandwidth)
        baseband, _ = receive_filter_decimate(stream, bandwidth)
        results[name] = demodulate_metrics(baseband, stimulus)
        results[name]["adjacent_leakage"] = adjacent_leakage(raw, stimulus)
    return {"seed": seed, "active_subcarriers": len(stimulus["active_bins"]),
            "stimulus_bandwidth_hz": bandwidth, "results": results}


def summary(results):
    qam_symbols = sum(row["qam_symbols"] for row in results)
    bit_errors = sum(row["uncoded_bit_errors_natural_binary"] for row in results)
    return {
        "mean_rms_evm_pct": statistics.mean(row["evm_percent"] for row in results),
        "worst_seed_rms_evm_pct": max(row["evm_percent"] for row in results),
        "mean_sndr_db": statistics.mean(row["sndr_db"] for row in results),
        "qam_symbols": qam_symbols,
        "symbol_errors": sum(row["symbol_errors"] for row in results),
        "uncoded_bits": 8 * qam_symbols,
        "uncoded_bit_errors_natural_binary": bit_errors,
        "uncoded_ber_natural_binary": bit_errors / (8 * qam_symbols),
        "mean_adjacent_leakage_dbc": {band: statistics.mean(
            row["adjacent_leakage"][band] for row in results
        ) for band in ("lower_dbc", "upper_dbc")},
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument("--seeds", type=int, nargs="+", default=HELD_OUT_SEEDS)
    parser.add_argument("--symbols", type=int, default=12)
    parser.add_argument("--rms-drive", type=float, default=0.10)
    parser.add_argument("--jobs", type=int, default=2)
    args = parser.parse_args()
    if args.symbols < 1 or args.jobs < 1 or not 0 < args.rms_drive or len(set(args.seeds)) != len(args.seeds):
        parser.error("require positive symbols, jobs and RMS drive, with unique seeds")
    with ProcessPoolExecutor(max_workers=args.jobs) as pool:
        jobs = [pool.submit(compare_seed, seed, args.symbols, args.rms_drive) for seed in args.seeds]
        records = [job.result() for job in jobs]
    results = {name: summary([record["results"][name] for record in records]) for name in PRODUCTS}
    model_dir = Path(__file__).resolve().parent
    model_files = [Path(__file__).resolve(), model_dir / "benchmark_thermo5_tid_receiver.py",
                   *sorted((model_dir / "dsm_refmodel").glob("*.py"))]
    payload = {
        "source_revision": subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip(),
        "python_version": platform.python_version(),
        "numpy_version": np.__version__,
        "model_sha256": {path.relative_to(ROOT).as_posix(): hashlib.sha256(path.read_bytes()).hexdigest()
                         for path in model_files},
        "scope": "Current bit-true Python models, ideal digital reconstruction, identity DPD, centered cubic x2/x2",
        "symbols_per_seed": args.symbols,
        "rms_drive": args.rms_drive,
        "receiver": {"fir_taps_each_stage": RX_FIR_TAPS, "equalization": "one complex gain per SKU and seed",
                     "digital_alignment_complex_samples": {sku: config[3] for sku, config in PRODUCTS.items()},
                     "plane_weights": {"EF1": "bipolar equal weight", "Pipelined MASH11": [-3, -1, 1, 3]}},
        "adjacent_leakage_method": "Ideal 14 GS/s real stream, Fs/4 carrier, per-side 249.512 MHz rectangular integrated bands, 16384-point Blackman Welch FFT with 50% overlap, ratio to main-band power in dBc, active payload only",
        "results": results,
        "per_seed": records,
    }
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(payload, indent=2) + "\n")
    print(json.dumps(results, indent=2))


if __name__ == "__main__":
    main()
