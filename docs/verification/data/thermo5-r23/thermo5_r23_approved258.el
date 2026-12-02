// ============================================================================
// OFFICIALLY APPROVED EXCLUSION FILE — Thermo5 Round 23 Final 100% Signoff
// Approved by: Project Owner (explicit user sign-off on 2026-12-02)
// Bound Post-ECO RTL Checkpoint: 4bb4c40
// Bound Round 21 Approval Commit: 500dad4 (255 exclusions)
// Bound Round 23 Formal/Audit Checkpoint: 1411629 (+3 final exclusions)
// Bound Frozen SKU ONLY:
//   top=tid32_thermo5_axi_lite_axis_frontend_tx, W=16, GAIN_W=16, STEP=5120,
//   TIDSM_ORDER=2, DPD_MAX_TAPS=1, INTERP_TAPS=2, INTERP_CENTERED_CUBIC=1,
//   BYPASS_DPD=0, FPGA_USE_XPM_FIFO=0 (Generic FIFO)
// Final 3 Round 23 Approved Exclusions:
//   - C1 (dut:100:1/0/1/1/1): FORMAL_PROVEN_C1_PREDICATE_DECOMP (7/7 PROVEN, 5/5 UNCOVERABLE)
//   - C2 (u_cdc:231:0/1/1): FORMAL_PROVEN_C2_FIFO_VISIBILITY (8/8 PROVEN, c_c2 UNCOVERABLE)
//   - C3 (u_interp_2:66:0/1): INVALID_SLOT_OBSERVATIONAL_IRRELEVANCE (22/22 PROVEN;
//     locally reachable at depth 6, explicitly NOT an unreachability claim)
// ============================================================================

CHECKSUM: "1079475505 1118683432"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_interp1_centered.u_interp_1
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 37"
// Category: PARAM_CONSTANT_STAGE1_TAIL_INPUT | Bin: in_tail:1_to_0
Toggle 1to0 in_tail "net in_tail"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 37"
// Category: PARAM_CONSTANT_STAGE1_TAIL_INPUT | Bin: in_tail:0_to_1
Toggle 0to1 in_tail "net in_tail"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 55"
// Category: PARAM_CONSTANT_STAGE1_TAIL_INPUT | Bin: q0_tail:1_to_0
Toggle 1to0 q0_tail "logic q0_tail"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 55"
// Category: PARAM_CONSTANT_STAGE1_TAIL_INPUT | Bin: q0_tail:0_to_1
Toggle 0to1 q0_tail "logic q0_tail"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 56"
// Category: PARAM_CONSTANT_STAGE1_TAIL_INPUT | Bin: q1_tail:1_to_0
Toggle 1to0 q1_tail "logic q1_tail"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 56"
// Category: PARAM_CONSTANT_STAGE1_TAIL_INPUT | Bin: q1_tail:0_to_1
Toggle 0to1 q1_tail "logic q1_tail"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 69"
// Category: PARAM_CONSTANT_STAGE1_TAIL_INPUT | Bin: drop_head_tail:1_to_0
Toggle 1to0 drop_head_tail "net drop_head_tail"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 69"
// Category: PARAM_CONSTANT_STAGE1_TAIL_INPUT | Bin: drop_head_tail:0_to_1
Toggle 0to1 drop_head_tail "net drop_head_tail"

CHECKSUM: "1079475505 2013862851"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_interp1_centered.u_interp_1
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 291"
// Category: PARAM_CONSTANT_STAGE1_TAIL_INPUT | Bin: 291:0
Block 68 "4020609713" "history_i <= '0;"

