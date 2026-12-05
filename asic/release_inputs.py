#!/usr/bin/env python3
"""Resolve and verify the default ASIC implementation inputs."""

import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / "docs/asic/data/thermo5-v16p1-release-manifest.json"
GLS_MANIFEST = ROOT / "docs/asic/data/thermo5-v17-dft-lite-release-manifest.json"
ARCHIVE = ROOT / "runs/v16p1_cg"


def file_hash(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def resolve_inputs(sku: str) -> dict:
    manifest = json.loads(MANIFEST.read_text())
    if manifest["status"] != "APPROVED_FOR_DFT_HANDOFF":
        raise ValueError("The default ASIC release requires a DFT handoff approval.")
    return checked_paths(sku, manifest["default_inputs"][sku])


def checked_paths(sku: str, records: dict) -> dict:
    paths = {}
    for role, record in records.items():
        path = (ROOT / record["path"]).resolve()
        if file_hash(path) != record["sha256"]:
            raise ValueError(f"Frozen {sku} {role} checksum mismatch: {path}")
        paths[role] = path
    return paths


def resolve_gls_inputs(sku: str, *, allow_candidate: bool = False) -> dict:
    """Resolve the selected post-DFT V1.8 input set and verify its hashes."""
    manifest = json.loads(GLS_MANIFEST.read_text())
    handoff = manifest["v18_gls"]
    release_status = manifest["release_status"]
    ready = release_status == "DFT_LITE_COMPLETE" and handoff["status"] == "READY"
    candidate = release_status == "DFT_QUALIFICATION_COMPLETE_OPEN" and handoff["status"] == "CANDIDATE_ONLY"
    if not ready and not (candidate and allow_candidate):
        raise ValueError("V1.8 GLS requires a ready DFT Lite handoff. Use --allow-candidate for investigation.")
    records = handoff["default_inputs"][sku]
    if "netlist" not in records or records["netlist"] != manifest["skus"][sku]["inputs"]["post_dft_netlist"]:
        raise ValueError(f"GLS netlist does not match the selected post-DFT {sku} candidate")
    return checked_paths(sku, records)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sku", choices=["ef1", "mash11"], required=True)
    parser.add_argument("--stage", choices=["pre-dft", "gls"], default="pre-dft")
    parser.add_argument("--allow-candidate", action="store_true")
    args = parser.parse_args()
    if args.allow_candidate and args.stage != "gls":
        parser.error("--allow-candidate requires --stage gls")
    try:
        if args.stage == "gls":
            paths = resolve_gls_inputs(args.sku, allow_candidate=args.allow_candidate)
        else:
            paths = resolve_inputs(args.sku)
    except (OSError, ValueError, KeyError) as exc:
        parser.error(str(exc))
    print(json.dumps({role: str(path) for role, path in paths.items()}, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
