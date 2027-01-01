#!/usr/bin/env python3
"""Freeze G8 EF1 business and control workloads from V2.2 input vectors."""

import argparse
import csv
import hashlib
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "verification/uvm/refmodel/python"))

from dsm_refmodel.thermo5 import (
    _centered_cubic_x2_with_future,
    apply_q14_gain,
    apply_memory_polynomial,
    one_tap_complex_coefficients,
    read_source_vectors,
    run_centered_cubic_frontend,
    write_vectors,
)

COMPONENTS = ("c1_re", "c1_im", "c3_re", "c3_im", "c5_re", "c5_im")
ARCHIVE = ROOT / "docs/evidence/dpd/memory_poly_q214_20260715.csv"
IDENTITY = (16384, 0, 0, 0, 0, 0)
WORDS = 256


def sha256(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def profiles():
    with ARCHIVE.open(newline="") as stream:
        rows = list(csv.DictReader(stream))
    memoryless = [row for row in rows if row["Model"] == "Memoryless DPD"]
    if [(row["Tap"], row["Order"]) for row in memoryless] != [("0", n) for n in ("1", "3", "5")]:
        raise ValueError("Unexpected memoryless coefficient shape")
    dense = tuple(int(row[f"Q2_14_{component}"]) for row in memoryless for component in ("Real", "Imag"))
    sparse = (dense[0], 0, dense[2], 0, 0, 0)
    return dense, sparse, rows


def active_region(source):
    i, q, starts, gains = read_source_vectors(source)
    if starts != [1] + [0] * (len(starts) - 1) or len(set(gains)) != 1:
        raise ValueError("Expected an archived constant-gain single-frame source")
    nonzero = [index for index, (iw, qw) in enumerate(zip(i, q)) if any(iw) or any(qw)]
    if not nonzero:
        raise ValueError("Archived source contains no active payload")
    first = nonzero[0]
    words = ((nonzero[-1] - first + 1) // 56) * 56
    if words < WORDS:
        raise ValueError("Archived active payload is too short")
    selection = slice(first, first + words)
    return i[selection], q[selection], [1] + [0] * (words-1), gains[selection], first


def qam_dpd_inputs(source):
    i, q, _, gains, _ = active_region(source)
    amplified = zip(*apply_q14_gain(
        [sample for word in i for sample in word],
        [sample for word in q for sample in word],
        gains[0],
    ))
    return _centered_cubic_x2_with_future(list(amplified))[:WORDS*16]


def packed(path, samples):
    with path.open("w") as stream:
        for offset in range(0, len(samples), 16):
            stream.write("".join(f"{sample & 0xffff:04x}" for sample in reversed(samples[offset:offset+16])) + "\n")


def freeze(out, qam, high_papr):
    out.mkdir()
    dense, sparse, historical = profiles()
    scenes = {
        "identity_256qam": (qam, IDENTITY, None),
        "sparse_256qam": (qam, sparse, None),
        "nonidentity_256qam": (qam, dense, None),
        "commit_256qam": (qam, IDENTITY, dense),
        "nonidentity_high_papr": (high_papr, dense, None),
    }
    workload_manifest = {}
    identity_payload = ()
    for name, (source, coeff, update) in scenes.items():
        i, q, starts, gains, first_word = active_region(source)
        per_frame = None
        second_commit_beat = None
        if update is not None:
            if starts != [1] + [0] * (len(starts) - 1):
                raise ValueError("Commit scene requires a single-frame input")
            split = (len(starts) // 14) * 7
            starts[split] = 1
            second_commit_beat = split // 7
            per_frame = [
                {"coefficients": one_tap_complex_coefficients(*entry), "active_taps": 1}
                for entry in (coeff, update)
            ]
        pa = run_centered_cubic_frontend(
            i, q, starts, gains, step=7168, tidsm_order=1,
            dpd_coefficients=one_tap_complex_coefficients(*coeff), dpd_active_taps=1,
            dpd_configs_by_frame=per_frame,
        )
        if name == "identity_256qam":
            identity_payload = pa
        if name in ("sparse_256qam", "nonidentity_256qam") and pa == identity_payload:
            raise ValueError(f"{name} must yield nonidentity payload")
        scene = out / name
        write_vectors(scene, i, q, starts, gains, pa)
        (scene / "coefficients.mem").write_text(
            "".join(f"{value & 0xffff:04x}\n" for value in coeff + (update or coeff))
        )
        workload_manifest[name] = {
            "words": len(i),
            "archived_first_source_word": first_word,
            "active_taps": 1,
            "first_q14": dict(zip(COMPONENTS, coeff)),
            "second_q14": dict(zip(COMPONENTS, update)) if update else None,
            "second_commit_beat": second_commit_beat,
            "nonzero_first_components": sum(value != 0 for value in coeff),
            "source_sha256": {
                path.name: sha256(path) for path in sorted(source.glob("*.mem"))
                if "pa" not in path.name
            },
            "artifacts": {path.name: sha256(path) for path in sorted(scene.glob("*.mem"))},
        }

    block = out / "dpd_block"
    block.mkdir()
    normal_inputs = qam_dpd_inputs(qam)
    stress_inputs = qam_dpd_inputs(high_papr)
    packed(block / "normal_in_i.mem", [i for i, _ in normal_inputs])
    packed(block / "normal_in_q.mem", [q for _, q in normal_inputs])
    packed(block / "stress_in_i.mem", [i for i, _ in stress_inputs])
    packed(block / "stress_in_q.mem", [q for _, q in stress_inputs])
    for name, coeff, data in (
        ("identity", IDENTITY, normal_inputs),
        ("sparse", sparse, normal_inputs),
        ("dense", dense, normal_inputs),
        ("high_papr", dense, stress_inputs),
    ):
        result, _, _ = apply_memory_polynomial(data, one_tap_complex_coefficients(*coeff), active_taps=1)
        packed(block / f"{name}_out_i.mem", [i for i, _ in result])
        packed(block / f"{name}_out_q.mem", [q for _, q in result])

    (out / "workloads.json").write_text(json.dumps(
        {"workloads": workload_manifest,
         "coefficients_archive": str(ARCHIVE.relative_to(ROOT)),
         "coefficients_sha256": sha256(ARCHIVE),
         "archived_profiles": historical,
         "dpd_block": {path.name: sha256(path) for path in sorted(block.glob("*.mem"))}},
        indent=2,
    ) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("qam", type=Path)
    parser.add_argument("high_papr", type=Path)
    args = parser.parse_args()
    freeze(args.out, args.qam, args.high_papr)
