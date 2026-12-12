#!/usr/bin/env python3
"""Bounded CDC timing on the frozen Post-DFT netlists (V1.10, review F4).

Reads the frozen functional mode.sdc of each SKU (library swapped to the
target corner) plus asic/constraints/thermo5_asic_tx_top_cdc_bounds.pt.tcl,
then lists every clock-domain crossing with its slack against the bound
and the number of combinational cells on the path. Each crossing must
match a class of asic/constraints/thermo5_cdc_crossing_classes.txt and
stay within that class's combinational-cell limit, and every slack must be
non-negative.

Usage:
  run_v110_cdc_sta.py --nldm-dir DIR [--out runs/v110_cdc_sta] [--jobs 4]
"""
from __future__ import annotations

import argparse
import collections
import concurrent.futures as cf
import csv
import json
import os
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from run_v110_corner_sta import CELL, FROZEN_CORNER, ROOT, SKUS, sha256  # noqa: E402

CORNERS = ["ssg0p81vm40c", "ssg0p81v125c"]
BOUNDS = ROOT / "asic/constraints/thermo5_asic_tx_top_cdc_bounds.pt.tcl"
CLASSES = ROOT / "asic/constraints/thermo5_cdc_crossing_classes.txt"

TCL = r"""
set_app_var link_path [list * $::env(V110_DB)]
read_verilog $::env(V110_NETLIST)
current_design thermo5_asic_tx_top
if {![link_design]} {exit 2}
if {![read_sdc mode.sdc]} {exit 3}
set_timing_derate -early 0.95
set_timing_derate -late 1.05
if {[catch {source $::env(V110_BOUNDS)} msg]} {puts "Error: $msg"; exit 4}
update_timing
set clocks {s_axil_aclk s_axis_aclk core_clk}
set f [open crossings.tsv w]
puts $f "from_clock\tto_clock\tstartpoint\tendpoint\tarrival\trequired\tslack\tcells"
foreach a $clocks { foreach b $clocks { if {$a ne $b} {
  set paths [get_timing_paths -from [get_clocks $a] -to [get_clocks $b] \
             -max_paths 100000 -nworst 1 -slack_lesser_than 1e6]
  foreach_in_collection p $paths {
    set cells {}
    foreach_in_collection pt [get_attribute $p points] {
      set obj [get_attribute $pt object]
      if {[get_attribute -quiet $obj object_class] eq "pin"} {
        set cell [get_cells -of_objects $obj]
        if {![get_attribute $cell is_sequential]} { lappend cells [get_object_name $cell] }
      }
    }
    puts $f "$a\t$b\t[get_object_name [get_attribute $p startpoint]]\t[get_object_name [get_attribute $p endpoint]]\t[get_attribute $p arrival]\t[get_attribute $p required]\t[get_attribute $p slack]\t[llength [lsort -unique $cells]]"
  }
}}}
close $f
report_timing -from [get_clocks s_axis_aclk] -to [get_clocks core_clk] -max_paths 5 > worst_axis_to_core.rpt
report_exceptions > exceptions.rpt
exit 0
"""


def load_classes() -> list[tuple[str, int, re.Pattern]]:
    classes = []
    for line in CLASSES.read_text().splitlines():
        if not line.strip() or line.startswith("#"):
            continue
        name, limit, pattern = line.split("\t")
        classes.append((name, int(limit), re.compile(pattern)))
    return classes


