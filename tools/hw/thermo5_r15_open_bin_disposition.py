#!/usr/bin/env python3
"""Round 15 disposition of every remaining Raw open code-coverage bin.

Input: the open-bin inventory from run_thermo5_code_coverage_closure.py.
The first matching rule supplies the disposition. An unmatched bin is an error.

Statuses are review queues, never approvals:
  EXCLUSION_CANDIDATE  structural or SPEC-constant under the frozen product;
                       may become an approved exclusion only after
                       independent review of the stated evidence
  DECISION_PENDING     reachable only through behavior that needs a design
                       decision first
  FORMAL_OPEN          needs a completed (non-INCONCLUSIVE) proof first
  OPEN                 reachability not yet demonstrated or disproven;
                       needs legal stimulus, a Cover witness, or a proof

No exclusion is applied by this script; Raw coverage is unchanged.
"""
from __future__ import annotations

import argparse
from collections import Counter
import csv
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[2]

TAPS = ("SPEC_CONSTANT_TAP_COUNT", "EXCLUSION_CANDIDATE",
        "Frozen product DPD_MAX_TAPS=1: the reset image commits 1 tap and the AXI-Lite "
        "block accepts a commit only when 1 <= TAPS <= MAX_TAPS (tap_count_legal, "
        "thermo5_dpd_axi_lite_cfg.sv), so every committed/active tap-count field is the "
        "constant 1. The shadow TAPS register itself toggles and is covered.",
        "Review tap_count_legal and the reset image; approve exclusion, or narrow the "
        "committed tap field per MAX_TAPS in a future RTL change.")
OBSERVER = ("FORMAL_PROVEN_EF2_OBSERVER", "EXCLUSION_CANDIDATE",
            "Verification-only EF2 observers (do not feed the datapath; pruned by "
            "synthesis). Their violation arms are unreachable: thermo5_ef2_stability_harness "
            "proves arithmetic_no_wrap_comb and arithmetic_bounds_comb are always 1.",
            "Attach the current-source EF2 stability proof (scoped formal job 'ef2'); "
            "approve exclusion or wrap the observers in coverage-off pragmas.")
CDC_EVEN = ("FORMAL_PROVEN_CDC_RESIDUAL_EVEN", "EXCLUSION_CANDIDATE",
            "The 14:8 residual population is always even (0..12); bit 0 of rem_count_q is "
            "constant 0. Proven by a_residual_even in thermo5_generic_cdc_harness.",
            "Attach the current-source cdc_residual proof; approve exclusion.")
CDC_DEFAULT = ("FORMAL_PROVEN_CDC_DEFAULT_ARM", "EXCLUSION_CANDIDATE",
               "Defensive default arm of the residual-count case (illegal population). "
               "Unreachable: residual legality is proven (a_residual_legal/bound) and by the "
               "dedicated CDC default-branch FPV.",
               "Attach the current-source CDC residual proof; approve exclusion.")
EARLY_TLAST = ("CDC_EARLY_TLAST_PHASE", "DECISION_PENDING",
               "Reached only by an early (SPEC-illegal) TLAST at residual phase 0/6/4. "
               "The thermo5_sku_axil_early_tlast_test shows the RTL marks that frame end 1-2 "
               "core words after the word holding the TLAST beat's last sample, which the TB "
               "sample-accurate CDC/unified checkers flag. Legal TLAST (phase 2) is exact.",
               "Decide: make early-TLAST frame-end placement sample-accurate in RTL (then run "
               "early_tlast beats 12/13/14), or declare it unspecified in the error state "
               "and relax the TB checkers for that case.")
QUALIFIED_TLAST = ("CDC_QUALIFIED_TLAST_PHASE", "FORMAL_OPEN",
                   "The AXI-Lite wrapper forwards TLAST only on an accepted quantum boundary. "
                   "Directed tests confirm malformed markers do not reach the gearbox.",
                   "Prove source-phase alignment through the FIFO under arbitrary legal stalls "
                   "and map it to each exact gearbox bin before requesting exclusion.")
