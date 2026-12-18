"""Verify a frozen package and optionally execute the explicit JTAG deployment."""
import argparse
import datetime
import hashlib
import json
import os
import subprocess
from pathlib import Path


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def verify(bundle):
    manifest = json.loads((bundle / "manifest.json").read_text())
    if manifest.get("part") != "xczu15eg-ffvb1156-2-i" or manifest.get("physical_tests") != "NOT_RUN":
        raise ValueError("Unexpected deployment manifest")
    for name, expected in manifest["files"].items():
        path = (bundle / name).resolve(strict=True)
        if not path.is_relative_to(bundle) or sha(path) != expected:
            raise ValueError(f"Package identity mismatch: {name}")
    for sku in ("ef1", "mash11"):
        for name in ("gate2.bit", "gate2.ltx", "gate2.xsa", "psu_init.tcl", "gate2_tx.elf", "gate3_board_test.elf", "golden.json"):
            if f"{sku}/{name}" not in manifest["files"]:
                raise ValueError(f"Unindexed required file: {sku}/{name}")
    if "jtag.tcl" not in manifest["files"]:
        raise ValueError("Unindexed deployment script")
    return manifest


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--bundle", type=Path, default=Path(__file__).resolve().parent)
    p.add_argument("--sku", choices=("ef1", "mash11"), required=True)
    p.add_argument("--mode", choices=("probe", "gate2", "board_test"), default="board_test")
    p.add_argument("--xsdb", type=Path, default=Path("D:/AMDDesignTools/2026.1/Vitis/bin/xsdb.bat"))
    p.add_argument("--execute", action="store_true")
    p.add_argument("--confirm-part", help="Complete physical part marking verified on the dedicated JTAG-boot board")
    p.add_argument("--board-id", help="Lab board identifier for the hardware evidence")
    p.add_argument("--output", type=Path, help="Fresh session evidence directory, required to execute")
    a = p.parse_args()
    bundle = a.bundle.resolve(strict=True)
    manifest = verify(bundle)
    record = {"sku": a.sku, "mode": a.mode,
              "manifest_sha256": sha(bundle / "manifest.json"), "status": "OFFLINE_PLAN", "part": manifest["part"]}
    if not a.execute:
        print(json.dumps(record, indent=2))
        return
    if a.mode != "probe" and manifest.get("offline_checks") != "PASS":
        p.error("Program only from a frozen package with passing offline checks")
    if a.output is None or not a.board_id:
        p.error("Execution requires a fresh --output directory and --board-id")
    if a.mode != "probe" and a.confirm_part != manifest["part"]:
        p.error("Confirm the exact physical part and JTAG boot mode before programming")
    output = a.output.resolve()
    output.mkdir(parents=True, exist_ok=False)
    xsdb = a.xsdb.resolve(strict=True)
    if os.name == "nt" and any(c in str(xsdb) for c in "&|<>^%!\r\n"):
        raise ValueError("Unsupported XSDB executable path")
    env = os.environ.copy()
    env.update(G3_SKU=a.sku, G3_MODE=a.mode)
    log = output / "jtag.log"
    record.update(board_id=a.board_id, utc_start=datetime.datetime.now(datetime.timezone.utc).isoformat(),
                  oracle_sha256=sha(bundle / a.sku / "golden.json"))
    if a.mode != "probe":
        elf = "gate3_board_test.elf" if a.mode == "board_test" else "gate2_tx.elf"
        record["elf_sha256"] = sha(bundle / a.sku / elf)
    try:
        with log.open("wb") as stream:
            completed = subprocess.run([str(xsdb), "jtag.tcl"], cwd=bundle, env=env, stdout=stream, stderr=subprocess.STDOUT, timeout=600)
        transcript = log.read_text(errors="replace")
        markers = ["G3_JTAG_IDENTIFIED"] if a.mode == "probe" else ["G3_JTAG_IDENTIFIED", "G3_PL_PROGRAMMED", "G3_PS_INITIALIZED", "G3_DDR_SCRATCH_OK", "G3_BOARD_ID_OK", "G3_ELF_DOWNLOADED", "G3_RUN_ISSUED"]
        if completed.returncode or "G3_DEPLOY_FAILED" in transcript or not all(m in transcript for m in markers):
            raise RuntimeError("XSDB did not complete the intended sequence")
        record["status"] = "TARGETS_IDENTIFIED" if a.mode == "probe" else "RUN_ISSUED"
    except Exception as exc:
        record.update(status="FAILED", error=str(exc))
        raise
    finally:
        record["jtag_log_sha256"] = sha(log) if log.is_file() else None
        (output / "session.json").write_text(json.dumps(record, indent=2)+"\n", encoding="utf-8")


if __name__ == "__main__":
    main()
