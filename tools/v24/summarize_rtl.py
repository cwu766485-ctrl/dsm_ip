#!/usr/bin/env python3
"""Validate DPD RTL activity and identical G8 capture windows."""

import argparse
import csv
import json
from pathlib import Path
import re

SCENES = {"identity", "sparse", "dense", "high_papr"}
MODES = ("idle_off", "idle_on", "identity", "zero", "tap")
COLUMNS = ("burst", "gap", "mode", "cycles", "accepted", "emitted", "empty", "first",
           "tail", "updates", "observed_toggles")


def activities(directory):
    schedules = {}
    for scene in SCENES:
        path = directory / f"console_xsim_{scene}.log"
        log = path.read_text()
        if f"V24_ACTIVITY_PASS scene={scene}\n" not in log or "Fatal:" in log:
            raise ValueError(f"Activity simulation incomplete: {path}")
        for match in re.finditer(r"^V24_ACTIVITY (.+)$", log, re.M):
            fields = dict(part.split("=", 1) for part in match[1].split())
            values = {key: int(fields[key]) for key in COLUMNS}
            key = (scene, values["burst"], values["gap"])
            index = values.pop("mode")
            by_mode = schedules.setdefault(key, {})
            if index not in range(len(MODES)):
                raise ValueError(f"Unexpected activity mode: {key}, {index}")
            repeated_schedule = key in (("dense", 1, 1), ("dense", 1, 9))
            if index in by_mode and (not repeated_schedule or by_mode[index] != values):
                raise ValueError(f"Inconsistent repeat of an activity schedule: {key}, {index}")
            by_mode[index] = values
    expected = {(scene, 256, 0) for scene in SCENES}
    expected.update(("dense", burst, burst*ratio) for burst in (1, 4, 16, 64, 256) for ratio in (1, 9))
    expected.update(("dense", 1, gap) for gap in tuple(range(17)) + (32,))
    if set(schedules) != expected:
        raise ValueError("Incomplete activity sweep")
    rows = []
    for (scene, burst, gap), by_mode in sorted(schedules.items()):
        off, hold = by_mode[0], by_mode[1]
        if set(by_mode) != set(range(len(MODES))) or off["updates"] - hold["updates"] != off["empty"]:
            raise ValueError(f"V2.2 empty-cycle accounting failed: {scene}, {burst}, {gap}")
        for index, item in sorted(by_mode.items()):
            if (item["accepted"], item["emitted"], item["first"], item["tail"]) != (256, 256, 11, 11):
                raise ValueError(f"Payload/timing mismatch: {scene}, {burst}, {gap}, {index}")
            if any(item[key] != off[key] for key in ("cycles", "empty")) or item["observed_toggles"] <= 0:
                raise ValueError(f"Invalid activity count: {scene}, {burst}, {gap}, {index}")
            rows.append({
                "scene": scene, "mode": MODES[index], **item,
                "accepted_per_cycle": item["accepted"] / item["cycles"],
                "relative_toggle_delta_pct": 100 * (item["observed_toggles"] / hold["observed_toggles"] - 1),
            })
    return rows


def g8_windows(directory, workload_manifest, combined=None):
    windows = {}
    for name, scene in workload_manifest.items():
        samples = {}
        cases = [(directory, mask) for mask in (0, 1, 2, 4)]
        if combined:
            cases.append((combined, 7))
        for run, mask in cases:
            path = run / f"console_xsim_{mask}_{name}.log"
            log = path.read_text()
            checks = (
                f"THERMO5_ASIC_PAYLOAD_PASS mash=0 words={scene['words']}",
                "V24_CFG_PROGRAMMED epoch=0",
            )
            if scene["second_commit_beat"] is not None:
                checks += ("V24_CFG_PROGRAMMED epoch=1", "V24_CFG_APPLIED epoch=1")
            if any(check not in log for check in checks) or "Fatal:" in log or "Error:" in log:
                raise ValueError(f"G8 workload verification incomplete: {path}")
            markers = tuple(re.findall(r"^THERMO5_ASIC_ACTIVITY_(START|STOP) mode=\S+ time=(\d+) checked=(\d+)$", log, re.M))
            if tuple(marker[0] for marker in markers) != ("START", "STOP"):
                raise ValueError(f"G8 capture markers missing: {path}")
            config_markers = tuple(re.findall(r"^V24_CFG_(PROGRAMMED|APPLIED) epoch=(\d+) accepted=(\d+)$", log, re.M))
            samples[str(mask)] = {"window": markers, "config": config_markers}
        if any(value != samples["0"] for value in samples.values()):
            raise ValueError(f"G8 activity windows differ: {name}")
        windows[name] = samples
    return windows


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("activity", type=Path)
    parser.add_argument("out", type=Path)
    parser.add_argument("--g8", type=Path)
    parser.add_argument("--workloads", type=Path)
    parser.add_argument("--combined", type=Path)
    args = parser.parse_args()
    rows = activities(args.activity)
    args.out.mkdir()
    with (args.out / "rtl_activity.csv").open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)
    if args.g8:
        if not args.workloads:
            parser.error("--g8 requires --workloads")
        manifest = json.loads((args.workloads / "workloads.json").read_text())["workloads"]
        windows = g8_windows(args.g8, manifest, args.combined)
        (args.out / "g8_windows.json").write_text(json.dumps(windows, indent=2) + "\n")
    print(f"V24_RTL_ACTIVITY_SUMMARY_PASS cases={len(rows)}")
