#!/usr/bin/env python3
"""Compare two V1.9 software-driver regressions after a DV refactor.

Every case must match on family, SKU, seed, status, test and stimulus. The
SKU_PASS line must match after removing the source file path and line number,
so the simulation time and the checked payload in the line stay identical.
The performance statistics must match exactly. Build hashes and source hashes
are expected to change when DV files move, so they are reported, not compared.
"""

import argparse
import json
import re
import sys
from pathlib import Path

SOURCE_LOC = re.compile(r"\S+\.svh?\(\d+\)")


def load(path):
    data = json.loads((path / "results.json").read_text())
    cases = {}
    for case in data["cases"]:
        key = (case["family"], case["sku"], case["seed"])
        if key in cases:
            raise ValueError(f"duplicate case {key} in {path}")
        row = dict(case)
        if "pass_line" in row:
            row["pass_line"] = SOURCE_LOC.sub("<src>", row["pass_line"])
        cases[key] = row
    return data, cases


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=Path)
    parser.add_argument("after", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    before, left = load(args.before)
    after, right = load(args.after)
    errors = []
    for key in sorted(left.keys() | right.keys()):
        if left.get(key) != right.get(key):
            errors.append(f"case differs: {key}")
    if before["summary"] != after["summary"]:
        errors.append("summary differs")
    if before.get("performance") != after.get("performance"):
        errors.append("performance statistics differ")
    failing = [k for k, v in right.items() if v["status"] != "PASS"]
    if failing:
        errors.append(f"failing cases after refactor: {failing}")
    result = dict(cases=len(right), equal=not errors, errors=errors,
                  changed_sources=sorted(k for k in before["sources_sha256"].keys() | after["sources_sha256"].keys()
                                         if before["sources_sha256"].get(k) != after["sources_sha256"].get(k)))
    args.output.write_text(json.dumps(result, indent=2) + "\n")
    print(f"SW comparison: {len(right)} cases, {'EQUAL' if not errors else 'DIFFERENT'}")
    for line in errors[:20]:
        print("  " + line)
    return 0 if not errors else 1


if __name__ == "__main__":
    sys.exit(main())