CHECKSUM: "1079475505 2256758019"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_interp2_centered.u_interp_2
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 66"
// Category: INVALID_SLOT_OBSERVATIONAL_IRRELEVANCE | Bin: 66:0/1
Condition 10 "3931790402" "((q_count == 2'h2) && q1_start) 1 -1" (1 "01")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 70"
// Category: PARAM_CONSTANT_STAGE2_NO_TAIL | Bin: 70:1/0/1/1
Condition 19 "2474396749" "(can_emit_head && ((!tail_output)) && out_ready && enable) 1 -1" (2 "1011")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 70"
// Category: ENABLE_LIFECYCLE_INVARIANT | Bin: 70:1/1/1/0
Condition 19 "2474396749" "(can_emit_head && ((!tail_output)) && out_ready && enable) 1 -1" (4 "1110")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 73"
// Category: PARAM_CONSTANT_STAGE2_NO_TAIL | Bin: 73:1/0/1
Condition 21 "3546188172" "(tail_output && out_ready && enable) 1 -1" (2 "101")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 73"
// Category: PARAM_CONSTANT_STAGE2_NO_TAIL | Bin: 73:1/1/0
Condition 21 "3546188172" "(tail_output && out_ready && enable) 1 -1" (3 "110")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 73"
// Category: PARAM_CONSTANT_STAGE2_NO_TAIL | Bin: 73:1/1/1
Condition 21 "3546188172" "(tail_output && out_ready && enable) 1 -1" (4 "111")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 74"
// Category: STAGE2_TAIL_PROTOCOL | Bin: 74:0/1
Condition 22 "385544075" "(q0_end || next_is_boundary) 1 -1" (2 "01")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 82"
// Category: ENABLE_LIFECYCLE_INVARIANT | Bin: 82:0/1
Condition 27 "111845688" "(enable && (tail_output || can_emit_head)) 1 -1" (1 "01")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 82"
// Category: PARAM_CONSTANT_STAGE2_NO_TAIL | Bin: 82:1/0
Condition 28 "1514506743" "(tail_output || can_emit_head) 1 -1" (3 "10")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 83"
// Category: PARAM_CONSTANT_STAGE2_NO_TAIL | Bin: 83:0/1
Condition 29 "3656465195" "(out_valid && tail_output) 1 -1" (1 "01")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 83"
// Category: PARAM_CONSTANT_STAGE2_NO_TAIL | Bin: 83:1/1
Condition 29 "3656465195" "(out_valid && tail_output) 1 -1" (3 "11")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 84"
// Category: PARAM_CONSTANT_STAGE2_NO_TAIL | Bin: 84:1/0/1
Condition 30 "92214852" "(out_valid && ((!tail_output)) && q0_start) 1 -1" (2 "101")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 85"
// Category: ENABLE_LIFECYCLE_INVARIANT | Bin: 85:0/1
Condition 31 "3304837916" "(out_valid && (tail_output || (((!APPEND_TAIL_VECTOR)) && (q_count == 2'h2) && q1_tail && ((!q0_tail))))) 1 -1" (1 "01")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 85"
// Category: PARAM_CONSTANT_STAGE2_NO_TAIL | Bin: 85:1/0
Condition 32 "2091290270" "(tail_output || (((!APPEND_TAIL_VECTOR)) && (q_count == 2'h2) && q1_tail && ((!q0_tail)))) 1 -1" (3 "10")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 85"
// Category: PARAM_CONSTANT_STAGE2_NO_TAIL | Bin: 85:-/1/1/0
Condition 33 "2448511376" "(((!APPEND_TAIL_VECTOR)) && (q_count == 2'h2) && q1_tail && ((!q0_tail))) 1 -1" (3 "-110")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 268"
// Category: CHECKER_CODE_IMPOSSIBLE_TERM | Bin: 268:0/1/1
Condition 5 "1786844295" "(enable && out_valid && ((!out_ready))) 1 -1" (1 "011")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 272"
// Category: CHECKER_CODE_IMPOSSIBLE_TERM | Bin: 272:0/1
Condition 6 "3639183501" "(rst_n && stalled_last) 1 -1" (1 "01")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 277"
// Category: CHECKER_CODE_IMPOSSIBLE_TERM | Bin: 277:0/1/1/1
Condition 7 "121961774" "(rst_n && (q_count == 2'h2) && q0_end && ((!q1_start))) 1 -1" (1 "0111")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 277"
// Category: LEGAL_TAIL_ASSERTION_CONTEXT | Bin: 277:1/1/1/1
Condition 7 "121961774" "(rst_n && (q_count == 2'h2) && q0_end && ((!q1_start))) 1 -1" (5 "1111")

CHECKSUM: "1079475505 2410533324"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_interp1_centered.u_interp_1
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 67"
// Category: PARAM_CONSTANT_STAGE1_TAIL_INPUT | Bin: 67:1/0
Condition 14 "1856608757" "(((q_count == 2'h2) || ((q_count == 2'b1) && q0_end)) && ((!q0_tail))) 1 -1" (2 "10")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 70"
// Category: PARAM_CONSTANT_STAGE1_TAIL_INPUT | Bin: 70:1/0
Condition 19 "2439389106" "(drop_head_tail || (can_emit_head && ((!tail_output)) && out_ready && enable)) 1 -1" (3 "10")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 70"
// Category: ENABLE_LIFECYCLE_INVARIANT | Bin: 70:1/1/1/0
Condition 20 "2474396749" "(can_emit_head && ((!tail_output)) && out_ready && enable) 1 -1" (4 "1110")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 73"
// Category: ENABLE_LIFECYCLE_INVARIANT | Bin: 73:1/1/0
Condition 22 "3546188172" "(tail_output && out_ready && enable) 1 -1" (3 "110")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 82"
// Category: ENABLE_LIFECYCLE_INVARIANT | Bin: 82:0/1
Condition 28 "111845688" "(enable && (tail_output || can_emit_head)) 1 -1" (1 "01")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 83"
// Category: ENABLE_LIFECYCLE_INVARIANT | Bin: 83:0/1
Condition 30 "3656465195" "(out_valid && tail_output) 1 -1" (1 "01")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 85"
// Category: ENABLE_LIFECYCLE_INVARIANT | Bin: 85:0/1
Condition 32 "3304837916" "(out_valid && (tail_output || (((((!APPEND_TAIL_VECTOR) && (q_count == 2'h2)) && q1_tail) && (!q0_tail))))) 1 -1" (1 "01")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 85"
// Category: PARAM_CONSTANT_STAGE1_TAIL_INPUT | Bin: 85:0/1
Condition 33 "2389087249" "(tail_output || (((((!APPEND_TAIL_VECTOR) && (q_count == 2'h2)) && q1_tail) && (!q0_tail)))) 1 -1" (2 "01")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 268"
// Category: CHECKER_CODE_IMPOSSIBLE_TERM | Bin: 268:0/1/1
Condition 6 "1786844295" "(enable && out_valid && ((!out_ready))) 1 -1" (1 "011")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 272"
// Category: CHECKER_CODE_IMPOSSIBLE_TERM | Bin: 272:0/1
Condition 7 "3639183501" "(rst_n && stalled_last) 1 -1" (1 "01")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 277"
// Category: CHECKER_CODE_IMPOSSIBLE_TERM | Bin: 277:0/1/1/1
Condition 8 "121961774" "(rst_n && (q_count == 2'h2) && q0_end && ((!q1_start))) 1 -1" (1 "0111")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 277"
// Category: LEGAL_TAIL_ASSERTION_CONTEXT | Bin: 277:1/1/1/1
Condition 8 "121961774" "(rst_n && (q_count == 2'h2) && q0_end && ((!q1_start))) 1 -1" (5 "1111")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 286"
// Category: PARAM_CONSTANT_STAGE1_TAIL_INPUT | Bin: 286:1/0
Condition 1 "4106624410" "(pop_head && ((!q0_tail))) 1 -1" (2 "10")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 290"
// Category: PARAM_CONSTANT_STAGE1_TAIL_INPUT | Bin: 290:0/1
Condition 2 "13887761" "(pop_head && q0_tail) 1 -1" (1 "01")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 290"
// Category: PARAM_CONSTANT_STAGE1_TAIL_INPUT | Bin: 290:1/1
Condition 2 "13887761" "(pop_head && q0_tail) 1 -1" (3 "11")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 334"
// Category: PARAM_CONSTANT_STAGE1_TAIL_INPUT | Bin: 334:1/0
Condition 10 "2118611292" "(pop_head && ((!q0_tail))) 1 -1" (2 "10")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 342"
// Category: PARAM_CONSTANT_STAGE1_TAIL_INPUT | Bin: 342:1/0
Condition 3 "4106624410" "(pop_head && ((!q0_tail))) 1 -1" (2 "10")

