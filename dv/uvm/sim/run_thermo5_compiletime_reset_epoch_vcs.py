#!/usr/bin/env python3
"""Run the compile-time EF1 and MASH reset-epoch UVM tests with VCS/XPM."""
import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[3]
DEFAULT_VIVADO = "/mnt/d/AMDDesignTools/2026.1/Vivado"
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
    args = parser.parse_args()

    vectors = args.vectors.resolve()
    out = args.out.resolve()
    if not vectors.is_dir():
        parser.error("vector directory does not exist: {}".format(vectors))
    required = ["axis_i_samples.mem", "axis_q_samples.mem"]
    for arch in (0, 2):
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
    env.setdefault("VCS_ARCH_OVERRIDE", "linux64")
    vcs = str(Path(args.vcs_home) / "bin" / "vcs")
    helper = ROOT / "tools/hw/thermo5_compiletime_vcs_filelist.py"
    manifest = {
        "test": "thermo5_compiletime_reset_epoch_test",
        "product_top": "tid32_thermo5_compiletime_tx",
        "architectures": {"0": "EF1", "2": "MASH 1-1"},
        "config": {"W": 16, "DPD_MAX_TAPS": 1, "FPGA_USE_XPM_FIFO": True,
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
             "--vivado-root", str(Path(args.vivado_root).resolve())],
            ROOT, env, run_dir / "filelist.log")
        if helper_status != 0:
            manifest["runs"][label] = {"compile": "NOT RUN", "simulation": "NOT RUN",
                                       "filelist": "FAIL"}
            manifest["status"] = "FAIL"
            break

        compile_command = [
            vcs, "-full64", "-sverilog", "-ntb_opts", "uvm-1.2", "-assert", "svaext",
            "-timescale=1ns/1ps", "-f", str(filelist),
            "+define+THERMO5_XPM_FIFO", "+define+COMPILETIME_ARCH_{}".format(arch),
            "-debug_access+all", "-o", str(run_dir / "simv")
        ]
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
        status = "PASS" if sim_status == 0 and pass_sentinel and no_fatal and no_error else "FAIL"
        manifest["runs"][label] = {
            "compile": "PASS", "simulation": status, "seed": args.seed,
            "compile_log": str((run_dir / "compile.log").relative_to(out)),
            "simulation_log": str((run_dir / "simulation.log").relative_to(out)),
            "pass_sentinel": pass_sentinel, "uvm_error_zero": no_error,
            "uvm_fatal_zero": no_fatal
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
