#!/usr/bin/env python3
"""Compare four raw URG populations and qualify exact, unapproved code waivers."""

import argparse
from collections import Counter
import csv
import gzip
import hashlib
import io
import json
from pathlib import Path
import re
import sys

from run_v18_product_refresh import CONFIG, ROOT

sys.path.insert(0, str(ROOT / "tools/hw"))
from thermo5_coverage_open_inventory import collect, summarize
from thermo5_coverage_denominator import fsm_inventory

DUT = "dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut"
CFG = "rtl/interface/axi_lite/thermo5_dpd_axi_lite_cfg.sv"
PARALLEL = "rtl/interface/axis/tid32_thermo5_axis_frontend_tx.sv"
FRONTEND = "rtl/core/tid32_thermo5_frontend_tx.sv"
DPD_VECTOR = "rtl/datapath/dpd/dpd_vector16_memory_poly.sv"
DPD_LANE = "rtl/datapath/dpd/dpd_memory_poly_core.v"
TB = "verification/uvm/tb/thermo5_sku_uvm_tb.sv"
COEFFICIENTS = ("c1_re", "c1_im", "c3_re", "c3_im", "c5_re", "c5_im")
VECTOR_SCOPE = DUT + ".u_frontend.g_memory_dpd.u_memory_dpd"
AXIL = "rtl/core/tid32_thermo5_axi_lite_axis_frontend_tx.sv"
CDC = "rtl/datapath/gearbox/dsm_axis14_to_core8_cdc.sv"
GAIN = "rtl/datapath/dsm_frame_gain_vector.sv"
EF1_TID = "rtl/datapath/dsm/ef1/tid32_cartesian_fs4_gt_tx.sv"
MASH_STAGE = "rtl/datapath/dsm/mash11/thermo5_mash_cartesian_stage.sv"
MASH_CORE = "rtl/datapath/dsm/mash11/thermo5_mash11_core.sv"
MASH_TOP = "rtl/datapath/dsm/mash11/tid32_mash11_weighted_pa_tx.sv"
GT_BRIDGE = "rtl/rf_interface/gt_tx_user_bridge.sv"
GT_RAW = "rtl/rf_interface/gt_tx_raw64_boundary.sv"
MASH_STAGE1_SCOPE = DUT + ".u_frontend.g_mash11_product.u_mash11.u_mash_core.u_stage1"
INTERP = "rtl/datapath/interpolation/dsm_interp_x2_centered_cubic_vector.sv"
INTERP_STAGE = {
    1: (
        {"in_tail", "q0_tail", "q1_tail", "drop_head_tail"},
        {"67:1/0", "70:1/0", "286:1/0", "290:0/1", "290:1/1", "334:1/0", "342:1/0"},
        ("interp1", ("a_no_incoming_tail",), "Stage 1 has no incoming tail or queued tail."),
    ),
    2: (
        {"out_tail", "tail_pending_q", "tail_output", "tail_fire"},
        {"70:1/0/1/1", "73:1/0/1", "73:1/1/0", "73:1/1/1", "82:1/0", "83:0/1",
         "83:1/1", "84:1/0/1", "85:1/0"},
        ("interp2", ("a_no_appended_tail",), "Stage 2 consumes tail metadata and never appends an output tail."),
    ),
}
CFG_RULES = {
    ("line", "142:0"): ("a_coeff_read_default_unreachable", "Coefficient reads pass the masked-address decoder."),
    ("branch", "135:default"): ("a_coeff_read_default_unreachable", "Coefficient reads pass the masked-address decoder."),
    ("branch", "190:0/-/-/-/-/1/0/-/default/-/-/-/-/-/-/-/-/-"): (
        "a_write_case_default_unreachable", "An OKAY write decodes only explicit register addresses."),
    ("cond", "93:0/1/1"): ("a_line88_tuple_unreachable", "BVALID precludes a full pair of pending or taken write channels."),
    ("line", "366:0"): ("a_mailbox_guard_unreachable", "The mailbox cannot change while its request is tracked."),
    ("branch", "358:0/0/1/-"): ("a_mailbox_guard_unreachable", "The mailbox cannot change while its request is tracked."),
}


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def display(path):
    return str(path.relative_to(ROOT) if path.is_relative_to(ROOT) else path)


