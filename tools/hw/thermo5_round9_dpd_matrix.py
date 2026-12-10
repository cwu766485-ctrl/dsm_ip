#!/usr/bin/env python3
"""Build a native-ID DPD block RDC comparison matrix for Round 9."""
import argparse
import csv
import gzip
import hashlib
import json
import re
from pathlib import Path

ROW = re.compile(
    r"^\[([^]]+)\]\s+(Ar_resetcross01)\s+Error\s+(.+?)\s+(\d+)\s+\d+\s+(.*)$"
)
PATH = re.compile(
    r"from Flop '([^']+)' \(Reset: '([^']+)'\) to Flop '([^']+)' "
    r"\(Q->(EN|D)\) \(Reset: '([^']+)'\), that are clocked by '([^']+)'. "
    r"Reason: (.+)$"
)


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def read_run(path: Path, run: str, rtl_sha: str) -> list[dict[str, str]]:
    rows = []
    for line in path.read_text(errors="replace").splitlines():
        match = ROW.match(line)
        if not match:
            continue
        native_id, rule, source_file, line_no, message = match.groups()
        path_match = PATH.search(message)
        if not path_match:
            continue
        source, source_reset, destination, arc, destination_reset, clock, reason = path_match.groups()
        rows.append({
            "run": run, "native_id": native_id, "rule": rule, "severity": "Error",
            "source_file": source_file, "line": line_no, "source_flop": source,
            "destination_flop": destination, "arc": "Q->" + arc,
            "source_reset": source_reset, "destination_reset": destination_reset,
            "clock": clock, "qualifier": reason, "root_cause_id": "DPD_SHARED_PIPE_ENABLE",
            "rtl_sha256": rtl_sha, "disposition": "OPEN",
            "assertion_id": "NONE_PATH_BOUND",
            "proof_result": "OPEN_NO_NATIVE_PATH_BINDING",
            "eco_or_tool_limit": "Shared CE reset-isolation candidate retained 60/60 paths; local functional reset and reset sequencing NOT RUN",
        })
    return rows


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--baseline", type=Path, required=True)
    ap.add_argument("--candidate", type=Path, required=True)
    ap.add_argument("--candidate-rtl", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    args = ap.parse_args()
    base_rtl = Path("rtl/dpd/dpd_memory_poly.v").resolve()
    rows = read_run(args.baseline, "baseline", sha(base_rtl))
    rows += read_run(args.candidate, "shared_ce_reset_isolation_candidate", sha(args.candidate_rtl))
    if len(rows) != 120:
        raise SystemExit(f"expected 60 baseline + 60 candidate native paths; found {len(rows)}")
    args.out.parent.mkdir(parents=True, exist_ok=True)
    fields = list(rows[0])
    with gzip.open(args.out, "wt", newline="", encoding="utf-8") as stream:
        writer = csv.DictWriter(stream, fieldnames=fields, lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)
    summary = {
        "baseline": {"path": str(args.baseline), "sha256": sha(args.baseline), "native_errors": 60},
        "candidate": {"path": str(args.candidate), "sha256": sha(args.candidate),
                      "rtl_path": str(args.candidate_rtl), "rtl_sha256": sha(args.candidate_rtl),
                      "native_errors": 60},
        "root_cause_id": "DPD_SHARED_PIPE_ENABLE",
        "candidate_result": "OPEN; no reduction in Ar_resetcross01 paths",
        "path_proof": "OPEN; existing DPD provenance Formal is not bound to native path IDs and retains reset setup issue",
        "unrun_options": ["local synchronous functional reset", "reset sequencing"],
        "closure_policy": "No waiver or source change propagated; bit-true/formal/mutation/PPA qualification remains required.",
    }
    summary_path = args.out.with_name("dpd_block_rdc_comparison.json")
    summary_path.write_text(json.dumps(summary, indent=2) + "\n")
    print(json.dumps({"path_rows": len(rows), "baseline": 60, "candidate": 60,
                      "matrix_sha256": sha(args.out)}, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