CHECKSUM: "1079475505 2573592528"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_interp2_centered.u_interp_2
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 43"
// Category: PARAM_CONSTANT_STAGE2_NO_TAIL | Bin: out_tail:1_to_0
Toggle 1to0 out_tail "net out_tail"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 43"
// Category: PARAM_CONSTANT_STAGE2_NO_TAIL | Bin: out_tail:0_to_1
Toggle 0to1 out_tail "net out_tail"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 62"
// Category: PARAM_CONSTANT_STAGE2_NO_TAIL | Bin: tail_pending_q:1_to_0
Toggle 1to0 tail_pending_q "logic tail_pending_q"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 62"
// Category: PARAM_CONSTANT_STAGE2_NO_TAIL | Bin: tail_pending_q:0_to_1
Toggle 0to1 tail_pending_q "logic tail_pending_q"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 63"
// Category: PARAM_CONSTANT_STAGE2_NO_TAIL | Bin: tail_output:1_to_0
Toggle 1to0 tail_output "logic tail_output"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 63"
// Category: PARAM_CONSTANT_STAGE2_NO_TAIL | Bin: tail_output:0_to_1
Toggle 0to1 tail_output "logic tail_output"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 73"
// Category: PARAM_CONSTANT_STAGE2_NO_TAIL | Bin: tail_fire:1_to_0
Toggle 1to0 tail_fire "net tail_fire"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 73"
// Category: PARAM_CONSTANT_STAGE2_NO_TAIL | Bin: tail_fire:0_to_1
Toggle 0to1 tail_fire "net tail_fire"

CHECKSUM: "1079475505 3732153754"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_interp1_centered.u_interp_1
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv, LineNumber: 290"
// Category: PARAM_CONSTANT_STAGE1_TAIL_INPUT | Bin: 290:1
Branch 11 "296930630" "(pop_head && q0_tail)" (0) "(pop_head && q0_tail) 1"

CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[0].u_dpd
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:1_to_0
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:0_to_1
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:1_to_0
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:0_to_1
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:1_to_0
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:0_to_1
Toggle 0to1 active_taps [2] "net active_taps[2:0]"

CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[10].u_dpd
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:1_to_0
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:0_to_1
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:1_to_0
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:0_to_1
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:1_to_0
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:0_to_1
Toggle 0to1 active_taps [2] "net active_taps[2:0]"

CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[11].u_dpd
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:1_to_0
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:0_to_1
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:1_to_0
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:0_to_1
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:1_to_0
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:0_to_1
Toggle 0to1 active_taps [2] "net active_taps[2:0]"

CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[12].u_dpd
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:1_to_0
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:0_to_1
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:1_to_0
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:0_to_1
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:1_to_0
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:0_to_1
Toggle 0to1 active_taps [2] "net active_taps[2:0]"

CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[13].u_dpd
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:1_to_0
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:0_to_1
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:1_to_0
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:0_to_1
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:1_to_0
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:0_to_1
Toggle 0to1 active_taps [2] "net active_taps[2:0]"

CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[14].u_dpd
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:1_to_0
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:0_to_1
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:1_to_0
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:0_to_1
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:1_to_0
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:0_to_1
Toggle 0to1 active_taps [2] "net active_taps[2:0]"

CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[15].u_dpd
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:1_to_0
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:0_to_1
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:1_to_0
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:0_to_1
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:1_to_0
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:0_to_1
Toggle 0to1 active_taps [2] "net active_taps[2:0]"

CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[1].u_dpd
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:1_to_0
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:0_to_1
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:1_to_0
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:0_to_1
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:1_to_0
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:0_to_1
Toggle 0to1 active_taps [2] "net active_taps[2:0]"

CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[2].u_dpd
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:1_to_0
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:0_to_1
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:1_to_0
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:0_to_1
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:1_to_0
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:0_to_1
Toggle 0to1 active_taps [2] "net active_taps[2:0]"

CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[3].u_dpd
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:1_to_0
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:0_to_1
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:1_to_0
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:0_to_1
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:1_to_0
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:0_to_1
Toggle 0to1 active_taps [2] "net active_taps[2:0]"

CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[4].u_dpd
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:1_to_0
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:0_to_1
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:1_to_0
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:0_to_1
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:1_to_0
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:0_to_1
Toggle 0to1 active_taps [2] "net active_taps[2:0]"

CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[5].u_dpd
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:1_to_0
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:0_to_1
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:1_to_0
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:0_to_1
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:1_to_0
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:0_to_1
Toggle 0to1 active_taps [2] "net active_taps[2:0]"

CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[6].u_dpd
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:1_to_0
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:0_to_1
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:1_to_0
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:0_to_1
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:1_to_0
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:0_to_1
Toggle 0to1 active_taps [2] "net active_taps[2:0]"

CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[7].u_dpd
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:1_to_0
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:0_to_1
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:1_to_0
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:0_to_1
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:1_to_0
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:0_to_1
Toggle 0to1 active_taps [2] "net active_taps[2:0]"

CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[8].u_dpd
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:1_to_0
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:0_to_1
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:1_to_0
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:0_to_1
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:1_to_0
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:0_to_1
Toggle 0to1 active_taps [2] "net active_taps[2:0]"

CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[9].u_dpd
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:1_to_0
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:0_to_1
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:1_to_0
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:0_to_1
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:1_to_0
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_memory_poly_core.v, LineNumber: 21"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:0_to_1
Toggle 0to1 active_taps [2] "net active_taps[2:0]"

CHECKSUM: "149214678 2457382502"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: thermo5_sku_uvm_tb.dut
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv, LineNumber: 207"
// Category: OUTSTANDING_COUNTER_BOUND | Bin: 207:0/2'b10/0/-/-/-
Branch 4 "2439108191" "(!core_aresetn)" (2) "(!core_aresetn) 0,2'b10 ,0,-,-,-"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv, LineNumber: 207"
// Category: OUTSTANDING_COUNTER_BOUND | Bin: 207:0/2'b01/-/0/-/-
Branch 4 "2439108191" "(!core_aresetn)" (4) "(!core_aresetn) 0,2'b01 ,-,0,-,-"

CHECKSUM: "149214678 3783265453"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: thermo5_sku_uvm_tb.dut
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv, LineNumber: 67"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: dpd_active_taps[0]:1_to_0
Toggle 1to0 dpd_active_taps [0] "logic dpd_active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv, LineNumber: 67"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: dpd_active_taps[0]:0_to_1
Toggle 0to1 dpd_active_taps [0] "logic dpd_active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv, LineNumber: 67"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: dpd_active_taps[1]:1_to_0
Toggle 1to0 dpd_active_taps [1] "logic dpd_active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv, LineNumber: 67"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: dpd_active_taps[1]:0_to_1
Toggle 0to1 dpd_active_taps [1] "logic dpd_active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv, LineNumber: 67"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: dpd_active_taps[2]:1_to_0
Toggle 1to0 dpd_active_taps [2] "logic dpd_active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv, LineNumber: 67"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: dpd_active_taps[2]:0_to_1
Toggle 0to1 dpd_active_taps [2] "logic dpd_active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv, LineNumber: 75"
// Category: OUTSTANDING_COUNTER_BOUND | Bin: outstanding_words_q[5]:1_to_0
Toggle 1to0 outstanding_words_q [5] "logic outstanding_words_q[7:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv, LineNumber: 75"
// Category: OUTSTANDING_COUNTER_BOUND | Bin: outstanding_words_q[5]:0_to_1
Toggle 0to1 outstanding_words_q [5] "logic outstanding_words_q[7:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv, LineNumber: 75"
// Category: OUTSTANDING_COUNTER_BOUND | Bin: outstanding_words_q[6]:1_to_0
Toggle 1to0 outstanding_words_q [6] "logic outstanding_words_q[7:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv, LineNumber: 75"
// Category: OUTSTANDING_COUNTER_BOUND | Bin: outstanding_words_q[6]:0_to_1
Toggle 0to1 outstanding_words_q [6] "logic outstanding_words_q[7:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv, LineNumber: 75"
// Category: OUTSTANDING_COUNTER_BOUND | Bin: outstanding_words_q[7]:1_to_0
Toggle 1to0 outstanding_words_q [7] "logic outstanding_words_q[7:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv, LineNumber: 75"
// Category: OUTSTANDING_COUNTER_BOUND | Bin: outstanding_words_q[7]:0_to_1
Toggle 0to1 outstanding_words_q [7] "logic outstanding_words_q[7:0]"

