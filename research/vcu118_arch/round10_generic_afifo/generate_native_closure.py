#!/usr/bin/env python3
"""Generate the Round 10 Generic AFIFO native before/after path matrix."""

import csv
import hashlib
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
BASELINE = ROOT / "runs/thermo5_round10/afifo_block_baseline_rdc_valid/moresimple.rpt"
RDC = ROOT / "runs/thermo5_round10/afifo_block_e4_attempt10_rdc/moresimple.rpt"
CDC = ROOT / "runs/thermo5_round10/afifo_block_e4_attempt10_cdc/moresimple.rpt"
OUT_JSON = ROOT / "docs/verification/thermo5-round10-generic-afifo-native-closure.json"
OUT_CSV = ROOT / "docs/verification/thermo5-round10-generic-afifo-native-closure.csv"


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def parse_report(path, goal_only=None):
    rows = []
    text = path.read_text(errors="replace")
    if goal_only is not None:
        marker = f"Non-BuiltIn -> Goal={goal_only}"
        if marker not in text:
            raise SystemExit(f"missing native report goal section {marker}: {path}")
        text = text.split(marker, 1)[1]
    for line in text.splitlines():
        if not line.startswith("["):
            continue
        cols = re.split(r"\s{2,}", line.strip())
        severity_idx = next((i for i, value in enumerate(cols) if value in {"Error", "Warning", "Info"}), None)
        if severity_idx is None or severity_idx + 4 >= len(cols):
            continue
        rows.append({
            "native_id": cols[0].strip("[]"),
            "rule": cols[1],
            "severity": cols[severity_idx],
            "source_file": cols[severity_idx + 1],
            "source_line": cols[severity_idx + 2],
            "message": " ".join(cols[severity_idx + 4:]),
        })
    return rows


def crossing(message):
    match = re.search(
        r"Flop '([^']+)' \((?:Reset|Set): '([^']+)'\) to Flop '([^']+)' \((Q->(?:EN|D))\) \((?:Reset|Set): '([^']+)'\).*clocked by '([^']+)'",
        message,
    )
    if not match:
        return {}
    return dict(zip(("source_flop", "source_reset", "destination_flop", "qualifier", "destination_reset", "clock"), match.groups()))


base_rows = [r for r in parse_report(BASELINE) if r["severity"] == "Error"]
rdc_rows = parse_report(RDC)
rdc_goal_rows = parse_report(RDC, "rdc/rdc_verify_struct")
cdc_rows = parse_report(CDC)
if len(base_rows) != 32:
    raise SystemExit(f"expected 32 baseline block RDC Errors, observed {len(base_rows)}")
if any(r["severity"] == "Error" for r in rdc_rows):
    raise SystemExit("candidate block RDC report still contains Error rows")
if any(r["severity"] == "Error" for r in cdc_rows):
    raise SystemExit("candidate block CDC report still contains Error rows")

matrix = []
for row in base_rows:
    data = crossing(row["message"])
    if not data:
        raise SystemExit(f"could not parse baseline native crossing {row['native_id']}")
    matrix.append({
        "analysis": "RDC",
        "native_id": row["native_id"],
        "rule": row["rule"],
        "severity_before": row["severity"],
        "source_file_before": row["source_file"],
        "source_line_before": row["source_line"],
        **data,
        "severity_after": "NONE",
        "native_id_after": "",
        "disposition": "REMOVED_IN_E4_NATIVE_RERUN",
        "status": "FIXED_BLOCK_NATIVE_ONLY",
        "remaining_root_cause": "Product acceptance OPEN pending Formal, memory mapping, PPA, and product-top regression",
    })

for row in rdc_rows:
    if row["rule"] == "Ar_resetcross01" and row["severity"] == "Info":
        data = crossing(row["message"])
        matrix.append({
            "analysis": "RDC",
            "native_id": "",
            "rule": row["rule"],
            "severity_before": "NONE",
            "source_file_before": "",
            "source_line_before": "",
            **data,
            "severity_after": row["severity"],
            "native_id_after": row["native_id"],
            "disposition": "NATIVE_SYNCHRONIZED_RESET_INFO",
            "status": "OPEN_REVIEW",
            "remaining_root_cause": "Exact reset synchronizer crossings are classified by SpyGlass as Info; no waiver used",
        })

