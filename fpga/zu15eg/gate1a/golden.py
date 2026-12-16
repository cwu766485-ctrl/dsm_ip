"""Prepare BRAM stimulus and compare independently modeled PA output."""
import argparse
import csv
import json
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "verification/uvm/refmodel/python"))
from dsm_refmodel.thermo5 import one_tap_complex_coefficients, run_centered_cubic_frontend

SKUS = {"ef1": (7168, 1, "tidsm"), "mash11": (5120, 2, "mash11")}
SEED = 20261215
SCENARIOS = {
    "normal": (0, 16384), "random": (1, 16384), "backpressure": (1, 16384),
    "commit": (1, 14336), "restart": (0, 16384), "reset": (1, 16384),
}

def prepare(sku, out):
    out.mkdir(parents=True, exist_ok=True)
    rng = random.Random(SEED)
    fixed = [(512 * ((i % 17) - 8), 384 * ((i % 23) - 11)) for i in range(448)]
    random_iq = [(rng.randint(-8000, 8000), rng.randint(-8000, 8000)) for _ in range(448)]
    frames = [fixed, random_iq]
    with (out / "stimulus.mem").open("w") as stream:
        for samples in frames:
            for offset in range(0, len(samples), 14):
                beat = samples[offset:offset + 14]
                stream.write("".join(f"{pair[c] & 0xffff:04x}" for c in (1, 0)
                                     for pair in reversed(beat)) + "\n")

    step, order, architecture = SKUS[sku]
    for scenario, (index, coefficient) in SCENARIOS.items():
        samples = random_iq + fixed if scenario == "restart" else frames[index]
        chunks = [samples[pos:pos + 8] for pos in range(0, len(samples), 8)]
        i_words = [[i for i, _ in word] for word in chunks]
        q_words = [[q for _, q in word] for word in chunks]
        coeffs = one_tap_complex_coefficients(coefficient, 0, 0, 0, 0, 0)
        frame_count = len(chunks) // 56
        planes = run_centered_cubic_frontend(
            i_words, q_words, ([1] + [0] * 55) * frame_count, [16384] * len(chunks),
            step=step, tidsm_order=order, dsm_mode=architecture,
            dpd_coefficients=coeffs, dpd_active_taps=1,
        )
        (out / f"expected_{scenario}.mem").write_text(
            "".join("".join(f"{p:016x}" for p in reversed(word)) + "\n" for word in planes[-56:]))
    (out / "oracle.json").write_text(json.dumps({
        "sku": sku, "seed": SEED, "mode": architecture, "source_beats": 32,
        "output_words": 56, "scenarios": SCENARIOS, "frozen": "2c81f4b",
    }, indent=2) + "\n")

def compare(out, capture):
    results = {}
    with capture.open(newline="") as stream:
        for scenario, index, word in csv.reader(stream):
            if scenario not in SCENARIOS:
                raise ValueError(f"Unexpected scenario {scenario}")
            words = results.setdefault(scenario, [])
            if int(index) != len(words):
                raise ValueError(f"Nonconsecutive capture index for {scenario}: {index}")
            words.append(int(word, 16))
    for scenario in SCENARIOS:
        expected = [int(row, 16) for row in (out / f"expected_{scenario}.mem").read_text().split()]
        actual = results.get(scenario, [])
        if len(actual) != len(expected) or len(expected) != 56:
            raise ValueError(f"{scenario}: captured {len(actual)}, expected {len(expected)}")
        for index, (got, want) in enumerate(zip(actual, expected)):
            if got != want:
                raise ValueError(f"{scenario}[{index}]: got {got:064x}, expected {want:064x}")
        print(f"GATE1A_GOLDEN_PASS {scenario} words=56 planes=4")

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sku", choices=SKUS)
    parser.add_argument("output", type=Path)
    parser.add_argument("--capture", type=Path)
    args = parser.parse_args()
    if args.capture:
        if json.loads((args.output / "oracle.json").read_text())["sku"] != args.sku:
            parser.error("capture and oracle SKU differ")
        compare(args.output, args.capture)
    else:
        prepare(args.sku, args.output)

if __name__ == "__main__":
    main()
