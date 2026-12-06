#!/usr/bin/env python3
"""Run Formality RTL-to-Netlist LEC for Thermo5 V1.6 dual SKUs (ef1, mash11)."""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from release_inputs import ARCHIVE, ROOT, resolve_inputs
FM_TCL = ROOT / "asic" / "fm" / "run_fm_thermo5_asic.tcl"
DEFAULT_DB_NAME = "tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db"


def parse_fm_reports(run_dir: Path) -> dict:
    reports_dir = run_dir / "reports"
    status_text = (reports_dir / "fm_status.rpt").read_text() if (reports_dir / "fm_status.rpt").exists() else ""
    guidance_text = (reports_dir / "fm_guidance.rpt").read_text() if (reports_dir / "fm_guidance.rpt").exists() else ""
    bbox_text = (reports_dir / "fm_black_boxes.rpt").read_text() if (reports_dir / "fm_black_boxes.rpt").exists() else ""
    unmatched_text = (reports_dir / "fm_unmatched.rpt").read_text() if (reports_dir / "fm_unmatched.rpt").exists() else ""
    summary_text = (run_dir / "summary.txt").read_text() if (run_dir / "summary.txt").exists() else ""

    summary_kv: dict[str, str] = {}
    for line in summary_text.splitlines():
        if "=" in line:
            k, v = line.split("=", 1)
            summary_kv[k.strip()] = v.strip()

    succeeded = "Verification SUCCEEDED" in status_text
    passing_m = re.search(r"(\d+)\s+Passing\s+compare\s+points", status_text, re.IGNORECASE)
    failing_m = re.search(r"(\d+)\s+Failing\s+compare\s+points", status_text, re.IGNORECASE)
    aborted_m = re.search(r"(\d+)\s+Aborted\s+compare\s+points", status_text, re.IGNORECASE)
    unverified_m = re.search(r"(\d+)\s+Unverified\s+compare\s+points", status_text, re.IGNORECASE)

    # Also capture matched/unmatched counts from status/unmatched reports if present
    unmatched = re.search(r"\d+ Unmatched points \((\d+) reference, (\d+) implementation\)", unmatched_text)
    unmatched_counts = (None, None)
    if unmatched:
        unmatched_counts = tuple(map(int, unmatched.groups()))
    elif "No unmatched points." in unmatched_text:
        unmatched_counts = (0, 0)
    bbox_count = 0
    for line in bbox_text.splitlines():
        if re.search(r"\b(Ref|Impl)\b", line) and "Black Box" not in line and "---" not in line:
            bbox_count += 1

    passing = int(passing_m.group(1)) if passing_m else None
    failing = int(failing_m.group(1)) if failing_m else None
    aborted = int(aborted_m.group(1)) if aborted_m else None
    unverified = int(unverified_m.group(1)) if unverified_m else None

    svf_accepted_m = re.search(r"Accepted\s*:\s*(\d+)", guidance_text)
    svf_rejected_m = re.search(r"Rejected\s*:\s*(\d+)", guidance_text)

    ok = (
        summary_kv.get("status") == "PASS"
        and succeeded
        and passing is not None and passing > 0
        and (failing is None or failing == 0)
        and (aborted is None or aborted == 0)
        and (unverified is None or unverified == 0)
    )

    return {
        "sku": summary_kv.get("sku"),
        "status": "PASS" if ok else "FAIL",
        "verification_succeeded": succeeded,
        "passing_compare_points": passing,
        "failing_compare_points": failing,
        "aborted_compare_points": aborted,
        "unverified_compare_points": unverified,
        "unmatched_reference_points": unmatched_counts[0],
        "unmatched_implementation_points": unmatched_counts[1],
        "black_box_lines": bbox_count,
        "svf_guidance_accepted": int(svf_accepted_m.group(1)) if svf_accepted_m else None,
        "svf_guidance_rejected": int(svf_rejected_m.group(1)) if svf_rejected_m else None,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Run Formality RTL-to-Netlist LEC for Thermo5 V1.6")
    parser.add_argument("--skus", nargs="+", default=["ef1", "mash11"], choices=["ef1", "mash11"])
    parser.add_argument("--mode", default="cg", choices=["baseline", "cg"])
    parser.add_argument("--cg-dir", default=ARCHIVE, type=Path)
    parser.add_argument("--nldm-dir", default=os.environ.get("TSMC28_STD_NLDM", ""), type=Path)
    parser.add_argument("--db-name", default=DEFAULT_DB_NAME)
    parser.add_argument("--out-dir", default=None, type=Path)
    parser.add_argument("--max-cores", default="4")
    parser.add_argument("--fm-bin", default=os.environ.get("FM_SHELL", "fm_shell"))
    args = parser.parse_args()

    if not args.nldm_dir or not args.nldm_dir.is_dir():
        print(f"ERROR: NLDM library directory not found: {args.nldm_dir}", file=sys.stderr)
        return 2
    db_path = args.nldm_dir / args.db_name
    if not db_path.exists():
        print(f"ERROR: Standard cell .db not found: {db_path}", file=sys.stderr)
        return 2

    fm_bin = shutil.which(args.fm_bin) or args.fm_bin
    if args.out_dir is None:
        if args.mode == "cg" and args.cg_dir.resolve() != ARCHIVE:
            args.out_dir = args.cg_dir / "fm"
        else:
            (ROOT / "runs").mkdir(exist_ok=True)
            args.out_dir = Path(tempfile.mkdtemp(prefix="thermo5_fm.", dir=ROOT / "runs"))
    args.out_dir.mkdir(parents=True, exist_ok=True)

    results = {}
    overall_pass = True

    for sku in args.skus:
        sku_dir = args.out_dir / sku
        sku_dir.mkdir(parents=True, exist_ok=True)
        if args.mode == "cg":
            netlist_dir = args.cg_dir / "dc" / sku / "netlist"
            svf_r7 = netlist_dir / f"thermo5_asic_{sku}_cg.svf"
            svf_r8 = None
            netlist = netlist_dir / f"thermo5_asic_{sku}_cg_syn.v"
            if args.cg_dir.resolve() == ARCHIVE:
                try:
                    frozen = resolve_inputs(sku)
                except (OSError, ValueError) as exc:
                    parser.error(str(exc))
                netlist, svf_r7 = frozen["netlist"], frozen["svf"]
            req_list = (svf_r7, netlist)
        else:
            svf_r7 = ROOT / "runs" / "v15_r7_dc_0p9v" / sku / "netlist" / f"thermo5_asic_{sku}.svf"
            svf_r8 = ROOT / "runs" / "v15_r8_dc" / sku / "netlist" / f"thermo5_asic_{sku}_r8_incr.svf"
            netlist = ROOT / "runs" / "v15_r8_dc" / sku / "netlist" / f"thermo5_asic_{sku}_syn.v"
            req_list = (svf_r7, svf_r8, netlist)

        for req in req_list:
            if not req.exists():
                print(f"ERROR: Missing input for {sku}: {req}", file=sys.stderr)
                return 2

        env = os.environ.copy()
        env.update({
            "DSM_FM_SKU": sku,
            "DSM_FM_MODE": args.mode,
            "DSM_FM_STDCELL_DB": str(db_path.resolve()),
            "DSM_FM_SVF_R7": str(svf_r7.resolve()),
            "DSM_FM_SVF_R8": str(svf_r8.resolve()) if svf_r8 else "",
            "DSM_FM_NETLIST": str(netlist.resolve()),
            "DSM_FM_RUN_DIR": str(sku_dir.resolve()),
            "DSM_FM_MAX_CORES": str(args.max_cores),
        })

        log_path = sku_dir / "fm.log"
        print(f"[{sku}] Running Formality LEC -> {sku_dir} ...", flush=True)
        with log_path.open("w") as log_f:
            proc = subprocess.run(
                [fm_bin, "-f", str(FM_TCL)],
                cwd=sku_dir,
                env=env,
                stdin=subprocess.DEVNULL,
                stdout=log_f,
                stderr=subprocess.STDOUT,
            )

        parsed = parse_fm_reports(sku_dir)
        parsed["rc"] = proc.returncode
        completed = f"THERMO5_V16_FM_LEC_PASS SKU={sku}"
        if proc.returncode != 0 or parsed["status"] != "PASS" or completed not in log_path.read_text(errors="replace"):
            parsed["status"] = "FAIL"
            overall_pass = False
        results[sku] = parsed
        print(
            f"  -> {sku}: status={parsed['status']} rc={proc.returncode} "
            f"passing={parsed['passing_compare_points']} failing={parsed['failing_compare_points']} "
            f"aborted={parsed['aborted_compare_points']}",
            flush=True,
        )

    summary_json = args.out_dir / "fm_dual_sku_summary.json"
    summary_json.write_text(json.dumps({
        "overall": "PASS" if overall_pass else "FAIL",
        "skus": results,
    }, indent=2) + "\n")
    print(f"Formality summary written to {summary_json}")
    return 0 if overall_pass else 1


if __name__ == "__main__":
    raise SystemExit(main())
