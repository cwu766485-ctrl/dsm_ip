#!/usr/bin/env python3
"""Regenerate the generated sections of docs/ai-native/ from the git index.

Only tracked files are read, so local run outputs, caches and tool scratch
never leak into the maps. Hand-written text is kept: each document holds
blocks delimited by

    <!-- BEGIN GENERATED: name -->
    <!-- END GENERATED: name -->

and only those blocks are rewritten. docs/ai-native/inventory.json is
rewritten whole. Use --check to fail when any output is stale.
"""

import argparse
import ast
import csv
import json
import re
import subprocess
import sys
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DOCS = ROOT / "docs/ai-native"
GENERATOR = "tools/dv/build_ai_native_docs.py"
BLOCK = re.compile(r"(<!-- BEGIN GENERATED: (?P<name>[\w-]+) -->\n)(.*?)(<!-- END GENERATED: (?P=name) -->)", re.S)

TOP_LEVEL = {
    ".github": "CI workflows (DV syntax/compile checks, repository hygiene)",
    "asic": "ASIC flows: synthesis, STA, LEC, power, DFT, GLS and the V1.8 release package",
    "configs": "Product SKU configurations (EF1, MASH11)",
    "data": "Policy placeholder for small redistributable regression inputs",
    "docs": "Specifications, plans, evidence reports and this map",
    "dv": "Link to verification/ kept for recorded evidence paths",
    "filelists": "Canonical RTL source lists per SKU and target (ASIC, FPGA, backend)",
    "fpga": "ZU15EG board integration and FPGA support flows",
    "integration": "ASIC-top smoke test and RF serializer stub",
    "matlab": "Link to models/ kept for recorded evidence paths",
    "models": "MATLAB fixed-point and bit-true reference models and vector generators",
    "release": "Local V1.8 release tarball (ignored by Git)",
    "rtl": "Canonical synthesizable RTL",
    "runs": "Local run outputs (ignored by Git)",
    "sw": "V1.9 C reference driver and its host checks",
    "syn": "FPGA OOC synthesis/implementation scripts, constraints and cited reports",
    "tests": "Repository infrastructure tests (make v15-infrastructure)",
    "tools": "DV, hardware-evidence and EDA automation scripts",
    "verification": "DV platform: UVM, formal, directed, regression, inventory",
}

ROLES = (
    ("RTL / HDL source", lambda p: p.startswith("rtl/") and p.endswith((".sv", ".v", ".svh", ".vh"))),
    ("verification source", lambda p: p.startswith(("verification/", "asic/gls/tb/", "asic/gls/tests/", "integration/"))
        and not p.endswith(".md") and not p.startswith(("verification/inventory/",))),
    ("constraints / power intent", lambda p: p.endswith((".sdc", ".xdc", ".upf", ".cpf"))),
    ("build / EDA flow input", lambda p: p.startswith(("asic/", "syn/", "fpga/", "filelists/"))
        and p.endswith((".tcl", ".f", ".ps1", ".sh", ".py", ".mk")) or p.endswith("Makefile")),
    ("reference model", lambda p: p.startswith("models/")),
    ("software", lambda p: p.startswith("sw/")),
    ("tool / automation script", lambda p: p.startswith(("tools/", "tests/"))),
    ("project manifest", lambda p: p.startswith("configs/") or p.endswith((".yaml", ".yml"))),
    ("evidence and data", lambda p: p.startswith(("docs/evidence/", "docs/verification/data/", "asic/release/", "syn/out/"))
        or (p.startswith("docs/") and p.endswith((".json", ".csv", ".gz", ".el", ".svg")))),
    ("design / verification documentation", lambda p: p.endswith((".md", ".rst", ".txt")) or p.startswith("docs/")),
    ("project artifact", lambda p: True),
)


