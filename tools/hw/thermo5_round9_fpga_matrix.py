#!/usr/bin/env python3
"""Combine EF1/MASH routed XPM Gray audits into a fail-closed path matrix."""
from __future__ import annotations

import argparse
import csv
import hashlib
import json
import re
from pathlib import Path
from typing import Any, Dict, List

EXPECTED = [
    ("rd_pntr_cdc_dc_inst", "extended", 5),
    ("rd_pntr_cdc_inst", "regular", 4),
    ("wr_pntr_cdc_dc_inst", "extended", 5),
    ("wr_pntr_cdc_inst", "regular", 4),
]


def sha(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()


def rows(path: Path) -> List[Dict[str, str]]:
    with path.open(newline="", encoding="utf-8") as stream:
        return list(csv.DictReader(stream, delimiter="\t"))


def skew_for(report: Path, tail: str) -> dict[str, str]:
    text = report.read_text(errors="replace")
    blocks = re.split(r"(?m)(?=^Id:\s*\d+\s*$)", text)
    for block in blocks:
        if not re.search(r"(?m)^Id:\s*\d+\s*$", block) or tail not in block:
            continue
        req = re.search(r"(?m)^Requirement:\s*([0-9.]+)ns", block)
        ep = re.search(r"(?m)^Endpoints:\s*(\d+)", block)
        slack = re.search(r"(?m)^Slack \(MET\)\s*:\s*([0-9.]+)ns", block)
        actual = re.search(r"Actual Bus Skew:\s*([0-9.]+)ns", block)
        return {
            "bus_skew_status": "PASS" if req and ep and slack and actual and int(ep.group(1)) > 0 else "OPEN",
            "bus_skew_requirement_ns": req.group(1) if req else "",
            "bus_skew_endpoint_count": ep.group(1) if ep else "0",
            "bus_skew_slack_ns": slack.group(1) if slack else "",
            "bus_skew_actual_ns": actual.group(1) if actual else "",
        }
    return {
        "bus_skew_status": "FAIL_UNMATCHED_GROUP",
        "bus_skew_requirement_ns": "",
        "bus_skew_endpoint_count": "0",
        "bus_skew_slack_ns": "",
        "bus_skew_actual_ns": "",
    }


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--ef1-dir", type=Path, required=True)
    ap.add_argument("--mash-dir", type=Path, required=True)
    ap.add_argument("--out-dir", type=Path, required=True)
    args = ap.parse_args()
    source = {"EF1": args.ef1_dir.resolve(), "MASH": args.mash_dir.resolve()}
    out = args.out_dir.resolve()
    out.mkdir(parents=True, exist_ok=True)
    matrix: List[Dict[str, str]] = []
    group_summary: Dict[str, Dict[str, Any]] = {}
    for arch, run_dir in source.items():
        endpoint_rows = rows(run_dir / "xpm_gray_endpoint_audit.tsv")
        group_rows = rows(run_dir / "xpm_gray_group_audit.tsv")
        by_group = {row["expected_group"]: row for row in group_rows}
        endpoint_map = {(row["expected_group"], int(row["bit"])): row for row in endpoint_rows}
        if len(endpoint_rows) != 18:
            raise SystemExit(f"{arch}: expected 18 expected endpoint rows, found {len(endpoint_rows)}")
        skew_report = run_dir / "routed_bus_skew.rpt"
        exc_report = run_dir / "routed_exceptions.rpt"
        exception_text = exc_report.read_text(errors="replace")
        exception_rows = [re.sub(r"\s+", "", chunk) for chunk in
                          re.split(r"(?m)(?=^\d{4}\s{2,})", exception_text)]
        group_failures = 0
        for tail, cls, width in EXPECTED:
            gr = by_group.get(tail)
            skew = skew_for(skew_report, tail)
            max_delay_present = any(tail in chunk and "max_dpo=" in chunk for chunk in exception_rows)
            group_status = (gr or {}).get("status", "MISSING_GROUP")
            group_closed = group_status == "PASS" and max_delay_present and skew["bus_skew_status"] == "PASS"
            if not group_closed:
                group_failures += 1
            group_summary[f"{arch}:{tail}"] = {
                "class": cls, "expected_width": width,
                "actual_source_cells": int((gr or {}).get("source_cells", 0)),
                "actual_first_stage_d": int((gr or {}).get("first_stage_d", 0)),
                "async_reg": (gr or {}).get("async_reg", "false"),
                "launch_clock": (gr or {}).get("launch_clock", ""),
                "launch_period_ns": (gr or {}).get("launch_period_ns", ""),
                "destination_clock": (gr or {}).get("destination_clock", ""),
                "destination_period_ns": (gr or {}).get("destination_period_ns", ""),
                "native_group_status": group_status,
                "max_delay_datapath_only_status": "PASS" if max_delay_present else "FAIL_UNMATCHED_GROUP",
                **skew,
            }
            for bit in range(width):
                path = endpoint_map[(tail, bit)]
                row_status = path["status"]
                if not group_closed and row_status == "PASS":
                    row_status = "FAIL_GROUP_NOT_CLOSED"
                matrix.append({
                    "architecture": arch, "root_cause_id": "FPGA_XPM_GRAY_POINTER",
                    "group": tail, "group_class": cls, "bit": str(bit), "expected_width": str(width),
                    "source_cell_c": path.get("source_c", ""),
                    "first_stage_cell": path.get("first_stage_cell", ""),
                    "first_stage_d": path.get("first_stage_d", ""),
                    "second_stage_cell": path.get("second_stage_cell", ""),
                    "async_reg_both_stages": path.get("async_reg", "false"),
                    "launch_clock": path.get("launch_clock", ""),
                    "launch_period_ns": path.get("launch_period_ns", ""),
                    "destination_clock": path.get("destination_clock", ""),
                    "destination_period_ns": path.get("destination_period_ns", ""),
                    "startpoint": path.get("startpoint", ""), "endpoint": path.get("endpoint", ""),
                    "slack_ns": path.get("slack_ns", ""), "datapath_delay_ns": path.get("datapath_delay_ns", ""),
                    "max_delay_datapath_only_status": "PASS" if max_delay_present else "FAIL_UNMATCHED_GROUP",
                    **skew, "closure_status": row_status,
                })
        group_summary[arch] = {
            "routed_checkpoint": str(run_dir.parent / ("mash_final/routed.dcp" if arch == "MASH" else "ef1_final/routed.dcp")),
            "routed_audit": str(run_dir),
            "endpoint_rows": len(endpoint_rows), "expected_endpoints": 18,
            "matched_endpoints": sum(row["status"] == "PASS" for row in endpoint_rows),
            "native_group_rows": len(group_rows), "expected_groups": 4,
            "group_failures": group_failures,
            "routed_bus_skew_sha256": sha(skew_report),
            "routed_exceptions_sha256": sha(exc_report),
        }
    fields = list(matrix[0])
    matrix_path = out / "fpga_xpm_gray_endpoint_closure_matrix.csv"
    with matrix_path.open("w", newline="", encoding="utf-8") as stream:
        writer = csv.DictWriter(stream, fieldnames=fields, lineterminator="\n")
        writer.writeheader()
        writer.writerows(matrix)
    failed = sum(row["closure_status"] != "PASS" for row in matrix)
    summary = {
        "overall_status": "PASS" if failed == 0 else "FAIL",
        "expected_architectures": ["EF1", "MASH"], "expected_groups_per_architecture": 4,
        "expected_endpoints_per_architecture": 18, "matrix_rows": len(matrix),
        "failed_endpoint_rows": failed, "groups": group_summary,
        "matrix": str(matrix_path), "matrix_sha256": sha(matrix_path),
        "constraint_priority": {
            "set_clock_groups_present": False,
            "global_false_path_present": False,
            "effective_exceptions_source": "routed_exceptions.rpt; endpoint-specific paths retain max_dpo records",
        },
    }
    summary_path = out / "fpga_xpm_gray_audit_summary.json"
    summary_path.write_text(json.dumps(summary, indent=2) + "\n")
    print(json.dumps({"status": summary["overall_status"], "rows": len(matrix),
                      "failed_endpoint_rows": failed, "summary": str(summary_path)}, indent=2))
    return 0 if failed == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