CHECKSUM: "149214678 4052689512"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: thermo5_sku_uvm_tb.dut
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv, LineNumber: 100"
// Category: FORMAL_PROVEN_C1_PREDICATE_DECOMP | Bin: 100:1/0/1/1/1
Condition 12 "3696473966" "(ingress_closed_c3 && core_data_empty && (outstanding_words_q == 8'b0) && ((!core_valid)) && ((!(|pa_valid)))) 1 -1" (2 "10111")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv, LineNumber: 100"
// Category: INTEGRATION_GATED_OPERAND | Bin: 100:1/1/1/0/1
Condition 12 "3696473966" "(ingress_closed_c3 && core_data_empty && (outstanding_words_q == 8'b0) && ((!core_valid)) && ((!(|pa_valid)))) 1 -1" (4 "11101")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv, LineNumber: 100"
// Category: FORMAL_PROVEN_PRODUCT_LIFECYCLE_R17 | Bin: 100:1/1/1/1/0
Condition 12 "3696473966" "(ingress_closed_c3 && core_data_empty && (outstanding_words_q == 8'b0) && ((!core_valid)) && ((!(|pa_valid)))) 1 -1" (5 "11110")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv, LineNumber: 215"
// Category: OUTSTANDING_COUNTER_BOUND | Bin: 215:0
Condition 3 "287317426" "(outstanding_words_q != 8'b0) 1 -1" (1 "0")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv, LineNumber: 230"
// Category: FORMAL_PROVEN_PRODUCT_LIFECYCLE_R17 | Bin: 230:0/1
Condition 24 "3998042283" "(core_tx_active_q && (startup_prefill_done || core_draining)) 1 -1" (1 "01")

CHECKSUM: "1620371992 2116808290"
ANNOTATION: "ModuleName: dsm_axis14_to_core8_cdc"
INSTANCE: thermo5_sku_uvm_tb.dut.u_cdc
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/axis/dsm_axis14_to_core8_cdc.sv, LineNumber: 127"
// Category: FORMAL_PROVEN_CDC_DATA_EMPTY | Bin: 127:0/1/1/1
Condition 14 "2040014910" "(fifo_rd_empty && ((!fifo_rd_valid)) && (rem_count_q == 4'b0) && ((!out_valid_q))) 1 -1" (1 "0111")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/axis/dsm_axis14_to_core8_cdc.sv, LineNumber: 127"
// Category: FORMAL_PROVEN_CDC_DATA_EMPTY | Bin: 127:1/0/1/1
Condition 14 "2040014910" "(fifo_rd_empty && ((!fifo_rd_valid)) && (rem_count_q == 4'b0) && ((!out_valid_q))) 1 -1" (2 "1011")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/axis/dsm_axis14_to_core8_cdc.sv, LineNumber: 151"
// Category: INTEGRATION_GATED_OPERAND | Bin: 151:0/1/1
Condition 1 "2335571838" "(core_valid && core_ready && core_frame_start) 1 -1" (1 "011")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/axis/dsm_axis14_to_core8_cdc.sv, LineNumber: 231"
// Category: FORMAL_PROVEN_C2_FIFO_VISIBILITY | Bin: 231:0/1/1
Condition 6 "696634657" "(stream_started_q && ((!out_valid_q)) && ((!core_drain))) 1 -1" (1 "011")

CHECKSUM: "1620371992 3270877686"
ANNOTATION: "ModuleName: dsm_axis14_to_core8_cdc"
INSTANCE: thermo5_sku_uvm_tb.dut.u_cdc
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/axis/dsm_axis14_to_core8_cdc.sv, LineNumber: 238"
// Category: FORMAL_PROVEN_CDC_DEFAULT_ARM | Bin: 238:0
Block 26 "1497096899" "out_valid_q <= 1'b0;"

CHECKSUM: "1620371992 3419508351"
ANNOTATION: "ModuleName: dsm_axis14_to_core8_cdc"
INSTANCE: thermo5_sku_uvm_tb.dut.u_cdc
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/axis/dsm_axis14_to_core8_cdc.sv, LineNumber: 59"
// Category: FORMAL_PROVEN_CDC_RESIDUAL_EVEN | Bin: rem_count_q[0]:1_to_0
Toggle 1to0 rem_count_q [0] "logic rem_count_q[3:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/axis/dsm_axis14_to_core8_cdc.sv, LineNumber: 59"
// Category: FORMAL_PROVEN_CDC_RESIDUAL_EVEN | Bin: rem_count_q[0]:0_to_1
Toggle 0to1 rem_count_q [0] "logic rem_count_q[3:0]"

CHECKSUM: "1620371992 3449220895"
ANNOTATION: "ModuleName: dsm_axis14_to_core8_cdc"
INSTANCE: thermo5_sku_uvm_tb.dut.u_cdc
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/axis/dsm_axis14_to_core8_cdc.sv, LineNumber: 136"
// Category: FORMAL_PROVEN_CDC_DEFAULT_ARM | Bin: 136:0/-/1/default/-/-/-/-/-
Branch 0 "646642398" "(!c_rst_n)" (16) "(!c_rst_n) 0,-,1,default,-,-,-,-,-"

