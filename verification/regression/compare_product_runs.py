#!/usr/bin/env python3
"""Compare the four native product regression populations after a DV refactor."""

import argparse
from collections import Counter
import hashlib
import json
import re
from pathlib import Path

from run_v18_product_refresh import CONFIG, ROOT


REPORTS = ("hierarchy.txt", "modlist.txt", "modinfo.txt", "groups.txt", "grpinfo.txt", "asserts.txt")


def read_cases(path):
    data = json.loads((path / "cases.json").read_text())
    if data["urg_exit"] != 0 or data["merged_accepted_vdb_count"] != len(data["cases"]):
        raise ValueError(f"Incomplete native regression at {path}")
    cases = {}
    for case in data["cases"]:
        ident = case["test"], case["seed"]
        if ident in cases or case["status"] != "PASS":
            raise ValueError(f"Duplicate or unsuccessful case at {path}: {ident}")
        cases[ident] = {key:value for key,value in case.items() if key!="log_sha256"}
    return cases


def report_text(path):
    text = path.read_text()
    return re.sub(r"^/[^\n]*?/(?=(?:verification|rtl|dv)/)", "", text, flags=re.M)


def compare(before, after, moves):
    left, right = read_cases(before), read_cases(after)
    if left != right:
        changed = sorted(key for key in left.keys() | right.keys() if left.get(key)!=right.get(key))
        raise ValueError(f"Case evidence changed at {after}: {changed}")
    hashes = {}
    for name in REPORTS:
        old = report_text(before / "urg_raw" / name)
        new = report_text(after / "urg_raw" / name)
        for previous,current in moves.items():
            new = new.replace(current, previous)
        if old != new:
            raise ValueError(f"Native URG report differs at {after}/urg_raw/{name}")
        hashes[name] = hashlib.sha256(old.encode()).hexdigest()
    return dict(cases=len(right), phase_status=dict(Counter(
        "expected_malformed_frame" if case["expected_negative"] else "standard_acceptance"
        for case in right.values())), normalized_urg_sha256=hashes)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=Path)
    parser.add_argument("after", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--map-key", default="v18_dv_consolidation",
                        help="section of physical-migration-map.json whose moves are normalized")
    args = parser.parse_args()
    plan = json.loads((ROOT/"docs/exec-plans/active/physical-migration-map.json").read_text())
    entries = plan.get(args.map_key, {}).get("moves", [])
    paths = Counter(move["to"] for move in entries)
    moves = {move["from"]:move["to"] for move in entries
             if paths[move["to"]]==1 and Path(move["to"]).suffix in {".sv", ".svh"}}
    result = {}
    for sku in CONFIG:
        result[sku] = {}
        for mode,axil in (("parallel",0),("axi_lite",1)):
            suffix = Path(sku)/"uvm"/f"axil_{axil}"
            result[sku][mode] = compare(args.before/suffix,args.after/suffix,moves)
    args.output.write_text(json.dumps(result,indent=2)+"\n")


if __name__ == "__main__":
    main()
