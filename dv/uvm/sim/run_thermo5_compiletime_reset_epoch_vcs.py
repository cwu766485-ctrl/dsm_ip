#!/usr/bin/env python3
"""Run compile-time EF1/MASH reset-epoch UVM tests with VCS and selected FIFO."""
import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[3]
DEFAULT_VIVADO = "/mnt/d/AMDDesignTools/2026.1"
DEFAULT_VCS_HOME = "/opt/Synopsys/vcs/V-2023.12-SP1"


def run_logged(command, cwd, env, log_path):
    with log_path.open("w") as log:
        log.write("COMMAND: " + repr(command) + "\n")
        log.flush()
        result = subprocess.run(command, cwd=str(cwd), env=env, stdout=log,
                                stderr=subprocess.STDOUT)
        log.write("\nEXIT_STATUS: {}\n".format(result.returncode))
    return result.returncode


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--vectors", type=Path, required=True,
                        help="directory containing input and EF1/MASH PA Golden .mem files")
    parser.add_argument("--out", type=Path, required=True,
                        help="new output directory; existing paths are rejected")
    parser.add_argument("--vivado-root", default=os.environ.get("THERMO5_XPM_ROOT", DEFAULT_VIVADO))
    parser.add_argument("--vcs-home", default=os.environ.get("VCS_HOME", DEFAULT_VCS_HOME))
    parser.add_argument("--seed", type=int, default=610216)
    parser.add_argument("--fifo-impl", choices=("xpm", "generic"), default="xpm",
                        help="physical FIFO implementation used by the product parameter")
    args = parser.parse_args()

    vectors = args.vectors.resolve()
    out = args.out.resolve()
    if not vectors.is_dir():
        parser.error("vector directory does not exist: {}".format(vectors))
    required = ["axis_i_samples.mem", "axis_q_samples.mem"]
    # The common testbench scoreboard opens vectors for every compile-time
    # architecture, including the architecture that is not selected in this run.
    for arch in (0, 1, 2):
        for plane in range(2 if arch == 2 else 4):
            required.append("arch{}_pa{}.mem".format(arch, plane))
    missing = [name for name in required if not (vectors / name).is_file()]
    if missing:
        parser.error("missing Golden/input vectors: {}".format(", ".join(missing)))
    if out.exists():
        parser.error("refusing to overwrite output directory: {}".format(out))
    out.mkdir(parents=True)

    env = os.environ.copy()
    env["VCS_HOME"] = args.vcs_home
    env.setdefault("VCS_ARCH_OVERRIDE", "linux")
    vcs = str(Path(args.vcs_home) / "bin" / "vcs")
    helper = ROOT / "tools/hw/thermo5_compiletime_vcs_filelist.py"
    manifest = {
        "test": "thermo5_compiletime_reset_epoch_test",
        "product_top": "tid32_thermo5_compiletime_tx",
        "architectures": {"0": "EF1", "2": "MASH 1-1"},
        "config": {"W": 16, "DPD_MAX_TAPS": 1,
                   "FPGA_USE_XPM_FIFO": args.fifo_impl == "xpm",
                   "FIFO_IMPL": args.fifo_impl,
                   "FIFO_WIDTH_BITS": 466, "FIFO_DEPTH": 16, "beats": 32,
                   "replay_words": 56, "seed": args.seed},
        "vectors": str(vectors),
        "vivado_root": str(Path(args.vivado_root).resolve()),
        "vcs_home": str(Path(args.vcs_home).resolve()),
        "status": "NOT RUN",
        "runs": {}
    }

    for arch, label in ((0, "ef1"), (2, "mash")):
        run_dir = out / label
        run_dir.mkdir()
        for path in vectors.glob("*.mem"):
            (run_dir / path.name).write_bytes(path.read_bytes())
        filelist = run_dir / "compiletime_filelist.f"
        helper_status = run_logged(
            [sys.executable, str(helper), "--output", str(filelist),
             "--vivado-root", str(Path(args.vivado_root).resolve()),
             "--fifo-impl", args.fifo_impl],
            ROOT, env, run_dir / "filelist.log")
        if helper_status != 0:
            manifest["runs"][label] = {"compile": "NOT RUN", "simulation": "NOT RUN",
                                       "filelist": "FAIL"}
            manifest["status"] = "FAIL"
            break

        compile_command = [
            vcs, "-full64", "-sverilog", "-ntb_opts", "uvm-1.2", "-assert", "svaext",
            "-timescale=1ns/1ps", "-f", str(filelist),
            "+define+COMPILETIME_ARCH_{}".format(arch),
            "-top", "thermo5_compiletime_uvm_tb",
            "-debug_access+all", "-o", str(run_dir / "simv")
        ]
        if args.fifo_impl == "xpm":
            compile_command.insert(compile_command.index("-top"), "+define+THERMO5_XPM_FIFO")
            compile_command.extend(["-top", "glbl"])
        compile_status = run_logged(compile_command, run_dir, env, run_dir / "compile.log")
        if compile_status != 0:
            with (run_dir / "compile.log").open("r", errors="replace") as compile_log:
                compile_text = compile_log.read()
            startup_block = re.search(
                r"not supported|VCS compiler not found|Cannot find VCS compiler|cannot execute",
                compile_text, re.IGNORECASE) is not None
            manifest["runs"][label] = {
                "compile": "NOT RUN" if startup_block else "FAIL",
                "tool_startup": "FAIL" if startup_block else "PASS",
                "simulation": "NOT RUN",
                "compile_log": str((run_dir / "compile.log").relative_to(out))
            }
            manifest["status"] = "FAIL"
            if startup_block:
                continue
            break

        sim_command = [
            str(run_dir / "simv"), "+UVM_TESTNAME=thermo5_compiletime_reset_epoch_test",
            "+UVM_VERBOSITY=UVM_LOW", "+ntb_random_seed={}".format(args.seed),
            "+THERMO5_COMPILETIME_TEST=thermo5_compiletime_reset_epoch_test"
        ]
        sim_status = run_logged(sim_command, run_dir, env, run_dir / "simulation.log")
        with (run_dir / "simulation.log").open("r", errors="replace") as sim_log:
            sim_text = sim_log.read()
        pass_sentinel = "COMPILETIME_RESET_EPOCH_PASS" in sim_text
        no_fatal = re.search(r"UVM_FATAL\s*:\s*0", sim_text) is not None
        no_error = re.search(r"UVM_ERROR\s*:\s*0", sim_text) is not None
        pass_line = next((line for line in sim_text.splitlines()
                          if "COMPILETIME_RESET_EPOCH_PASS" in line), "")
        coverage = dict(re.findall(r"([A-Za-z0-9_/.-]+)=([^\s]+)", pass_line))
        required_coverage = {
            "DSM_ARCH": str(arch), "aborts": "2", "full_fifo": "PASS",
            "PA_stall": "PASS", "DPD_active": "PASS",
            "AXIL_config_abort": "PASS", "replay_words": "56",
            "drain": "PASS", "metadata/config": "PASS"
        }
        def coverage_pair(name):
            try:
                values = tuple(int(part) for part in coverage[name].split(","))
                return values if len(values) == 2 else ()
            except (KeyError, ValueError):
                return ()
        discarded = coverage_pair("discarded_beats")
        phases = coverage_pair("frame_partial_phase")
        residuals = coverage_pair("gearbox_residual")
        replay_stalls = int(coverage.get("replay_stalls", "0"))
        mash_pending = coverage_pair("mash_pending")
        mash_credit = coverage_pair("mash_credit")
        coverage_checks = {
            "required_fields": all(coverage.get(key) == value
                                   for key, value in required_coverage.items()),
            "two_nonempty_aborts": len(discarded) == 2 and all(v > 0 for v in discarded),
            "partial_frames_at_both_resets": len(phases) == 2 and all(v != 0 for v in phases),
            "gearbox_residual_at_both_resets": len(residuals) == 2 and all(v != 0 for v in residuals),
            "replay_backpressure_observed": replay_stalls > 0
        }
        if arch == 2:
            coverage_checks["mash_credit_or_pending_at_both_resets"] = (
                len(mash_credit) == 2 and len(mash_pending) == 2 and
                all(mash_credit[i] > 0 or mash_pending[i] > 0 for i in range(2)))
        coverage_pass = all(coverage_checks.values())
        status = "PASS" if (sim_status == 0 and pass_sentinel and no_fatal and
                             no_error and coverage_pass) else "FAIL"
        manifest["runs"][label] = {
            "compile": "PASS", "simulation": status, "seed": args.seed,
            "compile_log": str((run_dir / "compile.log").relative_to(out)),
            "simulation_log": str((run_dir / "simulation.log").relative_to(out)),
            "pass_sentinel": pass_sentinel, "uvm_error_zero": no_error,
            "uvm_fatal_zero": no_fatal,
            "reset_coverage": coverage,
            "reset_coverage_checks": coverage_checks,
            "required_coverage_pass": coverage_pass
        }
        if status != "PASS":
            manifest["status"] = "FAIL"
            break

    if manifest["status"] == "NOT RUN" and len(manifest["runs"]) == 2:
        manifest["status"] = "PASS"
    (out / "run_manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(json.dumps(manifest, indent=2))
    return 0 if manifest["status"] == "PASS" else 1


if __name__ == "__main__":
    sys.exit(main())
