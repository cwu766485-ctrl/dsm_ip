#!/usr/bin/env python3
"""Multi-corner PrimeTime STA runner and summary aggregator for Thermo5 V1.5."""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PT_TCL = ROOT / "asic" / "pt" / "run_pt_thermo5_asic.tcl"
DEFAULT_SDC = ROOT / "asic" / "constraints" / "thermo5_asic_tx_top.sdc"

CORNER_SETS = {
    "0p9v": [
        ("ssg0p81vm40c", "tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db"),
        ("ssg0p81v125c", "tcbn28hpcplusbwp7t40p140ssg0p81v125c.db"),
        ("tt0p9v25c", "tcbn28hpcplusbwp7t40p140tt0p9v25c.db"),
        ("ffg0p99vm40c", "tcbn28hpcplusbwp7t40p140ffg0p99vm40c.db"),
        ("ffg0p99v125c", "tcbn28hpcplusbwp7t40p140ffg0p99v125c.db"),
    ],
    "0p8v": [
        ("ssg0p72v125c", "tcbn28hpcplusbwp7t40p140ssg0p72v125c.db"),
        ("ssg0p72vm40c", "tcbn28hpcplusbwp7t40p140ssg0p72vm40c.db"),
        ("tt0p8v25c", "tcbn28hpcplusbwp7t40p140tt0p8v25c.db"),
        ("ffg0p88vm40c", "tcbn28hpcplusbwp7t40p140ffg0p88vm40c.db"),
        ("ffg0p88v125c", "tcbn28hpcplusbwp7t40p140ffg0p88v125c.db"),
    ],
}


def parse_summary(summary_path: Path, constraints_path: Path, check_timing_path: Path) -> dict:
    data: dict = {}
    for line in summary_path.read_text().splitlines():
        if "=" in line:
            k, v = line.split("=", 1)
            data[k.strip()] = v.strip()
    constraints_text = constraints_path.read_text() if constraints_path.exists() else ""
    viol_lines = [
        ln.strip()
        for ln in constraints_text.splitlines()
        if "VIOLATED" in ln
    ]
    check_text = check_timing_path.read_text() if check_timing_path.exists() else ""
    unconstrained = len(re.findall(r"Warning:.*unconstrained", check_text, re.IGNORECASE))
    data["violated_entries"] = len(viol_lines)
    data["check_timing_unconstrained_warnings"] = unconstrained
    setup_ok = float(data["setup_wns"]) >= 0.0 if data.get("setup_wns", "NA") != "NA" else False
    hold_ok = float(data["hold_wns"]) >= 0.0 if data.get("hold_wns", "NA") != "NA" else False
    data["status"] = "PASS" if (setup_ok and hold_ok and len(viol_lines) == 0) else "FAIL"
    return data


def main() -> int:
    parser = argparse.ArgumentParser(description="Run PrimeTime multi-corner STA for Thermo5 V1.5")
    parser.add_argument("--sku", required=True, choices=["ef1", "mash11"])
    parser.add_argument("--netlist", required=True, type=Path)
    parser.add_argument("--sdc", default=DEFAULT_SDC, type=Path)
    parser.add_argument("--nldm-dir", default=os.environ.get("TSMC28_STD_NLDM", ""), type=Path)
    parser.add_argument("--out-dir", required=True, type=Path)
    parser.add_argument("--rail", default="0p9v", choices=["0p9v", "0p8v"])
    parser.add_argument("--ocv-early", default="0.95")
    parser.add_argument("--ocv-late", default="1.05")
    args = parser.parse_args()

    if not args.nldm_dir or not args.nldm_dir.is_dir():
        print(f"ERROR: NLDM library directory not found: {args.nldm_dir}", file=sys.stderr)
        return 2

    args.out_dir.mkdir(parents=True, exist_ok=True)
    results = []
    overall_pass = True

    for corner_name, db_file in CORNER_SETS[args.rail]:
        db_path = args.nldm_dir / db_file
        if not db_path.exists():
            print(f"ERROR: Missing corner .db: {db_path}", file=sys.stderr)
            return 2
        corner_dir = args.out_dir / corner_name
        corner_dir.mkdir(parents=True, exist_ok=True)
        env = os.environ.copy()
        env.update({
            "DSM_PT_SKU": args.sku,
            "DSM_PT_CORNER": corner_name,
            "DSM_PT_NETLIST": str(args.netlist.resolve()),
            "DSM_PT_SDC": str(args.sdc.resolve()),
            "DSM_PT_LIB_DB": str(db_path.resolve()),
            "DSM_PT_RUN_DIR": str(corner_dir.resolve()),
            "DSM_PT_OCV_EARLY": args.ocv_early,
            "DSM_PT_OCV_LATE": args.ocv_late,
        })
        log_path = corner_dir / "pt.log"
        print(f"[{args.sku}] Running PrimeTime corner: {corner_name} ...", flush=True)
        with log_path.open("w") as log_f:
            proc = subprocess.run(
                ["pt_shell", "-f", str(PT_TCL)],
                cwd=corner_dir,
                env=env,
                stdin=subprocess.DEVNULL,
                stdout=log_f,
                stderr=subprocess.STDOUT,
            )
        if proc.returncode != 0:
            print(f"ERROR: pt_shell failed on {args.sku}/{corner_name} (rc={proc.returncode})", file=sys.stderr)
            overall_pass = False
            results.append({"sku": args.sku, "corner": corner_name, "status": "ERROR", "rc": proc.returncode})
            continue
        summary = parse_summary(
            corner_dir / "summary.txt",
            corner_dir / "constraints.rpt",
            corner_dir / "check_timing.rpt",
        )
        results.append(summary)
        if summary["status"] != "PASS":
            overall_pass = False
        print(
            f"  -> {corner_name}: setup_wns={summary['setup_wns']}ns, "
            f"hold_wns={summary['hold_wns']}ns, viols={summary['violated_entries']} [{summary['status']}]",
            flush=True,
        )

    out_json = args.out_dir / f"pt_multicorner_{args.sku}_summary.json"
    out_json.write_text(json.dumps({"sku": args.sku, "overall": "PASS" if overall_pass else "FAIL", "corners": results}, indent=2) + "\n")
    print(f"Summary written to {out_json}")
    return 0 if overall_pass else 1


if __name__ == "__main__":
    raise SystemExit(main())