cdc_warning_rows = [r for r in cdc_rows if r["severity"] == "Warning"]
for row in cdc_warning_rows:
    match = re.search(
        r"destination flop '([^']+)', clocked by '([^']+)', source flop '([^']+)', clocked by '([^']+)'",
        row["message"],
    )
    details = dict(zip(("destination_flop", "destination_clock", "source_flop", "source_clock"), match.groups())) if match else {}
    matrix.append({
        "analysis": "CDC",
        "native_id": "",
        "rule": row["rule"],
        "severity_before": "NOT_IN_R9_BLOCK_BASELINE",
        "source_file_before": "",
        "source_line_before": "",
        **details,
        "qualifier": "DATA_ENABLE_SEQUENCE_PARTIALLY_PROVED",
        "source_reset": "N/A",
        "destination_reset": "N/A",
        "clock": f"{details.get('source_clock', '')}->{details.get('destination_clock', '')}",
        "severity_after": row["severity"],
        "native_id_after": row["native_id"],
        "disposition": "BUNDLED_DATA_CROSSING_WARNING",
        "status": "OPEN",
        "remaining_root_cause": row["message"],
    })

fields = [
    "analysis", "native_id", "native_id_after", "rule", "severity_before", "severity_after",
    "source_file_before", "source_line_before", "source_flop", "source_reset",
    "destination_flop", "destination_reset", "qualifier", "clock", "source_clock",
    "destination_clock", "disposition", "status", "remaining_root_cause",
]
OUT_CSV.parent.mkdir(parents=True, exist_ok=True)
with OUT_CSV.open("w", newline="") as handle:
    writer = csv.DictWriter(handle, fieldnames=fields, extrasaction="ignore")
    writer.writeheader()
    writer.writerows(matrix)

summary = {
    "schema": "thermo5-round10-generic-afifo-native-closure-v1",
    "candidate": "E4 attempt10, research-only; DATA_W=466, ADDR_W=4",
    "tool": "SpyGlass V-2023.12-SP1",
    "counts": {
        "block_RDC": {"errors_before": len(base_rows), "errors_after": 0, "removed_native_paths": len(base_rows), "new_native_error_paths": 0, "warnings_after": 0},
        "block_CDC": {"errors_before": "NOT_REPORTED_IN_R9_BLOCK_BASELINE", "errors_after": 0, "warnings_after": len(cdc_warning_rows), "warning_native_ids": [r["native_id"] for r in cdc_warning_rows]},
        "candidate_RDC_report_info_rows_total": sum(1 for r in rdc_rows if r["severity"] == "Info"),
        "candidate_RDC_goal_info_rows": sum(1 for r in rdc_goal_rows if r["severity"] == "Info"),
        "synchronized_reset_info_paths": sum(1 for r in rdc_rows if r["severity"] == "Info" and r["rule"] == "Ar_resetcross01"),
    },
    "remaining_root_causes": [r["message"] for r in cdc_warning_rows],
    "disposition": "Block native RDC errors removed in candidate report only. Generic AFIFO promotion remains OPEN; no product-top run, PPA, memory-mapping proof, or runtime-reset Formal closure.",
    "waiver_audit": {
        "reported_waived_messages": 0,
        "spg_autogenerated_waiver_commands": 0,
        "cdc_rdc_path_waiver_commands": 0,
        "tool_internal_metadata_rule_records_per_run": 1,
        "tool_internal_metadata_waiver_files": 2,
        "blanket_suppression": False,
        "blackboxes": 0,
    },
    "reports": {
        str(BASELINE.relative_to(ROOT)): {"sha256": sha(BASELINE)},
        str(RDC.relative_to(ROOT)): {"sha256": sha(RDC)},
        str(CDC.relative_to(ROOT)): {"sha256": sha(CDC)},
    },
    "matrix_csv": str(OUT_CSV.relative_to(ROOT)),
    "paths": matrix,
}
OUT_JSON.write_text(json.dumps(summary, indent=2) + "\n")
print(f"wrote {OUT_CSV} ({len(matrix)} rows)")
print(f"wrote {OUT_JSON}")
