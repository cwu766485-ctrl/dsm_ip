#!/usr/bin/env python3
"""Feed the existing 256-QAM OFDM waveform to the frozen dual-SKU oracle."""
import argparse
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "verification/uvm/refmodel/python"))
from benchmark_thermo5_tid_receiver import make_256qam_ofdm
from dsm_refmodel.thermo5 import run_centered_cubic_frontend, write_vectors


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sku", choices=("ef1", "mash11"))
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    samples = list(make_256qam_ofdm(seed=281001, symbols=1, rms_drive=0.09)["source_iq"])
    samples.extend([(0, 0)] * (-len(samples) % (32 * 14)))
    i_words, q_words = [], []
    for index in range(0, len(samples), 8):
        real, imag = zip(*samples[index:index + 8])
        i_words.append(real)
        q_words.append(imag)
    starts = [1] + [0] * (len(i_words) - 1)
    gains = [16384] * len(i_words)
    mode = "mash11" if args.sku == "mash11" else "tidsm"
    order, step = (2, 5120) if args.sku == "mash11" else (1, 7168)
    planes = run_centered_cubic_frontend(
        i_words, q_words, starts, gains, step=step, tidsm_order=order, dsm_mode=mode
    )
    write_vectors(args.out, i_words, q_words, starts, gains, planes)
    print(len(i_words))


if __name__ == "__main__":
    main()
