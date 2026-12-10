#!/usr/bin/env python3
"""Build Round 11 native Product Top RDC closure matrices from SpyGlass CSVs."""
import argparse
import csv
import json
import re
from collections import Counter
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]


def read_errors(path):
    with path.open(newline="", errors="replace") as stream:
        records = csv.DictReader(
            line for line in stream
            if line.strip() and not line.lstrip().startswith("#")
        )
        return [
            {key: (value or "").strip() for key, value in row.items()}
            for row in records
            if row.get("SEVERITY", "").strip() == "Error"
        ]


def normalized(value):
    return re.sub(r"\s+", " ", value or "").strip()


def identity(row):
    return tuple(normalized(row.get(field, "")) for field in (
        "SOURCE", "DESTINATION", "REASON_CODE", "QUALIFIER"
    ))


def destination_family(path):
    dest = path.lower()
    if "u_memory_dpd" in dest or "g_memory_dpd" in dest:
        return "DPD memory lanes"
    if "u_dpd_to_interp_elastic" in dest:
        return "DPD-to-interpolator elastic"
    if "u_frame_gain" in dest:
        return "Frame Gain"
    if "u_cdc_to_frame_gain_fifo" in dest:
        return "Frontend metadata FIFO"
    if "u_generic_fifo" in dest or "u_async_fifo" in dest:
        return "Generic AFIFO / ingress gearbox"
    if "u_interp_to_dpd_elastic" in dest:
        return "Interpolator-to-DPD elastic"
    if "u_interp2_to_tid_fifo" in dest:
        return "Interpolator-to-DSM FIFO"
    if ".u_backend" in dest:
        return "DSM Backend"
    return "Other"


def get_report(root, arch):
    matches = [
        path for path in root.rglob("Ar_resetcross01.csv")
        if arch in str(path).lower()
    ]
    if len(matches) != 1:
        raise RuntimeError("expected one {} Ar_resetcross01.csv under {}, got {}".format(
            arch, root, len(matches)
        ))
    return matches[0]


def compare(arch, before_path, after_path):
    before = read_errors(before_path)
    after = read_errors(after_path)
    before_groups = {}
    after_groups = {}
    for row in before:
        before_groups.setdefault(identity(row), []).append(row)
    for row in after:
        after_groups.setdefault(identity(row), []).append(row)

    rows = []
    for key in sorted(set(before_groups) | set(after_groups)):
        old = before_groups.get(key, [])
        new = after_groups.get(key, [])
        for index in range(max(len(old), len(new))):
            old_row = old[index] if index < len(old) else {}
            new_row = new[index] if index < len(new) else {}
            status = "RETAINED" if old_row and new_row else (
                "REMOVED" if old_row else "NEW"
            )
            rows.append({
                "architecture": arch.upper(),
                "rule": "Ar_resetcross01",
                "status": status,
                "round9_native_id": old_row.get("ID", ""),
                "round11_native_id": new_row.get("ID", ""),
                "source": key[0],
                "source_reset": old_row.get("SOURCE_RESET") or new_row.get("SOURCE_RESET", ""),
                "source_clock": old_row.get("SOURCE_CLOCK") or new_row.get("SOURCE_CLOCK", ""),
                "destination": key[1],
                "destination_reset": old_row.get("DESTINATION_RESET") or new_row.get("DESTINATION_RESET", ""),
                "destination_clocks": old_row.get("DESTINATION_CLOCKS") or new_row.get("DESTINATION_CLOCKS", ""),
                "sync": old_row.get("SYNC") or new_row.get("SYNC", ""),
                "reason": key[2],
                "qualifier": key[3],
                "round9_severity": old_row.get("SEVERITY", ""),
                "round11_severity": new_row.get("SEVERITY", ""),
            })
    return before, after, rows


def write_csv(path, rows):
    if not rows:
        path.write_text("\n")
        return
    with path.open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--r9-root", type=Path,
        default=ROOT.parent / "dsm_ip_cdc_rdc" / "runs/linux_cdc_rdc_round9/asic_spyglass",
    )
    parser.add_argument(
        "--round11-root", type=Path,
        default=ROOT / "runs/thermo5_round11/product_e4_static_idle",
    )
    parser.add_argument(
        "--output-dir", type=Path,
        default=ROOT / "docs/verification",
    )
    args = parser.parse_args()
    args.output_dir.mkdir(parents=True, exist_ok=True)

    matrix = []
    summaries = {}
    root_delta = []
    for arch in ("ef1", "mash"):
        baseline_path = get_report(args.r9_root, arch)
        current_path = get_report(args.round11_root, arch)
        baseline, current, rows = compare(arch, baseline_path, current_path)
        matrix.extend(rows)
        summaries[arch] = {
            "round9_errors": len(baseline),
            "round11_errors": len(current),
            "removed_native_paths": sum(row["status"] == "REMOVED" for row in rows),
            "new_native_paths": sum(row["status"] == "NEW" for row in rows),
            "retained_native_paths": sum(row["status"] == "RETAINED" for row in rows),
            "round9_report": str(baseline_path),
            "round11_report": str(current_path.relative_to(ROOT)),
        }

        # Isolate DPD E4 by comparing Round 9 to the initial E4 run, before
        # the separate compile-time runtime_idle CDC ECO.
        e4_path = get_report(ROOT / "runs/thermo5_round11/product_e4_initial", arch)
        e4_rows = read_errors(e4_path)
        before_counts = Counter(destination_family(row.get("DESTINATION", "")) for row in baseline)
        after_counts = Counter(destination_family(row.get("DESTINATION", "")) for row in e4_rows)
        for family in sorted(set(before_counts) | set(after_counts)):
            before_count = before_counts[family]
            after_count = after_counts[family]
            root_delta.append({
                "architecture": arch.upper(),
                "destination_family": family,
                "round9_errors": before_count,
                "round11_dpd_e4_errors_before_idle_eco": after_count,
                "delta": after_count - before_count,
                "remaining_status": "OPEN" if after_count else "NO_NATIVE_ERROR_ROWS",
            })

    matrix_path = args.output_dir / "thermo5-round11-product-rdc-native-closure.csv"
    write_csv(matrix_path, matrix)
    closure = {
        "schema": "thermo5-round11-native-path-closure-v1",
        "baseline": "Round 9 ASIC Generic AFIFO Product Top",
        "candidate": "Round 11 Product Top with DPD E4; canonical Generic AFIFO retained",
        "summaries": summaries,
        "paths": matrix,
    }
    (args.output_dir / "thermo5-round11-product-rdc-native-closure.json").write_text(
        json.dumps(closure, indent=2) + "\n"
    )
    write_csv(args.output_dir / "thermo5-round11-product-root-cause-delta.csv", root_delta)
    print(json.dumps({"summaries": summaries, "root_cause_delta": root_delta}, indent=2))


if __name__ == "__main__":
    main()
