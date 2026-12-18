"""Compare software-visible Gate 2 captures with the frozen numeric oracle."""
import csv
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "gate1a"))
from golden import SKUS, one_tap_complex_coefficients, run_centered_cubic_frontend


def runtime_commit(sku, path, repetitions=1):
    words = [int(word, 16) for word in path.read_text().split()]
    step, order, mode = SKUS[sku]
    samples = [[], []]
    for word in words[32:] * repetitions + words[:32] * repetitions:
        for component, values in enumerate(samples):
            for lane in range(14):
                sample = (word >> (224 * component + 16 * lane)) & 0xffff
                values.append(sample - 65536 if sample & 0x8000 else sample)
    i_vec, q_vec = [[v[index:index + 8] for index in range(0, len(v), 8)] for v in samples]
    configs = [dict(active_taps=1, coefficients=one_tap_complex_coefficients(c, 0, 0, 0, 0, 0))
               for c in (16384, 14336)]
    frame_words = 56 * repetitions
    planes = run_centered_cubic_frontend(
        i_vec, q_vec, ([1] + [0] * (frame_words - 1)) * 2,
        [16384] * frame_words + [14336] * frame_words,
        step=step, tidsm_order=order, dsm_mode=mode, dpd_configs_by_frame=configs,
    )
    return ["".join(f"{plane:016x}" for plane in reversed(word)) for word in planes]


def main():
    sku, output, capture, *modes = sys.argv[1:]
    output = Path(output)
    if json.loads((output / "oracle.json").read_text())["sku"] != sku:
        raise ValueError("Capture and oracle SKU differ")
    expected = {
        case: (output / f"expected_{case}.mem").read_text().split()
        for case in ("backpressure", "restart", "reset")
    }
    if modes == ["dpi"]:
        expected = {"software_commit": runtime_commit(sku, output / "stimulus.mem", 2)}
    elif modes != ["socsim"]:
        expected["runtime_commit"] = runtime_commit(sku, output / "stimulus.mem")
    seen = {case: 0 for case in expected}
    with Path(capture).open(newline="") as stream:
        for case, ordinal, word in csv.reader(stream):
            index = seen[case]
            if int(ordinal) != index or not 0 <= index < len(expected[case]):
                raise ValueError(f"{case} unexpected ordinal {ordinal}")
            if int(word, 16) != int(expected[case][index], 16):
                raise ValueError(f"{case}[{index}] {word} != {expected[case][index]}")
            seen[case] += 1
    for case, count in seen.items():
        if count != len(expected[case]):
            raise ValueError(f"{case} incomplete capture ({count})")
        print(f"GATE2_GOLDEN_PASS {sku} {case} words={count} planes=4")


if __name__ == "__main__":
    main()
