#!/usr/bin/env python3
"""Five-corner PrimeTime STA of the frozen Post-DFT netlists (V1.10, R2-COV-01).

The V1.7 qualification analyzed two corners per mode (ssg0p81vm40c and
ffg0p99vm40c). This runner adds the rest of the V1.5 0.9 V corner set
(ssg0p81v125c, tt0p9v25c, ffg0p99v125c) and reruns the two frozen corners
as a calibration: their slacks must match the frozen timing_summary.txt.

Each run reads the frozen netlist (hash-checked), the mode.sdc that the
frozen qualification wrote for that mode, with the library name swapped
to the target corner, and the frozen derate (early 0.95, late 1.05).

Usage:
  run_v110_corner_sta.py --nldm-dir DIR --out runs/v110_corner_sta [--jobs 3]
"""
from __future__ import annotations

import argparse
import concurrent.futures as cf
import hashlib
import json
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CELL = "tcbn28hpcplusbwp7t40p140"
FROZEN_CORNER = "ssg0p81vm40c"
CORNERS = ["ssg0p81vm40c", "ssg0p81v125c", "tt0p9v25c", "ffg0p99vm40c", "ffg0p99v125c"]
CALIBRATION = {"ssg0p81vm40c", "ffg0p99vm40c"}
MODES = ["functional", "shift", "capture"]
SKUS = {
    "ef1": {
        "netlist": "runs/v17_scan_dedicated.X8zUjx/ef1/scan.v",
        "sha256": "e46c77aae108bb66b1ba9426fa5250e3181ac70655b1e5d066bdba8b79b16c6b",
        "sta": "runs/v17_qualification.1OqJl9/ef1/sta",
        # Round 2 refreshed the shift analysis (nominal load on functional
        # outputs); that refresh is the frozen shift result.
        "sta_by_mode": {"shift": "runs/v17_round2/ef1_shift_sta"},
    },
    "mash11": {
        "netlist": "runs/v17_round2/mash11_sized/replay/scan.v",
        "sha256": "9b7f614295203396d2a0f6c20f3af5fa021a62b31a4fc144036197893745025e",
        "sta": "runs/v17_round2/mash11_sized/sta",
    },
}

TCL = r"""
set_app_var link_path [list * $::env(V110_DB)]
read_verilog $::env(V110_NETLIST)
current_design thermo5_asic_tx_top
if {![link_design]} {exit 2}
if {![read_sdc mode.sdc]} {exit 3}
set_load 0.015 [get_ports test_so*]
set_timing_derate -early 0.95
set_timing_derate -late 1.05
update_timing
check_timing -verbose > check_timing.rpt
report_analysis_coverage > analysis_coverage.rpt
report_constraint -all_violators > violations.rpt
report_global_timing > global_timing.rpt
set f [open timing_summary.txt w]
foreach {name type} {setup max hold min} {
    set p [get_timing_paths -delay_type $type -max_paths 1]
    if {[sizeof_collection $p] == 1} {
        puts $f "$name [get_attribute $p slack] [get_object_name [get_attribute $p endpoint]]"
    } else {
        puts $f "$name NA"
    }
}
close $f
report_timing -delay_type max -max_paths 10 > setup.rpt
report_timing -delay_type min -max_paths 10 > hold.rpt
exit 0
"""


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


def frozen_slacks(path: Path) -> dict:
    values = {}
    for line in path.read_text().splitlines():
        parts = line.split()
        if len(parts) >= 2:
            values[parts[0]] = None if parts[1] == "NA" else float(parts[1])
    return values


def violation_rows(report: Path) -> dict:
    """Count violating rows per constraint section of report_constraint."""
    counts: dict[str, int] = {}
    section = None
    for line in report.read_text().splitlines():
        header = re.match(r"^\s{3}(\w+)\s*(\(.*\))?\s*$", line)
        if header and header.group(1) in ("max_delay", "min_delay", "max_capacitance",
                                          "max_transition", "min_capacitance",
                                          "max_fanout", "recovery", "removal",
                                          "clock_gating_setup", "clock_gating_hold"):
            section = header.group(1)
            counts.setdefault(section, 0)
        elif section and "VIOLATED" in line:
            counts[section] += 1
    return counts