def tracked():
    out = subprocess.run(["git", "-C", str(ROOT), "ls-files", "-s"], capture_output=True, text=True, check=True).stdout
    files, links = [], []
    for line in out.splitlines():
        meta, path = line.split("\t", 1)
        (links if meta.startswith("120000") else files).append(path)
    return sorted(files), sorted(links)


def read(path):
    return (ROOT / path).read_text(encoding="utf-8", errors="ignore")


def hdl_modules(files):
    modules, text = {}, {}
    for p in files:
        if p.startswith("rtl/") and p.endswith((".sv", ".v")):
            src = re.sub(r"/\*.*?\*/", "", re.sub(r"//[^\n]*", "", read(p)), flags=re.S)
            text[p] = re.sub(r"\b(?:end)?module\b\s*\w*", " ", src)
            for name in re.findall(r"^\s*module\s+(\w+)", src, re.M):
                modules.setdefault(name, p)
    tops = []
    for name, path in modules.items():
        pat = re.compile(r"(?<![\w.])" + name + r"\s*(#\s*\(|\w+\s*\()")
        if not any(pat.search(src) for src in text.values()):
            tops.append(name)
    return dict(sorted(modules.items())), sorted(tops)


def skus(files):
    out = []
    for p in files:
        if p.startswith("configs/sku/") and p.endswith(".yaml"):
            t = read(p)
            get = lambda k: (re.search(rf"^{k}:\s*(.+)$", t, re.M) or [None, ""])[1].strip()
            out.append({"config": p, "sku": get("sku"), "architecture": get("architecture"),
                        "fpga_parallel_top": get("fpga_parallel_top"), "asic_top": get("asic_top"),
                        "filelists": get("filelists"), "clocks_mhz": get("clocks_mhz")})
    return out


def make_targets(files):
    out = {}
    for p in files:
        if p.endswith("Makefile") or p.endswith(".mk"):
            names = []
            for m in re.finditer(r"^([A-Za-z0-9][\w.\-]*(?:\s+[A-Za-z0-9][\w.\-]*)*)\s*:(?![=:])", read(p), re.M):
                for n in m.group(1).split():
                    if "$" not in n and n not in names:
                        names.append(n)
            out[p] = names
    return out


def ci_commands(files):
    out = defaultdict(list)
    for p in files:
        if p.startswith(".github/workflows/") and p.endswith((".yml", ".yaml")):
            lines = read(p).splitlines()
            i = 0
            while i < len(lines):
                m = re.match(r"^(\s*)(?:- )?run:\s*(.*)$", lines[i])
                if m:
                    indent, rest = len(m.group(1)), m.group(2).strip()
                    if rest and rest not in ("|", ">"):
                        out[p].append(rest)
                    else:
                        i += 1
                        while i < len(lines) and (not lines[i].strip() or len(lines[i]) - len(lines[i].lstrip()) > indent):
                            if lines[i].strip():
                                out[p].append(lines[i].strip())
                            i += 1
                        continue
                i += 1
    return dict(out)


def docstring(path):
    try:
        doc = ast.get_docstring(ast.parse(read(path)))
    except SyntaxError:
        return ""
    return (doc or "").strip().splitlines()[0] if doc else ""


def role_of(path):
    for name, rule in ROLES:
        if rule(path):
            return name
    return "project artifact"


