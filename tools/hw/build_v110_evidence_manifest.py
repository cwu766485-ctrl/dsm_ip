#!/usr/bin/env python3
"""Build or check the V1.10 evidence manifest.

The manifest binds the current signoff status to exact bytes:

* frozen_inputs: tracked RTL, filelists, SKU manifests, constraints,
  reference parent and waivers. A change here needs new signoff evidence,
  so ``--check`` fails on any difference (run by ``make dv-check``).
* snapshot_sources: tracked testbench, GLS scripts and signoff documents
  as they stand at this freeze. Informational; ``--check`` reports drift
  but does not fail on it.
* superseded_manifests: entries of the older release and DV evidence
  manifests whose tracked files changed after those manifests were
  written, with the commits that changed them.
* private_evidence: SHA-256 of the tool outputs behind the 2026-12-11
  closure, the 2026-12-11 PrimeTime rerun and the V1.8 release package.
  The files stay under the git-ignored ``runs/`` and ``release/`` trees
  because they carry foundry library content;
  ``--check`` verifies each one that is present on this machine.

Usage: build_v110_evidence_manifest.py [--write | --check]
"""
from __future__ import annotations

import argparse
import fnmatch
import hashlib
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "docs/evidence/V110_EVIDENCE_MANIFEST.json"

FROZEN_INPUTS = [
    "rtl/*",
    "filelists/*",
    "configs/sku/*",
    "asic/constraints/*",
    "asic/integration/*",
    "docs/evidence/v18-cov100-closure/approved_el/*",
    "docs/verification/v18-audit/SPYGLASS_DISPOSITION_LEDGER.csv",
]

SNAPSHOT_SOURCES = [
    "verification/uvm/tb/*",
    "verification/uvm/env/*",
    "verification/uvm/agent/*",
    "verification/uvm/sim/thermo5_sku_filelist.f",
    "verification/regression/thermo5_regression_lib.py",
    "integration/tests/*",
    "asic/gls/*.py",
    "asic/gls/scripts/*",
    "asic/gls/tests/*",
    "asic/gls/tb/*",
    "asic/gls/config/*",
    "asic/dft/scan_sta.tcl",
    "docs/verification/v18-audit/OPEN_GATE_CLOSURE.md",
    "docs/verification/v110-review/STATUS_RECONCILIATION.md",
    "asic/release/signoff_summary/*",
    "asic/release/known_issues/*",
]

SUPERSEDED = [
    "asic/release/manifest/thermo5-v18-release-manifest.json",
    "docs/evidence/EVIDENCE_MANIFEST.json",
]

# Files that are edited as the project moves on; drift is expected.
LIVING = [
    "README.md", "CHANGELOG.md", "docs/UPDATE_LOG.md", "docs/VPLAN.md",
    "docs/SPEC.md", "docs/ai-native/*", "docs/exec-plans/active/*",
    "docs/evidence/PRODUCT_METRICS.*", "docs/evidence/RESUME_VERIFICATION.md",
    "asic/release/README.md",
]

