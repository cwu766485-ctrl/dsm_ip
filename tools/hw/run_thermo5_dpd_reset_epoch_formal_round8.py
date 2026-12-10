#!/usr/bin/env python3
"""Run isolated POR, free-runtime-reset, and ghost-mutation VC Formal checks."""
import json
import os
from pathlib import Path
import re
import subprocess
from types import SimpleNamespace

ROOT = Path(__file__).resolve().parents[2]
VC_STATIC = Path("/opt/Synopsys/vc_formal/V-2023.12-SP2/bin/vc_static_shell")
TCL = ROOT / "research/vcu118_arch/formal_dpd_reset_epoch_round8.tcl"
OUT = ROOT / "runs/linux_cdc_rdc_round8/formal_dpd_reset_epoch_retry4"


def run(mode):
    mode_out = OUT / mode
    env = os.environ.copy()
    env["THERMO5_FORMAL_ROOT"] = str(ROOT)
    env["THERMO5_FORMAL_OUT"] = str(mode_out)
    env["THERMO5_FORMAL_MODE"] = mode
    env["VC_STATIC_HOME"] = env.get(
        "VC_FORMAL_HOME", "/opt/Synopsys/vc_formal/V-2023.12-SP2")
    command = [str(VC_STATIC), "-f", str(TCL)]
    log_path = OUT / (mode + ".log")
    setup_path = mode_out / "setup.txt"
    properties_path = mode_out / "properties.txt"
    if mode_out.exists():
        if not (setup_path.is_file() and properties_path.is_file() and log_path.is_file()):
            raise RuntimeError("incomplete existing formal run; refusing to rerun/overwrite " + str(mode_out))
        log_text = log_path.read_text(errors="replace")
        exit_match = re.search(r"EXIT_STATUS:\s*(-?\d+)", log_text)
        if not exit_match:
            raise RuntimeError("existing formal log lacks EXIT_STATUS: " + str(log_path))
        result = SimpleNamespace(returncode=int(exit_match.group(1)))
    else:
        with log_path.open("w") as log:
            log.write("COMMAND: " + repr(command) + "\n")
            log.write("MODE: " + mode + "\n")
            log.flush()
            result = subprocess.run(command, cwd=ROOT, env=env, stdout=log,
                                    stderr=subprocess.STDOUT, check=False)
            log.write("\nEXIT_STATUS: {}\n".format(result.returncode))
    setup_path = mode_out / "setup.txt"
    properties_path = mode_out / "properties.txt"
    setup_text = setup_path.read_text(errors="replace") if setup_path.exists() else ""
    properties_text = properties_path.read_text(errors="replace") if properties_path.exists() else ""
    setup_violation = re.search(r"Reset violations\s*:\s*([1-9][0-9]*)", setup_text)
    counts = {}
    section_patterns = {
        "assertions": r"> Assertion\s+[-]+\s*(.*?)(?=\n\s*> )",
        "covers": r"> Cover\s+[-]+\s*(.*?)(?=\n\s*> )",
        "constraints": r"> Constraint\s+[-]+\s*(.*?)(?=\n\s*> |\Z)"
    }
    for section, pattern in section_patterns.items():
        section_match = re.search(pattern, properties_text, re.S)
        if not section_match:
            continue
        block = section_match.group(1)
        for label, key in (("found", "# found"), ("proven", "# proven"),
                           ("vacuous", "# vacuous"), ("non_vacuous", "# non_vacuous"),
                           ("covered", "# covered")):
            if section == "constraints":
                break
            match = re.search(re.escape(key) + r"\s*:\s*(\d+)", block)
            if match:
                counts[section + "_" + label] = int(match.group(1))
        if section == "constraints":
            match = re.search(r"# Constraint:\s*(\d+)", block)
            if match:
                counts["constraints_found"] = int(match.group(1))
    result_summary = {
        "mode": mode,
        "tool_exit": result.returncode,
        "setup": "FAIL" if setup_violation else ("PASS" if setup_text else "NOT RUN"),
        "reset_setup_violation_count": int(setup_violation.group(1)) if setup_violation else 0,
        "reset_setup_status": "OPEN" if setup_violation else ("PASS" if setup_text else "NOT RUN"),
        "assert_status": "PASS" if (
            counts.get("assertions_found") == counts.get("assertions_proven")
            and counts.get("assertions_vacuous", 0) == 0) else "OPEN",
        "cover_status": "PASS" if (
            counts.get("covers_found") == counts.get("covers_covered")) else "OPEN",
        "formal_properties": counts,
        "a_payload_stage0_proven": bool(re.search(
            r"proven\b.*-\s+formal_dpd_reset_epoch\.a_payload_stage0", properties_text)),
        "a_payload_stage0_falsified": bool(re.search(
            r"falsified\b.*-\s+formal_dpd_reset_epoch\.a_payload_stage0", properties_text)),
        "payload_stage3_falsified": bool(re.search(
            r"falsified\b.*-\s+formal_dpd_reset_epoch\.a_payload_stage3", properties_text)),
        "payload_stage6_falsified": bool(re.search(
            r"falsified\b.*-\s+formal_dpd_reset_epoch\.a_payload_stage6", properties_text)),
        "setup_file": str(setup_path.relative_to(OUT)) if setup_path.exists() else None,
        "properties_file": str(properties_path.relative_to(OUT)) if properties_path.exists() else None,
        "raw_log": str(log_path.relative_to(OUT)),
        "status": "OPEN"
    }
    if mode == "por":
        result_summary["status"] = (
            "PASS" if result.returncode == 0 and result_summary["setup"] == "PASS"
            and result_summary["a_payload_stage0_proven"]
            and counts.get("assertions_found") == counts.get("assertions_proven")
            and counts.get("assertions_vacuous", 0) == 0
            and counts.get("covers_found") == counts.get("covers_covered") else "FAIL")
    elif mode == "runtime":
        # The reset remains free and the setup report is kept visible. A
        # runtime proof with that setup violation cannot be called closed.
        result_summary["status"] = "OPEN" if result.returncode == 0 else "FAIL"
    else:
        result_summary["negative_control_status"] = (
            "PASS" if result.returncode == 0
            and result_summary["a_payload_stage0_falsified"]
            and result_summary["payload_stage3_falsified"]
            and result_summary["payload_stage6_falsified"] else "FAIL")
        result_summary["status"] = (
            "OPEN" if result_summary["negative_control_status"] == "PASS"
            and result_summary["reset_setup_status"] == "OPEN" else "FAIL")
    return result_summary