def collect():
    files, links = tracked()
    modules, tops = hdl_modules(files)
    top_dirs = Counter(p.split("/", 1)[0] for p in files if "/" in p)
    roles = defaultdict(Counter)
    for p in files:
        parts = p.split("/")
        roles[role_of(p)]["/".join(parts[:2]) if len(parts) > 2 else parts[0]] += 1
    tests = []
    inv = ROOT / "verification/inventory/DV_TEST_INVENTORY.csv"
    if "verification/inventory/DV_TEST_INVENTORY.csv" in files:
        tests = list(csv.DictReader(inv.open()))
    return {
        "generator": GENERATOR,
        "source": "git index (tracked files only)",
        "file_count": len(files),
        "links": {p: (ROOT / p).readlink().as_posix() for p in links if (ROOT / p).is_symlink()},
        "top_directories": dict(sorted(top_dirs.items())),
        "top_files": sorted(p for p in files if "/" not in p),
        "skus": skus(files),
        "hdl_modules": modules,
        "probable_tops": tops,
        "regression_entry_points": {p: docstring(p) for p in files
                                    if p.startswith("verification/regression/") and p.endswith(".py")
                                    and not Path(p).name.startswith(("_", "thermo5_regression_lib"))},
        "uvm_tests": len(tests),
        "formal_harnesses": sorted(p for p in files if p.startswith("verification/formal/") and p.endswith(".sv")),
        "formal_runners": sorted(p for p in files if p.startswith("verification/formal/run_") and p.endswith((".py", ".tcl"))),
        "directed_testbenches": sorted(p for p in files if p.startswith("verification/directed/")
                                       and re.search(r"/tb_[\w]+\.s?v$", p)),
        "constraints": sorted(p for p in files if p.endswith((".sdc", ".xdc", ".upf", ".cpf"))),
        "filelists": sorted(p for p in files if p.startswith("filelists/") or p.endswith("_filelist.f")),
        "make_targets": make_targets(files),
        "ci_commands": ci_commands(files),
        "roles": {r: {"count": sum(c.values()), "directories": dict(sorted(c.items()))}
                  for r, c in sorted(roles.items())},
    }


def code(x):
    return f"`{x}`"


def repo_map(d):
    layout = ["| Path | Tracked files | Role |", "| --- | --- | --- |"]
    for name in sorted(set(d["top_directories"]) | {Path(p).name for p in d["links"] if "/" not in p}):
        if name in d["links"]:
            layout.append(f"| `{name}/` | link to `{d['links'][name]}/` | {TOP_LEVEL.get(name, '')} |")
        else:
            layout.append(f"| `{name}/` | {d['top_directories'][name]} | {TOP_LEVEL.get(name, '')} |")
    layout += ["", "Top-level files: " + ", ".join(code(p) for p in d["top_files"]) + "."]
    nested = sorted(p for p in d["links"] if "/" in p)
    if nested:
        layout += ["", "Links inside the tree: " + ", ".join(f"`{p}` -> `{d['links'][p]}`" for p in nested) + "."]
    by_dir = defaultdict(list)
    for name, path in d["hdl_modules"].items():
        by_dir[str(Path(path).parent)].append(name)
    hdl = [f"{len(d['hdl_modules'])} modules under `rtl/`; heuristic tops (defined, never instantiated "
           "in `rtl/`) are in the design index.", ""]
    for directory in sorted(by_dir):
        hdl.append(f"- `{directory}/`: " + ", ".join(code(n) for n in sorted(by_dir[directory])))
    roles = []
    for role, info in d["roles"].items():
        dirs = sorted(info["directories"].items(), key=lambda kv: (-kv[1], kv[0]))
        roles.append(f"- **{role}** ({info['count']}): " + ", ".join(f"`{k}` {v}" for k, v in dirs[:8])
                     + (", ..." if len(dirs) > 8 else ""))
    return {"layout": "\n".join(layout), "hdl": "\n".join(hdl), "roles": "\n".join(roles)}