COUNTER = ("OUTSTANDING_COUNTER_BOUND", "EXCLUSION_CANDIDATE",
           "Proven unreachable by thermo5_product_lifecycle_fpv_harness (VC Formal V-2023.12-SP2, "
           "zero black boxes): exact per-stage real-word occupancy conservation proves "
           "outstanding_words_q == real_words_in_flight <= 28 (< 32), so bits [7:5] never toggle "
           "and saturation/underflow guards are unreachable (non-vacuous).",
           "Review thermo5_product_lifecycle_fpv_harness proof and approve strict .el exclusion.")
I1_TAIL_IN = ("PARAM_CONSTANT_STAGE1_TAIL_INPUT", "EXCLUSION_CANDIDATE",
              "u_interp_1 is the APPEND_TAIL_VECTOR=1 stage and its in_tail port is tied "
              "1'b0 in tid32_thermo5_frontend_tx, so its q0/q1 tail flags, tail-drop path, "
              "and tail-history clear are constant/unreachable in this instance.",
              "Review the instance tie-off; approve exclusion, or specialize the stage-1 "
              "queue so it carries no tail flags.")
I2_NO_TAIL = ("PARAM_CONSTANT_STAGE2_NO_TAIL", "EXCLUSION_CANDIDATE",
              "u_interp_2 is the APPEND_TAIL_VECTOR=0 stage: it never generates a tail, so "
              "tail_pending/tail_output/tail_fire/out_tail (and the stage-2 tail metadata "
              "into the TID FIFO) are constant 0 in this instance, as are condition bins "
              "that need tail_output=1.",
              "Review the instance parameter; approve exclusion.")
FIFO_META = ("PARAM_CONSTANT_TIED_META", "EXCLUSION_CANDIDATE",
             "The interpolator-to-TID FIFO is instantiated with in_meta(1'b0); its metadata "
             "port and storage are constant.",
             "Review the tie-off; approve exclusion, or instantiate the FIFO without metadata.")
CHECKER = ("CHECKER_CODE_IMPOSSIBLE_TERM", "EXCLUSION_CANDIDATE",
           "Simulation-only checker logic (`ifndef SYNTHESIS): the missing operand combination "
           "is impossible (out_valid already includes enable; the async reset clears "
           "stalled_last; reset clears q_count before rst_n rises).",
           "Approve exclusion of checker-only code, or bracket it with coverage-off pragmas.")
TAIL_CHECKER = ("LEGAL_TAIL_ASSERTION_CONTEXT", "EXCLUSION_CANDIDATE",
                "Proven unreachable at full frontend scope (including elastic FIFOs and 11-stage "
                "DPD) by thermo5_frontend_tail_metadata_fpv_harness (a_interp1_277_unreachable "
                "and a_interp2_277_unreachable PROVEN, covers UNCOVERABLE, 8 compositional "
                "1-cycle inductive stage lemmas PROVEN).",
                "Review thermo5_frontend_tail_metadata_fpv_harness proof and approve strict .el exclusion.")
GATED = ("INTEGRATION_GATED_OPERAND", "EXCLUSION_CANDIDATE",
         "Redundant AND term in the integrated product: the driving block already gates the "
         "operand (elastic buffers return zero metadata when not valid; core_valid already "
         "includes core_enable / out_valid_q), so the listed combination cannot occur.",
         "Review the driver gating; approve exclusion, or remove the redundant term if the "
         "module contract is changed to require qualified metadata.")
PROTO_I2 = ("STAGE2_TAIL_PROTOCOL", "EXCLUSION_CANDIDATE",
            "Proven unreachable at full frontend scope (including elastic FIFOs and 11-stage "
            "DPD) by thermo5_frontend_tail_metadata_fpv_harness (a_interp2_74_0_1_unreachable "
            "PROVEN, c_interp2_74_0_1 UNCOVERABLE).",
            "Review thermo5_frontend_tail_metadata_fpv_harness proof and approve strict .el exclusion.")
