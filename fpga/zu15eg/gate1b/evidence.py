"""Build the Gate 1B manifest from local Vivado and simulation evidence."""

import argparse
import hashlib
import json
import re
from pathlib import Path
import zipfile

from qualify import REPORTS, check_image, inspect


ROUTES = {
    "ef1_half": ("eh", "ehs3", 62.5, 109.375),
    "mash11_quarter": ("mq", "mqs3", 31.25, 54.6875),
    "mash11_half": ("mh", "mhs3", 62.5, 109.375),
}
SYNTHESIS = {"ef1_full": "ef", "mash11_full": "mf"}
SYNTH_REPORTS = (
    "clocks_synth.rpt", "utilization_synth.rpt", "timing_synth.rpt",
    "critical_core_synth.rpt", "fanout_synth.rpt",
)
BUS_SKEW_REPORT = "project/gate1b.runs/impl_1/thermo5_gate1b_top_bus_skew_routed.rpt"
CHECKPOINTS = (
    "project/gate1b.runs/synth_1/thermo5_gate1b_top.dcp",
    "project/gate1b.runs/impl_1/thermo5_gate1b_top_opt.dcp",
    "project/gate1b.runs/impl_1/thermo5_gate1b_top_placed.dcp",
    "project/gate1b.runs/impl_1/thermo5_gate1b_top_physopt.dcp",
    "project/gate1b.runs/impl_1/thermo5_gate1b_top_routed.dcp",
)


def file_hash(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def artifacts(root, files):
    return {name: file_hash(root / name) for name in files if (root / name).is_file()}


def markers(path):
    if not path.is_file():
        return ""
    data = path.read_bytes()
    return data.decode("utf-16" if data.startswith((b"\xff\xfe", b"\xfe\xff")) else "utf-8",
                       errors="replace")


def crosscheck_route(root, label, config):
    folder, sim, axis_mhz, core_mhz = config
    out = root / folder
    sims = root / sim
    golden = markers(sims / "golden_compare.log")
    simulated = markers(sims / "vivado.log")
    cases = golden.count("GATE1A_GOLDEN_PASS")
    sim_ok = cases == 6 and "GATE1A_PROTOCOL_PASS" in simulated
    result = {
        "output_directory": folder,
        "axis_mhz": axis_mhz, "core_mhz": core_mhz,
        "axil_mhz": core_mhz, "fifo": "generic",
        "simulation_directory": sim,
        "golden_cases_passed": cases,
        "simulation": "PASS" if sim_ok else "PENDING",
        "build_artifacts_sha256": artifacts(out, (*REPORTS, BUS_SKEW_REPORT, *CHECKPOINTS,
                                                  "gate1b.bit", "gate1b.ltx",
                                                  "profile.tsv")),
        "simulation_evidence_sha256": artifacts(sims, ("profile.tsv", "golden_compare.log",
            "project/gate1b.sim/sim_1/behav/xsim/simulate.log",
            "project/gate1b.sim/sim_1/behav/xsim/capture.csv")),
    }
    if not all((out / name).is_file() and (out / name).stat().st_size for name in REPORTS):
        result["timing_gate"] = "PENDING"
        return result
    result.update(inspect(out))
    result["image"] = "NOT_RUN"
    if (out / "gate1b.bit").is_file():
        if result["timing_gate"] != "PASS" or not sim_ok:
            raise ValueError(f"{label}: bitstream has no qualifying timing and simulation")
        if (out / "profile.tsv").read_bytes() != (sims / "profile.tsv").read_bytes():
            raise ValueError(f"{label}: simulation and bitstream profile differ")
        if check_image(out):
            result["image"] = "GENERATED"
            result["image_log_sha256"] = file_hash(out / "image.log")
    return result


def crosscheck_synthesis(root, folder):
    out = root / folder
    finished = any(re.search(r"(?m)^GATE1B_SYNTH_REPORTS_COMPLETE\s*$", markers(out / log))
                   for log in ("vivado.log", "synth_report.log"))
    reports = (*SYNTH_REPORTS, CHECKPOINTS[0], "profile.tsv", "primary_synthesis.xdc")
    return {
        "output_directory": folder,
        "axis_mhz": 125, "core_mhz": 218.75, "axil_mhz": 218.75,
        "synthesis": "COMPLETE" if finished and all((out / p).is_file() for p in reports)
                     else "PENDING",
        "artifacts_sha256": artifacts(out, (*reports, "synth_report.log")),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("runs", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--archive", type=Path)
    args = parser.parse_args()
    root = args.runs
    supporting = {
        "gate1a_ef1_replay": "base-e/golden_compare.log",
        "gate1a_mash11_replay": "base-m/golden_compare.log",
        "xpm_gearbox": "directed-xpm/console_xsim.log",
        "generic_fifo_stress": "fg2/vivado.log",
        "xpm_fifo_stress": "fx2/vivado.log",
        "ef1_xpm_restart": "sxe/vivado.log",
        "mash11_xpm_restart_half": "sm/vivado.log",
        "mash11_xpm_restart_quarter": "sxml/vivado.log",
        "ef1_xpm_prearmed_restart": "prearm_e/result.log",
        "mash11_xpm_prearmed_restart": "prearm_m/result.log",
        "vcs_axil_skus": "vcs-skus.runner.log",
        "vcs_baseline": "vcs.runner.log",
        "negative_checker": "negative.runner.log",
        "directed_axis_data_baseline": "directed-baseline.runner.log",
        "legacy_ooc_runner": "ooc.runner.log",
        "legacy_ooc_tool": "vivado.log",
        "legacy_ooc_timing_result": "ooc/summary.csv",
        "legacy_ooc_cdc": "ooc/cdc.rpt",
    }
    output = {
        "gate1a_revision": "86923d9d",
        "frozen_release": "2c81f4b",
        "part": "xczu15eg-ffvb1156-2-i",
        "vivado": "2026.1 (SW Build 6511674)",
        "local_run_directory": "runs/g1b",
        "board": {"jtag_target_count": 0, "access": "BLOCKED", "tests": "NOT_RUN"},
        "routes": {key: crosscheck_route(root, key, cfg) for key, cfg in ROUTES.items()},
        "full_rate": {key: crosscheck_synthesis(root, tag) for key, tag in SYNTHESIS.items()},
        "supporting_evidence_sha256": {
            name: {"path": path, "sha256": file_hash(root / path)}
            for name, path in supporting.items() if (root / path).is_file()
        },
    }
    args.output.write_text(json.dumps(output, indent=2) + "\n", encoding="utf-8")
    if args.archive:
        with zipfile.ZipFile(args.archive, "w", zipfile.ZIP_DEFLATED) as bundle:
            for folder, *_ in ROUTES.values():
                for name in (*REPORTS, "gate1b.bit", "gate1b.ltx", "profile.tsv"):
                    path = root / folder / name
                    if path.is_file():
                        bundle.write(path, f"{folder}/{name}")
                if (root / folder / BUS_SKEW_REPORT).is_file():
                    bundle.write(root / folder / BUS_SKEW_REPORT, f"{folder}/bus_skew.rpt")
            for folder in SYNTHESIS.values():
                for name in SYNTH_REPORTS:
                    path = root / folder / name
                    if path.is_file():
                        bundle.write(path, f"{folder}/{name}")
            for doc in (args.output, args.output.with_name("REPORT.md")):
                if doc.is_file():
                    bundle.write(doc, doc.name)


if __name__ == "__main__":
    main()
