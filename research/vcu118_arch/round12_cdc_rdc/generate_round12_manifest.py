#!/usr/bin/env python3
"""Build the Round 12 CDC/RDC evidence manifest from native SpyGlass reports.

Usage: generate_round12_manifest.py <repo_root> <output_json>
Only counts what the native moresimple.rpt files contain; nothing is waived.
"""
import collections
import hashlib
import json
import re
import sys
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
OUT = Path(sys.argv[2])
RUNS = ROOT / "runs" / "thermo5_round12"

RTL = [
    "rtl/axis/dsm_reset_sync.sv", "rtl/axis/dsm_async_fifo.sv",
    "rtl/axis/dsm_axis14_to_core8_cdc.sv", "rtl/dpd/dpd_memory_poly.v",
    "rtl/dpd/dpd_vector16_memory_poly.sv", "rtl/frontend/dsm_frame_gain_vector.sv",
    "rtl/tx_bandpass_if/thermo5_compiletime_dsm_backend.sv",
    "rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv",
    "rtl/tx_bandpass_if/thermo5_mash_backend.sv",
    "rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv",
    "rtl/tx_bandpass_if/tid32_thermo5_compiletime_tx.sv",
    "rtl/tx_bandpass_if/tid32_thermo5_frontend_tx.sv",
    "research/vcu118_arch/round12_cdc_rdc/round12_product.sgdc",
    "research/vcu118_arch/round12_cdc_rdc/round12_product_spyglass.tcl",
    "research/vcu118_arch/round12_cdc_rdc/run_one.sh",
    "dv/uvm/formal/thermo5_r12_afifo_cdc_harness.sv",
    "dv/uvm/formal/thermo5_r12_cfg_cdc_harness.sv",
    "dv/uvm/formal/thermo5_r12_drain_order_harness.sv",
    "dv/uvm/formal/run_thermo5_r12_cdc_formal.tcl",
    "dv/uvm/formal/thermo5_r13_reset_order_harness.sv",
    "dv/uvm/tests/thermo5/axil/thermo5_sku_axil_config_test.svh",
    "syn/run_ooc_thermo5_axil_control.tcl",
    "research/vcu118_arch/round12_cdc_rdc/round14_product_waivers.awl",
    "rtl/axis/dsm_xpm_async_fifo.sv",
    "tools/hw/check_thermo5_axil_illegal_frame.py",
    "dv/uvm/tests/thermo5/full_ip/thermo5_sku_bubble_backpressure_test.svh",
    "dv/uvm/sim/Makefile",
]
FORMAL = {
    "F1_afifo_addr2": "f1_aw2", "F1_afifo_addr4": "f1_aw4b",
    "F2_cfg": "f2_try1", "F3_drain_original_rtl": "f3_try2", "F3_drain_fixed_rtl": "f3_fix6",
    "F3_drain_round13_ratio_free": "f3_r13b", "F4_reset_order_round13": "f4_try9",
    "F1_afifo_addr2_round14_final_rtl": "r14_f1_aw2", "F2_cfg_round14_final_rtl": "r14_f2",
    "F3_drain_round14_final_rtl": "r14_f3", "F4_reset_order_round14_final_rtl": "r14_f4",
}
# Round 14 final: waived runs (round14_product_waivers.awl) plus the same RTL
# without waivers; Round 13 and exploratory runs are kept for traceability.
FINAL = {
    "ef1_rdc": "v14w_ef1_rdc", "mash_rdc": "v14w_mash_rdc",
    "ef1_cdc": "v14w_ef1_cdc", "mash_cdc": "v14w_mash_cdc",
    "ef1_cdc_unwaived": "v13d_ef1_cdc", "mash_cdc_unwaived": "v13_mash_cdc",
    "ef1_rdc_unwaived": "v13_ef1_rdc", "mash_rdc_unwaived": "v13_mash_rdc",
    "round13_ef1_cdc": "v9_ef1_cdc", "round13_mash_cdc": "v11_mash_cdc",
    "exp_syncreset_ef1_rdc_default": "v12_ef1_rdc",
    "exp_syncreset_ef1_cdc_sync_reset_yes": "x14_ef1_cdc",
    "exp_syncreset_ef1_rdc_sync_reset_yes": "x14_ef1_rdc",
    "mash_cdc_fifo_formal_round13": "v11_mash_cdc_fifo",
    "mash_cdc_fifo_formal_masked_address": "v4_mash_cdc",
    "ef1_cdc_reset_sync04_filter_experiment": "x_rs04_ef1_cdc",
}
NOISE = {"Info", "Clock_info03b", "ElabSummary", "DetectTopDesignUnits",
         "ParamOverridingTop", "OptionWOCmdOnly", "showSimVal", "PropStatistics",
         "ResetState"}


