#!/usr/bin/env python3
"""Build the V1.9 DV refactor inventory (Phase 0).

Writes two CSV files under verification/inventory/:

* DV_FILE_INVENTORY.csv - one row per tracked path under verification/,
  with its live callers (Makefiles, filelists, runners, CI, AGENTS.md,
  UVM package includes) kept apart from documentation/evidence references.
* DV_TEST_INVENTORY.csv - one row per registered UVM test class, with the
  runners, inventories and testpoints that name it.

Every proposed_action is a rule-based proposal for review, never a deletion
approval. Run with --check to fail when a tracked verification path has no row or
its live callers or proposal changed; doc_ref_count is informational.
"""

import argparse
import csv
import io
import re
import subprocess
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "verification/inventory"
FILE_CSV = OUT_DIR / "DV_FILE_INVENTORY.csv"
TEST_CSV = OUT_DIR / "DV_TEST_INVENTORY.csv"

# Files whose text decides what runs. Anything else that mentions a path is
# documentation or frozen evidence.
LIVE_PATTERNS = (
    re.compile(r"(^|/)Makefile$"),
    re.compile(r"\.(f|py|sh|ps1|tcl|sv|svh|v|yml|yaml|c|h)$"),
    re.compile(r"^AGENTS\.md$"),
    re.compile(r"^docs/ai-native/commands\.md$"),
    re.compile(r"^\.gitignore$"),
    re.compile(r"\.tasks\.json$"),
)
# Documents that name a script as a supported command.
ENTRY_DOCS = re.compile(r"(README|RUN_REGRESSION|BLOCK_SIGNOFF)\.md$|^docs/ai-native/commands\.md$")
IGNORED_CALLERS = re.compile(r"^verification/inventory/|^docs/exec-plans/active/physical-migration-map\.json$")
GENERIC_NAMES = {"README.md", "Makefile", "BLOCK_SIGNOFF.md", "VECTOR_MANIFEST.md", "RUN_REGRESSION.md",
                 "__init__.py", "conftest.py"}
HISTORICAL = re.compile(r"(v13|v14|round\d+|r1[5-7]_|_r1[5-7]|legacy)", re.I)
EF2 = re.compile(r"ef2", re.I)

FILE_FIELDS = ["path", "area", "kind", "lines", "link_target", "historical_name", "ef2_specific",
               "live_callers", "live_caller_count", "doc_ref_count", "proposed_action", "reason"]
TEST_FIELDS = ["test_name", "base_class", "source_file", "verification_level", "control_mode",
               "sku", "runners", "base_inventory", "v18_testpoints", "v19_testpoints",
               "doc_ref_count", "status", "proposed_action"]


def git(*args):
    return subprocess.run(["git", *args], cwd=ROOT, check=True, capture_output=True, text=True).stdout


_BLOBS = {}


def load_index():
    """Read every staged text blob once, so uncommitted edits never change the inventory."""
    if _BLOBS:
        return _BLOBS
    entries = []
    for line in git("ls-files", "-s").splitlines():
        meta, path = line.split("\t", 1)
        mode, sha, _ = meta.split()
        entries.append((path, mode, sha))
    shas = "".join(f"{sha}\n" for _, _, sha in entries).encode()
    raw = subprocess.run(["git", "cat-file", "--batch"], cwd=ROOT, input=shas,
                         check=True, capture_output=True).stdout
    pos = 0
    for path, mode, _ in entries:
        header_end = raw.index(b"\n", pos)
        size = int(raw[pos:header_end].split()[2])
        body = raw[header_end + 1:header_end + 1 + size]
        pos = header_end + 1 + size + 1
        if b"\0" in body[:8192] or size > 8 << 20:
            continue
        _BLOBS[path] = (mode, body.decode(errors="replace"))
    return _BLOBS


def indexed(path):
    return load_index()[path][1]


def tracked(prefix):
    return [(path, mode == "120000") for path, (mode, _) in sorted(load_index().items())
            if path.startswith(prefix + "/") and not IGNORED_CALLERS.search(path)]


