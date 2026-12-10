#!/usr/bin/env python3
"""Compare the frozen and refreshed native product covergroups without exclusions."""

import argparse
from collections import Counter
import csv
import itertools
import re
from pathlib import Path

from thermo5_regression_lib import CONFIG, ROOT


PREFIX = "thermo5_sku_uvm_pkg::"
GROUP_LINE = re.compile(r"^Group : (\S+)$", re.M)
ITEM_COUNTS = re.compile(r"^((?:cp_|x_)\w+) +([0-9]+) +([0-9]+) +([0-9]+) +[0-9.]+ ", re.M)
BIN_FIELD = re.compile(r"\[.*?\](?=\s|$)|\S+")
FOCUS = {
    "restart_fifo_state_cg": ("cp_fifo_state", "x_restart_fifo_state"),
    "restart_fifo_config_cg": ("cp_fifo", "x_restart_fifo_config_epoch"),
    "reset_mailbox_cg": ("x_reset_pending_mailbox",),
    "mash11_product_cg": ("cp_raw_weighted_level", "cp_plane_code", "x_level_x_code"),
}


def native_groups(report):
    text = report.read_text()
    groups = {}
    for start, end in itertools.pairwise([*GROUP_LINE.finditer(text), None]):
        group = start[1].removeprefix(PREFIX)
        body = text[start.end():end.start() if end else len(text)]
        summary_offset = body.find("Summary for Group   ")
        if summary_offset < 0:
            # VCS emits a group index entry immediately before the actual group.
            continue
        body = body[summary_offset:].split("\nGroup Instance :", 1)[0]
        summary = re.split(r"^Summary for (?:Variable|Cross) ", body, maxsplit=1, flags=re.M)[0]
        totals = {}
        for name, total, missing, covered in ITEM_COUNTS.findall(summary):
            expected, unseen, hit = int(total), int(missing), int(covered)
            if unseen + hit != expected or name in totals:
                raise ValueError(f"Inconsistent native counts: {report} {group}/{name}")
            totals[name] = (hit, expected)
        if group in groups:
            raise ValueError(f"Duplicate native covergroup: {report} {group}")
        groups[group] = (totals, body)
    return groups


def detail(body, item):
    begin = re.search(rf"^Summary for (?:Variable|Cross) {re.escape(item)}\s*$", body, re.M)
    if begin is None:
        raise ValueError(f"Missing native bin detail for {item}")
    return re.split(r"^-{10,}\s*$", body[begin.end():], maxsplit=1, flags=re.M)[0]


def table(text, heading):
    match = re.search(rf"^{heading}\s*$", text, re.M)
    if match is None:
        return []
    return [BIN_FIELD.findall(line) for line in
            re.split(r"\n\s*\n", text[match.end():].strip(), maxsplit=1)[0].splitlines()[1:]]


def point_bins(body, item):
    chunk = detail(body, item)
    return {cells[0]: int(cells[1]) for heading in ("Bins", "Covered bins", "Uncovered bins")
            for cells in table(chunk, heading)}


def item_bins(body, item, expected):
    chunk = detail(body, item)
    if "Automatically Generated Cross Bins" not in chunk:
        bins = point_bins(body, item)
    else:
        axes = re.search(r"^Samples crossed: (.*)$", chunk, re.M)[1].split()
        domains = [set(point_bins(body, axis)) for axis in axes]
        bins = {}
        for cells in table(chunk, "Element holes"):
            elements = [domain if value == "*" else set(value[1:-1].split(" , "))
                        for domain, value in zip(domains, cells[:len(axes)], strict=True)]
            if not all(values <= domain for values, domain in zip(elements, domains)):
                raise ValueError(f"Unrecognized native cross hole for {item}: {elements}")
            holes = list(itertools.product(*elements))
            if len(holes) != int(cells[-1]):
                raise ValueError(f"Unexpected cross-hole count for {item}")
            bins.update({",".join(values): 0 for values in holes})
        for cells in table(chunk, "Covered bins") + table(chunk, "Bins"):
            identity = ",".join(cells[:len(axes)])
            if identity in bins:
                raise ValueError(f"Duplicate covered cross bin: {item}/{identity}")
            bins[identity] = int(cells[len(axes)])
    if (sum(hits > 0 for hits in bins.values()), len(bins)) != expected:
        raise ValueError(f"Expanded native bins differ from aggregate for {item}: {bins}")
    return bins


def write(path, rows):
    with path.open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


def compare(frozen, refresh):
    matrix, open_bins = [], []
    baseline_path = ROOT / "docs/evidence/v18-dv-final/FUNCTIONAL_DISPOSITIONS.csv"
    with baseline_path.open(newline="") as stream:
        inventory = [row for row in csv.DictReader(stream) if row["population"] == "product"]
    for sku in CONFIG:
        for mode in ("parallel", "axi_lite"):
            rel = Path(sku) / mode / "urg_raw/grpinfo.txt"
            prior, current = (native_groups(root / rel) for root in (frozen, refresh))
            expected = {}
            for row in inventory:
                if (row["sku"], row["mode"]) == (sku, mode):
                    expected.setdefault(row["group"], {})[row["item"]] = (
                        int(row["raw_hit"]), int(row["raw_total"]))
            for group, items in expected.items():
                native_items, prior_detail = prior[group]
                new_items, current_detail = current[group]
                for item, (old_hit, total) in items.items():
                    if native_items[item] != (old_hit, total):
                        raise ValueError(f"Frozen evidence mismatch: {sku}/{mode}/{group}/{item}")
                    hit, new_total = new_items[item]
                    if new_total != total or hit < old_hit:
                        raise ValueError(f"Native scope regressed: {sku}/{mode}/{group}/{item}")
                    kind = "cross" if item.startswith("x_") else "functional"
                    row = dict(sku=sku, mode=mode, group=group, item=item, kind=kind,
                               baseline_hit=old_hit, raw_hit=hit, raw_total=total)
                    matrix.append(dict(**row, approved_waivers=0, approved_adjusted_hit="",
                                       approved_adjusted_total=""))
                    if old_hit == total:
                        continue
                    if item not in FOCUS.get(group.split("::")[-1], ()):
                        raise ValueError(f"Unexpected frozen coverage hole: {sku}/{mode}/{group}/{item}")
                    old_bins = item_bins(prior_detail, item, (old_hit, total))
                    new_bins = item_bins(current_detail, item, (hit, total))
                    if old_bins.keys() != new_bins.keys() or any(
                        count > 0 and not new_bins[name] for name, count in old_bins.items()
                    ):
                        raise ValueError(f"Native bin identity or hit regressed: {sku}/{mode}/{group}/{item}")
                    open_bins.extend(dict(**row, bin=name, hits=new_bins[name],
                                          raw_status="HIT" if new_bins[name] else "UNCOVERED")
                                     for name in sorted(old_bins) if old_bins[name] == 0)
    return matrix, open_bins


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("frozen", type=Path)
    parser.add_argument("refresh", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    matrix, bins = compare(args.frozen, args.refresh)
    print(dict(Counter((row["kind"], row["raw_status"]) for row in bins)))
    args.output.mkdir(parents=True, exist_ok=True)
    write(args.output / "PRODUCT_FUNCTIONAL_RAW.csv", matrix)
    write(args.output / "PRODUCT_BIN_INVENTORY.csv", bins)


if __name__ == "__main__":
    main()
