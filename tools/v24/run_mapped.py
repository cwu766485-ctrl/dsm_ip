#!/usr/bin/env python3
"""Pair fresh G8 maps and compare matched, oracle-checked V2.4 activity."""

import argparse
import csv
import json
import os
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / "tools/v21"), str(ROOT / "tools/v22")]

from run import digest, execute
from summarize_comparison import WINDOW_FIELDS, percentage_change, read_design, read_power

TOP = "tb_thermo5_asic_power"
VARIANT = "G8"
TT = "tt0p9v25c"
MARKER = "THERMO5_V16_POWER_COMPLETE"


def check_digests(directory, artifacts):
    for name, expected in artifacts.items():
        if digest(directory / name) != expected:
            raise ValueError(f"Artifact hash mismatch: {directory / name}")


def activity(run, workload_root, scenes, layout_lib):
    mapped = run / "synthesis/top/G8"
    check_digests(mapped, json.loads((mapped / "products.json").read_text()))
    top_cell = (mapped / "top.txt").read_text().strip()
    netlist = mapped / "netlist/design.v"
    bench = ROOT / "asic/power/tb_thermo5_asic_power.sv"
    scratch = run / "activity_gate/G8"
    scratch.mkdir(parents=True)
    model = next(layout_lib.rglob("tcbn28hpcplusbwp7t40p140.v"))
    db = next(layout_lib.rglob(f"tcbn28hpcplusbwp7t40p140{TT}.db"))
    execute([
        "vcs", "-full64", "-sverilog", "-kdb", "-debug_access+all",
        "+delay_mode_zero", "+notimingcheck", "+define+THERMO5_POWER_EXACT_CLOCK",
        f"+define+THERMO5_POWER_MAPPED_TOP={top_cell}", model, netlist,
        ROOT / "integration/rf_stub/thermo5_rf_serializer_model.sv", bench,
        "-top", TOP, f"-Mdir={scratch / 'csrc'}", "-o", scratch / "simv",
    ], scratch, scratch / "build.log")
    for name, scene in scenes.items():
        vectors = workload_root / name
        check_digests(vectors, scene["artifacts"])
        fsdb = scratch / f"{name}.fsdb"
        saif = scratch / f"{name}.saif"
        log = scratch / f"{name}.log"
        args = [
            f"+WORDS={scene['words']}", f"+VECTORS={vectors}", "+CAPTURE_LEAD=64",
            f"+COEFFICIENTS={vectors / 'coefficients.mem'}", f"+FSDB_OUT={fsdb}",
        ]
        if scene["second_commit_beat"] is not None:
            args.append(f"+SECOND_COMMIT_BEAT={scene['second_commit_beat']}")
        execute([scratch / "simv", *args], scratch, log)
        text = log.read_text()
        if not re.search(r"^THERMO5_ASIC_PAYLOAD_PASS ", text, re.M) or re.search(r"^Fatal:|^Error:", text, re.M):
            raise RuntimeError(f"Mapped output oracle failed: {log}")
        if scene["second_commit_beat"] is not None and "V24_CFG_APPLIED epoch=1" not in text:
            raise RuntimeError(f"Mapped commit acknowledgment missing: {log}")
        start, stop = (
            re.search(rf"^THERMO5_ASIC_ACTIVITY_{edge} .*time=(\d+) checked=(\d+)", text, re.M)
            for edge in ("START", "STOP")
        )
        if start is None or stop is None:
            raise ValueError(f"Missing mapped activity window in {log}")
        begin, end = int(start[1]), int(stop[1])
        words = int(stop[2]) - int(start[2])
        if end <= begin or words != scene["words"] - 80:
            raise ValueError(f"Unexpected mapped payload window in {log}")
        execute([
            "fsdb2saif", fsdb, "-bt", f"{begin}fs", "-et", f"{end}fs",
            "-o", saif, "-logdir", scratch / f"{name}.convert_workspace",
        ], scratch, scratch / f"{name}.convert.log")
        with saif.open() as stream:
            if not any(f"(DURATION {end - begin})" in next(stream, "") for _ in range(30)):
                raise ValueError(f"SAIF observation window mismatch: {saif}")
        report = run / "power/top/G8" / name
        report.mkdir(parents=True)
        window = {
            "scene": name, "start_fs": begin, "stop_fs": end, "duration_fs": end-begin,
            "payload_words": words, "vector_sha256": scene["artifacts"],
            "netlist_sha256": digest(netlist), "sdc_sha256": digest(mapped / "netlist/design.sdc"),
            "saif_sha256": digest(saif), "tcl_sha256": digest(ROOT / "asic/v21/power_top.tcl"),
            "lib_sha256": digest(db), "bench_sha256": digest(bench),
        }
        (report / "window.json").write_text(json.dumps(window, indent=2) + "\n")
        os.environ.update(
            V21_PWR_TOP=top_cell, DSM_PWR_SKU="ef1", DSM_PWR_CORNER=TT, DSM_PWR_NAME_MAP="",
            DSM_PWR_NETLIST=str(netlist), DSM_PWR_SDC=str(mapped / "netlist/design.sdc"),
            DSM_PWR_LIB_DB=str(db), DSM_PWR_SAIF=str(saif), DSM_PWR_SCENARIO=name,
            DSM_PWR_RUN_DIR=str(report),
        )
        execute(["pt_shell", "-f", ROOT / "asic/v21/power_top.tcl"], report, report / "pt.log")
        if MARKER not in (report / "pt.log").read_text():
            raise RuntimeError(f"Incomplete activity-based power analysis: {report}")
        # SAIF is the analysis input. The transient FSDB is much larger.
        fsdb.unlink()
        print(f"{run.name} {name} mapped power complete", flush=True)