def parallel_binding():
    """Check the four concrete links that keep Parallel DPD input pins static."""
    src = {path: re.sub(r"\s+", "", (ROOT / path).read_text())
           for path in (TB, PARALLEL, FRONTEND, DPD_VECTOR, DPD_LANE)}
    fixed = {TB: ["logic[15:0]identity_c1=16'd16384;", ".DPD_MAX_TAPS(1)", ".BYPASS_DPD(1'b0)",
                  ".dpd_active_taps(3'd1)", ".c1_re({48'd0,identity_c1})",
                  *(f".{name}(64'd0)" for name in COEFFICIENTS[1:])],
             PARALLEL: [".MAX_TAPS(DPD_MAX_TAPS)", ".DPD_LANES(16)", ".dpd_active_taps(dpd_active_taps)",
                        *(f".{name}({name}[DPD_MAX_TAPS*16-1:0])" for name in COEFFICIENTS)],
             FRONTEND: ["parameterintCOEFF_W=16", ".active_taps(dpd_active_taps)", ".MAX_TAPS(MAX_TAPS)",
                        ".LANES(DPD_LANES)", ".COEFF_W(COEFF_W)",
                        *(f".{name}({name})" for name in COEFFICIENTS)],
             DPD_VECTOR: ["lane<LANES", ".active_taps(active_taps)", ".MAX_TAPS(MAX_TAPS)", ".COEFF_W(COEFF_W)",
                          *(f".{name}({name})" for name in COEFFICIENTS)]}
    for path, expected in fixed.items():
        if not all(fragment in src[path] for fragment in expected):
            raise ValueError(f"Parallel DPD binding changed: {path}")
    if src[TB].count("identity_c1") != 2:
        raise ValueError("Parallel identity coefficient can have another reference or driver")
    return {key: sha(ROOT / key) for key in src}


def fixed_parallel_input(row):
    instance, source = row["instance"], row["source_files"]
    if instance == DUT and source == PARALLEL:
        width, selector = 64, "dpd_active_taps"
    elif instance == DUT + ".u_frontend" and source == FRONTEND:
        width, selector = 16, "dpd_active_taps"
    elif instance == VECTOR_SCOPE and source == DPD_VECTOR:
        width, selector = 16, "active_taps"
    elif source == DPD_LANE and re.fullmatch(re.escape(VECTOR_SCOPE) + r"\.g_lane\[(?:[0-9]|1[0-5])\]\.u_dpd", instance):
        width, selector = 16, "active_taps"
    else:
        return False
    match = re.fullmatch(r"(\w+)\[(\d+)\]:(?:0_to_1|1_to_0)", row["bin"])
    return bool(match and ((match[1] == selector and int(match[2]) < 3) or
                           (match[1] in COEFFICIENTS and int(match[2]) < width)))


def static_rtl_bindings():
    """Verify static parameter and simulation-guard invariants against exact RTL."""
    texts = {
        p: (ROOT / p).read_text()
        for p in (PARALLEL, EF1_TID, MASH_CORE, MASH_STAGE, CFG, INTERP)
    }
    checks = {
        PARALLEL: "assign lp_state = 3'd3;",
        EF1_TID: "CHANNELS < 2 || (CHANNELS % 2) != 0 ||",
        MASH_CORE: "if (STAGE_DELAY_WORDS < 1)",
        MASH_STAGE: "if (CHANNELS < 2 || (CHANNELS % 2) != 0)",
        CFG: "mailbox_hold <= cfg_mailbox_q;",
        INTERP: "if (!rst_n) stalled_last <= 1'b0;",
    }
    for path, frag in checks.items():
        if frag not in texts[path]:
            raise ValueError(f"Static RTL binding missing {frag!r} in {path}")
    return {p: sha(ROOT / p) for p in texts}


