#!/usr/bin/env python3
"""Build a fail-closed, instance-level audit from the four native URG inventories."""

import argparse
from collections import Counter
import csv
import gzip
import io
from pathlib import Path
import re

SKUS = ("ef1", "mash11")
MODES = ("parallel", "axi_lite")
DPD_SAT = "rtl/datapath/dpd/dpd_poly.v"
GEARBOX = "rtl/datapath/gearbox/dsm_axis14_to_core8_cdc.sv"
FSM = "rtl/datapath/dsm/mash11/thermo5_mash11_core.sv"
KEY = ("instance", "metric", "bin", "source_files", "source_line", "condition_expression")

PRIORITY = {
    DPD_SAT: "DPD",
    "rtl/datapath/dpd/dpd_memory_poly_core.v": "DPD",
    "rtl/interface/axi_lite/thermo5_dpd_axi_lite_cfg.sv": "AXI_LITE_CONFIGURATION",
    "rtl/datapath/interpolation/dsm_interp_x2_centered_cubic_vector.sv": "CENTERED_CUBIC",
    GEARBOX: "GEARBOX",
    FSM: "MASH11_ALIGNMENT",
}


def inventory(path):
    with path.open(newline="") as stream:
        rows = {}
        for row in csv.DictReader(stream):
            key = tuple(row[field] for field in KEY)
            if key in rows:
                raise ValueError(f"Duplicate native bin in {path}: {key}")
            rows[key] = row
    return rows


def proved(report, property_name):
    if not report or not report.is_file():
        return False
    return any(re.match(r"^\s*\[\s*\d+\]\s+proven\s+", line)
               and line.split()[-1].rsplit(".",1)[-1] == property_name
               for line in report.read_text().splitlines())


def classify(row, scope, dpd_proven, fsm_proven):
    source, metric, name, instance = (row[key] for key in ("source_files","metric","bin","instance"))
    exact_clamp = ((metric == "line" and name in {"416:0","417:0","419:0","420:0"})
                   or (metric == "branch" and name in {"415:1/-","415:0/1"})
                   or (metric == "toggle" and name in {"sat:1_to_0","sat:0_to_1"}))
    if scope == "parallel" and source == DPD_SAT and exact_clamp and instance.endswith((".u_sat_i",".u_sat_q")):
        if dpd_proven:
            return ("PROVEN_IDENTITY_IMAGE", "Parallel test configuration, one tap, fixed real unity C1",
                    "a_i_clamp_unreachable|a_q_clamp_unreachable")
        return ("OPEN_IDENTITY_PROOF", "Parallel test configuration binds C1=16384 and all other coefficients to zero",
                "Standalone and staged clamp reachability results")
    if source == GEARBOX and metric == "cond" and name in {"127:0/1/1/1","127:1/0/1/1"}:
        return ("PROVEN_STATIC_CONFIGURATION", "Generic FIFO rd_valid and rd_empty share one complemented flop",
                "rtl/common/fifo/dsm_async_fifo.sv::rd_empty/rd_valid")
    if source == FSM and metric == "fsm" and name == "output_fifo_count:transitions:'h1->'h0" and fsm_proven:
        return ("PROVEN_LIVE_TRANSITION_EXCLUSION", "Assertion covers live clocks, reset assignment can drive zero",
                "a_no_live_one_to_zero")
    return ("OPEN", "Exact native bin needs checked stimulus or a matching reachability proof", "")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--baseline", type=Path, required=True)
    parser.add_argument("--coverage", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--fsm-proof", type=Path)
    parser.add_argument("--dpd-proof", type=Path)
    args=parser.parse_args()
    args.output.mkdir(parents=True,exist_ok=True)
    fsm_proven=proved(args.fsm_proof,"a_no_live_one_to_zero")
    dpd_proven=all(proved(args.dpd_proof,name) for name in ("a_i_clamp_unreachable","a_q_clamp_unreachable"))
    stats=Counter()
    fields=("sku","mode",*KEY,"priority","disposition","scope","evidence","approval")
    with (args.output/"CODE_BIN_DISPOSITIONS.csv.gz").open("wb") as stream:
        with gzip.GzipFile(fileobj=stream,filename="",mode="wb",mtime=0) as archive:
            with io.TextIOWrapper(archive,encoding="utf-8",newline="") as content:
                writer=csv.DictWriter(content,fieldnames=fields,lineterminator="\n")
                writer.writeheader()
                for sku in SKUS:
                    for axil,mode in enumerate(MODES):
                        before=inventory(args.baseline/f"combined_{sku}_{axil}"/"code_gaps.csv")
                        after=inventory(args.coverage/sku/mode/"code_gaps.csv")
                        if after.keys()-before.keys():
                            raise ValueError(f"Unexpected newly open native bins in {sku}/{mode}")
                        for key,row in before.items():
                            priority=PRIORITY.get(row["source_files"],"OTHER_RTL")
                            if key in after:
                                status,scope,evidence=classify(row,mode,dpd_proven,fsm_proven)
                            else:
                                status,scope,evidence=("NEWLY_HIT","Accepted case VDB merge","Native URG population")
                            approval="REVIEW_REQUIRED" if status.startswith("PROVEN") else "NOT_APPLICABLE"
                            writer.writerow(dict(sku=sku,mode=mode,**row,priority=priority,
                                                 disposition=status,scope=scope,evidence=evidence,
                                                 approval=approval))
                            stats[sku,mode,priority,row["metric"],status]+=1
    with (args.output/"CODE_GAPS_BY_SOURCE_CLASS.csv").open("w",newline="") as stream:
        writer=csv.writer(stream,lineterminator="\n")
        writer.writerow(("sku","mode","priority","metric","disposition","count"))
        writer.writerows((*key,count) for key,count in sorted(stats.items()))


if __name__=="__main__":
    main()
