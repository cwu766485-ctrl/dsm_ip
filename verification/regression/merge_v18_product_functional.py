#!/usr/bin/env python3
"""Refresh the frozen portfolio groups with accepted consolidation coverage."""

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import subprocess

from run_v18_product_refresh import CONFIG


def merge(sku, mode, frozen, consolidation, output, urg):
    root = Path(sku) / mode
    original = json.loads((frozen / root / "inputs.json").read_text())
    additions = json.loads((consolidation / root / "inputs.json").read_text())
    # Keep the first frozen design VDB as the denominator. The consolidation
    # input list starts with its own design VDB, followed by accepted cases.
    if not original["inherited_vdbs"] or not additions or not additions[0].endswith("/simv.vdb"):
        raise ValueError(f"Missing native design VDB for {sku}/{mode}")
    paths = original["inherited_vdbs"] + original["added_accepted_vdbs"] + additions[1:]
    if missing := [name for name in paths if not Path(name).is_dir()]:
        raise ValueError(f"Missing native VDB: {missing[0]}")
    dest = output / root
    dest.mkdir(parents=True)
    (dest / "inputs.json").write_text(json.dumps(paths, indent=2) + "\n")
    with (dest / "urg.log").open("w") as stream:
        subprocess.run([urg, "-full64", "-dir", *paths, "-report", dest / "urg_raw", "-format", "both"],
                       stdout=stream, stderr=subprocess.STDOUT, check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("frozen", type=Path)
    parser.add_argument("consolidation", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--urg", default=str(Path(os.environ["VCS_HOME"]) / "bin/urg")
                        if "VCS_HOME" in os.environ else "urg")
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=False)
    with ThreadPoolExecutor(4) as pool:
        jobs = [pool.submit(merge, sku, mode, args.frozen, args.consolidation, args.output, args.urg)
                for sku in CONFIG for mode in ("parallel", "axi_lite")]
        for job in jobs:
            job.result()


if __name__ == "__main__":
    main()