def exact_qualification(row, sku, mode):
    instance, source = row["instance"], row["source_files"]
    metric, target = row["metric"], row["bin"]

    if source == INTERP:
        for stage, (signals, conditions, qualification) in INTERP_STAGE.items():
            inst_path = DUT + f".u_frontend.g_interp{stage}_centered.u_interp_{stage}"
            if instance != inst_path:
                continue
            if metric == "toggle" and target.split(":")[0] in signals:
                return qualification
            if metric == "cond" and target in conditions:
                return qualification
            if stage == 1 and (metric, target) in {("line", "291:0"), ("line", "292:0"), ("branch", "290:1")}:
                return qualification

        # Tail metadata FPV (EF1 and MASH11, both modes)
        tail_key = f"tail_meta_{sku}"
        if stage_match := re.search(r"u_interp_([12])$", instance):
            st = int(stage_match[1])
            if st == 1 and (metric, target) == ("cond", "277:1/1/1/1"):
                return (tail_key, ("a_interp1_277_unreachable",),
                        "Full-frontend metadata composition proves Stage 1 q0_end implies q1_start.")
            if st == 2 and (metric, target) == ("cond", "66:0/1"):
                return ("cubic_miter", ("a_all_handshake_and_markers", "a_history_equal", "a_count_and_valid_marker"),
                        "Bounded/inductive cubic miter equivalence proves Stage 2 (q_count==2 && q1_start) never diverges from the cleared-marker variant.")
            if st == 2 and (metric, target) == ("cond", "277:1/1/1/1"):
                return (tail_key, ("a_interp2_277_unreachable",),
                        "Full-frontend metadata composition proves Stage 2 q0_end implies q1_start.")
            if st == 2 and (metric, target) == ("cond", "74:0/1"):
                return (tail_key, ("a_interp2_74_0_1_unreachable",),
                        "Full-frontend metadata composition proves Stage 2 next_is_boundary implies q0_end.")
            if st == 2 and (metric, target) == ("cond", "85:-/1/1/0"):
                return (tail_key, ("a_interp2_85_no_q1_tail_when_q0_tail",),
                        "Full-frontend metadata composition proves Stage 2 cannot queue consecutive tail vectors.")
            # Parallel LP-off invariants on interpolator
            if st == 1 and metric == "cond" and target == "85:0/1" and "SUB-EXPRESSION" in row["condition_expression"]:
                key = f"parallel_lp_{sku}" if mode == "parallel" else f"lifecycle_{sku}"
                return (key, ("a_interp1_append_tail_const",),
                        "Stage 1 elaborates with APPEND_TAIL_VECTOR=1.")
            if mode == "parallel":
                lp_key = f"parallel_lp_{sku}"
                if (metric, target) == ("cond", "268:0/1/1"):
                    return (lp_key, (f"a_interp{st}_enable_gates_valid",),
                            "Interpolator out_valid is gated by enable.")
            # AXI-Lite lifecycle enable-low invariants on interpolator
            if mode == "axi_lite":
                lc_key = f"lifecycle_{sku}"
                if (st == 1 and metric == "cond" and target in {"70:1/1/1/0", "73:1/1/0", "82:0/1", "83:0/1", "85:0/1", "268:0/1/1"}) or (
                    st == 2 and metric == "cond" and target in {"82:0/1", "85:0/1", "268:0/1/1"}
                ):
                    return (lc_key, ("a_enable_low_implies_interp_empty",),
                            "AXI-Lite datapath enable remains high until interpolators are empty.")

    # Parallel low-power disabled & frontend invariants
    if mode == "parallel":
        lp_key = f"parallel_lp_{sku}"
        if instance == DUT and source == PARALLEL:
            if metric == "cond" and target in {"60:-/1", "60:0/0", "60:0/1", "65:1/0", "69:1/0"}:
                return (lp_key, ("a_lp_ingress_const", "a_lp_frame_open_const", "a_lp_pkt_ingress_const"),
                        "Parallel mode elaborates with ENABLE_LOW_POWER_CTRL=0.")
            if metric == "toggle" and target.split(":")[0].split("[")[0] in {
                "lp_ingress_enable", "lp_source_frame_open_q", "lp_packet_ingress_enable", "lp_state", "lp_outstanding"
            }:
                return (lp_key, ("a_lp_ingress_const", "a_lp_frame_open_const", "a_lp_pkt_ingress_const",
                                 "a_lp_state_const", "a_lp_outstanding_const"),
                        "Parallel mode elaborates with ENABLE_LOW_POWER_CTRL=0.")
        if instance == DUT + ".u_cdc" and source == CDC:
            if (metric, target) == ("cond", "231:1/1/0") or (metric == "toggle" and target.startswith("core_drain:")):
                return (lp_key, ("a_core_drain_const",),
                        "Parallel mode ties core_drain low (ENABLE_LOW_POWER_CTRL=0).")

    # Shared combinational/parameter frontend invariants (both Parallel and AXI-Lite)
    shared_fe_key = f"parallel_lp_{sku}" if mode == "parallel" else f"lifecycle_{sku}"
    if instance == DUT + ".u_cdc" and source == CDC:
        if (metric, target) == ("cond", "151:0/1/1"):
            return (shared_fe_key, ("a_cdc_frame_start_requires_valid",),
                    "CDC core_frame_start cannot be sampled with core_ready while core_valid is low.")
    if instance == DUT + ".u_frontend" and source == FRONTEND:
        if (metric, target) == ("cond", "82:1/0"):
            return (shared_fe_key, ("a_frontend_in_valid_requires_enable",),
                    "Frontend in_valid requires enable.")
        if (metric, target) == ("cond", "148:0/1/1"):
            return (shared_fe_key, ("a_frontend_i1_buf_start_requires_valid",),
                    "Elastic FIFO i1_buf_frame_start is gated to 0 when i1_buf_valid is 0.")
        if metric == "toggle" and target.startswith("i2_tail:"):
            return (shared_fe_key, ("a_interp2_no_tail_out",),
                    "Stage 2 never emits an output tail vector.")
    if instance == DUT + ".u_frontend.u_frame_gain" and source == GAIN:
        if metric == "cond" and target in {"103:0/1", "104:0/1"}:
            return (shared_fe_key, ("a_gain_markers_require_valid",),
                    "Frame-gain input markers are gated by in_valid.")
    if instance == DUT + ".u_frontend.u_interp2_to_tid_fifo" and source == FRONTEND:
        if metric == "toggle" and (target.startswith("in_meta:") or target.startswith("out_meta:")):
            return (shared_fe_key, ("a_i2_fifo_meta_zero",),
                    "u_interp2_to_tid_fifo ties in_meta to 1'b0.")

    # CDC default branch (all 4 configs)
    if instance == DUT + ".u_cdc" and source == CDC:
        if (metric, target) in {("branch", "136:0/-/1/default/-/-/-/-/-"), ("line", "238:0"), ("line", "239:0")} or (
            metric == "toggle" and target.startswith("rem_count_q[0]:")
        ):
            return ("cdc_default", ("a_exact_default_path_unreachable", "a_product_residual_legal"),
                    "14:8 gearbox residual count remains in {0,2,4,6,8,10,12} (LSB always 0).")

    # AXI-Lite lifecycle invariants
    if mode == "axi_lite":
        lc_key = f"lifecycle_{sku}"
        if instance == DUT and source == AXIL:
            if (metric, target) == ("cond", "104:1/1/1/1/0"):
                return (lc_key, ("a_pa_valid_implies_outstanding_nonzero",),
                        "Conservation proof guarantees |pa_valid implies outstanding_words_q != 0.")
            if (metric, target) == ("cond", "104:1/1/1/0/1"):
                return (lc_key, ("a_core_data_empty_implies_not_core_valid",),
                        "core_data_empty implies !core_valid.")
            if (metric, target) == ("cond", "234:0/1"):
                return (lc_key, ("a_active_q_low_implies_no_prefill_or_drain",),
                        "!core_tx_active_q precludes startup_prefill_done and core_draining.")
            if (metric, target) in {("branch", "211:0/2'b01/-/0/-/-"), ("branch", "211:0/2'b10/0/-/-/-"), ("cond", "219:0")}:
                return (lc_key, ("a_no_counter_saturation", "a_no_counter_underflow"),
                        "Outstanding word counter is bounded in [0,43] and never saturates or underflows.")
            if metric == "toggle" and (match := re.fullmatch(r"outstanding_words_q\[(\d+)\]:(?:0_to_1|1_to_0)", target)):
                bit = int(match[1])
                if (sku == "ef1" and bit >= 5) or (sku == "mash11" and bit >= 6):
                    return (lc_key, ("a_outstanding_bound",),
                            "Exact word conservation bounds outstanding_words_q below 32 (EF1) / 64 (MASH11).")
        if instance == DUT + ".u_cfg" and source == CFG and (metric, target) == ("cond", "333:0/1/1"):
            return ("axil_cfg_r17", ("a_line333_pending_implies_req_sync2",),
                    "Under common reset, cfg_pending_valid implies cfg_req_sync2.")

    # MASH11 internal invariants (both modes)
    if sku == "mash11":
        if instance == DUT + ".u_frontend.g_mash11_product.u_mash11" and source == MASH_TOP:
            if metric == "toggle" and (target.startswith("core_pending_q[3]:") or target.startswith("reserved_slots[5]:")):
                return ("mash11_internal", ("a_core_pending_lt_8", "a_reserved_slots_le_17"),
                        "MASH11 pipeline pending <= 7 and reserved_slots <= 17.")
        if instance == DUT + ".u_frontend.g_mash11_product.u_mash11.u_mash_core" and source == MASH_CORE:
            if (metric, target) in {
                ("line", "215:0"), ("line", "221:0"), ("line", "222:0"),
                ("cond", "215:1"), ("cond", "220:1"),
                ("branch", "188:0/1/0/-/1/-"), ("branch", "188:0/1/0/-/-/1"),
            }:
                return ("mash11_internal", ("a_reset_phase_2_implies_fifo_2",),
                        "After 2-word reset phase, MASH11 alignment FIFO count remains 2.")
            if metric == "toggle" and target.split(":")[0] in {"in_ready", "s1_in_ready", "s2_in_ready"}:
                return ("mash11_internal", ("a_h_stage_always_ready",),
                        "MASH11 internal stages are always ready (credit-governed downstream).")
        if source in {MASH_STAGE, GT_RAW, GT_BRIDGE} and ".u_mash_core.u_stage" in instance:
            if (metric == "toggle" and target.split(":")[0] in {"in_ready", "gt_ready", "tid_ready"}) or (
                source == MASH_STAGE and metric == "cond" and target in {"66:1/0", "79:0/1"}
            ) or (
                source == GT_BRIDGE and ((metric == "cond" and target in {"24:0/0", "24:1/0"}) or (metric == "branch" and target == "27:0/0/-"))
            ):
                return ("mash11_internal", ("a_h_stage_always_ready",),
                        "MASH11 internal stages and raw64 bridges never see downstream backpressure.")

    if metric == "cond" and mode == "parallel" and source == DPD_LANE and re.fullmatch(
        re.escape(VECTOR_SCOPE) + r"\.g_lane\[(?:[0-9]|1[0-5])\]\.u_dpd", instance
    ) and target in {"149:0/1", "149:1/0"}:
        return ("identity", ("a_i_clamp_unreachable", "a_q_clamp_unreachable"),
                "The scoped identity proof holds both clamp flags low. The output is their OR.")

    if metric != "toggle":
        return None
    value = re.fullmatch(r"(\w+)(?:\[(\d+)\])?:(?:0_to_1|1_to_0)", target)
    if not value:
        return None
    signal, bit = value.groups()
    lane = source == DPD_LANE and re.fullmatch(re.escape(VECTOR_SCOPE) + r"\.g_lane\[(?:[0-9]|1[0-5])\]\.u_dpd", instance)
    if mode == "parallel" and lane and bit is None and signal in {"sat_i", "sat_q", "sat_out"}:
        return ("identity", ("a_i_clamp_unreachable", "a_q_clamp_unreachable"),
                "The scoped identity proof holds both clamp flags low. The output is their OR.")
    if source == MASH_STAGE and instance == MASH_STAGE1_SCOPE and signal in {
            "in_companion_data", "gt_companion_data"} and bit is not None and int(bit) < 64:
        return ("companion", ("a_unused_companion_zero",),
                "The Stage 1 companion input and output are both zero in the product core.")
    if mode != "axi_lite" or bit is None:
        return None
    if instance == DUT + ".u_cfg" and source == CFG:
        images = {"cfg_mailbox_q", "cfg_pending_core", "cfg_active_core", "cfg_for_dpd"}
        if (signal in images and 384 <= int(bit) <= 386) or (signal == "dpd_active_taps" and int(bit) < 3):
            return ("one_tap", ("a_mailbox_one_tap", "a_product_image_one_tap"),
                    "The admitted COMMIT image and reset images select one tap in this elaboration.")
    selector = ((instance == DUT and source == AXIL) or
                (instance == DUT + ".u_frontend" and source == FRONTEND)) and signal == "dpd_active_taps"
    selector |= bool(((instance == VECTOR_SCOPE and source == DPD_VECTOR) or lane) and signal == "active_taps")
    if selector and int(bit) < 3:
        return ("one_tap", ("a_mailbox_one_tap", "a_product_image_one_tap"),
                "The product one-tap selector feeds these port bits through the mapped DPD hierarchy.")
    return None