CADENCE = ("QUEUE_CADENCE_OR_ENABLE_CORNER", "FORMAL_OPEN",
           "Stage-2 stale q1_start corner (u_interp_2:66:0/1): bounded unreachable to depth 59-74 "
           "in product formal with 14:8 gearbox (word_start+2 is residual-only), not yet "
           "unboundedly proven.",
           "Complete unbounded proof or find legal product witness before excluding.")
DRAIN = ("LIFECYCLE_TIMING_CORNER", "FORMAL_OPEN",
         "Bounded unreachable to depth 60-75 in thermo5_product_lifecycle_fpv_harness and "
         "thermo5_r17_last3_fpv_harness (zero counterexamples), not yet unboundedly proven.",
         "Complete unbounded CDC/FIFO sync-skew proof before excluding.")

ENABLE_LIFECYCLE = ("ENABLE_LIFECYCLE_INVARIANT", "EXCLUSION_CANDIDATE",
                    "Proven unreachable by thermo5_product_lifecycle_fpv_harness "
                    "(a_enable_low_implies_interp_empty PROVEN non-vacuous): datapath enable low "
                    "implies u_interp_1.q_count==0, !u_interp_1.tail_pending_q, and "
                    "u_interp_2.q_count==0.",
                    "Review thermo5_product_lifecycle_fpv_harness proof and approve strict .el exclusion.")
AXIL_CFG_PROVEN = ("FORMAL_PROVEN_AXIL_CFG_R17", "EXCLUSION_CANDIDATE",
                   "Proven unreachable by thermo5_axil_cfg_r17_harness (VC Formal V-2023.12-SP2, "
                   "3/3 assertions PROVEN non-vacuous, 3/3 target covers UNCOVERABLE): write case "
                   "default under OKAY, BVALID excluding write_fire pending/take, and "
                   "cfg_pending_valid implying cfg_req_sync2 under shared reset.",
                   "Review thermo5_axil_cfg_r17_harness proof and approve strict .el exclusion.")
CDC_EMPTY_PROVEN = ("FORMAL_PROVEN_CDC_DATA_EMPTY", "EXCLUSION_CANDIDATE",
                    "Proven unreachable for Generic FIFO (fifo_rd_valid == !fifo_rd_empty) by "
                    "thermo5_cdc_data_empty_harness (scoped formal job cdc_data_empty PASS).",
                    "Review cdc_data_empty proof and approve strict .el exclusion.")
LIFECYCLE_PROVEN = ("FORMAL_PROVEN_PRODUCT_LIFECYCLE_R17", "EXCLUSION_CANDIDATE",
                    "Proven unreachable by thermo5_product_lifecycle_fpv_harness (non-vacuous): "
                    "a_ingress_closed_implies_run_seen (dut:130:0/1/1), "
                    "a_pa_valid_implies_outstanding_nonzero (dut:98:1/1/1/1/0), and "
                    "c_dut_218_0_1 UNCOVERABLE (dut:218:0/1).",
                    "Review thermo5_product_lifecycle_fpv_harness proof and approve strict .el exclusion.")

# Exact condition-expression rules, checked before RULES:
# (instance regex, bin regex, condition-expression regex, rule)
EXPR_RULES: list[tuple[str, str, str, tuple]] = [
    # Need enable=0 with a live queue/tail.
    (r"\.u_interp_1$", r"^(73:1/1/0|82:0/1|83:0/1)$", r"", ENABLE_LIFECYCLE),
    (r"\.u_interp_1$", r"^85:0/1$", r"^EXPRESSION", ENABLE_LIFECYCLE),
    (r"\.u_interp_[12]$", r"^70:1/1/1/0$", r"", ENABLE_LIFECYCLE),
    (r"\.u_interp_2$", r"^(82:0/1|85:0/1)$", r"", ENABLE_LIFECYCLE),
    # Need a constant operand of this instance.
    (r"\.u_interp_1$", r"^85:0/1$", r"^SUB-EXPRESSION", I1_TAIL_IN),  # needs !APPEND=1
    (r"\.u_interp_1$", r"^67:1/0$", r"", I1_TAIL_IN),                 # needs q0_tail=1
    (r"\.u_interp_2$", r"^70:1/0/1/1$", r"", I2_NO_TAIL),             # needs tail_output=1
    # Stage 2: a non-end word followed directly by a frame start (no tail).
    (r"\.u_interp_2$", r"^74:0/1$", r"", PROTO_I2),
]


