#!/usr/bin/env python3
"""Extend four native V1.8 coverage populations with accepted scoped cases."""

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import shlex
import subprocess
import sys

from thermo5_regression_lib import CONFIG, ROOT


DUT="dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut"


def merge(sku, axil, baseline, output, targeted, stateful, urg, dpd=None):
    previous=baseline/f"combined_{sku}_{axil}"
    dashboard=(previous/"urg_raw/dashboard.txt").read_text()
    native=next(line.removeprefix("Command line: ") for line in dashboard.splitlines()
                if line.startswith("Command line: "))
    inherited=[Path(arg) for arg in shlex.split(native) if arg.endswith(".vdb")]
    mode="axi_lite" if axil else "parallel"
    additions=[targeted/sku/str(row["seed"])/"case.vdb"
               for row in json.loads((targeted/"results.json").read_text())
               if row["sku"]==sku and row["mode"]==mode and row["status"]=="PASS"
               and not row["expected_negative"]]
    if axil:
        additions.extend(stateful/sku/str(row["seed"])/"case.vdb"
                         for row in json.loads((stateful/"results.json").read_text())["cases"]
                         if row["sku"]==sku and row["status"]=="PASS")
    if axil and dpd:
        additions.extend(dpd/sku/str(row["seed"])/"case.vdb"
                         for row in json.loads((dpd/"results.json").read_text())
                         if row["sku"]==sku and row["status"]=="PASS")
    if not inherited or not additions or any(not path.is_dir() for path in inherited + additions):
        raise RuntimeError(f"Missing coverage inputs for {sku}/{mode}")
    dest=output/sku/mode
    dest.mkdir(parents=True)
    with (dest/"urg.log").open("w") as log:
        subprocess.run([urg,"-full64","-dir",*inherited,*additions,
                        "-report",dest/"urg_raw","-format","both"],cwd=ROOT,
                       stdout=log,stderr=subprocess.STDOUT,check=True)
    subprocess.run([sys.executable,ROOT/"tools/hw/thermo5_coverage_open_inventory.py",
                    dest/"urg_raw",dest/"code_gaps.csv","--summary",dest/"code_gaps.json",
                    "--dut",DUT],cwd=ROOT,check=True)
    (dest/"inputs.json").write_text(json.dumps({
        "inherited_vdbs":[str(path) for path in inherited],
        "added_accepted_vdbs":[str(path) for path in additions]},indent=2)+"\n")


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output",type=Path)
    parser.add_argument("--baseline",type=Path,required=True)
    parser.add_argument("--targeted",type=Path,required=True)
    parser.add_argument("--stateful",type=Path,required=True)
    parser.add_argument("--dpd",type=Path,help="optional scoped DPD gap executions")
    parser.add_argument("--urg",default=str(Path(os.environ["VCS_HOME"])/"bin/urg")
                        if "VCS_HOME" in os.environ else "urg")
    args=parser.parse_args()
    args.output.resolve().mkdir(parents=True,exist_ok=False)
    with ThreadPoolExecutor(max_workers=4) as pool:
        jobs=[pool.submit(merge,sku,axil,args.baseline.resolve(),args.output.resolve(),
                          args.targeted.resolve(),args.stateful.resolve(),args.urg,
                          args.dpd.resolve() if args.dpd else None)
              for sku in CONFIG for axil in (0,1)]
        for job in jobs:
            job.result()


if __name__=="__main__":
    main()