CHECKSUM: "2341649013 2799043050"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: thermo5_sku_uvm_tb.dut.u_cfg
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 93"
// Category: FORMAL_PROVEN_AXIL_CFG_R17 | Bin: 93:0/1/1
Condition 21 "3019282608" "(((!s_axil_bvalid)) && (aw_pending || aw_take) && (w_pending || w_take)) 1 -1" (1 "011")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 333"
// Category: FORMAL_PROVEN_AXIL_CFG_R17 | Bin: 333:0/1/1
Condition 12 "650566998" "(cfg_req_sync2 && cfg_pending_valid && dpd_config_boundary) 1 -1" (1 "011")

CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: thermo5_sku_uvm_tb.dut.u_cfg
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 38"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: dpd_active_taps[0]:1_to_0
Toggle 1to0 dpd_active_taps [0] "logic dpd_active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 38"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: dpd_active_taps[0]:0_to_1
Toggle 0to1 dpd_active_taps [0] "logic dpd_active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 38"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: dpd_active_taps[1]:1_to_0
Toggle 1to0 dpd_active_taps [1] "logic dpd_active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 38"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: dpd_active_taps[1]:0_to_1
Toggle 0to1 dpd_active_taps [1] "logic dpd_active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 38"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: dpd_active_taps[2]:1_to_0
Toggle 1to0 dpd_active_taps [2] "logic dpd_active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 38"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: dpd_active_taps[2]:0_to_1
Toggle 0to1 dpd_active_taps [2] "logic dpd_active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 73"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: cfg_mailbox_q[384]:1_to_0
Toggle 1to0 cfg_mailbox_q [384] "logic cfg_mailbox_q[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 73"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: cfg_mailbox_q[384]:0_to_1
Toggle 0to1 cfg_mailbox_q [384] "logic cfg_mailbox_q[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 83"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: cfg_pending_core[384]:1_to_0
Toggle 1to0 cfg_pending_core [384] "logic cfg_pending_core[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 83"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: cfg_pending_core[384]:0_to_1
Toggle 0to1 cfg_pending_core [384] "logic cfg_pending_core[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 83"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: cfg_pending_core[385]:1_to_0
Toggle 1to0 cfg_pending_core [385] "logic cfg_pending_core[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 83"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: cfg_pending_core[385]:0_to_1
Toggle 0to1 cfg_pending_core [385] "logic cfg_pending_core[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 83"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: cfg_pending_core[386]:1_to_0
Toggle 1to0 cfg_pending_core [386] "logic cfg_pending_core[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 83"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: cfg_pending_core[386]:0_to_1
Toggle 0to1 cfg_pending_core [386] "logic cfg_pending_core[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 84"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: cfg_active_core[384]:1_to_0
Toggle 1to0 cfg_active_core [384] "logic cfg_active_core[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 84"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: cfg_active_core[384]:0_to_1
Toggle 0to1 cfg_active_core [384] "logic cfg_active_core[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 84"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: cfg_active_core[385]:1_to_0
Toggle 1to0 cfg_active_core [385] "logic cfg_active_core[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 84"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: cfg_active_core[385]:0_to_1
Toggle 0to1 cfg_active_core [385] "logic cfg_active_core[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 84"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: cfg_active_core[386]:1_to_0
Toggle 1to0 cfg_active_core [386] "logic cfg_active_core[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 84"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: cfg_active_core[386]:0_to_1
Toggle 0to1 cfg_active_core [386] "logic cfg_active_core[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 85"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: cfg_for_dpd[384]:1_to_0
Toggle 1to0 cfg_for_dpd [384] "logic cfg_for_dpd[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 85"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: cfg_for_dpd[384]:0_to_1
Toggle 0to1 cfg_for_dpd [384] "logic cfg_for_dpd[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 85"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: cfg_for_dpd[385]:1_to_0
Toggle 1to0 cfg_for_dpd [385] "logic cfg_for_dpd[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 85"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: cfg_for_dpd[385]:0_to_1
Toggle 0to1 cfg_for_dpd [385] "logic cfg_for_dpd[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 85"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: cfg_for_dpd[386]:1_to_0
Toggle 1to0 cfg_for_dpd [386] "logic cfg_for_dpd[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 85"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: cfg_for_dpd[386]:0_to_1
Toggle 0to1 cfg_for_dpd [386] "logic cfg_for_dpd[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 355"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: mailbox_hold[385]:1_to_0
Toggle 1to0 mailbox_hold [385] "logic mailbox_hold[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 355"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: mailbox_hold[385]:0_to_1
Toggle 0to1 mailbox_hold [385] "logic mailbox_hold[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 355"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: mailbox_hold[386]:1_to_0
Toggle 1to0 mailbox_hold [386] "logic mailbox_hold[386:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 355"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: mailbox_hold[386]:0_to_1
Toggle 0to1 mailbox_hold [386] "logic mailbox_hold[386:0]"

CHECKSUM: "2341649013 636777777"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: thermo5_sku_uvm_tb.dut.u_cfg
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv, LineNumber: 190"
// Category: FORMAL_PROVEN_AXIL_CFG_R17 | Bin: 190:0/-/-/-/-/1/0/-/default/-/-/-/-/-/-/-/-/-
Branch 5 "277962118" "(!s_axil_aresetn)" (32) "(!s_axil_aresetn) 0,-,-,-,-,1,0,-,default,-,-,-,-,-,-,-,-,-"