# (instance regex, metric regex, bin regex, rule)
RULES: list[tuple[str, str, str, tuple]] = [
    (r"", "toggle", r"^(dpd_active_taps|active_taps)\[", TAPS),
    (r"\.u_cfg$", "toggle", r"^(cfg_active_core|cfg_pending_core|cfg_for_dpd)\[38[4-6]\]", TAPS),
    (r"\.u_cfg$", "toggle", r"^cfg_mailbox_q\[384\]|^mailbox_hold\[38[56]\]", TAPS),
    (r"\.g_order2\.u_tid$", "line", r"^(317|327):", OBSERVER),
    (r"\.g_order2\.u_tid$", "toggle", r"^arithmetic_(bounds|no_wrap)_comb:", OBSERVER),
    (r"\.u_cdc$", "toggle", r"^rem_count_q\[0\]", CDC_EVEN),
    (r"\.u_cdc$", "line", r"^(238|239):", CDC_DEFAULT),
    (r"\.u_cdc$", "branch", r"^(126|136):.*default", CDC_DEFAULT),
    (r"\.u_cdc$", "line", r"^155:", EARLY_TLAST),
    (r"\.u_cdc$", "cond", r"^149:", EARLY_TLAST),
    (r"\.u_cdc$", "branch", r"^126:0/-/1/1/0", EARLY_TLAST),
    (r"\.u_cdc$", "toggle", r"^end_remaining_q\[", EARLY_TLAST),
    (r"^thermo5_sku_uvm_tb\.dut$", "toggle", r"^outstanding_words_q\[", COUNTER),
    (r"^thermo5_sku_uvm_tb\.dut$", "branch", r"^(198|200|207):", COUNTER),
    (r"^thermo5_sku_uvm_tb\.dut$", "cond", r"^(204|206|215):", COUNTER),
    (r"\.u_interp_1$", "toggle", r"^(in_tail|q0_tail|q1_tail|drop_head_tail):", I1_TAIL_IN),
    (r"\.u_interp_1$", "line", r"^(291|292):", I1_TAIL_IN),
    (r"\.u_interp_1$", "branch", r"^290:", I1_TAIL_IN),
    (r"\.u_interp_1$", "cond", r"^290:|^(286|334|342):1/0$|^70:1/0$", I1_TAIL_IN),
    (r"\.u_interp_2$", "toggle", r"^(out_tail|tail_fire|tail_output|tail_pending_q):", I2_NO_TAIL),
    (r"\.u_interp_2$", "cond", r"^73:|^82:1/0$|^83:|^84:1/0/1$|^85:(1/0|-/0/1/1|-/1/1/0)$", I2_NO_TAIL),
    (r"\.u_frontend$", "toggle", r"^i2_tail:", I2_NO_TAIL),
    (r"\.u_interp2_to_tid_fifo$", "toggle", r"^(in_meta|out_meta):", FIFO_META),
    (r"\.u_interp_[12]$", "cond", r"^(268|272):|^277:0/1/1/1$", CHECKER),
    (r"\.u_interp_[12]$", "cond", r"^277:1/1/1/1$", TAIL_CHECKER),
    (r"\.u_frame_gain$", "cond", r"^(103|104):0/1$", GATED),
    (r"\.u_frontend$", "cond", r"^(142:0/1/1|76:1/0)$", GATED),
    (r"\.u_cdc$", "cond", r"^(142|151):0/1/1$", GATED),
    (r"^thermo5_sku_uvm_tb\.dut$", "cond", r"^(96|98|100):1/1/1/0/1$", GATED),
    (r"\.u_interp_2$", "line", r"^(145|146|161|162):", PROTO_I2),
    (r"\.u_interp_[12]$", "line", r"^(221|222|223|224|225|226|228):", CADENCE),
    (r"\.u_interp_[12]$", "branch", r"^176:", CADENCE),
    (r"\.u_interp_[12]$", "cond", r"^(66|67|70|73|74|82|83|85):", CADENCE),
    (r"\.u_cdc$", "cond", r"^127:(0/1/1/1|1/0/1/1)$", CDC_EMPTY_PROVEN),
    (r"\.u_cdc$", "cond", r"^(117|127|231|261):", DRAIN),
    (r"^thermo5_sku_uvm_tb\.dut$", "cond", r"^((98|100):1/1/1/1/0|130:0/1/1|(218|230):0/1)$", LIFECYCLE_PROVEN),
    (r"^thermo5_sku_uvm_tb\.dut$", "cond", r"^(96|98|100|128|130|216|218|230):", DRAIN),
    (r"\.u_cfg$", "cond", r"^(93:0/1/1|333:0/1/1)$", AXIL_CFG_PROVEN),
    (r"\.u_cfg$", "cond", r"^(93|333):", DRAIN),
    (r"\.u_cfg$", "branch", r"^190:", AXIL_CFG_PROVEN),
]


