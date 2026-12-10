#!/usr/bin/env python3
"""Intersect VC Formal FCA exclusion files and keep only common proofs.

Each input .el comes from one FCA run (for example, two different asynchronous
clock ratios). An exclusion entry survives only if every input file reports
the same entry for the same module checksum and instance. The output keeps the
VC_COV_UNR annotation and adds the source runs as a comment header.

Usage:
  dsm_v14_fca_el_intersect.py OUT.el IN1.el IN2.el [...]
"""
from __future__ import annotations

import sys
from pathlib import Path


def parse(path: Path) -> dict[tuple[str, str], list[str]]:
    """Return {(checksum, instance): [entry lines in order]}."""
    groups: dict[tuple[str, str], list[str]] = {}
    checksum = instance = None
    for raw in path.read_text().splitlines():
        line = raw.strip()
        if line.startswith("CHECKSUM:"):
            checksum, instance = line, None
        elif line.startswith("INSTANCE:") or line.startswith("MODULE:"):
            instance = line
            groups.setdefault((checksum, instance), [])
        elif line.startswith("ANNOTATION:") or line.startswith("//") or not line:
            continue
        elif checksum and instance:
            groups[(checksum, instance)].append(line)
    return groups


def main() -> int:
    if len(sys.argv) < 4:
        print(__doc__, file=sys.stderr)
        return 2
    out, inputs = Path(sys.argv[1]), [Path(p) for p in sys.argv[2:]]
    parsed = [parse(p) for p in inputs]
    lines = ["//==================================================",
             "// Intersection of VC Formal FCA VC_COV_UNR exclusions",
             *[f"// source: {p}" for p in inputs],
             "// An entry is kept only when every source run proved it uncoverable.",
             "//=================================================="]
    kept = 0
    for key in parsed[0]:
        common = [e for e in parsed[0][key] if all(e in other.get(key, ()) for other in parsed[1:])]
        if not common:
            continue
        lines += [key[0], key[1]]
        for entry in common:
            lines += ['ANNOTATION: "VC_COV_UNR"', entry]
            kept += 1
    out.write_text("\n".join(lines) + "\n")
    totals = [sum(len(v) for v in p.values()) for p in parsed]
    print(f"inputs={totals} kept={kept} -> {out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
