#!/usr/bin/env python3
"""Audit the frozen Thermo5 implementation, qualification and handoff files."""

import argparse
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from release_inputs import GLS_MANIFEST, ROOT, file_hash

DATA = GLS_MANIFEST.parent
MANIFESTS = (
    "thermo5-v15-round8-final-manifest.json",
    "thermo5-v15-final-handoff-manifest.json",
    "thermo5-v16-lec-power-manifest.json",
    "thermo5-v16p1-cg-manifest.json",
    "thermo5-v16p1-release-manifest.json",
    "thermo5-v17-dft-release-manifest.json",
    GLS_MANIFEST.name,
)
DEFAULT_HANDOFF = ROOT / "runs/v17_round2/v18_gls_handoff_final"


def selected_inputs(manifest, sku, handoff=None):
    records = manifest["v18_gls"]["default_inputs"][sku]
    qualification = manifest["skus"][sku]["inputs"]
    if (manifest["release_status"] != "DFT_QUALIFICATION_COMPLETE_OPEN"
            or records["netlist"] != qualification["post_dft_netlist"]):
        raise ValueError(f"{sku}: inconsistent DFT state or implementation")
    if records["tester_protocol"] != qualification["verified_tester_protocol"]:
        raise ValueError(f"{sku}: inconsistent tester protocol")
    if records["serial_patterns"] != manifest["skus"][sku]["atpg"]["artifacts"]["serial_validation.stil"]:
        raise ValueError(f"{sku}: inconsistent representative STIL")
    paths = {}
    for role, record in records.items():
        name = {"netlist": "scan.v", "tester_protocol": "scan_tester.spf",
                "serial_patterns": "round2_serial_validation.stil"}.get(role)
        if name is None:
            mode, corner, extension = role.split("_")
            sta = manifest["skus"][sku]["active_sta"][f"{mode}/{corner}"]
            if record not in sta.values():
                raise ValueError(f"{sku}: inconsistent {role} STA constraint")
            name = f"{mode}_{corner}.{extension}"
        path = handoff / sku / name if handoff else ROOT / record["path"]
        if file_hash(path) != record["sha256"]:
            raise ValueError(f"{sku}: incorrect hash for {role}: {path}")
        paths[role] = path
    return paths


def records_in(value):
    if isinstance(value, dict):
        if isinstance(value.get("path"), str) and isinstance(value.get("sha256"), str):
            yield value["path"], value["sha256"]
        for key, item in value.items():
            if "/" in key and isinstance(item, str) and re.fullmatch(r"[a-f0-9]{64}", item):
                yield key, item
            else:
                yield from records_in(item)
    elif isinstance(value, list):
        for item in value:
            yield from records_in(item)


def model_digest(manifest, cell_model):
    digest = file_hash(cell_model)
    if any(sku["atpg"]["cell_model_sha256"] != digest for sku in manifest["skus"].values()):
        raise ValueError("Cell model checksum does not match the frozen dual-SKU ATPG model")
    return digest


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cell-model", required=True, type=Path)
    parser.add_argument("--handoff", default=DEFAULT_HANDOFF, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()
    manifest = json.loads(GLS_MANIFEST.read_text())
    summary = {"cell_model_sha256": model_digest(manifest, args.cell_model), "manifests": {}, "handoff": {}}
    hashes = {}
    for name in MANIFESTS:
        source = DATA / name
        references = sorted(set(records_in(json.loads(source.read_text()))))
        audit = {"sha256": file_hash(source), "matched": 0, "missing": [], "mismatched": []}
        for label, expected in references:
            path = ROOT / label
            if not path.is_file():
                audit["missing"].append(label if not Path(label).is_absolute() else Path(label).name)
                continue
            if path not in hashes:
                hashes[path] = file_hash(path)
            if hashes[path] == expected:
                audit["matched"] += 1
            else:
                audit["mismatched"].append(label if not Path(label).is_absolute() else Path(label).name)
        summary["manifests"][name] = audit
    checksum_file = args.handoff / "SHA256SUMS"
    if file_hash(checksum_file) != manifest["v18_gls"]["package_checksums"]["sha256"]:
        raise ValueError("V1.7 handoff checksum list does not match the release manifest")
    for line in checksum_file.read_text().splitlines():
        digest, label = line.split(maxsplit=1)
        if file_hash(args.handoff / label) != digest:
            raise ValueError(f"Packaged artifact checksum mismatch: {label}")
    for sku, qualification in manifest["skus"].items():
        paths = selected_inputs(manifest, sku, args.handoff)
        native_spf = manifest["skus"][sku]["inputs"]["native_dc_protocol"]
        if file_hash(args.handoff / sku / "scan_native.spf") != native_spf["sha256"]:
            raise ValueError(f"{sku}: packaged native protocol mismatch")
        summary["handoff"][sku] = {
            "netlist_sha256": file_hash(paths["netlist"]),
            "bound_input_count": len(paths) + 1,
            "scan_inventory": qualification["scan_inventory"],
        }
    summary["handoff_checksum_entries"] = len(checksum_file.read_text().splitlines())
    summary["handoff_sdf_count"] = sum(
        ".sdf" in path.name.lower() for path in args.handoff.rglob("*") if path.is_file()
    )
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(summary, indent=2) + "\n")
    print(f"Verified both selected input sets, cell model, and {summary['handoff_checksum_entries']} handoff files.")
    for name, result in summary["manifests"].items():
        print(f"{name}: {result['matched']} matched, {len(result['missing'])} missing, "
              f"{len(result['mismatched'])} mismatched path/hash references")
    return int(any(result["mismatched"] or result["missing"] for result in summary["manifests"].values()))


if __name__ == "__main__":
    raise SystemExit(main())