# (group, purpose, produced for, glob patterns relative to the repository)
PRIVATE_EVIDENCE = [
    ("v18_release_package", "V1.8 academic release package; carries evidence/gls/ (8 VCDs and logs)",
     "c4033e0", ["release/thermo5-v1.8-academic.tar.gz", "release/thermo5-v1.8-academic.sha256"]),
    ("v18_sys06_spyglass", "V18-SYS-06 SpyGlass lint/CDC/RDC on the IP and parent tops",
     "3f1ccb4", ["runs/v18_sys06_sg2/*/*.rpt", "runs/v18_sys06_sg2/*/sg.log"]),
    ("v18_sys07_spyglass_parent", "V18-SYS-07 SpyGlass on the reference parent",
     "3f1ccb4", ["runs/v18_sys07_sg_parent/*/*.rpt", "runs/v18_sys07_sg_parent/*/sg.log"]),
    ("v18_sys07_parent_sim", "V18-SYS-07 reference-parent simulation, 16 seeds per SKU",
     "3f1ccb4", ["runs/v18_sys07_parent16_ef1/*.log", "runs/v18_sys07_parent16_mash11/*.log"]),
    ("v18_sys11_sdf", "V18-SYS-11 Pre-layout SDF export (PrimeTime write_sdf)",
     "3f1ccb4", ["runs/v18_r0_baseline.1TnnZu/sdf/*/*/candidate.sdf",
                 "runs/v18_r0_baseline.1TnnZu/sdf/*/*/inputs.json",
                 "runs/v18_r0_baseline.1TnnZu/sdf/*/*/pt.log"]),
    ("v18_sys11_gls", "V18-SYS-11 timed SDF GLS, EF1 and MASH11 Max/Min",
     "3f1ccb4", [f"{d}/{f}" for d in ("runs/v18_sdf_gls_ef1_max2/ef1",
                                      "runs/v18_sdf_gls_ef1_min/ef1",
                                      "runs/v18_sys11_gls2/mash11_max/mash11",
                                      "runs/v18_sys11_gls2/mash11_min/mash11")
                 for f in ("summary.json", "commands.json", "sdfAnnotateInfo",
                           "*/simulation.log", "*/boundary.vcd")]),
    ("v17_frozen_sta_ssg", "Frozen functional STA at ssg0p81vm40c (EF1 Round 1, MASH11 sized)",
     "c4033e0", ["runs/v17_qualification.1OqJl9/ef1/sta/functional/ssg0p81vm40c/timing_summary.txt",
                 "runs/v17_qualification.1OqJl9/ef1/sta/functional/ssg0p81vm40c/setup.rpt",
                 "runs/v17_qualification.1OqJl9/ef1/sta/functional/ssg0p81vm40c/mode.sdc",
                 "runs/v17_round2/mash11_sized/sta/functional/ssg0p81vm40c/timing_summary.txt",
                 "runs/v17_round2/mash11_sized/sta/functional/ssg0p81vm40c/setup.rpt",
                 "runs/v17_round2/mash11_sized/sta/functional/ssg0p81vm40c/violations.rpt",
                 "runs/v17_round2/mash11_sized/sta/functional/ssg0p81vm40c/mode.sdc",
                 "runs/v17_round2/mash11_sized/replay/scan.v"]),
    ("v110_f1_pt_rerun", "2026-12-11 PrimeTime rerun of the frozen MASH11 ssg setup (review F1)",
     "3c14d64", ["runs/v110_f1_pt_rerun/mash11_ssg/rerun.tcl",
                 "runs/v110_f1_pt_rerun/mash11_ssg/timing_summary.txt",
                 "runs/v110_f1_pt_rerun/mash11_ssg/setup.rpt",
                 "runs/v110_f1_pt_rerun/mash11_ssg/setup_violators.rpt",
                 "runs/v110_f1_pt_rerun/mash11_ssg/pt.log"]),
    ("v110_corner_sta", "Five-corner PrimeTime STA, 3 modes x 2 SKUs (review F4, R2-COV-01)",
     "phase-2 commit", [f"runs/v110_corner_sta/*/*/*/{f}" for f in
                        ("timing_summary.txt", "setup.rpt", "hold.rpt", "violations.rpt",
                         "global_timing.rpt", "check_timing.rpt", "analysis_coverage.rpt",
                         "mode.sdc", "sta.tcl", "pt.log", "untested_recrem.rpt")]
     + ["runs/v110_corner_sta/summary.json"]),
    ("v110_cdc_sta", "Bounded CDC crossing STA on the scan netlists (review F5, CDC-FIFO-01)",
     "phase-2 commit", [f"runs/v110_cdc_sta/bounded/*/*/{f}" for f in
                        ("crossings.tsv", "exceptions.rpt", "worst_axis_to_core.rpt",
                         "mode.sdc", "cdc.tcl", "pt.log")]
     + ["runs/v110_cdc_sta/bounded/summary.json"]),
    ("v110_sys06_ports", "SpyGlass lint/CDC/RDC on the IP top with the port-domain SGDC",
     "phase-2 commit", ["runs/v110_sys06_ports/*/*.rpt", "runs/v110_sys06_ports/*/sg.log"]),
    ("v110_lec", "Formality LEC, frozen RTL to the functional (pre-DFT) clock-gated netlists, "
                 "and the V1.7 clock-gated to scan proofs it chains to (R4-LEC-01)",
     "LEC commit", [f"runs/v110_lec/{s}_run/{s}/{f}" for s in ("ef1", "mash11")
                    for f in ("fm.log", "summary.txt", "reports/fm_status.rpt",
                              "reports/fm_unmatched.rpt", "reports/fm_failing.rpt",
                              "reports/fm_aborted.rpt", "reports/fm_black_boxes.rpt")]
     + ["runs/v110_lec/*_run/fm_dual_sku_summary.json",
        "runs/v17_qualification.1OqJl9/ef1/lec/lec/status.rpt",
        "runs/v17_qualification.1OqJl9/ef1/lec/lec/run.log",
        "runs/v17_round2/mash11_sized/lec/status.rpt",
        "runs/v17_round2/mash11_sized/lec/run.log",
        "runs/v16p1_cg/dc/*/netlist/thermo5_asic_*_cg_syn.v",
        "runs/v16p1_cg/dc/*/netlist/thermo5_asic_*_cg.svf"]),
    ("v110_gls", "Zero-delay and timed SDF GLS with the in-tool violation classifier",
     "phase-2 commit", [f"runs/v110_gls/{d}/*/*/{f}" for d in ("zero", "timed")
                        for f in ("summary.json", "commands.json", "sdfAnnotateInfo",
                                  "*/simulation.log", "*/boundary.vcd")]),
]

