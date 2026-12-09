#!/usr/bin/env python3
"""Check the V1.9 software-driver testpoints against their evidence.

The V1.8 VPLAN audit (audit_v18_vplan_traceability.py) is frozen with the
V1.8 signoff branch, so V1.9 has this separate validator. It reads
docs/verification/v19-sw/TESTPOINTS.csv and RESULTS_SUMMARY.json and fails
when:

- a testpoint ID is malformed or duplicated, or its status is not allowed;
- a testpoint names a test class that does not exist in the repository;
- a "regression:<family>" evidence entry has a FAIL, or fewer passing runs
  per SKU than Min_Runs_Per_SKU;
- a "host:<key>" or "coverage:<key>" evidence entry is missing or failing;
- a regression family in the results is not claimed by any testpoint.

Usage: python3 tools/hw/check_v19_testpoints.py [--dir docs/verification/v19-sw]
"""
import argparse
import csv
import json
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
STATUSES = {"PASS", "PASS (characterization)", "FAIL as expected"}
SKUS = ("ef1", "mash11")


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--dir", type=Path, default=ROOT / "docs/verification/v19-sw")
    args = parser.parse_args()
    rows = list(csv.DictReader((args.dir / "TESTPOINTS.csv").open()))
    results = json.loads((args.dir / "RESULTS_SUMMARY.json").read_text())
    summary = results.get("summary", {})
    host = results.get("host_quality", {})
    coverage = results.get("functional_coverage", {})
    tracked = set(subprocess.check_output(["git", "ls-files"], cwd=ROOT, text=True).split())
    sources = "\n".join((ROOT / name).read_text(errors="replace") for name in tracked
                        if name.startswith("verification/uvm/tests/") and name.endswith(".svh"))
    errors, claimed, seen = [], set(), set()

    for row in rows:
        tp = row["Testpoint_ID"]
        if not re.fullmatch(r"V19-SW-\d{2}", tp) or tp in seen:
            errors.append(f"{tp}: malformed or duplicate ID")
        seen.add(tp)
        if row["Status"] not in STATUSES:
            errors.append(f"{tp}: status {row['Status']!r} not in {sorted(STATUSES)}")
        for test in re.findall(r"\bthermo5_sku_\w+_test\b", row["Stimulus"]):
            if not re.search(rf"\bclass\s+{test}\b", sources):
                errors.append(f"{tp}: test class {test} not found")
        minimum = int(row["Min_Runs_Per_SKU"] or 0)
        for item in filter(None, (part.strip() for part in row["Evidence"].split(";"))):
            kind, _, key = item.partition(":")
            if kind == "regression":
                claimed.add(key)
                for sku in SKUS:
                    entry = summary.get(f"{key}/{sku}")
                    if entry is None:
                        errors.append(f"{tp}: no results for {key}/{sku}")
                    elif entry["FAIL"] or entry["PASS"] < minimum:
                        errors.append(f"{tp}: {key}/{sku} has {entry['PASS']} PASS, "
                                      f"{entry['FAIL']} FAIL (need {minimum} PASS, 0 FAIL)")
            elif kind == "host":
                if host.get(key, {}).get("status") != "PASS":
                    errors.append(f"{tp}: host evidence {key!r} missing or not PASS")
            elif kind == "coverage":
                group = coverage.get(key)
                if group is None or group.get("score") != 100.0:
                    errors.append(f"{tp}: coverage group {key!r} missing or below 100%")
            elif kind not in ("manual", "nonreg", "perf"):
                errors.append(f"{tp}: unknown evidence kind {kind!r}")

    families = {key.split("/")[0] for key in summary}
    for family in sorted(families - claimed):
        errors.append(f"regression family {family!r} is not claimed by any testpoint")

    for line in errors:
        print(f"ERROR {line}")
    runs = sum(entry["PASS"] + entry["FAIL"] for entry in summary.values())
    print(f"{'FAIL' if errors else 'PASS'}: {len(rows)} testpoints, {len(families)} regression "
          f"families, {runs} runs, {len(host)} host checks, {len(coverage)} coverage groups, "
          f"{len(errors)} errors")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
