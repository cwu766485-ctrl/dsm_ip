#!/usr/bin/env python3
"""Recount unexpected diagnostics from manifest-bound Thermo5 simulator logs."""

import argparse
from collections import Counter
import csv
import hashlib
import json
import re
from pathlib import Path

from thermo5_regression_lib import CONFIG, ROOT


ALIGNMENT = "DSM frame_start was not aligned to a 56-sample boundary"
ERROR_LINE = re.compile(r"^\s*(?:Error|Fatal):[^\n]*", re.M)
ASSERTION = re.compile(r"^.*(?:\bAssertion\b[^\n]*\bfailed\b|\bstarted at\b[^\n]*\bfailed at\b)[^\n]*",
                       re.M | re.I)
GEARBOX_ASSERTION = '"rtl/datapath/gearbox/dsm_axis14_to_core8_cdc.sv"'
MISMATCH = re.compile(r"\[(?:BITTRUE|SOURCE_DATA|SOURCE_META|EXTRA_WORD|EXTRA_INPUT|MASH_PA_CODE)\]")


def load(path):
    return json.loads(path.read_text())


def audit(suite, sku, name, seed, path, digest, disposition, accepted):
    if not accepted:
        raise ValueError(f"Manifest records a failed qualification: {path}")
    data = path.read_bytes()
    if hashlib.sha256(data).hexdigest() != digest:
        raise ValueError(f"Simulation log digest differs from manifest: {path}")
    content = data.decode(errors="replace")
    aligned = content.count(ALIGNMENT)
    native = ERROR_LINE.findall(content)
    assertion_headers = ASSERTION.findall(content)
    expected_assertion = 0
    if disposition == "expected_alignment_assertion":
        if (aligned != 1 or len(native) != 1 or GEARBOX_ASSERTION not in native[0]
                or len(assertion_headers) != 1 or GEARBOX_ASSERTION not in assertion_headers[0]
                or "_ILLEGAL_FRAME_OBSERVED" not in content):
            raise ValueError(f"Expected alignment assertion not isolated: {path}")
        expected_assertion = 1
    elif aligned:
        raise ValueError(f"Unexpected alignment diagnostic: {path}")
    counts = {}
    for level in ("ERROR", "FATAL"):
        match = re.search(rf"^UVM_{level}\s*:\s*(\d+)\s*$", content, re.M)
        if not match:
            raise ValueError(f"Missing UVM severity summary: {path}")
        counts[level] = int(match[1])
    assertions = len(assertion_headers) - expected_assertion
    record = dict(suite=suite, sku=sku, test=name, seed=seed, disposition=disposition,
                  unexpected_errors=counts["ERROR"], unexpected_fatals=counts["FATAL"],
                  unexpected_native_errors=len(native)-expected_assertion,
                  unexpected_assertion_failures=assertions, mismatch_diagnostics=len(MISMATCH.findall(content)),
                  expected_assertion_failures=expected_assertion, log_sha256=digest,
                  log=str(path.relative_to(ROOT)))
    keys = ("unexpected_errors", "unexpected_fatals", "unexpected_native_errors",
            "unexpected_assertion_failures", "mismatch_diagnostics")
    if any(record[key] for key in keys):
        raise ValueError(f"Unexpected report in {path}: {record}")
    return record


def base_cases(root):
    for sku in CONFIG:
        for axil in (0, 1):
            scope = root / "final" / sku / "uvm" / f"axil_{axil}"
            for row in load(scope / "cases.json")["cases"]:
                prefix = "thermo5_sku_axil_" if axil else "thermo5_sku_"
                case = row["test"].removeprefix(prefix).removesuffix("_test")
                if row["expected_negative"]:
                    disposition = "expected_alignment_assertion"
                elif case in {"fifo_empty", "starvation"}:
                    disposition = "expected_underflow"
                elif case == "early_tlast":
                    disposition = "expected_tlast_protocol"
                else:
                    disposition = "legal"
                path = scope / "cases" / f'{case}_{row["seed"]}' / "sim.log"
                yield audit("base", sku, row["test"], row["seed"], path, row["log_sha256"],
                            disposition, row["status"] == "PASS")


def replay_cases(root):
    for folder in ("campaign", "dpd_all", "stateful_replay", "targeted_replay", "compatibility_exact"):
        data = load(root / folder / "results.json")
        for row in data if isinstance(data, list) else data["cases"]:
            sku, seed = row["sku"], row["seed"]
            disposition = "legal"
            if folder == "campaign":
                relative = Path(row["family"]) / sku / str(seed)
                if row["expected_negative"]:
                    disposition = "expected_underflow"
            elif folder == "compatibility_exact":
                relative = Path(sku) / row["scenario"]
            else:
                relative = Path(sku) / str(seed)
                if folder == "targeted_replay" and row["expected_negative"]:
                    disposition = "expected_alignment_assertion"
            path = root / folder / relative / "sim.log"
            yield audit(folder, sku, row.get("test", row.get("kind", folder)), seed, path,
                        row["log_sha256"], disposition, row.get("status") == "PASS" or
                        row.get("pass_result") is True)


def historical_cases(root):
    for row in load(root / "gate3/results.json"):
        path = root / "gate3" / row["sku"] / row["tier"] / str(row["seed"]) / "sim.log"
        yield audit("frozen_gate3", row["sku"], row["test"], row["seed"], path, row["log_sha256"],
                    "legal", row["status"] == "PASS")
    for row in load(root / "arithmetic/summary.json"):
        yield audit("frozen_arithmetic", row["configuration"].split("_", 1)[0], row["case"],
                    row["seed"], Path(row["log"]), row["log_sha256"], "legal", row["status"] == "PASS")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("consolidation_run", type=Path)
    parser.add_argument("frozen_gate3_run", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    current = args.consolidation_run.resolve()
    rows = [*base_cases(current), *replay_cases(current), *historical_cases(args.frozen_gate3_run.resolve())]
    if len(set(row["log"] for row in rows)) != len(rows):
        raise ValueError("Duplicate run log in zero-error audit")
    args.output.mkdir(parents=True, exist_ok=True)
    with (args.output / "ZERO_ERROR_AUDIT.csv").open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)
    counts = Counter((row["suite"], row["disposition"]) for row in rows)
    print(json.dumps({f"{suite}/{disposition}": count for (suite, disposition), count in counts.items()},
                     indent=2))


if __name__ == "__main__":
    main()
