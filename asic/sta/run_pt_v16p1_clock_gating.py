#!/usr/bin/env python3
"""Run five-corner functional STA on one Thermo5 V1.6.1 clock-gated SKU."""

import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path

from run_pt_multicorner import CORNER_SETS, DEFAULT_SDC, parse_summary

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from release_inputs import resolve_inputs

PT_TCL = Path(__file__).with_suffix(".tcl").resolve()


def parse_clock_gating_checks(report: Path) -> dict:
    report_text = report.read_text()
    checks = {}
    for kind in ("setup", "hold"):
        label = f"clock_gating_{kind}"
        totals = re.search(
            rf"^{label}\s+(\d+)\s+(\d+)\s+\([^)]*\)\s+(\d+)\s+\([^)]*\)\s+(\d+)",
            report_text, re.MULTILINE,
        )
        rows = re.findall(
            rf"^(\S+)/([A-Z]+) +\S+ +\S+ +{label} +\S+ +(\S+) +(\S+) *$",
            report_text, re.MULTILINE,
        )
        functional = {cell: float(slack) for cell, pin, slack, reason in rows if pin == "E" and reason == "-"}
        constant_test = {cell for cell, pin, slack, reason in rows if pin == "TE" and reason == "constant_disabled"}
        passed = (
            bool(functional)
            and totals is not None
            and tuple(map(int, totals.groups())) == (len(rows), len(functional), 0, len(constant_test))
            and functional.keys() == constant_test
            and len(rows) == 2 * len(functional)
            and min(functional.values()) >= 0
        )
        checks[kind] = {
            "status": "PASS" if passed else "FAIL",
            "functional_checks": len(functional),
            "constant_disabled_test_checks": len(constant_test),
            "functional_wns_ns": min(functional.values(), default=None),
        }
    return checks


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sku", required=True, choices=["ef1", "mash11"])
    parser.add_argument("--netlist", type=Path)
    parser.add_argument("--sdc", type=Path)
    parser.add_argument("--nldm-dir", default=os.environ.get("TSMC28_STD_NLDM"), type=Path)
    parser.add_argument("--out-dir", required=True, type=Path)
    args = parser.parse_args()

    if args.nldm_dir is None:
        parser.error("set TSMC28_STD_NLDM or provide --nldm-dir")
    if args.netlist is None:
        try:
            frozen = resolve_inputs(args.sku)
        except (OSError, ValueError) as exc:
            parser.error(str(exc))
        args.netlist = frozen["netlist"]
        default_sdc = frozen["sdc"]
    else:
        default_sdc = DEFAULT_SDC
    sdc = args.sdc or default_sdc
    for file in (args.netlist, sdc, *(args.nldm_dir / db for _, db in CORNER_SETS["0p9v"])):
        if not file.is_file():
            parser.error(f"missing input: {file}")

    args.out_dir.mkdir(parents=True, exist_ok=False)
    results = []
    for corner, db in CORNER_SETS["0p9v"]:
        folder = args.out_dir / corner
        folder.mkdir()
        env = dict(
            os.environ,
            DSM_PT_SKU=args.sku,
            DSM_PT_CORNER=corner,
            DSM_PT_NETLIST=str(args.netlist.resolve()),
            DSM_PT_LIB_DB=str((args.nldm_dir / db).resolve()),
            DSM_PT_SDC=str(sdc.resolve()),
            DSM_PT_RUN_DIR=str(folder.resolve()),
            DSM_PT_OCV_EARLY="0.95",
            DSM_PT_OCV_LATE="1.05",
        )
        log_path = folder / "pt.log"
        print(f"[{args.sku}] Running PrimeTime corner: {corner}", flush=True)
        with log_path.open("w") as log:
            proc = subprocess.run(
                [os.environ.get("PT_SHELL", "pt_shell"), "-f", str(PT_TCL)],
                cwd=folder, env=env, stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT,
            )
        report = folder / "clock_gating_check.rpt"
        summary_files = [folder / name for name in ("summary.txt", "constraints.rpt", "check_timing.rpt")]
        log = log_path.read_text(errors="replace")
        completed = f"THERMO5_V15_PT_CORNER_COMPLETE SKU={args.sku} CORNER={corner} "
        if proc.returncode or not all(p.is_file() for p in [report, *summary_files]) or completed not in log:
            results.append({"sku": args.sku, "corner": corner, "status": "ERROR", "rc": proc.returncode})
            continue
        result = parse_summary(*summary_files)
        checks = parse_clock_gating_checks(report)
        result["clock_gating_checks"] = checks
        if any(check["status"] != "PASS" for check in checks.values()):
            result["status"] = "FAIL"
        results.append(result)
        print(f"  {corner}: {result['status']}", flush=True)
    passed = all(row["status"] == "PASS" for row in results)
    output = {"sku": args.sku, "overall": "PASS" if passed else "FAIL", "corners": results}
    (args.out_dir / f"pt_multicorner_{args.sku}_summary.json").write_text(json.dumps(output, indent=2) + "\n")
    return 0 if passed else 1


if __name__ == "__main__":
    raise SystemExit(main())
