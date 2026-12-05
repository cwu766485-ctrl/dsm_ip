#!/usr/bin/env python3
"""Resolve and verify the default ASIC implementation inputs."""

import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / "docs/asic/data/thermo5-v16p1-release-manifest.json"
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
    paths = {}
    for role, record in manifest["default_inputs"][sku].items():
        path = (ROOT / record["path"]).resolve()
        if file_hash(path) != record["sha256"]:
            raise ValueError(f"Frozen {sku} {role} checksum mismatch: {path}")
        paths[role] = path
    return paths


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sku", choices=["ef1", "mash11"], required=True)
    args = parser.parse_args()
    try:
        paths = resolve_inputs(args.sku)
    except (OSError, ValueError) as exc:
        parser.error(str(exc))
    print(json.dumps({role: str(path) for role, path in paths.items()}, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
