"""Rehash source artifacts and check aligned baseline, original and repaired runs."""
import argparse
import csv
import json
from pathlib import Path
import re
import sys

worktree = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(worktree / "tools/v24"))
from run_mapped import check_digests, digest
from summarize_comparison import CORNERS, WINDOW_FIELDS, percentage_change, read_power

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("out", type=Path, help="Repair run directory created by repair_buffer_split.py")
root = parser.parse_args().out.resolve()
inputs = json.loads((root / "inputs.json").read_text())
workloads = Path(inputs["workloads"])
workload_manifest = workloads / "workloads.json"
scenes = json.loads(workload_manifest.read_text())["workloads"]
joined = root / "matched_eco_comparison"
runs = {
    "mode0": Path(inputs["baseline"]),
    "original_mode2": Path(inputs["original"]),
    "repaired_mode2": root / "eco_recheck",
}
synthesis_directory = Path("synthesis/top/G8")
sdc = worktree / "asic/constraints/thermo5_asic_tx_top.sdc"
sdc_sha256 = digest(sdc)
structural = root / "structural_check.json"
inputs_manifest = root / "inputs.json"
native_topology = root / "pt/net_loads.tsv"
source = {label: run / synthesis_directory / "source_manifest.json" for label, run in runs.items()}
original_cfg = json.loads(source["original_mode2"].read_text())
if original_cfg != json.loads(source["repaired_mode2"].read_text()):
    raise RuntimeError("ECO source manifest departed from original mode 2")
check_digests(worktree, original_cfg["sources"])

def checked_stage(folder, record):
    manifest = folder / "products.json"
    check_digests(folder, json.loads(manifest.read_text()))
    if json.loads((folder / record).read_text())["exit"] != 0:
        raise RuntimeError(f"Stage did not exit zero: {folder / record}")
    return digest(manifest)

markers = re.compile(r"^(?:V24_CFG_(?:PROGRAMMED|APPLIED) .*|THERMO5_ASIC_PAYLOAD_PASS .*)$", re.M)
records = {}
for label, run in runs.items():
    mapped = run / synthesis_directory
    stages = {"dc": checked_stage(mapped, "dc.json"), "fm": checked_stage(run / "fm/top/G8", "fm.json")}
    for corner in CORNERS:
        folder = run / "pt_project_sdc/top/G8" / corner
        stages[corner] = checked_stage(folder, "pt.json")
        if json.loads((folder / "source_manifest.json").read_text())["sdc"] != sdc_sha256:
            raise RuntimeError(f"Changed project SDC: {folder}")
    activity = run / "activity_gate/G8"
    if json.loads((activity / "build.json").read_text())["exit"] != 0:
        raise RuntimeError(f"Mapped VCS build failed: {run}")
    scene_records = {}
    for name, scene in scenes.items():
        report = run / "power/top/G8" / name
        window, metrics = read_power(run, name)
        if window["vector_sha256"] != scene["artifacts"]:
            raise RuntimeError(f"Unexpected workload hash manifest: {report}")
        check_digests(workloads / name, window["vector_sha256"])
        check_digests(mapped / "netlist", {"design.v": window["netlist_sha256"], "design.sdc": window["sdc_sha256"]})
        check_digests(activity, {f"{name}.saif": window["saif_sha256"]})
        native_docs = (activity / f"{name}.json", activity / f"{name}.convert.json", report / "pt.json")
        if any(json.loads(path.read_text())["exit"] != 0 for path in native_docs):
            raise RuntimeError(f"Unexpected activity exit: {report}")
        scene_records[name] = {
            "window_sha256": digest(report / "window.json"),
            "window": window,
            "markers": markers.findall((activity / f"{name}.log").read_text()),
            "metrics": metrics,
        }
    records[label] = {"native_stage_product_hashes": stages, "workloads": scene_records}

deltas = []
for name in scenes:
    base = records["mode0"]["workloads"][name]
    before = records["original_mode2"]["workloads"][name]
    after = records["repaired_mode2"]["workloads"][name]
    aligned = (*WINDOW_FIELDS, "tcl_sha256", "lib_sha256", "bench_sha256")
    for reference in (base, before):
        if any(reference["window"][key] != after["window"][key] for key in aligned):
            raise RuntimeError(f"Changed work, timing window or report inputs: {name}")
        if reference["markers"] != after["markers"] or not reference["markers"]:
            raise RuntimeError(f"Changed payload or runtime configuration request/acknowledgment: {name}")
    keys = ("top_mw", "dpd_mw", "top_energy_pj_position")
    deltas.append({
        "scene": name,
        **{f"original_{key}": before["metrics"][key] for key in keys},
        **{f"repaired_{key}": after["metrics"][key] for key in keys},
        **{f"delta_pct_{key}": percentage_change(after["metrics"][key], before["metrics"][key]) for key in keys},
    })
with (joined / "original_to_repaired_power.csv").open("x") as stream:
    writer = csv.DictWriter(stream, fieldnames=deltas[0].keys())
    writer.writeheader()
    writer.writerows(deltas)
audit = {
    "modes": records,
    "workload_manifest_sha256": digest(workload_manifest),
    "project_sdc_sha256": sdc_sha256,
    "inputs_sha256": digest(inputs_manifest),
    "native_topology_sha256": digest(native_topology),
    "clock_gating_structure_sha256": digest(structural),
    "clock_gating_structure": json.loads(structural.read_text()),
    "run_local_driver_sha256": {path.name: digest(path) for path in sorted(worktree.glob("tools/v24/*.py"))},
}
(joined / "provenance.json").write_text(json.dumps(audit, indent=2) + "\n")
print("Verified 21 native stage products and 15 aligned oracle/configuration/SAIF windows.")
