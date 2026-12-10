#!/usr/bin/env python3
"""Report four product URG populations from the base and accepted expansions."""

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import shlex
import subprocess
import sys

from thermo5_regression_lib import CONFIG, ROOT


DUT = "dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut"


def merge(sku, mode, base, campaign, directed, output, urg, scenarios, dpd_cases):
    axil = mode == "axi_lite"
    scope = base / sku / "uvm" / f"axil_{int(axil)}"
    dashboard = (scope / "urg_raw/dashboard.txt").read_text()
    command = next(line.removeprefix("Command line: ") for line in dashboard.splitlines()
                   if line.startswith("Command line: "))
    databases = [Path(arg) for arg in shlex.split(command) if arg.endswith(".vdb")]
    if not databases:
        raise ValueError(f"Base URG report has no coverage inputs: {scope}")
    # Keep the comparison baseline as published. Only positive additions
    # enter this aggregate; campaign underflow controls retain their own VDBs.
    databases.extend(campaign / row["family"] / sku / str(row["seed"]) / "case.vdb"
                     for row in scenarios if row["sku"] == sku and row["mode"] == mode
                     and row["status"] == "PASS" and not row["expected_negative"])
    if axil:
        databases.extend(directed / sku / str(row["seed"]) / "case.vdb"
                         for row in dpd_cases if row["sku"] == sku and row["status"] == "PASS")
    missing = [path for path in databases if not path.is_dir()]
    if missing:
        raise ValueError(f"Missing URG input: {missing[0]}")
    dest = output / sku / mode
    dest.mkdir(parents=True)
    (dest / "inputs.json").write_text(json.dumps(list(map(str, databases)), indent=2) + "\n")
    with (dest / "urg.log").open("w") as log:
        subprocess.run([urg, "-full64", "-dir", *databases, "-report", dest / "urg_raw",
                        "-format", "both"], stdout=log, stderr=subprocess.STDOUT, check=True)
    subprocess.run([sys.executable, ROOT / "tools/hw/thermo5_coverage_open_inventory.py",
                    dest / "urg_raw", dest / "code_gaps.csv", "--summary", dest / "code_gaps.json",
                    "--dut", DUT], check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--base", type=Path, required=True)
    parser.add_argument("--campaign", type=Path, required=True)
    parser.add_argument("--directed-dpd", type=Path, required=True)
    parser.add_argument("--urg", default=str(Path(os.environ["VCS_HOME"]) / "bin/urg")
                        if "VCS_HOME" in os.environ else "urg")
    args = parser.parse_args()
    base, campaign, directed, output = (path.resolve() for path in
                                         (args.base, args.campaign, args.directed_dpd, args.output))
    scenarios = json.loads((campaign / "results.json").read_text())["cases"]
    dpd_cases = json.loads((directed / "results.json").read_text())
    output.mkdir(parents=True, exist_ok=False)
    with ThreadPoolExecutor(4) as pool:
        jobs = [pool.submit(merge, sku, mode, base, campaign, directed, output, args.urg,
                            scenarios, dpd_cases)
                for sku in CONFIG for mode in ("parallel", "axi_lite")]
        for job in jobs:
            job.result()


if __name__ == "__main__":
    main()