def run_one(job: dict) -> dict:
    folder: Path = job["folder"]
    folder.mkdir(parents=True, exist_ok=True)
    sdc = job["frozen_sdc"].read_text()
    sdc = sdc.replace(f"{CELL}{FROZEN_CORNER}", f"{CELL}{job['corner']}")
    (folder / "mode.sdc").write_text(sdc)
    (folder / "sta.tcl").write_text(TCL)
    env = dict(os.environ, V110_DB=str(job["db"]), V110_NETLIST=str(job["netlist"]))
    with (folder / "pt.log").open("w") as log:
        rc = subprocess.run([os.environ.get("PT_SHELL", "pt_shell"), "-f", "sta.tcl"],
                            cwd=folder, env=env, stdout=log, stderr=subprocess.STDOUT).returncode
    result = {"sku": job["sku"], "mode": job["mode"], "corner": job["corner"], "rc": rc}
    summary = folder / "timing_summary.txt"
    if rc != 0 or not summary.is_file():
        result["status"] = "TOOL_ERROR"
        return result
    lines = {l.split()[0]: l.split()[1:] for l in summary.read_text().splitlines() if l.strip()}
    for key in ("setup", "hold"):
        value = lines.get(key, ["NA"])
        result[f"{key}_wns"] = None if value[0] == "NA" else float(value[0])
        result[f"{key}_endpoint"] = value[1] if len(value) > 1 else None
    result["violation_rows"] = violation_rows(folder / "violations.rpt")
    result["errors_in_log"] = sum(1 for l in (folder / "pt.log").read_text().splitlines()
                                  if l.startswith("Error"))
    timing_ok = all(result[f"{k}_wns"] is None or result[f"{k}_wns"] >= 0 for k in ("setup", "hold"))
    result["status"] = "PASS" if timing_ok and result["errors_in_log"] == 0 else "FAIL"
    if job["corner"] in CALIBRATION:
        frozen = frozen_slacks(job["frozen_sdc"].parent.parent / job["corner"] / "timing_summary.txt")
        result["calibration"] = {
            "frozen_setup": frozen.get("setup"), "frozen_hold": frozen.get("hold"),
            "match": all(frozen.get(k) is not None and result[f"{k}_wns"] is not None
                         and abs(frozen[k] - result[f"{k}_wns"]) < 5e-7
                         for k in ("setup", "hold")),
        }
    return result


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--nldm-dir", type=Path, default=os.environ.get("TSMC28_STD_NLDM"))
    parser.add_argument("--out", type=Path, default=ROOT / "runs/v110_corner_sta")
    parser.add_argument("--jobs", type=int, default=3)
    parser.add_argument("--sku", choices=sorted(SKUS), action="append")
    parser.add_argument("--mode", choices=MODES, action="append")
    args = parser.parse_args()
    if args.nldm_dir is None:
        parser.error("provide --nldm-dir or set TSMC28_STD_NLDM")
    jobs = []
    for sku in args.sku or sorted(SKUS):
        info = SKUS[sku]
        netlist = ROOT / info["netlist"]
        if sha256(netlist) != info["sha256"]:
            parser.error(f"{sku}: netlist hash differs from the frozen candidate")
        for mode in MODES:
            if args.mode and mode not in args.mode:
                continue
            sta = info.get("sta_by_mode", {}).get(mode, info["sta"])
            frozen_sdc = ROOT / sta / mode / FROZEN_CORNER / "mode.sdc"
            for corner in CORNERS:
                db = args.nldm_dir / f"{CELL}{corner}.db"
                if not db.is_file():
                    parser.error(f"missing library {db.name}")
                jobs.append({"sku": sku, "mode": mode, "corner": corner, "db": db,
                             "netlist": netlist, "frozen_sdc": frozen_sdc,
                             "folder": args.out / sku / mode / corner})
    with cf.ThreadPoolExecutor(max_workers=args.jobs) as pool:
        results = list(pool.map(run_one, jobs))
    previous = args.out / "summary.json"
    if previous.is_file():
        fresh = {(r["sku"], r["mode"], r["corner"]) for r in results}
        results += [r for r in json.loads(previous.read_text())["runs"]
                    if (r["sku"], r["mode"], r["corner"]) not in fresh]
    results.sort(key=lambda r: (r["sku"], MODES.index(r["mode"]), CORNERS.index(r["corner"])))
    calib = [r for r in results if "calibration" in r]
    summary = {
        "netlists": {s: SKUS[s]["sha256"] for s in sorted({r["sku"] for r in results})},
        "derate": {"early": 0.95, "late": 1.05},
        "calibration_match": f"{sum(r['calibration']['match'] for r in calib)}/{len(calib)}",
        "runs": results,
    }
    args.out.mkdir(parents=True, exist_ok=True)
    (args.out / "summary.json").write_text(json.dumps(summary, indent=1) + "\n")
    for r in results:
        cal = ""
        if "calibration" in r:
            cal = "  calib " + ("MATCH" if r["calibration"]["match"] else "MISMATCH")
        print(f"{r['sku']:7} {r['mode']:10} {r['corner']:13} {r['status']:10} "
              f"setup {r.get('setup_wns')} hold {r.get('hold_wns')} "
              f"viol {r.get('violation_rows')}{cal}")
    print(f"calibration {summary['calibration_match']}")
    bad = [r for r in results if r["status"] == "TOOL_ERROR"
           or ("calibration" in r and not r["calibration"]["match"])]
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