def native(report):
    rows, totals = collect(report, DUT)
    by_key = {(row["instance"], row["metric"], row["bin"], row["condition_expression"]): row for row in rows}
    if len(by_key) != len(rows):
        raise ValueError(f"Duplicate code bin in {report}")
    native_totals = summarize(rows, totals)["metric_totals"]
    fsm = [row for row in fsm_inventory(report, DUT) if row["ownership"] == "PROJECT_RTL"]
    for metric in ("states", "transitions", "sequences"):
        selected = [row for row in fsm if row["metric"] == metric and row["total"]]
        if selected:
            native_totals[f"fsm_{metric}"] = {
                field: sum(row[field] for row in selected) for field in ("total", "covered", "missing")
            }
    return by_key, native_totals


def qualify(row, sku, mode, candidates, proof, supplemental):
    instance = row["instance"]
    source = row["source_files"]
    metric, target = row["metric"], row["bin"]
    identity = f'{metric}:{target}'
    candidate = candidates.get((sku, mode, instance, identity))
    if candidate and candidate["rtl_path"] == source:
        if sha(ROOT / source) != candidate["rtl_file_sha256"]:
            raise ValueError(f"Waiver source differs: {candidate['candidate_id']}")
        return "READY_FOR_REVIEW", candidate["candidate_id"], candidate["review_basis"]
    if mode == "parallel" and metric == "toggle" and fixed_parallel_input(row):
        return ("READY_FOR_REVIEW", "PARALLEL_DPD_STATIC_INPUT",
                "One-tap Parallel identity coefficients and tap-selector bits are fixed through the mapped port chain.")
    # Static parameter / elaboration / async-reset simulation-guard bindings
    if mode == "parallel" and instance == DUT and source == PARALLEL and metric == "toggle" and target.startswith("lp_datapath_enable:"):
        return ("READY_FOR_REVIEW", "STATIC_ELABORATION_LP_OFF",
                "Parallel mode elaborates with ENABLE_LOW_POWER_CTRL=0, leaving lp_datapath_enable undriven.")
    if source == EF1_TID and ((metric, target) in {("branch", "71:1"), ("line", "73:0")}):
        return ("READY_FOR_REVIEW", "STATIC_ELABORATION_EF1_PARAMS",
                "Elaboration fixes CHANNELS=32 and VALID_BANKS=8, falsifying the initial guard.")
    if source == MASH_CORE and ((metric, target) in {("branch", "55:1"), ("line", "56:0"), ("branch", "57:1"), ("line", "58:0")}):
        return ("READY_FOR_REVIEW", "STATIC_ELABORATION_MASH11_CORE_PARAMS",
                "Elaboration fixes CHANNELS=32 and STAGE_DELAY_WORDS=35, falsifying initial guards.")
    if source == MASH_STAGE and ((metric, target) in {("branch", "60:1"), ("line", "61:0")}):
        return ("READY_FOR_REVIEW", "STATIC_ELABORATION_MASH11_STAGE_PARAMS",
                "Elaboration fixes CHANNELS=32 (even >= 2), falsifying the initial guard.")
    if source == INTERP and (metric, target) in {("cond", "272:0/1"), ("cond", "277:0/1/1/1")}:
        return ("READY_FOR_REVIEW", "STATIC_ASYNC_RESET_SIM_GUARD",
                "stalled_last and q_count reset asynchronously on negedge rst_n to 0, so !rst_n && (stalled_last || q_count==2) is unreachable.")
    if mode == "axi_lite" and instance == DUT + ".u_cfg" and source == CFG and metric == "toggle" and (
        target.startswith("mailbox_hold[385]:") or target.startswith("mailbox_hold[386]:")
    ) and "one_tap" in supplemental and "a_mailbox_one_tap" in supplemental["one_tap"][1]:
        return ("READY_FOR_REVIEW", f"{display(supplemental['one_tap'][0])}#a_mailbox_one_tap+mailbox_hold",
                "Simulation guard mailbox_hold captures cfg_mailbox_q, whose tap bits [386:385] are proven 2'b00 by a_mailbox_one_tap.")

    extra = exact_qualification(row, sku, mode)
    if extra:
        name, properties, reason = extra
        if name in supplemental:
            path, proved = supplemental[name]
            if set(properties) <= proved:
                return "READY_FOR_REVIEW", f"{display(path)}#{'+'.join(properties)}", reason
    if proof and mode == "axi_lite" and instance == DUT + ".u_cfg" and source == CFG:
        rule = CFG_RULES.get((metric, target))
        if rule and rule[0] == "a_line88_tuple_unreachable":
            # This invariant checks the negation of a conjunction directly.
            outcome = r"proven[ \t]+"
        else:
            outcome = r"proven[ \t]+\(non_vacuous\)[ \t]+"
        if rule:
            for report, content in proof.items():
                if re.search(rf"\b{outcome}-[ \t]+\S+\.{rule[0]}$", content, re.M):
                    return "READY_FOR_REVIEW", f"{display(report)}#{rule[0]}", rule[1]
    return "OPEN", "", ""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=Path)
    parser.add_argument("after", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--cfg-proof", type=Path, action="append", default=[])
    names = (
        "one-tap", "companion", "identity", "interp1", "interp2",
        "parallel-lp-ef1", "parallel-lp-mash11", "mash11-internal",
        "cdc-default", "lifecycle-ef1", "lifecycle-mash11",
        "tail-meta-ef1", "tail-meta-mash11", "axil-cfg-r17", "cubic-miter",
    )
    for name in names:
        parser.add_argument(f"--{name}-proof", type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=False)
    binding = parallel_binding()
    static_bindings = static_rtl_bindings()
    proofs = {report.resolve(): report.read_text() for report in args.cfg_proof}
    supplemental = {}
    for name in (name.replace("-", "_") for name in names):
        if path := getattr(args, f"{name}_proof"):
            texts = [path.read_text()]
            for sibling in ("tmp_h.txt", "tmp_stage1.txt", "tmp_stage2.txt"):
                sib_path = path.parent / sibling
                if sib_path.is_file():
                    texts.append(sib_path.read_text())
            proved = set()
            for txt in texts:
                proved.update(re.findall(
                    r"^\s*\[\s*\d+\][ \t]+proven[ \t]+(?:\(non_vacuous\)[ \t]+)?-[ \t]+\S+\.(\w+)$",
                    txt, re.M,
                ))
            run_log = path.parent / "run.log"
            if run_log.is_file():
                proved.update(re.findall(
                    r"PROP_I_RESULT:\s+\S+\.(\w+)\s+proven\b",
                    run_log.read_text(),
                ))
            supplemental[name] = (path.resolve(), proved)
    reference = ROOT / "docs/evidence/v18-dv-final/WAIVER_REVIEW.csv"
    with reference.open(newline="") as handle:
        candidates = {(r["sku"], r["mode"], r["native_instance"], r["bin"]): r
                      for r in csv.DictReader(handle) if r["review_status"] == "READY_FOR_REVIEW"}
    ledger = []
    summary = {}
    for sku in CONFIG:
        for mode in ("parallel", "axi_lite"):
            suffix = Path(sku) / mode / "urg_raw"
            baseline, baseline_totals = native(args.before / suffix)
            updated, updated_totals = native(args.after / suffix)
            if updated.keys() - baseline.keys():
                raise ValueError(f"Coverage regression in {sku}/{mode}")
            for metric, totals in baseline_totals.items():
                if totals["total"] != updated_totals[metric]["total"]:
                    raise ValueError(f"Denominator changed in {sku}/{mode}/{metric}")
            scope_rows = []
            for key, row in baseline.items():
                if key not in updated:
                    state, evidence, reason = "HIT", display((args.after / suffix).resolve()), "Hit in the native URG union."
                else:
                    state, evidence, reason = qualify(row, sku, mode, candidates, proofs, supplemental)
                scope_rows.append(dict(sku=sku, mode=mode, **row, disposition=state, evidence=evidence,
                                       reason=reason, approved=False))
            summary[f"{sku}/{mode}"] = dict(
                before=baseline_totals, after=updated_totals,
                newly_hit=dict(Counter(r["metric"] for r in scope_rows if r["disposition"] == "HIT")),
                remaining=dict(Counter(r["metric"] for r in scope_rows if r["disposition"] != "HIT")),
                candidates=dict(Counter(r["metric"] for r in scope_rows if r["disposition"] == "READY_FOR_REVIEW")),
                approved=0, approved_adjusted=None,
                before_dashboard_sha256=sha(args.before / suffix / "dashboard.txt"),
                after_dashboard_sha256=sha(args.after / suffix / "dashboard.txt"),
            )
            ledger.extend(scope_rows)

    # Stable compressed output keeps the complete instance-level inventory compact.
    data_path = args.output / "CODE_BIN_CLOSURE.csv.gz"
    with data_path.open("wb") as raw, gzip.GzipFile(fileobj=raw, mode="wb", mtime=0) as stream:
        with io.TextIOWrapper(stream, newline="") as handle:
            writer = csv.DictWriter(handle, fieldnames=list(ledger[0]), lineterminator="\n")
            writer.writeheader()
            writer.writerows(ledger)
    (args.output / "CODE_COVERAGE.json").write_text(json.dumps(summary, indent=2) + "\n")
    (args.output / "PARALLEL_DPD_BINDING.json").write_text(json.dumps({"parallel_dpd": binding, "static_rtl": static_bindings}, indent=2) + "\n")


if __name__ == "__main__":
    main()
