"""Finish same-constraint STA, RTL equivalence and matched gate power."""
from concurrent.futures import ThreadPoolExecutor
import argparse
import csv
import json
import os
from pathlib import Path
import sys

worktree = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(worktree / "tools/v24"))
from run_mapped import ROOT, VARIANT, activity, check_digests, compare, digest, execute

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("out", type=Path, help="Repair run directory created by repair_buffer_split.py")
root = parser.parse_args().out.resolve()
inputs = json.loads((root / "inputs.json").read_text())
verification = root / "eco_recheck"
mapped = verification / "synthesis/top/G8"
baseline = Path(inputs["baseline"])
workloads = Path(inputs["workloads"])
pdk = Path(inputs["library_root"])
slow = verification / "pt_project_sdc/top/G8/ssg0p81vm40c"
check_digests(slow, json.loads((slow / "products.json").read_text()))
check_digests(mapped, json.loads((mapped / "products.json").read_text()))
if "(VIOLATED" in (slow / "constraints.rpt").read_text():
    raise RuntimeError("Slow-corner electrical rules are still violated")
slow_slacks = [float(line.split("=")[1]) for line in (slow / "summary.txt").read_text().splitlines()]
if len(slow_slacks) != 2 or min(slow_slacks) < 0:
    raise RuntimeError("Slow-corner timing requirement is not met")

os.environ.update(V21_PDK_ROOT=str(pdk), V22_DPD_IDLE_HOLD="1", V24_DPD_ACTIVE_POWER="2")
def commercial_stage(stage):
    execute(
        [sys.executable, ROOT / "asic/v21/flow.py", stage, verification, "top", VARIANT],
        ROOT, verification / f"{stage}_driver.log",
    )
scenes = json.loads((workloads / "workloads.json").read_text())["workloads"]
with ThreadPoolExecutor(max_workers=3) as tasks:
    sta = tasks.submit(commercial_stage, "sta_project")
    equivalence = tasks.submit(commercial_stage, "lec")
    mapped_power = tasks.submit(activity, verification, workloads, scenes, pdk)
    for task in (sta, equivalence, mapped_power):
        task.result()

joined = root / "matched_eco_comparison"
joined.mkdir()
(joined / "mode0").symlink_to(baseline, target_is_directory=True)
(joined / "mode2").symlink_to(verification, target_is_directory=True)
compare(joined, (0, 2), scenes)
with (joined / "power_comparison.csv").open() as stream:
    power = {row["scene"]: row for row in csv.DictReader(stream)}
design = json.loads((joined / "design_comparison.json").read_text())
guards = set(scenes) - {"sparse_256qam"}
gate = {
    "project_sdc_sha256": digest(ROOT / "asic/constraints/thermo5_asic_tx_top.sdc"),
    "eco_manifest_sha256": digest(mapped / "eco_manifest.json"),
    "mapped_products_sha256": digest(mapped / "products.json"),
    "workload_manifest_sha256": digest(workloads / "workloads.json"),
    "baseline_comparison": str(baseline),
    "front_end_limits_met": design["mode2"]["front_end_limits_met"],
    "sparse_energy_delta_pct": float(power["sparse_256qam"]["energy_delta_pct"]),
    "guard_top_power_delta_pct": {name: float(power[name]["top_delta_pct"]) for name in sorted(guards)},
}
gate["sparse_energy_limit_met"] = gate["sparse_energy_delta_pct"] <= -5.0
gate["guard_top_power_limit_met"] = all(delta <= 1.0 for delta in gate["guard_top_power_delta_pct"].values())
gate["admission"] = all(gate[name] for name in ("front_end_limits_met", "sparse_energy_limit_met", "guard_top_power_limit_met"))
(joined / "admission.json").write_text(json.dumps(gate, indent=2) + "\n")
print(gate)
