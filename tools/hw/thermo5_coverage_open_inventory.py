#!/usr/bin/env python3
"""Export every uncovered Raw URG code bin (line/branch/cond/toggle/FSM).

This is a read-only inventory for coverage-closure iterations. It applies no
exclusions and changes no denominator; it only lists what URG reports as
uncovered, keyed so two reports can be diffed bin by bin.

Usage:
  thermo5_coverage_open_inventory.py REPORT_DIR OUT.csv [--summary OUT.json]
  thermo5_coverage_open_inventory.py --diff OLD.csv NEW.csv
"""
from __future__ import annotations

import argparse
from collections import Counter
import csv
import json
from pathlib import Path
import re
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import thermo5_audit_reports as audit  # noqa: E402
from thermo5_coverage_denominator import inventory, fsm_gap_inventory  # noqa: E402
from thermo5_gap_ledger import source_file_by_instance  # noqa: E402

FIELDS = ("instance", "metric", "bin", "source_files", "source_line", "condition_expression")


def collect(report: Path, dut: str = "thermo5_sku_uvm_tb.dut") -> tuple[list[dict], list[dict]]:
    totals, lines, branches = inventory(report, dut)
    sources = source_file_by_instance(report)
    conditions, toggles, _, _ = audit.condition_rows(report, dut=dut)
    rows: list[dict] = []

    def add(instance, metric, key, line="", expression=""):
        if audit.ownership(instance) != "PROJECT_RTL":
            return
        rows.append(dict(instance=instance, metric=metric, bin=key,
                         source_files=sources.get(instance, "UNMAPPED"),
                         source_line=str(line), condition_expression=expression))

    for r in lines:
        for n in range(r["missing"]):
            add(r["instance"], "line", f"{r['line']}:{n}", r["line"])
    for r in branches:
        add(r["instance"], "branch", f"{r['line']}:{r['decisions']}", r["line"])
    for r in conditions:
        if r["status"] == "Not Covered":
            add(r["instance"], "cond", f"{r['line']}:{r['operand_bin']}", r["line"], r["expression"])
    for r in toggles:
        match = re.fullmatch(r"(.*)\[(\d+):(\d+)\]", r["signal"])
        signals = ([f"{match[1]}[{b}]" for b in range(int(match[3]), int(match[2]) + 1)]
                   if match else [r["signal"]])
        for signal in signals:
            for direction, col in (("1_to_0", "one_to_zero"), ("0_to_1", "zero_to_one")):
                if r[col] == "No":
                    add(r["instance"], "toggle", f"{signal}:{direction}")
    for r in fsm_gap_inventory(report, dut):
        add(r["instance"], "fsm", f"{r['fsm']}:{r['metric']}:{r['bin']}", r["line"])
    project_totals = [t for t in totals if t.get("ownership") == "PROJECT_RTL"]
    return rows, project_totals


def summarize(rows: list[dict], totals: list[dict]) -> dict:
    metric_totals: dict[str, dict] = {}
    for t in totals:
        m = metric_totals.setdefault(t["metric"], {"total": 0, "covered": 0, "missing": 0})
        for k in ("total", "covered", "missing"):
            m[k] += int(t[k])
    by_file = Counter((r["source_files"], r["metric"]) for r in rows)
    return {
        "open_bins": len(rows),
        "open_by_metric": dict(Counter(r["metric"] for r in rows)),
        "metric_totals": metric_totals,
        "open_by_file_metric": {f"{f}|{m}": n for (f, m), n in by_file.most_common()},
    }


def read(path: Path) -> set[tuple]:
    with path.open(newline="") as handle:
        reader = csv.DictReader(handle)
        if not reader.fieldnames or "condition_expression" not in reader.fieldnames:
            raise ValueError(f"{path}: regenerate inventory from native URG before exact diff")
        keys = set()
        for row in reader:
            key = (row["instance"], row["metric"], row["bin"], row["condition_expression"])
            if key in keys:
                raise ValueError(f"{path}: duplicate coverage bin {key}")
            keys.add(key)
        return keys


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("paths", nargs=2, type=Path)
    ap.add_argument("--summary", type=Path)
    ap.add_argument("--dut", default="thermo5_sku_uvm_tb.dut")
    ap.add_argument("--diff", action="store_true",
                    help="compare two expression-qualified inventories by exact instance")
    args = ap.parse_args()
    if args.diff:
        old, new = read(args.paths[0]), read(args.paths[1])
        print(f"old={len(old)} new={len(new)} closed={len(old - new)} newly_open={len(new - old)}")
        for key in sorted(new - old)[:200]:
            print("NEW_OPEN", "|".join(key))
        return 0
    rows, totals = collect(args.paths[0], args.dut)
    args.paths[1].parent.mkdir(parents=True, exist_ok=True)
    with args.paths[1].open("w", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=FIELDS)
        writer.writeheader()
        writer.writerows(rows)
    summary = summarize(rows, totals)
    if args.summary:
        args.summary.write_text(json.dumps(summary, indent=2) + "\n")
    print(json.dumps({k: summary[k] for k in ("open_bins", "open_by_metric", "metric_totals")}, indent=1))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