def area_of(path):
    parts = path.split("/")
    if len(parts) < 3:
        return parts[-1]
    if parts[1] == "uvm":
        return "uvm/" + parts[2] if len(parts) > 3 else "uvm"
    return parts[1]


def kind_of(path, link):
    if link:
        return "symlink"
    suffix = Path(path).suffix.lstrip(".")
    return suffix or "none"


def is_live(path):
    return any(p.search(path) for p in LIVE_PATTERNS)


def callers_of(needle, self_path):
    """Return (live, doc) caller lists of staged files containing needle."""
    live, doc = [], []
    for path, (_, text) in load_index().items():
        if path == self_path or IGNORED_CALLERS.search(path) or needle not in text:
            continue
        (live if is_live(path) else doc).append(path)
    return sorted(live), sorted(doc)


def propose(path, area, link, live, doc, historical, ef2):
    name = Path(path).name
    if link:
        if path.startswith("verification/uvm/sim/run_v18") or path.startswith("verification/uvm/sim/merge_v18"):
            return ("delete-candidate", "compat link to verification/regression; retarget callers first"
                    if live else "compat link with no live caller")
        return "keep", "navigation/compatibility link used by evidence paths"
    if area == "directed" and "/scripts/" in path and name.endswith(".ps1"):
        return ("retarget-then-delete" if live else "delete-candidate",
                "XSim shim duplicating the runner beside its testbench")
    if area == "regression":
        return "keep", "canonical regression entry point (rename in Phase 4)" if historical else \
            "canonical regression entry point"
    if area == "legacy":
        return ("archive-candidate", "historical runner still called by a Make target; retire the target first"
                if live else "historical runner with no live caller; Git history and tags keep it")
    if ef2:
        return ("review-ef2", "EF2 is experimental; archive only after its Make target/campaign is retired"
                if live else "EF2-only and no live caller")
    if area == "uvm/formal":
        return "move", "Phase 1 target verification/formal/ (reverse link keeps evidence paths)"
    if area == "uvm/refmodel":
        return "move", "Phase 1 target verification/refmodel/ (reverse link keeps evidence paths)"
    if not live and kind_of(path, link) in {"py", "sh", "ps1", "tcl"}:
        if any(ENTRY_DOCS.search(d) for d in doc):
            return "keep", "documented entry point (README/RUN_REGRESSION)"
        return "review-orphan", "script with no live caller or entry document; check before archiving"
    if historical and live:
        return "rename-candidate", "version/round name on a live file; rename with a compatibility path"
    return "keep", ""


def build_file_rows():
    rows = []
    for path, link in tracked("verification"):
        name = Path(path).name
        lines = "" if link else str(indexed(path).count("\n"))
        if name in GENERIC_NAMES or link:
            needle = path.split("/", 1)[1]  # path below verification/
        elif name.endswith(".py"):
            needle = Path(name).stem  # also matches "import <module>"
        else:
            needle = name
        live, doc = callers_of(needle, path)
        area = area_of(path)
        historical = bool(HISTORICAL.search(name))
        ef2 = bool(EF2.search(name))
        action, reason = propose(path, area, link, live, doc, historical, ef2)
        rows.append(dict(path=path, area=area, kind=kind_of(path, link), lines=lines,
                         link_target=indexed(path) if link else "",
                         historical_name=int(historical), ef2_specific=int(ef2),
                         live_callers=";".join(sorted(live)), live_caller_count=len(live),
                         doc_ref_count=len(doc), proposed_action=action, reason=reason))
    return rows


CLASS_RE = re.compile(r"^\s*class\s+(\w+)\s+extends\s+(\w+)", re.M)


def read_csv(path):
    full = ROOT / path
    return list(csv.DictReader(full.open())) if full.exists() else []


