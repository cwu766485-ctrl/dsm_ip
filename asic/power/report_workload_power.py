#!/usr/bin/env python3
"""Weight the audited Thermo5 power scenarios by time spent in each."""

import argparse
import json
import math
from pathlib import Path

MANIFEST = Path(__file__).resolve().parents[2] / "docs/asic/data/thermo5-v16p1-cg-manifest.json"
SCENARIOS = ("active_256qam", "duty_50", "duty_10", "idle_muted")
CORNER = "tt0p9v25c"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sku", choices=("ef1", "mash11"), required=True)
    parser.add_argument(
        "--weights", nargs=4, type=float, required=True,
        metavar=("FULL", "DUTY_50", "DUTY_10", "IDLE"),
        help="Relative times in the four scenarios, normalized by their sum",
    )
    args = parser.parse_args()
    total_weight = sum(args.weights)
    if not math.isfinite(total_weight) or total_weight <= 0 or any(weight < 0 for weight in args.weights):
        parser.error("weights must be finite and nonnegative, with a positive sum")

    rows = json.loads(MANIFEST.read_text())["final_audit"]["power"]["measurements"]
    totals = {
        (row["mapping"], row["scenario"]): row["total_mw"]
        for row in rows if row["sku"] == args.sku and row["corner"] == CORNER
    }
    baseline, cg = (
        sum(weight / total_weight * totals[mapping, scenario]
            for scenario, weight in zip(SCENARIOS, args.weights))
        for mapping in ("baseline", "cg")
    )
    print(f"{args.sku} {CORNER}: Baseline {baseline:.3f} mW, CG {cg:.3f} mW, "
          f"reduction {(baseline - cg) / baseline:.2%}")


if __name__ == "__main__":
    main()