# Timing libraries are recorded by name only; their location is private.
LIBRARIES = {
    "tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db":
        "a4dea6a632cf0f65792a73d3a96f7e1c71b90e62c9aa05fb122dd1abae8f3771",
}


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


def git(*args: str) -> str:
    return subprocess.run(["git", *args], cwd=ROOT, check=True,
                          capture_output=True, text=True).stdout


def tracked(links: bool = False) -> list[str]:
    """Tracked regular files; with links, also symlinks that resolve to a file."""
    return [p for p in git("ls-files", "-z").split("\0")
            if p and (ROOT / p).is_file() and (links or not (ROOT / p).is_symlink())]


def select(files: list[str], patterns: list[str]) -> list[str]:
    def hit(path: str, pattern: str) -> bool:
        if pattern.endswith("/*"):
            return path.startswith(pattern[:-1])
        return fnmatch.fnmatchcase(path, pattern)
    return sorted(p for p in files if any(hit(p, pat) for pat in patterns))


def hashes(paths: list[str]) -> dict[str, str]:
    return {p: sha256(ROOT / p) for p in paths}


def superseded(files: set[str]) -> list[dict]:
    result = []
    for manifest in SUPERSEDED:
        written = git("log", "-1", "--format=%H", "--", manifest).strip()
        entries: dict[str, str] = {}

        def walk(node):
            if isinstance(node, dict):
                path, digest = node.get("path"), node.get("sha256")
                if isinstance(path, str) and isinstance(digest, str):
                    entries.setdefault(path, digest)
                for key, value in node.items():
                    if isinstance(key, str) and key in files and isinstance(value, str):
                        entries.setdefault(key, value)
                    walk(value)
            elif isinstance(node, list):
                for value in node:
                    walk(value)

        walk(json.loads((ROOT / manifest).read_text()))
        drift = []
        for path in sorted(entries):
            if path not in files or sha256(ROOT / path) == entries[path]:
                continue
            target = str((ROOT / path).resolve().relative_to(ROOT))
            commits = git("log", "--format=%h %ad %s", "--date=short",
                          f"{written}..HEAD", "--", target).splitlines()
            entry = {
                "path": path,
                **({"resolves_to": target} if target != path else {}),
                "recorded_sha256": entries[path],
                "current_sha256": sha256(ROOT / path),
                "class": "living" if select([path], LIVING) else "evidence_source",
                "changed_by": commits,
            }
            if not commits:
                entry["note"] = ("no commit since the manifest: the committed "
                                 "file already differed from the recorded hash")
            drift.append(entry)
        result.append({"manifest": manifest, "written_at_commit": written[:12],
                       "tracked_entries": sum(p in files for p in entries),
                       "drifted": drift})
    return result


