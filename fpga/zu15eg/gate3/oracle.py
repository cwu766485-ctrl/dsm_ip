"""Generate independent, SKU-specific PA expectations for the board-test ELF."""
import argparse
import json
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "gate1a"))
from golden import SKUS, one_tap_complex_coefficients, run_centered_cubic_frontend


def samples(beats, seed):
    state = seed
    def value():
        nonlocal state
        state ^= (state << 13) & 0xffffffff
        state ^= state >> 17
        state ^= (state << 5) & 0xffffffff
        return state % 16001 - 8000
    return [(value(), value()) if seed else (512 * (n % 17 - 8), 384 * (n % 23 - 11))
            for n in range(beats * 14)]


def model(sku, frames, coefficients=None):
    step, order, mode = SKUS[sku]
    iq = [pair for frame in frames for pair in frame]
    i_vec, q_vec = [[list(component[i:i+8]) for i in range(0, len(iq), 8)]
                    for component in zip(*iq)]
    starts = [bit for frame in frames for bit in ([1] + [0] * (len(frame)//8 - 1))]
    configs = [dict(active_taps=1, coefficients=one_tap_complex_coefficients(c, 0, 0, 0, 0, 0))
               for c in (coefficients or [16384] * len(frames))]
    planes = run_centered_cubic_frontend(i_vec, q_vec, starts, [16384]*len(starts),
                step=step, tidsm_order=order, dsm_mode=mode, dpd_configs_by_frame=configs)
    return ["".join(f"{p:016x}" for p in reversed(word)) for word in planes]


def generate(sku):
    cases = {}
    def add(name, beats, words, expected):
        cases[name] = {"beats": beats, "words": words, "capture": expected}
    joined = model(sku, [samples(32, 0), samples(32, 11)])
    add("normal", 32, 56, joined[:56])
    add("restart", 32, 56, joined[56:])
    for j in range(8):
        add(f"random{j}", 32, 56, model(sku, [samples(32, 100+j)]))
    long = samples(4096, 41)
    # The capture is a prefix of frame 1. The runtime commit is checked
    # separately by hardware DONE and shadow readback in the board-test app.
    runtime = model(sku, [long[:len(long)//2], long[len(long)//2:]], [16384,14336])
    add("runtime_commit", 4096, 7168, runtime[:128])
    boundary = len(runtime)//2
    occurrences = Counter(runtime)
    candidates = [j for j in range(boundary-24, boundary+25) if occurrences[runtime[j]] == 1]
    trigger = min(candidates, key=lambda j: abs(j-boundary)) if candidates else boundary
    ila = {"first_word": boundary-32, "boundary_word": boundary, "trigger_word_index": trigger,
           "trigger_word": runtime[trigger], "trigger_unique": bool(candidates),
           "capture": runtime[boundary-32:boundary+64]}
    add("dma_recovery", 32, 56, model(sku, [samples(32, 19)]))
    add("underflow_recovery", 32, 56, model(sku, [samples(32, 29)]))
    add("benchmark", 32768, 57344, model(sku, [samples(4096, 73)])[:128])
    return {"sku": sku, "frozen_reference": "2c81f4b", "cases": cases, "ila_runtime_commit": ila}


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("sku", choices=SKUS)
    p.add_argument("output", type=Path)
    args = p.parse_args()
    args.output.write_text(json.dumps(generate(args.sku), indent=2) + "\n", encoding="utf-8")