def main():
    if not VC_STATIC.is_file():
        raise SystemExit("VC Static not found: " + str(VC_STATIC))
    if not OUT.exists():
        OUT.mkdir(parents=True)
    results = [run(mode) for mode in ("por", "runtime", "mutate")]
    por_log = (OUT / "por.log").read_text(errors="replace")
    version_match = re.search(r"Version\s+([^\n]+)", por_log)
    version_text = version_match.group(1).strip() if version_match else "version not parsed from native log"
    import hashlib
    input_paths = [ROOT / "research/vcu118_arch/formal_dpd_reset_epoch.sv",
                   ROOT / "research/vcu118_arch/formal_dpd_reset_epoch_round8.tcl",
                   ROOT / "rtl/dpd/dpd_poly.v", ROOT / "rtl/dpd/dpd_memory_poly.v"]
    manifest = {
        "baseline_commit": "336c1ce2a2f4a780cc586eb77173240c141b9bbd",
        "tool_version": version_text,
        "tool_path": str(VC_STATIC),
        "inputs_sha256": {str(path.relative_to(ROOT)): hashlib.sha256(path.read_bytes()).hexdigest()
                           for path in input_paths},
        "formal_top": "formal_dpd_reset_epoch",
        "runtime_epoch_n": "free in runtime and mutation runs; POR-only build ties it inactive",
        "assumptions": {"por_n": "VC Formal initialization reset", "epoch_n": "no runtime constraint"},
        "runs": results,
        "overall_status": "OPEN",
        "interpretation": "POR setup is checked separately. Runtime and mutation keep epoch_n free; the one reset setup finding is expected for the intentionally active asynchronous runtime reset and remains OPEN for tool/methodology disposition."
    }
    (OUT / "run_manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(json.dumps(manifest, indent=2))
    return 0 if all(item["status"] in {"PASS", "OPEN"} for item in results) else 1


if __name__ == "__main__":
    raise SystemExit(main())