def private() -> list[dict]:
    groups = []
    for name, purpose, revision, patterns in PRIVATE_EVIDENCE:
        found = []
        for pattern in patterns:
            found += [p for p in ROOT.glob(pattern) if p.is_file()]
        files = {str(p.relative_to(ROOT)): sha256(p) for p in sorted(set(found))}
        if not files:
            raise SystemExit(f"ERROR: no private evidence for {name}; run --write on the "
                             "machine that holds runs/")
        groups.append({"group": name, "purpose": purpose,
                       "source_revision": revision, "files": files})
    return groups


def build() -> dict:
    files = tracked()
    return {
        "schema": "thermo5-v110-evidence-manifest/1",
        "purpose": "Single evidence binding for the status in "
                   "docs/verification/v110-review/STATUS_RECONCILIATION.md",
        "frozen_inputs": hashes(select(files, FROZEN_INPUTS)),
        "snapshot_sources": hashes(select(files, SNAPSHOT_SOURCES)),
        "superseded_manifests": superseded(set(tracked(links=True))),
        "private_evidence": private(),
        "timing_libraries": LIBRARIES,
    }


def check() -> int:
    manifest = json.loads(OUT.read_text())
    files = tracked()
    errors = []
    frozen_now = select(files, FROZEN_INPUTS)
    recorded = manifest["frozen_inputs"]
    for path in sorted(set(frozen_now) | set(recorded)):
        if path not in recorded:
            errors.append(f"new frozen input not in manifest: {path}")
        elif path not in frozen_now:
            errors.append(f"frozen input removed: {path}")
        elif sha256(ROOT / path) != recorded[path]:
            errors.append(f"frozen input changed: {path}")
    snapshot_drift = [p for p, d in manifest["snapshot_sources"].items()
                      if not (ROOT / p).is_file() or sha256(ROOT / p) != d]
    present = verified = 0
    for group in manifest["private_evidence"]:
        for path, digest in group["files"].items():
            if (ROOT / path).is_file():
                present += 1
                if sha256(ROOT / path) == digest:
                    verified += 1
                else:
                    errors.append(f"private evidence changed: {path}")
    total = sum(len(g["files"]) for g in manifest["private_evidence"])
    for line in errors:
        print(f"ERROR: {line}")
    print(f"{'PASS' if not errors else 'FAIL'}: {len(recorded)} frozen inputs, "
          f"{len(manifest['snapshot_sources'])} snapshot sources "
          f"({len(snapshot_drift)} changed since the freeze), private evidence "
          f"{verified}/{total} verified ({total - present} not on this machine)")
    for path in snapshot_drift:
        print(f"  snapshot changed: {path}")
    return 1 if errors else 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--write", action="store_true")
    mode.add_argument("--check", action="store_true")
    args = parser.parse_args()
    if args.check:
        return check()
    OUT.write_text(json.dumps(build(), indent=1, sort_keys=False) + "\n")
    print(f"wrote {OUT.relative_to(ROOT)}")
    return check()


if __name__ == "__main__":
    sys.exit(main())
