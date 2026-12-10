#!/usr/bin/env python3
"""Compare Round 11 Generic AFIFO Product Top against the E4.1 candidate."""
import csv
import json
import re
from collections import Counter
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
BEFORE = ROOT / "runs/thermo5_round11/product_e4_static_idle"
AFTER = ROOT / "runs/thermo5_round11/product_e4_1_clean_sgdc"
OUT = ROOT / "docs/verification"


def report_path(root, arch, filename):
    paths = list((root / f"{arch}_{'rdc_rdc_verify_struct' if filename == 'Ar_resetcross01.csv' else 'cdc_cdc_verify'}").rglob(filename))
    if len(paths) != 1:
        raise RuntimeError(f"expected one {filename} for {arch} in {root}, got {len(paths)}")
    return paths[0]


def csv_rows(path):
    lines = path.read_text(errors="replace").splitlines()
    start = next(i for i, line in enumerate(lines) if line.startswith("ID,"))
    return [
        {key: (value or "").strip() for key, value in row.items()}
        for row in csv.DictReader(lines[start:])
    ]


def key(row):
    return tuple(re.sub(r"\s+", " ", row.get(field, "")).strip() for field in (
        "SOURCE", "SOURCE_RESET", "SOURCE_CLOCK", "DESTINATION",
        "DESTINATION_RESET", "DESTINATION_CLOCKS", "REASON_CODE", "QUALIFIER",
    ))


def family(destination):
    value = destination.lower()
    checks = (
        ("u_memory_dpd", "DPD memory lanes"),
        ("u_dpd_to_interp_elastic", "DPD-to-interpolator elastic"),
        ("u_frame_gain", "Frame Gain"),
        ("u_cdc_to_frame_gain_fifo", "Frontend metadata FIFO"),
        ("u_generic_fifo", "Generic AFIFO / ingress gearbox"),
        ("u_async_fifo", "Generic AFIFO / ingress gearbox"),
        ("u_interp_to_dpd_elastic", "Interpolator-to-DPD elastic"),
        ("u_interp2_to_tid_fifo", "Interpolator-to-DSM FIFO"),
        (".u_backend", "DSM Backend"),
    )
    for needle, label in checks:
        if needle in value:
            return label
    return "Other"


def append_multiset_delta(arch, before, after):
    old_groups = {}
    new_groups = {}
    for row in before:
        old_groups.setdefault(key(row), []).append(row)
    for row in after:
        new_groups.setdefault(key(row), []).append(row)
    matrix = []
    for identity in sorted(set(old_groups) | set(new_groups)):
        old = sorted(old_groups.get(identity, []), key=lambda item: item.get("ID", ""))
        new = sorted(new_groups.get(identity, []), key=lambda item: item.get("ID", ""))
        for index in range(max(len(old), len(new))):
            before_row = old[index] if index < len(old) else {}
            after_row = new[index] if index < len(new) else {}
            disposition = "RETAINED" if before_row and after_row else (
                "REMOVED" if before_row else "NEW"
            )
            row = {
                "architecture": arch.upper(),
                "rule": "Ar_resetcross01",
                "disposition": disposition,
                "round11_native_id": before_row.get("ID", ""),
                "e4_1_native_id": after_row.get("ID", ""),
                "source": identity[0],
                "source_reset": identity[1],
                "source_clock": identity[2],
                "destination": identity[3],
                "destination_reset": identity[4],
                "destination_clocks": identity[5],
                "reason": identity[6],
                "qualifier": identity[7],
                "family": family(identity[3]),
                "status": "OPEN",
            }
            matrix.append(row)
    return matrix


def read_adv_summary(path):
    lines = path.read_text(errors="replace").splitlines()
    start = next(i for i, line in enumerate(lines) if line.strip().startswith("RuleName"))
    rows = []
    for line in lines[start + 1:]:
        stripped = line.strip()
        if stripped.startswith("Total") and "Passed" not in stripped:
            break
        fields = stripped.split()
        if len(fields) == 7 and fields[1].isdigit() and fields[2].isdigit():
            partial = fields[3].split("(", 1)[0]
            rows.append({
                "rule": fields[0],
                "passed": int(fields[1]),
                "failed": int(fields[2]),
                "partially_proved": int(partial),
                "not_analyzed": int(fields[4]),
                "others": int(fields[5]),
                "total": int(fields[6]),
            })
    return rows


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    matrix = []
    summaries = {}
    for arch in ("ef1", "mash"):
        before = [row for row in csv_rows(report_path(BEFORE, arch, "Ar_resetcross01.csv")) if row.get("SEVERITY") == "Error"]
        after = [row for row in csv_rows(report_path(AFTER, arch, "Ar_resetcross01.csv")) if row.get("SEVERITY") == "Error"]
        rows = append_multiset_delta(arch, before, after)
        matrix.extend(rows)
        counts = Counter(row["disposition"] for row in rows)
        family_delta = {}
        for disposition in ("REMOVED", "NEW", "RETAINED"):
            family_delta[disposition.lower()] = dict(Counter(row["family"] for row in rows if row["disposition"] == disposition))
        source_delta = Counter(
            "AFIFO reset request capture" if "u_async_fifo" in row["source"] and "reset_request_capture" in row["source"] else "other"
            for row in rows if row["disposition"] == "NEW"
        )
        cdc_adv_path = next((AFTER / f"{arch}_cdc_cdc_verify").rglob("adv_cdc.rpt"))
        adv = read_adv_summary(cdc_adv_path)
        summaries[arch.upper()] = {
            "round11_cdc_errors": 0,
            "e4_1_cdc_errors": 0,
            "e4_1_cdc_checks": adv,
            "round11_rdc_errors": len(before),
            "e4_1_rdc_errors": len(after),
            "removed_native_paths": counts["REMOVED"],
            "new_native_paths": counts["NEW"],
            "retained_native_paths": counts["RETAINED"],
            "new_path_source_classes": dict(source_delta),
            "destination_family_delta": family_delta,
            "path_status": "OPEN",
            "round11_report_root": str(BEFORE.relative_to(ROOT)),
            "e4_1_report_root": str(AFTER.relative_to(ROOT)),
        }

    csv_path = OUT / "thermo5-round11-afifo-e4_1-product-rdc-native-delta.csv"
    with csv_path.open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(matrix[0]))
        writer.writeheader()
        writer.writerows(matrix)
    json_path = OUT / "thermo5-round11-afifo-e4_1-product-rdc-native-delta.json"
    json_path.write_text(json.dumps({
        "schema": "thermo5-round11-afifo-e4_1-product-native-delta-v1",
        "baseline": "Round 11 DPD E4 Product Top, canonical Generic AFIFO, static-idle ECO",
        "candidate": "Round 11 DPD E4 Product Top plus Generic AFIFO E4.1",
        "fifo_candidate_is_product_integrated": "SpyGlass-only experiment; simulation/formal/PPA not run",
        "summaries": summaries,
        "paths": matrix,
    }, indent=2) + "\n")
    print(json.dumps(summaries, indent=2))


if __name__ == "__main__":
    main()