def run_one(job: dict) -> dict:
    folder: Path = job["folder"]
    folder.mkdir(parents=True, exist_ok=True)
    sdc = job["frozen_sdc"].read_text().replace(f"{CELL}{FROZEN_CORNER}", f"{CELL}{job['corner']}")
    (folder / "mode.sdc").write_text(sdc)
    (folder / "cdc.tcl").write_text(TCL)
    env = dict(os.environ, V110_DB=str(job["db"]), V110_NETLIST=str(job["netlist"]),
               V110_BOUNDS=str(BOUNDS))
    with (folder / "pt.log").open("w") as log:
        rc = subprocess.run([os.environ.get("PT_SHELL", "pt_shell"), "-f", "cdc.tcl"],
                            cwd=folder, env=env, stdout=log, stderr=subprocess.STDOUT).returncode
    result = {"sku": job["sku"], "corner": job["corner"], "rc": rc}
    table = folder / "crossings.tsv"
    errors = sum(1 for l in (folder / "pt.log").read_text().splitlines() if l.startswith("Error"))
    if rc != 0 or errors or not table.is_file():
        result.update(status="TOOL_ERROR", errors_in_log=errors)
        return result
    classes = load_classes()
    per_class = collections.defaultdict(lambda: {"paths": 0, "worst_slack": None,
                                                 "max_arrival": 0.0, "max_cells": 0})
    problems = []
    for row in csv.DictReader(table.open(), delimiter="\t"):
        slack, cells = float(row["slack"]), int(row["cells"])
        match = next((c for c in classes if c[2].search(row["endpoint"])), None)
        name = match[0] if match else "UNCLASSIFIED"
        entry = per_class[name]
        entry["paths"] += 1
        entry["max_arrival"] = max(entry["max_arrival"], float(row["arrival"]))
        entry["max_cells"] = max(entry["max_cells"], cells)
        entry["worst_slack"] = slack if entry["worst_slack"] is None else min(entry["worst_slack"], slack)
        if match is None:
            problems.append(f"unclassified crossing {row['startpoint']} -> {row['endpoint']}")
        elif cells > match[1]:
            problems.append(f"{name}: {cells} combinational cells to {row['endpoint']}")
        if slack < 0:
            problems.append(f"negative slack {slack} to {row['endpoint']}")
    result.update(classes=dict(per_class), problems=problems,
                  status="PASS" if not problems else "FAIL")
    return result


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--nldm-dir", type=Path, default=os.environ.get("TSMC28_STD_NLDM"))
    parser.add_argument("--out", type=Path, default=ROOT / "runs/v110_cdc_sta")
    parser.add_argument("--jobs", type=int, default=4)
    args = parser.parse_args()
    if args.nldm_dir is None:
        parser.error("provide --nldm-dir or set TSMC28_STD_NLDM")
    jobs = []
    for sku, info in sorted(SKUS.items()):
        netlist = ROOT / info["netlist"]
        if sha256(netlist) != info["sha256"]:
            parser.error(f"{sku}: netlist hash differs from the frozen candidate")
        for corner in CORNERS:
            jobs.append({"sku": sku, "corner": corner, "netlist": netlist,
                         "db": args.nldm_dir / f"{CELL}{corner}.db",
                         "frozen_sdc": ROOT / info["sta"] / "functional" / FROZEN_CORNER / "mode.sdc",
                         "folder": args.out / sku / corner})
    with cf.ThreadPoolExecutor(max_workers=args.jobs) as pool:
        results = list(pool.map(run_one, jobs))
    summary = {"bounds_sdc_sha256": sha256(BOUNDS), "classes_sha256": sha256(CLASSES),
               "netlists": {s: SKUS[s]["sha256"] for s in SKUS}, "runs": results}
    args.out.mkdir(parents=True, exist_ok=True)
    (args.out / "summary.json").write_text(json.dumps(summary, indent=1) + "\n")
    for r in results:
        print(f"{r['sku']:7} {r['corner']:13} {r['status']}")
        for name, c in sorted(r.get("classes", {}).items()):
            print(f"    {name:18} paths {c['paths']:4}  worst slack {c['worst_slack']:.3f}  "
                  f"max arrival {c['max_arrival']:.3f}  max cells {c['max_cells']}")
        for p in r.get("problems", [])[:10]:
            print(f"    PROBLEM {p}")
    return 0 if all(r["status"] == "PASS" for r in results) else 1


if __name__ == "__main__":
    sys.exit(main())
