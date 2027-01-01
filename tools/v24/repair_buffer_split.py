"""Apply exact native mode-2 DRC driver splits using the project ECO flow."""
import argparse
import csv
import json
import os
import re
from pathlib import Path
import sys

worktree = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(worktree / "asic/v21"))
sys.path.insert(0, str(worktree / "tools/v21"))
import fanout
import flow
from run import digest, execute
from run_mapped import check_digests

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("out", type=Path)
parser.add_argument("baseline", type=Path, help="Original mask-0 run directory")
parser.add_argument("original", type=Path, help="Unrepaired mask-2 run directory")
parser.add_argument("workloads", type=Path, help="Hash-bound active-region workload directory")
parser.add_argument("--library-root", type=Path, default=Path(
    os.environ.get("V21_PDK_ROOT", Path.home() / "pdk/TSMC28/standard_cell_rvt")
))
parser.add_argument("--diagnose-only", action="store_true", help="Run the topology check and stop before ECO")
args = parser.parse_args()
root, baseline, source_run, workloads, library = (
    path.resolve() for path in (args.out, args.baseline, args.original, args.workloads, args.library_root)
)
project_sdc = worktree / "asic/constraints/thermo5_asic_tx_top.sdc"
sdc_sha256 = digest(project_sdc)
source = source_run / "synthesis/top/G8"
source_configs = {}
for mask, run in ((0, baseline), (2, source_run)):
    mapped = run / "synthesis/top/G8"
    config = json.loads((mapped / "source_manifest.json").read_text())
    if config.pop("DPD_ACTIVE_POWER") != mask or config["DPD_IDLE_HOLD"] != 1:
        raise RuntimeError(f"Unexpected G8 map configuration: {run}")
    if config["sdc"] != sdc_sha256:
        raise RuntimeError(f"Project SDC checksum differs: {run}")
    check_digests(worktree, config["sources"])
    check_digests(mapped, json.loads((mapped / "products.json").read_text()))
    source_configs[mask] = config
if source_configs[0] != source_configs[2]:
    raise RuntimeError("Baseline and original map signatures differ beyond the active-power mask")
for scene, spec in json.loads((workloads / "workloads.json").read_text())["workloads"].items():
    check_digests(workloads / scene, spec["artifacts"])

slow = "ssg0p81vm40c"
slow_db = next(library.rglob(f"tcbn28hpcplusbwp7t40p140{slow}.db"))
for name, expected in source_configs[2]["library_sha256"].items():
    if digest(slow_db.parent / name) != expected:
        raise RuntimeError(f"Synthesis library checksum differs: {name}")
reports = source_run / "pt_project_sdc/top/G8"
for corner in flow.CORNERS:
    report = reports / corner
    check_digests(report, json.loads((report / "products.json").read_text()))
    pt_inputs = json.loads((report / "source_manifest.json").read_text())
    db = slow_db.parent / f"tcbn28hpcplusbwp7t40p140{corner}.db"
    if pt_inputs["sdc"] != sdc_sha256 or pt_inputs["db"] != digest(db):
        raise RuntimeError(f"Project SDC or timing library checksum differs: {report}")

diagnostic = root / "pt"
diagnostic.mkdir(parents=True)
sections = {"max_transition": [], "max_fanout": []}
section = None
for line in (reports / slow / "constraints.rpt").read_text().splitlines():
    stripped = line.strip()
    if stripped in sections:
        section = stripped
    elif re.fullmatch(r"(?:max_\w+|min_\w+|recovery|removal)", stripped):
        section = None
    if section and "(VIOLATED" in line:
        sections[section].append(line.split()[0])
if {kind: len(pins) for kind, pins in sections.items()} != {"max_transition": 3102, "max_fanout": 96}:
    raise RuntimeError("Unexpected original slow-corner DRC report")
for kind, pins in sections.items():
    (root / f"{kind}_pins.txt").write_text("\n".join(pins) + "\n")

inputs = {
    "baseline": str(baseline), "original": str(source_run), "workloads": str(workloads),
    "library_root": str(library), "netlist_sha256": digest(source / "netlist/design.v"),
    "ddc_sha256": digest(source / "netlist/design.ddc"),
    "project_sdc_sha256": sdc_sha256,
}
(root / "inputs.json").write_text(json.dumps(inputs, indent=2) + "\n")
os.environ.update(
    V21_PDK_ROOT=str(library), V24_ECO_ROOT=str(root), V24_ECO_SOURCE=str(source),
    V24_ECO_SDC=str(project_sdc), V24_ECO_LIB=str(slow_db),
)
execute(["pt_shell", "-f", worktree / "tools/v24/diagnose_eco.tcl"], diagnostic, diagnostic / "native.log")
if "V24_PT_DIAG_COMPLETE" not in (diagnostic / "native.log").read_text().splitlines():
    raise RuntimeError("PrimeTime topology diagnosis did not complete")