CHECKSUM: "2710960726 237746482"
ANNOTATION: "ModuleName: tid32_thermo5_frontend_tx"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_frontend_tx.sv, LineNumber: 76"
// Category: INTEGRATION_GATED_OPERAND | Bin: 76:1/0
Condition 1 "3839548452" "(in_valid && enable) 1 -1" (2 "10")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_frontend_tx.sv, LineNumber: 142"
// Category: INTEGRATION_GATED_OPERAND | Bin: 142:0/1/1
Condition 3 "4201114614" "(i1_buf_valid && i1_buf_ready && i1_buf_frame_start) 1 -1" (1 "011")

CHECKSUM: "2710960726 492359641"
ANNOTATION: "ModuleName: tid32_thermo5_frontend_tx"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_frontend_tx.sv, LineNumber: 43"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: dpd_active_taps[0]:1_to_0
Toggle 1to0 dpd_active_taps [0] "net dpd_active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_frontend_tx.sv, LineNumber: 43"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: dpd_active_taps[0]:0_to_1
Toggle 0to1 dpd_active_taps [0] "net dpd_active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_frontend_tx.sv, LineNumber: 43"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: dpd_active_taps[1]:1_to_0
Toggle 1to0 dpd_active_taps [1] "net dpd_active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_frontend_tx.sv, LineNumber: 43"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: dpd_active_taps[1]:0_to_1
Toggle 0to1 dpd_active_taps [1] "net dpd_active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_frontend_tx.sv, LineNumber: 43"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: dpd_active_taps[2]:1_to_0
Toggle 1to0 dpd_active_taps [2] "net dpd_active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_frontend_tx.sv, LineNumber: 43"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: dpd_active_taps[2]:0_to_1
Toggle 0to1 dpd_active_taps [2] "net dpd_active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_frontend_tx.sv, LineNumber: 60"
// Category: PARAM_CONSTANT_STAGE2_NO_TAIL | Bin: i2_tail:1_to_0
Toggle 1to0 i2_tail "logic i2_tail"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_frontend_tx.sv, LineNumber: 60"
// Category: PARAM_CONSTANT_STAGE2_NO_TAIL | Bin: i2_tail:0_to_1
Toggle 0to1 i2_tail "logic i2_tail"

CHECKSUM: "29755651 194409295"
ANNOTATION: "ModuleName: dsm_frame_gain_vector"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.u_frame_gain
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/frontend/dsm_frame_gain_vector.sv, LineNumber: 103"
// Category: INTEGRATION_GATED_OPERAND | Bin: 103:0/1
Condition 2 "3847952111" "(in_valid && in_frame_start) 1 -1" (1 "01")
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/frontend/dsm_frame_gain_vector.sv, LineNumber: 104"
// Category: INTEGRATION_GATED_OPERAND | Bin: 104:0/1
Condition 3 "3518324077" "(in_valid && in_frame_end) 1 -1" (1 "01")

CHECKSUM: "3336381305 1196405843"
ANNOTATION: "ModuleName: dpd_vector16_memory_poly"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.g_memory_dpd.u_memory_dpd
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_vector16_memory_poly.sv, LineNumber: 22"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:1_to_0
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_vector16_memory_poly.sv, LineNumber: 22"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[0]:0_to_1
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_vector16_memory_poly.sv, LineNumber: 22"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:1_to_0
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_vector16_memory_poly.sv, LineNumber: 22"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[1]:0_to_1
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_vector16_memory_poly.sv, LineNumber: 22"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:1_to_0
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/dpd/dpd_vector16_memory_poly.sv, LineNumber: 22"
// Category: SPEC_CONSTANT_TAP_COUNT | Bin: active_taps[2]:0_to_1
Toggle 0to1 active_taps [2] "net active_taps[2:0]"

CHECKSUM: "920586630 1622260075"
ANNOTATION: "ModuleName: tid32_cartesian_ef2_fs4_gt_tx"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.u_tid.g_branch[0].g_order2.u_tid
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 64"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: arithmetic_no_wrap_comb:1_to_0
Toggle 1to0 arithmetic_no_wrap_comb "logic arithmetic_no_wrap_comb"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 64"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: arithmetic_no_wrap_comb:0_to_1
Toggle 0to1 arithmetic_no_wrap_comb "logic arithmetic_no_wrap_comb"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 64"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: arithmetic_bounds_comb:1_to_0
Toggle 1to0 arithmetic_bounds_comb "logic arithmetic_bounds_comb"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 64"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: arithmetic_bounds_comb:0_to_1
Toggle 0to1 arithmetic_bounds_comb "logic arithmetic_bounds_comb"

