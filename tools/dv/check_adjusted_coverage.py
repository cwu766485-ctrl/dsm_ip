#!/usr/bin/env python3
"""Gate 6: apply the approved V1.8 exclusion files in strict mode to two product runs.

For each of the four product scopes, merge the accepted case VDBs of the
78-case base run with `urg -excl_strict` and the approved exclusion file.
Strict mode must finish with exit 0, no errors and no warnings, so every
approved waiver still matches the elaboration. The adjusted report text of
the two runs must be identical after removing checkout roots.

The approved 100% adjusted result was measured on the expanded V1.8 merge;
this gate proves that the waivers still apply and that the refactor does
not change adjusted coverage on the regression it reruns.
"""

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
EL_DIR = ROOT / "docs/evidence/v18-cov100-closure/approved_el"
SCOPES = {("ef1", 0): "ef1_parallel", ("ef1", 1): "ef1_axi_lite",
          ("mash11", 0): "mash11_parallel", ("mash11", 1): "mash11_axi_lite"}
REPORTS = ("dashboard.txt", "hierarchy.txt", "modinfo.txt", "groups.txt", "asserts.txt")


def adjusted(run_root, sku, axil, urg, out):
    build = run_root / sku / "uvm" / f"axil_{axil}"
    stray = list((build / "simv.vdb/snps/coverage/db/testdata").glob("*"))
    if stray:
        # A run without -cm_dir writes into the design database and would be merged silently.
        raise SystemExit(f"stray test data in {build}/simv.vdb: {[p.name for p in stray]}")
    cases = json.loads((build / "cases.json").read_text())["cases"]
    vdbs = sorted(str(p) for p in (build / "cases").glob("*/case.vdb")
                  if any(p.parent.name == f"{c['test'].removeprefix('thermo5_sku_').removeprefix('axil_').removesuffix('_test')}_{c['seed']}"
                         and c["status"] == "PASS" for c in cases))
    el = EL_DIR / f"{SCOPES[(sku, axil)]}_approved.el"
    out.mkdir(parents=True, exist_ok=True)
    report = out / SCOPES[(sku, axil)]
    log = out / f"{SCOPES[(sku, axil)]}.log"
    command = [urg, "-full64", "-dir", str(build / "simv.vdb"), *vdbs, "-elfile", str(el),
               "-excl_strict", "-report", str(report), "-format", "text", "-log", str(log)]
    done = subprocess.run(command, capture_output=True, text=True, check=False)
    rc = done.returncode
    text = (log.read_text(errors="replace") if log.exists() else "") + done.stdout + done.stderr
    return dict(rc=rc, vdbs=len(vdbs), errors=len(re.findall(r"^Error-", text, re.M)),
                warnings=len(re.findall(r"^Warning-", text, re.M)), report=report)


def normalized(report):
    out = {}
    for name in REPORTS:
        path = report / name
        if path.exists():
            text = path.read_text(errors="replace")
            text = re.sub(r"/\S*?/(?=(verification|rtl|dv|runs)/)", "", text)
            text = re.sub(r"^(Date|User|Version|Command line).*$", "", text, flags=re.M)
            out[name] = text
    return out


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=Path, help="baseline run root holding <sku>/uvm/axil_<n>")
    parser.add_argument("after", type=Path, help="refactored run root")
    parser.add_argument("out", type=Path)
    parser.add_argument("--urg", default="urg")
    args = parser.parse_args()
    result, failures = {}, 0
    for (sku, axil), scope in SCOPES.items():
        a = adjusted(args.before.resolve(), sku, axil, args.urg, args.out.resolve() / "before")
        b = adjusted(args.after.resolve(), sku, axil, args.urg, args.out.resolve() / "after")
        equal = normalized(a["report"]) == normalized(b["report"])
        ok = all(x["rc"] == 0 and x["errors"] == 0 and x["warnings"] == 0 for x in (a, b)) and equal
        failures += not ok
        dash = (b["report"] / "dashboard.txt")
        score = dash.read_text().split("Total Coverage Summary", 1)[-1].strip().splitlines()[:2] if dash.exists() else []
        result[scope] = dict(before={k: v for k, v in a.items() if k != "report"},
                             after={k: v for k, v in b.items() if k != "report"},
                             adjusted_text_equal=equal, after_summary=score, status="PASS" if ok else "FAIL")
        print(f"{'PASS' if ok else 'FAIL'} {scope}: strict rc={a['rc']}/{b['rc']} "
              f"errors={a['errors']}/{b['errors']} warnings={a['warnings']}/{b['warnings']} equal={equal}")
    (args.out / "gate6.json").write_text(json.dumps(result, indent=2) + "\n")
    return int(failures > 0)


if __name__ == "__main__":
    sys.exit(main())