def dv_index(d):
    design = ["| SKU | Config | Architecture | FPGA top | ASIC top | Filelists |", "| --- | --- | --- | --- | --- | --- |"]
    for s in d["skus"]:
        design.append(f"| {s['sku']} | `{s['config']}` | {s['architecture']} | `{s['fpga_parallel_top']}` | "
                      f"`{s['asic_top']}` | {s['filelists'].strip('{}')} |")
    design += ["", "Filelists: " + ", ".join(code(p) for p in d["filelists"]) + "."]
    verif = ["Regression entry points (`verification/regression/`):", ""]
    verif += [f"- `{p}`" + (f": {doc}" if doc else "") for p, doc in sorted(d["regression_entry_points"].items())]
    verif += ["", f"- UVM: {d['uvm_tests']} test classes in `verification/inventory/DV_TEST_INVENTORY.csv`; "
              "sources in `verification/uvm/sim/thermo5_sku_filelist.f`.",
              f"- Formal: {len(d['formal_harnesses'])} harness files and {len(d['formal_runners'])} runners "
              "under `verification/formal/`.",
              f"- Directed: {len(d['directed_testbenches'])} testbenches under `verification/directed/`.",
              "- Gate level: `asic/gls/` (testbench, tests, scripts).",
              "- Software: `sw/thermo5_driver/` (host checks and DPI-C regression via `make dv-sw`)."]
    flow = ["Constraints:", ""] + [f"- `{p}`" for p in d["constraints"]]
    flow += ["", "Flow scripts by area: " + ", ".join(
        f"`{k}` {v}" for k, v in sorted(d["roles"].get("build / EDA flow input", {}).get("directories", {}).items())) + "."]
    tops = ["Modules defined under `rtl/` and instantiated nowhere else in `rtl/`. The product tops come "
            "from the SKU table above; confirm others against the filelists before compiling.", ""]
    tops += ["- " + ", ".join(code(t) for t in d["probable_tops"])]
    return {"design": "\n".join(design), "verification": "\n".join(verif), "flow": "\n".join(flow), "tops": "\n".join(tops)}


def commands(d):
    lines = ["Targets parsed from each tracked Makefile. Descriptions come from its `help` text where present.", ""]
    for path, names in sorted(d["make_targets"].items()):
        lines.append(f"### `{path}`")
        lines.append("")
        desc = {}
        for m in re.finditer(r'@echo "\s*make ([\w.\-]+)[^"]*?\s{2,}([^"]+)"', read(path)):
            desc.setdefault(m.group(1), m.group(2).strip())
        for n in names:
            lines.append(f"- `{n}`" + (f": {desc[n]}" if n in desc else ""))
        lines.append("")
    ci = ["Commands run by the CI workflows, in order.", ""]
    for path, cmds in sorted(d["ci_commands"].items()):
        ci += [f"### `{path}`", "", "```", *cmds, "```", ""]
    return {"make": "\n".join(lines).rstrip(), "ci": "\n".join(ci).rstrip()}


def fill(path, blocks):
    text = path.read_text(encoding="utf-8")
    seen = set()

    def sub(m):
        seen.add(m.group("name"))
        return m.group(1) + blocks[m.group("name")].rstrip() + "\n" + m.group(4)
    new = BLOCK.sub(sub, text)
    missing = set(blocks) - seen
    if missing:
        sys.exit(f"{path}: missing generated blocks {sorted(missing)}")
    return new


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--check", action="store_true", help="fail if any output is stale; write nothing")
    args = ap.parse_args()
    data = collect()
    outputs = {
        DOCS / "inventory.json": json.dumps(data, indent=1, ensure_ascii=False) + "\n",
        DOCS / "repository-map.md": fill(DOCS / "repository-map.md", repo_map(data)),
        DOCS / "design-verification-index.md": fill(DOCS / "design-verification-index.md", dv_index(data)),
        DOCS / "commands.md": fill(DOCS / "commands.md", commands(data)),
    }
    stale = [p for p, text in outputs.items() if not p.exists() or p.read_text(encoding="utf-8") != text]
    if args.check:
        if stale:
            sys.exit("stale: " + ", ".join(str(p.relative_to(ROOT)) for p in stale)
                     + f"; run python3 {GENERATOR}")
        print("ai-native docs up to date")
        return
    for p in stale:
        p.write_text(outputs[p], encoding="utf-8")
        print("wrote", p.relative_to(ROOT))
    if not stale:
        print("ai-native docs up to date")


if __name__ == "__main__":
    main()
