"""Summarize the paired, pre-layout G8 DPD measurements."""
import csv
import json
import re
import sys
from pathlib import Path

SCENES = ("active_256qam", "duty_50", "duty_10", "idle_muted", "high_papr")
CORNERS = ("ssg0p81vm40c", "ssg0p81v125c", "ffg0p99vm40c", "ffg0p99v125c", "tt0p9v25c")
WINDOW_FIELDS = ("start_fs", "stop_fs", "duration_fs", "payload_words", "vector_sha256")


def metric(path, pattern):
    match = re.search(pattern, path.read_text(), re.MULTILINE)
    if match is None:
        raise ValueError(f"Missing metric in {path}: {pattern}")
    return float(match[1])


def read_design(run):
    mapped = run / "synthesis/top/G8"
    root = run / "pt_project_sdc/top/G8"
    timing = {}
    for corner in CORNERS:
        report = root / corner
        if "V21_PT_COMPLETE" not in (report / "pt.log").read_text():
            raise ValueError(f"Incomplete timing analysis in {report}")
        timing[corner] = {
            "setup_ns": metric(report / "summary.txt", r"^setup=(\S+)"),
            "hold_ns": metric(report / "summary.txt", r"^hold=(\S+)"),
            "constraint_violations": (report / "constraints.rpt").read_text().count("(VIOLATED"),
        }
    return {
        "area_um2": metric(mapped / "reports/post_repair_area.rpt", r"^Total cell area:\s*(\S+)"),
        "icg_count": int(metric(mapped / "reports/clock_gating.rpt", r"Number of Clock gating elements\s*\|\s*(\d+)")),
        "gated_registers": int(metric(mapped / "reports/clock_gating.rpt", r"Number of Gated registers\s*\|\s*(\d+)")),
        "setup_ns": min(result["setup_ns"] for result in timing.values()),
        "hold_ns": min(result["hold_ns"] for result in timing.values()),
        "constraint_violations": sum(result["constraint_violations"] for result in timing.values()),
        "timing_by_corner": timing,
        "lec_pass": "V21_FM_PASS" in (run / "fm/top/G8/fm.log").read_text().splitlines(),
    }


def percentage_change(value, reference):
    return 100 * (value / reference - 1)


def read_power(run, scene):
    report = run / "power/top/G8" / scene
    window = json.loads((report / "window.json").read_text())
    words = window["payload_words"]
    duration = window["duration_fs"]
    if (window["scene"] != scene or not window["vector_sha256"] or duration <= 0
            or duration != window["stop_fs"] - window["start_fs"]
            or (words != 0 if scene == "idle_muted" else words <= 0)):
        raise ValueError(f"Invalid activity window in {report}")
    log = report / "pt.log"
    if not re.search(r"^THERMO5_V16_POWER_COMPLETE ", log.read_text(), re.MULTILINE):
        raise ValueError(f"Missing completed power marker in {log}")
    activity = (report / "clock_activity.rpt").read_text()
    dpd_gate_rates = [float(rate) for rate in re.findall(
        r'^"[^"\n]*u_memory_dpd[^"\n]*/Q"\s+([\d.eE+-]+)\s+file$', activity, re.MULTILINE
    )]
    if not dpd_gate_rates:
        raise ValueError(f"No annotated DPD clock gate activity in {report}")
    top_mw = 1000 * metric(report / "power_summary.rpt", r"^Total Power\s*=\s*(\S+)")
    return window, {
        "dpd_icg_outputs": len(dpd_gate_rates),
        "dpd_icg_active_outputs": sum(rate > 0 for rate in dpd_gate_rates),
        "dpd_icg_sum_toggle_rate": sum(dpd_gate_rates),
        "top_mw": top_mw,
        "top_energy_pj_position": top_mw * duration / 1e6 / (64 * words) if words else None,
        "dpd_mw": 1000 * metric(report / "power_hierarchy.rpt",
                                 r"^\s*\S*u_memory_dpd\s+\([^\n]*?\)\s+\S+\s+\S+\s+\S+\s+(\S+)"),
        "net_annotation_pct": metric(log, r"Number of annotated nets =\s*\d+\s*\(([\d.]+)%\)"),
        "leaf_annotation_pct": metric(log, r"Number of fully annotated leaf cells =\s*\d+\s*\(([\d.]+)%\)"),
    }


def summarize(root):
    baseline = root / "baseline"
    hold = root / "hold"
    configs = [json.loads((run / "synthesis/top/G8/source_manifest.json").read_text()) for run in (baseline, hold)]
    if [cfg.pop("DPD_IDLE_HOLD") for cfg in configs] != [0, 1] or configs[0] != configs[1]:
        raise ValueError("Synthesis inputs must match except for the idle-hold setting")
    design = {run.name: read_design(run) for run in (baseline, hold)}
    design["area_delta_pct"] = percentage_change(design["hold"]["area_um2"], design["baseline"]["area_um2"])
    rows = []
    for scene in SCENES:
        a_win, a = read_power(baseline, scene)
        b_win, b = read_power(hold, scene)
        if any(a_win[field] != b_win[field] for field in WINDOW_FIELDS):
            raise ValueError(f"Activity vectors or capture window differ for {scene}")
        rows.append({
            "scene": scene,
            "payload_words": a_win["payload_words"],
            "duration_fs": a_win["duration_fs"],
            **{f"baseline_{key}": value for key, value in a.items()},
            **{f"hold_{key}": value for key, value in b.items()},
            "top_delta_pct": percentage_change(b["top_mw"], a["top_mw"]),
            "dpd_delta_pct": percentage_change(b["dpd_mw"], a["dpd_mw"]),
        })
    (root / "design_comparison.json").write_text(json.dumps(design, indent=2) + "\n")
    with (root / "power_comparison.csv").open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)


if __name__ == "__main__":
    summarize(Path(sys.argv[1]))
