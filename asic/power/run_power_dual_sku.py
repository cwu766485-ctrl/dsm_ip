#!/usr/bin/env python3
"""Run PrimePower activity-based power analysis for Thermo5 V1.6 dual SKUs."""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from release_inputs import ARCHIVE, MANIFEST, ROOT, file_hash, resolve_inputs
PWR_TCL = ROOT / "asic" / "power" / "run_pwr_thermo5_asic.tcl"
DEFAULT_SDC = ROOT / "asic" / "constraints" / "thermo5_asic_tx_top.sdc"

CORNER_DBS = {
    "tt0p9v25c": "tcbn28hpcplusbwp7t40p140tt0p9v25c.db",
    "ffg0p99v125c": "tcbn28hpcplusbwp7t40p140ffg0p99v125c.db",
    "ssg0p81v125c": "tcbn28hpcplusbwp7t40p140ssg0p81v125c.db",
}

DEFAULT_MATRIX = [
    ("active_256qam", "tt0p9v25c"),
    ("active_256qam", "ffg0p99v125c"),
    ("active_256qam", "ssg0p81v125c"),
    ("idle_muted", "tt0p9v25c"),
    ("idle_muted", "ffg0p99v125c"),
    ("vectorless", "tt0p9v25c"),
    ("vectorless", "ffg0p99v125c"),
]

BASELINE_DUTY_MATRIX = [
    ("duty_50", "tt0p9v25c"),
    ("duty_10", "tt0p9v25c"),
]

CG_MATRIX = [
    ("active_256qam", "tt0p9v25c"),
    ("duty_50", "tt0p9v25c"),
    ("duty_10", "tt0p9v25c"),
    ("idle_muted", "tt0p9v25c"),
    ("active_256qam", "ffg0p99v125c"),
    ("idle_muted", "ffg0p99v125c"),
]


def _to_mw(val_str: str, unit: str) -> float:
    val = float(val_str)
    u = unit.lower()
    if u == "w":
        return val * 1e3
    if u == "mw":
        return val
    if u == "uw":
        return val * 1e-3
    if u == "nw":
        return val * 1e-6
    if u == "pw":
        return val * 1e-9
    return val


def parse_power_summary(path: Path) -> dict:
    if not path.exists():
        return {}
    text = path.read_text()
    res: dict = {}
    # Match PrimePower / PT-PX summary lines:
    #   Net Switching Power  = 1.234e-02   ( 12.34%)
    #   Cell Internal Power  = ...
    #   Cell Leakage Power   = ...
    #   Total Power          = ...
    patterns = {
        "switching_mw": r"Net Switching Power\s*=\s*([0-9.eE+-]+)\s*(W|mW|uW|nW|pW)?",
        "internal_mw": r"Cell Internal Power\s*=\s*([0-9.eE+-]+)\s*(W|mW|uW|nW|pW)?",
        "leakage_mw": r"Cell Leakage Power\s*=\s*([0-9.eE+-]+)\s*(W|mW|uW|nW|pW)?",
        "total_mw": r"Total Power\s*=\s*([0-9.eE+-]+)\s*(W|mW|uW|nW|pW)?",
    }
    # Check global unit header if individual lines omit units (e.g. "Power Unit : 1W")
    unit_m = re.search(r"Power\s+Unit\s*:\s*1?\s*(W|mW|uW|nW|pW)", text, re.IGNORECASE)
    default_unit = unit_m.group(1) if unit_m else "W"
    for key, pat in patterns.items():
        m = re.search(pat, text)
        if m:
            unit = m.group(2) if m.group(2) else default_unit
            res[key] = round(_to_mw(m.group(1), unit), 4)
    return res


def parse_saif_log(log_path: Path) -> dict:
    if not log_path.exists():
        return {}
    text = log_path.read_text(errors="replace")
    res: dict = {}
    m_nets = re.search(r"Number of annotated nets\s*=\s*(\d+)\s*\(([0-9.]+%)\)", text)
    m_tot_nets = re.search(r"Total number of nets\s*=\s*(\d+)", text)
    m_cells = re.search(r"Number of fully annotated leaf cells\s*=\s*(\d+)\s*\(([0-9.]+%)\)", text)
    m_tot_cells = re.search(r"Total number of leaf cells\s*=\s*(\d+)", text)
    if m_tot_nets:
        res["total_nets"] = int(m_tot_nets.group(1))
    if m_nets:
        res["annotated_nets"] = int(m_nets.group(1))
        res["annotated_nets_pct"] = m_nets.group(2)
    if m_tot_cells:
        res["total_leaf_cells"] = int(m_tot_cells.group(1))
    if m_cells:
        res["annotated_leaf_cells"] = int(m_cells.group(1))
        res["annotated_leaf_cells_pct"] = m_cells.group(2)
    return res


