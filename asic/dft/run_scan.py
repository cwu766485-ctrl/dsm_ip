#!/usr/bin/env python3
"""Insert and archive the lightweight scan implementation of a promoted SKU."""

import argparse
import json
import os
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from release_inputs import ROOT, file_hash, resolve_inputs

SCRIPT = Path(__file__).with_name("insert_scan.tcl").resolve()
CHAIN_COUNTS = {"ef1": 48, "mash11": 32}
CELL_PREFIX = "tcbn28hpcplusbwp7t40p140"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sku", required=True, choices=CHAIN_COUNTS)
    parser.add_argument("--nldm-dir", type=Path, default=os.environ.get("TSMC28_STD_NLDM"))
    parser.add_argument("--dc-bin", default=os.environ.get("DC_SHELL", "dc_shell"))
    parser.add_argument("--out-dir", type=Path, required=True)
    args = parser.parse_args()

    if args.nldm_dir is None:
        parser.error("provide --nldm-dir or set TSMC28_STD_NLDM")
    out_dir = args.out_dir.resolve()
    if not out_dir.is_relative_to(ROOT / "runs"):
        parser.error("choose a new output directory under runs/")
    try:
        approved = resolve_inputs(args.sku)
        db = (args.nldm_dir / f"{CELL_PREFIX}ssg0p81vm40c.db").resolve(strict=True)
        min_db = (args.nldm_dir / f"{CELL_PREFIX}ffg0p99vm40c.db").resolve(strict=True)
        out_dir.mkdir(parents=True)
    except (OSError, ValueError) as exc:
        parser.error(str(exc))

    run_script = out_dir / SCRIPT.name
    run_script.write_bytes(SCRIPT.read_bytes())
    cmd = [args.dc_bin, "-f", str(run_script)]
    env = dict(os.environ, DSM_DFT_DB=str(db), DSM_DFT_MIN_DB=str(min_db),
               DSM_DFT_DDC=str(approved["ddc"]), DSM_DFT_CHAINS=str(CHAIN_COUNTS[args.sku]))
    with (out_dir / "dc.log").open("w") as log:
        result = subprocess.run(cmd, cwd=out_dir, env=env, stdout=log,
                                stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL)
    required = ("scan.v", "scan.ddc", "scan_functional.sdc", "scan.svf", "scan.spf")
    artifacts = {name: file_hash(out_dir / name) for name in required
                 if (out_dir / name).is_file() and (out_dir / name).stat().st_size}
    log_text = (out_dir / "dc.log").read_text()
    errors = [line for line in log_text.splitlines() if line.startswith(("Error:", "Fatal:"))]
    completed = (result.returncode == 0 and len(artifacts) == len(required)
                 and "\nTHERMO5_SCAN_EXPORT_COMPLETE\n" in log_text and not errors)
    summary = {
        "sku": args.sku,
        "command": cmd,
        "script_sha256": file_hash(run_script),
        "input_sha256": {role: file_hash(path) for role, path in approved.items()},
        "library_sha256": {path.name: file_hash(path) for path in (db, min_db)},
        "requested_chains": CHAIN_COUNTS[args.sku],
        "exit_code": result.returncode,
        "tool_errors": errors,
        "export_complete": completed,
        "artifact_sha256": artifacts,
    }
    (out_dir / "run.json").write_text(json.dumps(summary, indent=2) + "\n")
    return 0 if completed else 1


if __name__ == "__main__":
    raise SystemExit(main())