def build_test_rows():
    classes = {}
    for path, link in tracked("verification/uvm/tests"):
        if link or not path.endswith((".svh", ".sv")):
            continue
        text = indexed(path)
        for cls, base in CLASS_RE.findall(text):
            classes[cls] = (base, path)
    # Only classes that derive (directly or not) from uvm_test are tests.
    def is_test(cls, seen=()):
        base = classes.get(cls, (None,))[0]
        if base is None or cls in seen:
            return False
        return base == "uvm_test" or base in {"thermo5_sku_base_test"} or is_test(base, seen + (cls,))

    base_inv = defaultdict(set)
    for row in read_csv("verification/regression/TEST_INVENTORY.csv"):
        base_inv[row["test_class"]].add(f'{row["sku"]}/{row["mode"]}')
    v18_tp = defaultdict(set)
    for row in read_csv("docs/verification/v18-audit/DETAILED_TESTPOINT_MATRIX.csv"):
        for cls in re.findall(r"\w+_test\b", row.get("Test_Class", "")):
            v18_tp[cls].add(row["Testpoint_ID"])
    v19_tp = defaultdict(set)
    for row in read_csv("docs/verification/v19-sw/TESTPOINTS.csv"):
        for cls in re.findall(r"\w+_test\b", row.get("Stimulus", "") + " " + row.get("Class", "")):
            v19_tp[cls].add(row["Testpoint_ID"])

    rows = []
    for cls in sorted(classes):
        base, path = classes[cls]
        if not is_test(cls) and base != "uvm_test":
            continue
        live, doc = callers_of(cls, path)
        runners = sorted(p for p in live if not p.endswith((".svh", ".sv")))
        level = "checker-qualification" if "checker_unit" in path else (
            "block" if "/block/" in path else "ip")
        mode = "axi_lite" if "_axil_" in cls else ("parallel" if cls.startswith("thermo5_sku_") else "mixed")
        sku = "ef2-experimental" if "ef2" in cls else "ef1,mash11"
        registered = bool(runners or base_inv.get(cls) or v18_tp.get(cls) or v19_tp.get(cls))
        abstract = not registered and any(classes.get(c, ("",))[0] == cls for c in classes)
        if abstract:
            status, action = "base-class", "keep (shared base)"
        elif registered:
            status, action = "active", "keep"
        elif doc:
            status, action = "evidence-only", "review: not in a current runner; check closure VDB manifests"
        else:
            status, action = "unreferenced", "review: confirm before retiring"
        if "ef2" in cls and status == "active":
            action = "review-ef2"
        rows.append(dict(test_name=cls, base_class=base, source_file=path, verification_level=level,
                         control_mode=mode, sku=sku, runners=";".join(runners),
                         base_inventory=";".join(sorted(base_inv.get(cls, ()))),
                         v18_testpoints=";".join(sorted(v18_tp.get(cls, ()))),
                         v19_testpoints=";".join(sorted(v19_tp.get(cls, ()))),
                         doc_ref_count=len(doc), status=status, proposed_action=action))
    return rows


def render(rows, fields):
    buf = io.StringIO()
    writer = csv.DictWriter(buf, fieldnames=fields, lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    return buf.getvalue()


def structural(text):
    """Drop doc_ref_count, which moves with every document edit, before --check."""
    rows = list(csv.DictReader(io.StringIO(text)))
    return [{k: v for k, v in row.items() if k != "doc_ref_count"} for row in rows]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="fail if committed inventories are stale")
    args = parser.parse_args()
    outputs = {FILE_CSV: render(build_file_rows(), FILE_FIELDS),
               TEST_CSV: render(build_test_rows(), TEST_FIELDS)}
    if args.check:
        stale = [str(p.relative_to(ROOT)) for p, text in outputs.items()
                 if not p.exists() or structural(p.read_text()) != structural(text)]
        if stale:
            print("Stale DV inventory, rerun tools/dv/build_dv_inventory.py:", *stale, sep="\n  ")
            return 1
        print("DV inventory up to date")
        return 0
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for path, text in outputs.items():
        path.write_text(text)
        print(f"wrote {path.relative_to(ROOT)} ({text.count(chr(10)) - 1} rows)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