def parse_switching_activity(path: Path, summary_path: Path | None = None) -> dict:
    res: dict = {}
    if path.exists():
        text = path.read_text()
        m_cov = re.search(r"thermo5_asic_tx_top\s+([0-9.]+)\s+(\d+)\s+(\d+)", text)
        if m_cov:
            res["coverage_pct"] = float(m_cov.group(1))
            res["nets_covered"] = int(m_cov.group(2))
            res["total_nets_counted"] = int(m_cov.group(3))
    if summary_path and summary_path.exists():
        stext = summary_path.read_text()
        for label in ("Primary Input", "Sequential", "Combinational", "Clock Gate"):
            m = re.search(
                rf"^{label}\s+(\d+)\(([^)]+)\)\s+(\d+)\(([^)]+)\)\s+(\d+)\(([^)]+)\).*?(\d+)\s*$",
                stext,
                re.MULTILINE,
            )
            if m:
                exact_n, map_n, builtin_n, tot = int(m.group(1)), int(m.group(3)), int(m.group(5)), int(m.group(7))
                key = label.lower().replace(" ", "_")
                res[key] = {
                    "total": tot,
                    "from_saif": exact_n + map_n + builtin_n,
                    "from_saif_pct": round(100.0 * (exact_n + map_n + builtin_n) / tot, 2) if tot else 0.0,
                }
    return res


def parse_hierarchy(path: Path) -> list[dict]:
    if not path.exists():
        return []
    rows = []
    for line in path.read_text().splitlines():
        # PrimePower indents each level by two spaces and prints the module in parentheses.
        if "(SNPS_CLOCK_GATE_" in line:
            continue
        m = re.match(
            r"^ {0,6}(\S+)(?:\s+\([^)]*\))?\s+([0-9.eE+-]+)\s+([0-9.eE+-]+)\s+"
            r"([0-9.eE+-]+)\s+([0-9.eE+-]+)\s+([0-9.]+)\s*$",
            line,
        )
        if m:
            rows.append({
                "instance": m.group(1),
                "internal_w": float(m.group(2)),
                "switching_w": float(m.group(3)),
                "leakage_w": float(m.group(4)),
                "total_w": float(m.group(5)),
                "pct": float(m.group(6)),
            })
    return rows[:25]