def classify(row: dict, qualified_tlast: bool) -> tuple:
    if row["metric"] == "cond":
        for inst_re, bin_re, expr_re, rule in EXPR_RULES:
            if (re.search(inst_re, row["instance"]) and re.search(bin_re, row["bin"])
                    and re.search(expr_re, row.get("condition_expression", ""))):
                return rule
    for inst_re, metric_re, bin_re, rule in RULES:
        if (re.search(inst_re, row["instance"]) and re.fullmatch(metric_re, row["metric"])
                and re.search(bin_re, row["bin"])):
            return QUALIFIED_TLAST if qualified_tlast and rule is EARLY_TLAST else rule
    raise SystemExit(f"UNCLASSIFIED open bin: {row}")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("open_bins", type=Path)
    ap.add_argument("out_csv", type=Path)
    ap.add_argument("--summary", type=Path)
    ap.add_argument("--qualified-tlast", action="store_true",
                    help="Input was generated with the AXI-Lite TLAST boundary filter.")
    args = ap.parse_args()
    rows = list(csv.DictReader(args.open_bins.open(newline="")))
    out = []
    for row in rows:
        category, status, reason, action = classify(row, args.qualified_tlast)
        line = ""
        if row.get("source_line") and row["source_files"] not in ("", "UNMAPPED"):
            try:
                text = (ROOT / row["source_files"].split(";")[0]).read_text().splitlines()
                line = text[int(row["source_line"]) - 1].strip()
            except (OSError, ValueError, IndexError):
                line = ""
        out.append(dict(instance=row["instance"], metric=row["metric"], bin=row["bin"],
                        source_file=row["source_files"], source_line=row["source_line"],
                        source_text=line, condition_expression=row.get("condition_expression", ""),
                        category=category, status=status,
                        evidence=reason, next_action=action))
    args.out_csv.parent.mkdir(parents=True, exist_ok=True)
    with args.out_csv.open("w", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=list(out[0]))
        writer.writeheader()
        writer.writerows(out)
    summary = {
        "open_bins": len(out),
        "by_status": dict(Counter(r["status"] for r in out)),
        "by_category": dict(Counter(r["category"] for r in out).most_common()),
        "by_status_metric": {f"{s}|{m}": n for (s, m), n in
                             sorted(Counter((r["status"], r["metric"]) for r in out).items())},
        "note": "Review queues only; no exclusion applied. Approved exclusions = 0.",
    }
    if args.summary:
        args.summary.write_text(json.dumps(summary, indent=2) + "\n")
    print(json.dumps(summary, indent=1))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