CHECKSUM: "920586630 1622260075"
ANNOTATION: "ModuleName: tid32_cartesian_ef2_fs4_gt_tx"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.u_tid.g_branch[1].g_order2.u_tid
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 64"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: arithmetic_no_wrap_comb:1_to_0
Toggle 1to0 arithmetic_no_wrap_comb "logic arithmetic_no_wrap_comb"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 64"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: arithmetic_no_wrap_comb:0_to_1
Toggle 0to1 arithmetic_no_wrap_comb "logic arithmetic_no_wrap_comb"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 64"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: arithmetic_bounds_comb:1_to_0
Toggle 1to0 arithmetic_bounds_comb "logic arithmetic_bounds_comb"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 64"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: arithmetic_bounds_comb:0_to_1
Toggle 0to1 arithmetic_bounds_comb "logic arithmetic_bounds_comb"

CHECKSUM: "920586630 1622260075"
ANNOTATION: "ModuleName: tid32_cartesian_ef2_fs4_gt_tx"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.u_tid.g_branch[2].g_order2.u_tid
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 64"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: arithmetic_no_wrap_comb:1_to_0
Toggle 1to0 arithmetic_no_wrap_comb "logic arithmetic_no_wrap_comb"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 64"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: arithmetic_no_wrap_comb:0_to_1
Toggle 0to1 arithmetic_no_wrap_comb "logic arithmetic_no_wrap_comb"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 64"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: arithmetic_bounds_comb:1_to_0
Toggle 1to0 arithmetic_bounds_comb "logic arithmetic_bounds_comb"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 64"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: arithmetic_bounds_comb:0_to_1
Toggle 0to1 arithmetic_bounds_comb "logic arithmetic_bounds_comb"

CHECKSUM: "920586630 1622260075"
ANNOTATION: "ModuleName: tid32_cartesian_ef2_fs4_gt_tx"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.u_tid.g_branch[3].g_order2.u_tid
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 64"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: arithmetic_no_wrap_comb:1_to_0
Toggle 1to0 arithmetic_no_wrap_comb "logic arithmetic_no_wrap_comb"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 64"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: arithmetic_no_wrap_comb:0_to_1
Toggle 0to1 arithmetic_no_wrap_comb "logic arithmetic_no_wrap_comb"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 64"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: arithmetic_bounds_comb:1_to_0
Toggle 1to0 arithmetic_bounds_comb "logic arithmetic_bounds_comb"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 64"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: arithmetic_bounds_comb:0_to_1
Toggle 0to1 arithmetic_bounds_comb "logic arithmetic_bounds_comb"

CHECKSUM: "920586630 872404399"
ANNOTATION: "ModuleName: tid32_cartesian_ef2_fs4_gt_tx"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.u_tid.g_branch[0].g_order2.u_tid
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 317"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: 317:0
Block 8 "4161314845" "arithmetic_bounds_comb = 1'b0;"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 327"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: 327:0
Block 11 "3040271242" "arithmetic_no_wrap_comb = 1'b0;"

CHECKSUM: "920586630 872404399"
ANNOTATION: "ModuleName: tid32_cartesian_ef2_fs4_gt_tx"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.u_tid.g_branch[1].g_order2.u_tid
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 317"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: 317:0
Block 8 "4161314845" "arithmetic_bounds_comb = 1'b0;"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 327"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: 327:0
Block 11 "3040271242" "arithmetic_no_wrap_comb = 1'b0;"

CHECKSUM: "920586630 872404399"
ANNOTATION: "ModuleName: tid32_cartesian_ef2_fs4_gt_tx"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.u_tid.g_branch[2].g_order2.u_tid
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 317"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: 317:0
Block 8 "4161314845" "arithmetic_bounds_comb = 1'b0;"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 327"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: 327:0
Block 11 "3040271242" "arithmetic_no_wrap_comb = 1'b0;"

CHECKSUM: "920586630 872404399"
ANNOTATION: "ModuleName: tid32_cartesian_ef2_fs4_gt_tx"
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.u_tid.g_branch[3].g_order2.u_tid
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 317"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: 317:0
Block 8 "4161314845" "arithmetic_bounds_comb = 1'b0;"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv, LineNumber: 327"
// Category: FORMAL_PROVEN_EF2_OBSERVER | Bin: 327:0
Block 11 "3040271242" "arithmetic_no_wrap_comb = 1'b0;"

CHECKSUM: "935837611 1908431749"
ANNOTATION: "ModuleName: thermo5_vector_registered_ready_fifo ( parameter W=16,LANES=32,META_W=1 ) "
INSTANCE: thermo5_sku_uvm_tb.dut.u_frontend.u_interp2_to_tid_fifo
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_frontend_tx.sv, LineNumber: 244"
// Category: PARAM_CONSTANT_TIED_META | Bin: in_meta:1_to_0
Toggle 1to0 in_meta "net in_meta[0:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_frontend_tx.sv, LineNumber: 244"
// Category: PARAM_CONSTANT_TIED_META | Bin: in_meta:0_to_1
Toggle 0to1 in_meta "net in_meta[0:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_frontend_tx.sv, LineNumber: 249"
// Category: PARAM_CONSTANT_TIED_META | Bin: out_meta:1_to_0
Toggle 1to0 out_meta "net out_meta[0:0]"
ANNOTATION: "FileName: /home/ray/workspace/dsm_ip/rtl/tx_bandpass_if/tid32_thermo5_frontend_tx.sv, LineNumber: 249"
// Category: PARAM_CONSTANT_TIED_META | Bin: out_meta:0_to_1
Toggle 0to1 out_meta "net out_meta[0:0]"