def main() -> int:
    parser = argparse.ArgumentParser(description="Run PrimePower dual-SKU analysis for Thermo5 V1.6 / V1.6.1")
    parser.add_argument("--skus", nargs="+", default=["ef1", "mash11"], choices=["ef1", "mash11"])
    parser.add_argument("--mode", default="cg", choices=["baseline", "baseline_duty", "cg"])
    parser.add_argument("--cg-dir", default=ARCHIVE, type=Path)
    parser.add_argument("--nldm-dir", default=os.environ.get("TSMC28_STD_NLDM", ""), type=Path)
    parser.add_argument("--activity-dir", default=None, type=Path)
    parser.add_argument("--out-dir", default=None, type=Path)
    parser.add_argument("--sdc", default=None, type=Path)
    parser.add_argument("--pwr-bin", default=os.environ.get("PT_SHELL", "pt_shell"))
    args = parser.parse_args()

    if args.mode == "cg":
        matrix = CG_MATRIX
    elif args.mode == "baseline_duty":
        matrix = BASELINE_DUTY_MATRIX
    else:
        matrix = DEFAULT_MATRIX

    if not args.nldm_dir or not args.nldm_dir.is_dir():
        print(f"ERROR: NLDM library directory not found: {args.nldm_dir}", file=sys.stderr)
        return 2

    pwr_bin = shutil.which(args.pwr_bin) or args.pwr_bin
    if args.out_dir is None:
        if args.mode in ("cg", "baseline_duty") and args.cg_dir.resolve() != ARCHIVE:
            args.out_dir = args.cg_dir / ("power" if args.mode == "cg" else "power_baseline_duty")
        else:
            (ROOT / "runs").mkdir(exist_ok=True)
            args.out_dir = Path(tempfile.mkdtemp(prefix="thermo5_power.", dir=ROOT / "runs"))
    args.out_dir.mkdir(parents=True, exist_ok=True)
    captures = {}
    if args.activity_dir is None:
        audit_path = json.loads(MANIFEST.read_text())["evidence"]["audit"]
        audit = json.loads((ROOT / audit_path).read_text())
        captures = audit["final_audit"]["power"]["capture_windows"]

    results = []
    overall_pass = True

    for sku in args.skus:
        sdc = args.sdc or DEFAULT_SDC
        if args.mode == "cg":
            netlist = args.cg_dir / "dc" / sku / "netlist" / f"thermo5_asic_{sku}_cg_syn.v"
            fm_map = args.cg_dir / "fm" / sku / "reports" / "fm_primepower_saif_map.tcl"
            if args.cg_dir.resolve() == ARCHIVE:
                try:
                    frozen = resolve_inputs(sku)
                except (OSError, ValueError) as exc:
                    parser.error(str(exc))
                netlist = frozen["netlist"]
                sdc = args.sdc or frozen["sdc"]
        else:
            netlist = ROOT / "runs" / "v15_r8_dc" / sku / "netlist" / f"thermo5_asic_{sku}_syn.v"
            fm_map = ROOT / "runs" / "v16_fm" / sku / "reports" / "fm_primepower_saif_map.tcl"
        if not netlist.exists():
            print(f"ERROR: Missing netlist: {netlist}", file=sys.stderr)
            return 2
        if not fm_map.is_file():
            print(f"ERROR: Missing Formality SAIF name map: {fm_map}", file=sys.stderr)
            return 2

        for scenario, corner in matrix:
            db_path = args.nldm_dir / CORNER_DBS[corner]
            if not db_path.exists():
                print(f"ERROR: Missing corner .db: {db_path}", file=sys.stderr)
                return 2

            run_dir = args.out_dir / sku / f"{scenario}_{corner}"
            run_dir.mkdir(parents=True, exist_ok=True)
            env = os.environ.copy()
            env.pop("DSM_PWR_SAIF", None)
            env.pop("DSM_PWR_NAME_MAP", None)
            env.update({
                "DSM_PWR_SKU": sku,
                "DSM_PWR_SCENARIO": scenario,
                "DSM_PWR_CORNER": corner,
                "DSM_PWR_NETLIST": str(netlist.resolve()),
                "DSM_PWR_SDC": str(sdc.resolve()),
                "DSM_PWR_LIB_DB": str(db_path.resolve()),
                "DSM_PWR_RUN_DIR": str(run_dir.resolve()),
            })
            if scenario != "vectorless":
                if args.activity_dir is None:
                    capture = captures[sku][scenario]
                    saif_path = ROOT / capture["saif"]
                    if not saif_path.is_file() or file_hash(saif_path) != capture["saif_sha256"]:
                        parser.error(f"missing or modified audited SAIF: {saif_path}")
                else:
                    saif_path = args.activity_dir / sku / f"{sku}_{scenario}.saif"
                if not saif_path.exists():
                    print(f"ERROR: Missing SAIF file: {saif_path}", file=sys.stderr)
                    return 2
                env["DSM_PWR_SAIF"] = str(saif_path.resolve())
                env["DSM_PWR_NAME_MAP"] = str(fm_map.resolve())

            log_path = run_dir / "pwr.log"
            print(f"[{sku}] Running PrimePower: {scenario} @ {corner} ...", flush=True)
            with log_path.open("w") as log_f:
                proc = subprocess.run(
                    [pwr_bin, "-f", str(PWR_TCL)],
                    cwd=run_dir,
                    env=env,
                    stdin=subprocess.DEVNULL,
                    stdout=log_f,
                    stderr=subprocess.STDOUT,
                )

            power = parse_power_summary(run_dir / "power_summary.rpt")
            saif_stats = parse_switching_activity(
                run_dir / "switching_activity.rpt",
                run_dir / "switching_activity_summary.rpt",
            )
            saif_stats.update(parse_saif_log(log_path))
            hier = parse_hierarchy(run_dir / "power_hierarchy.rpt")
            activity_ok = scenario == "vectorless" or all(
                saif_stats.get(group, {}).get("from_saif", 0) > 0
                for group in ("primary_input", "sequential")
            )
            completed = f"THERMO5_V16_POWER_COMPLETE SKU={sku} SCENARIO={scenario} CORNER={corner}"
            ok = (
                proc.returncode == 0 and "total_mw" in power and activity_ok
                and completed in log_path.read_text(errors="replace")
            )
            if not ok:
                overall_pass = False

            entry = {
                "sku": sku,
                "scenario": scenario,
                "corner": corner,
                "status": "PASS" if ok else "FAIL",
                "rc": proc.returncode,
                **power,
                "switching_activity": saif_stats,
                "hierarchy": hier,
            }
            results.append(entry)
            print(
                f"  -> {sku}/{scenario}/{corner}: total={power.get('total_mw', 'NA')} mW "
                f"(int={power.get('internal_mw', 'NA')}, sw={power.get('switching_mw', 'NA')}, "
                f"leak={power.get('leakage_mw', 'NA')}) [{'PASS' if ok else 'FAIL'}]",
                flush=True,
            )

    if args.mode == "cg":
        out_json = args.out_dir / "power_cg_summary.json"
    elif args.mode == "baseline_duty":
        out_json = args.out_dir / "power_baseline_duty_summary.json"
    else:
        out_json = args.out_dir.parent / "power_dual_sku_summary.json"
    out_json.write_text(json.dumps({
        "overall": "PASS" if overall_pass else "FAIL",
        "runs": results,
    }, indent=2) + "\n")
    print(f"Power summary written to {out_json}")
    return 0 if overall_pass else 1


if __name__ == "__main__":
    raise SystemExit(main())