if args.diagnose_only:
    sys.exit(0)

staged = root / "buffer_split"
(staged / "synthesis/top").mkdir(parents=True)
(staged / "synthesis/top/G8").symlink_to(source, target_is_directory=True)
(staged / "pt_project_sdc").symlink_to(source_run / "pt_project_sdc", target_is_directory=True)

with (root / "pt/net_loads.tsv").open() as stream:
    native = list(csv.DictReader(stream, delimiter="\t"))
fanout_rows = [row for row in native if row["type"] == "max_fanout"]
transition_rows = [row for row in native if row["type"] == "max_transition"]
transition_drivers = [row for row in transition_rows if row["measured_pin"] == row["drivers"]]
if (len(fanout_rows), len(transition_rows), len(transition_drivers)) != (96, 3102, 94):
    raise RuntimeError("Unexpected native DRC topology")
all_drivers = fanout_rows + transition_drivers
if len({row["net"] for row in all_drivers}) != 190 or len({row["drivers"] for row in all_drivers}) != 190:
    raise RuntimeError("Shared or unresolved native driver net")
if not all(
    row["measured_pin"] == row["drivers"]
    and row["leaf_loads"] == ("34" if row["type"] == "max_fanout" else "32")
    and row["measured_cell"] == ("NR2D1BWP7T40P140" if row["type"] == "max_fanout" else "INR2D1BWP7T40P140")
    for row in all_drivers
):
    raise RuntimeError("Unexpected driver type or exact sink count")

targets = fanout.measured_violations(staged, "top", "G8")
if set(targets) != {row["drivers"] for row in fanout_rows}:
    raise RuntimeError("Prior five-corner fanout driver set differs")
for row in transition_drivers:
    targets[row["drivers"]] = {
        "limit": 32,
        "actual": int(row["leaf_loads"]),
        "reports": [str(root / "pt/constraints_precise.rpt")],
    }
native_by_driver = {row["drivers"]: row for row in all_drivers}
audit = {
    "source_netlist_sha256": inputs["netlist_sha256"],
    "project_sdc_sha256": inputs["project_sdc_sha256"],
    "native_topology_sha256": digest(root / "pt/net_loads.tsv"),
    "native_precise_report_sha256": digest(root / "pt/constraints_precise.rpt"),
    "fanout_limit": 32,
    "transition_limit_ns": 0.25,
    "targets": native_by_driver,
}
(staged / "target_audit.json").write_text(json.dumps(audit, indent=2) + "\n")

def measured_targets(run, scope, variant):
    if (run, scope, variant) != (staged, "top", "G8"):
        raise RuntimeError("Unexpected target scope")
    return targets

def verify_before_link(command, cwd, log):
    manifest = json.loads((cwd / "eco_manifest.json").read_text())
    moves = manifest["moves"]
    if manifest["unsupported"] or len(moves) != 190 or {move["driver"] for move in moves} != set(targets):
        raise RuntimeError("ECO must resolve every native target with zero unsupported drivers")
    if not all(
        move["buffer"] == "BUFFD2BWP7T40P140"
        and len(move["moved_loads"]) * 2 == int(native_by_driver[move["driver"]]["leaf_loads"])
        and len(set(move["moved_loads"])) == len(move["moved_loads"])
        for move in moves
    ):
        raise RuntimeError("Unexpected buffer or moved load")
    print(f"Verified {len(moves)} unique exact-net splits; DC link starts", flush=True)
    execute(command, cwd, log)

fanout.measured_violations = measured_targets
fanout.execute = verify_before_link
variant = fanout.repair(staged, "top", "G8")
candidate = staged / "synthesis/top" / variant
products = (
    "dc.log", "netlist/design.v", "netlist/design.ddc", "netlist/design.sdc", "netlist/design.svf",
    "netlist/eco_input.v", "reports/post_repair_area.rpt", "reports/clock_gating.rpt", "top.txt", "eco_manifest.json",
)
(candidate / "products.json").write_text(json.dumps({name: digest(candidate / name) for name in products}, indent=2) + "\n")
(candidate / "source_manifest.json").write_text((source / "source_manifest.json").read_text())

verification = root / "eco_recheck"
(verification / "synthesis/top").mkdir(parents=True)
(verification / "synthesis/top/G8").symlink_to(candidate, target_is_directory=True)
os.environ.update(V22_DPD_IDLE_HOLD="1", V24_DPD_ACTIVE_POWER="2")
flow.CORNERS = ("ssg0p81vm40c",)
flow.main("sta_project", verification, "top", "G8")
corner = verification / "pt_project_sdc/top/G8/ssg0p81vm40c"
constraints = (corner / "constraints.rpt").read_text().count("(VIOLATED")
print(f"Worst-corner native PrimeTime reported {constraints} constraint violations")
print((corner / "summary.txt").read_text())