def compare(out, masks, scenes):
    baseline = out / "mode0"
    baseline_design = read_design(baseline)
    designs = {"mode0": baseline_design}
    signature = json.loads((baseline / "synthesis/top/G8/source_manifest.json").read_text())
    if signature.pop("DPD_ACTIVE_POWER") != 0 or signature["DPD_IDLE_HOLD"] != 1:
        raise ValueError("The baseline must explicitly enable only V2.2 idle hold")
    rows = []
    for mask in masks:
        if mask == 0:
            continue
        candidate = out / f"mode{mask}"
        config = json.loads((candidate / "synthesis/top/G8/source_manifest.json").read_text())
        if config.pop("DPD_ACTIVE_POWER") != mask or config != signature:
            raise ValueError(f"Paired map inputs differ in mode {mask}")
        design = read_design(candidate)
        design["area_delta_pct"] = percentage_change(design["area_um2"], baseline_design["area_um2"])
        design["front_end_limits_met"] = (
            design["lec_pass"] and design["area_delta_pct"] <= 2
            and min(design["setup_ns"], design["hold_ns"]) >= 0
            and all(
                entry["constraint_violations"] <= baseline_design["timing_by_corner"][corner]["constraint_violations"]
                for corner, entry in design["timing_by_corner"].items()
            )
        )
        designs[candidate.name] = design
        for scene in scenes:
            baseline_window, a = read_power(baseline, scene)
            candidate_window, b = read_power(candidate, scene)
            aligned = WINDOW_FIELDS + ("tcl_sha256", "lib_sha256", "bench_sha256")
            if any(baseline_window[key] != candidate_window[key] for key in aligned):
                raise ValueError(f"Activity inputs or windows differ: mode={mask}, scene={scene}")
            for record in (a, b):
                if record["net_annotation_pct"] != 100 or record["leaf_annotation_pct"] < 99.9:
                    raise ValueError(f"Incomplete activity annotation: mode={mask}, scene={scene}")
            rows.append({
                "mode": mask, "scene": scene, "words": baseline_window["payload_words"],
                "duration_fs": baseline_window["duration_fs"],
                **{f"baseline_{key}": value for key, value in a.items()},
                **{f"candidate_{key}": value for key, value in b.items()},
                "top_delta_pct": percentage_change(b["top_mw"], a["top_mw"]),
                "dpd_delta_pct": percentage_change(b["dpd_mw"], a["dpd_mw"]),
                "energy_delta_pct": percentage_change(b["top_energy_pj_position"], a["top_energy_pj_position"]),
            })
    (out / "design_comparison.json").write_text(json.dumps(designs, indent=2) + "\n")
    if rows:
        with (out / "power_comparison.csv").open("w", newline="") as stream:
            writer = csv.DictWriter(stream, fieldnames=rows[0].keys())
            writer.writeheader()
            writer.writerows(rows)


def main(out, workloads, masks):
    out.mkdir()
    scenes = json.loads((workloads / "workloads.json").read_text())["workloads"]
    for mask in masks:
        run = out / f"mode{mask}"
        run.mkdir()
        os.environ.update(V22_DPD_IDLE_HOLD="1", V24_DPD_ACTIVE_POWER=str(mask))
        for stage in ("synth", "sta_project", "lec"):
            execute(
                [sys.executable, ROOT / "asic/v21/flow.py", stage, run, "top", VARIANT],
                ROOT, run / f"{stage}_driver.log",
            )
        activity(run, workloads, scenes, Path(os.environ.get("V21_PDK_ROOT", Path.home() / "pdk/TSMC28/standard_cell_rvt")))
    compare(out, masks, scenes)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("workloads", type=Path)
    parser.add_argument("--masks", type=int, nargs="+", choices=(0, 1, 2, 3), default=[0, 1, 2])
    args = parser.parse_args()
    if args.masks[0] != 0 or len(set(args.masks)) != len(args.masks):
        parser.error("--masks must start with baseline 0 and contain distinct masks")
    main(args.out.resolve(), args.workloads.resolve(), args.masks)