def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def summarize(run):
    rpt = RUNS / run / "moresimple.rpt"
    status = (RUNS / (run + ".exit_status")).read_text().strip()
    counts = collections.Counter()
    methods = collections.Counter()
    partial = []
    for line in rpt.read_text(errors="replace").splitlines():
        if not line.startswith("["):
            continue
        fields = line.split()
        rule, sev = fields[1], fields[2]
        text = " ".join(fields[3:])
        if rule == "Ar_resetcross01":
            counts["Ar_resetcross01 " + ("Error" if " Error " in line else "Info")] += 1
            m = re.search(r"by method: (.*)$", line)
            if m:
                methods[m.group(1).strip()] += 1
            continue
        # Keep the native severity column; rules with a group label in the
        # second column report their severity inside the message text.
        level = sev
        for word in ("Warning", "Error", "Info"):
            if f" {word} " in f" {text} " and sev not in ("Warning", "Error", "Info"):
                level = word
                break
        if sev in NOISE or level == "Info":
            continue
        counts[f"{rule} {level}"] += 1
        if "Partially" in line:
            partial.append(re.sub(r"\s{2,}", " ", line)[:400])
    waived = 0
    m = re.search(r"Number of Waived Messages\s*:\s*(\d+)", rpt.read_text(errors="replace"))
    if m:
        waived = int(m.group(1))
    return {"run": run, "exit_status": int(status), "report": str(rpt.relative_to(ROOT)),
            "waived_messages": waived,
            "report_sha256": sha256(rpt), "non_info_counts": dict(sorted(counts.items())),
            "rdc_synchronized_methods": dict(methods), "partially_proved": partial}


def formal(run):
    d = RUNS / "formal" / run
    props = {}
    for line in (d / "properties.txt").read_text(errors="replace").splitlines():
        m = re.search(r"\]\s+(\w+)\s*(?:\(depth=(\d+)\))?.*-\s+\S+?\.(\S+)$", line)
        if m:
            props[m.group(3)] = m.group(1) + (f"(depth={m.group(2)})" if m.group(2) else "")
    return {"dir": str(d.relative_to(ROOT)), "tool": "VC Formal V-2023.12-SP2 FPV", "properties": props}


manifest = {
    "round": "12-14",
    "worktree": str(ROOT),
    "tool": "Synopsys SpyGlass V-2023.12-SP1 (sg_shell), GuideWare goals cdc/cdc_verify and rdc/rdc_verify_struct",
    "top": "tid32_thermo5_compiletime_tx W=16 GAIN_W=16 DPD_MAX_TAPS=1 INTERP_TAPS=2 FPGA_USE_XPM_FIFO=0",
    "dpd": "canonical rtl/dpd/dpd_memory_poly.v (DPD E4 research candidate not used)",
    "constraints_policy": "no reset_filter_path, quasi_static, black box, cdc_false_path or rule disable; Round 14 final runs use only the per-message waivers in round14_product_waivers.awl (evidence: docs/verification/thermo5-round14-cdc-rdc-waivers.md)",
    "sources": {p: sha256(ROOT / p) for p in RTL},
    "final_runs": {k: summarize(v) for k, v in FINAL.items()},
    "formal": {k: formal(v) for k, v in FORMAL.items()},
}
OUT.write_text(json.dumps(manifest, indent=2) + "\n")
print(OUT)
