// ============================================================================
// OFFICIALLY APPROVED EXCLUSION FILE — Thermo5 V1.8 Signoff (EF1 axi_lite)
// Approved by: Project Owner (explicit user sign-off on 2026-12-08 09:12 SGT)
// Golden RTL (rtl/): UNMODIFIED
// Generated strictly from APPROVED rows in CODE_BIN_CLOSURE.csv.gz and
// APPROVED_SCOPED_WAIVER rows in FUNCTIONAL_BIN_CLOSURE_LEDGER.csv.
// Retained Obligations: SoC parent common-reset integration check (F012/F038)
// and SW RUN_ACTIVE-before-STOP / idle-before-RUN contract (F005-F010, F024-F029).
// ============================================================================

CHECKSUM: "1079475505 2013862851"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-last-mile.pWIWpt/interp_1/properties.txt#a_no_incoming_tail | Stage 1 has no incoming tail or queued tail.
Block 68 "4020609713" "history_i <= '0;"
CHECKSUM: "1620371992 3270877686"
ANNOTATION: "ModuleName: dsm_axis14_to_core8_cdc"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cdc
// Evidence: runs/v18-cov100.oppnlm/formal/cdc_default/properties.txt#a_exact_default_path_unreachable+a_product_residual_legal | 14:8 gearbox residual count remains in {0,2,4,6,8,10,12} (LSB always 0).
Block 26 "1497096899" "out_valid_q <= 1'b0;"
CHECKSUM: "2341649013 3164122874"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-coverage-targets.qtTpNQ/cfg_formal_exact/properties.txt#a_coeff_read_default_unreachable | Coefficient reads pass the masked-address decoder.
Block 16 "3170761531" "selected = '0;"
CHECKSUM: "2341649013 3164122874"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-coverage-targets.qtTpNQ/cfg_composed/properties.txt#a_mailbox_guard_unreachable | The mailbox cannot change while its request is tracked.
Block 106 "4105843154" "$error(\"thermo5 DPD CDC mailbox changed before acknowledgement\");"
CHECKSUM: "4288686842 2210417233"
ANNOTATION: "ModuleName: tid32_cartesian_fs4_gt_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_tidsm_product.u_tid.g_branch[0].g_order1.u_tid
// Evidence: STATIC_ELABORATION_EF1_PARAMS | Elaboration fixes CHANNELS=32 and VALID_BANKS=8, falsifying the initial guard.
Block 2 "511668577" "$error(\"CHANNELS must be even and divisible by VALID_BANKS\");"
CHECKSUM: "4288686842 2210417233"
ANNOTATION: "ModuleName: tid32_cartesian_fs4_gt_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_tidsm_product.u_tid.g_branch[1].g_order1.u_tid
// Evidence: STATIC_ELABORATION_EF1_PARAMS | Elaboration fixes CHANNELS=32 and VALID_BANKS=8, falsifying the initial guard.
Block 2 "511668577" "$error(\"CHANNELS must be even and divisible by VALID_BANKS\");"
CHECKSUM: "4288686842 2210417233"
ANNOTATION: "ModuleName: tid32_cartesian_fs4_gt_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_tidsm_product.u_tid.g_branch[2].g_order1.u_tid
// Evidence: STATIC_ELABORATION_EF1_PARAMS | Elaboration fixes CHANNELS=32 and VALID_BANKS=8, falsifying the initial guard.
Block 2 "511668577" "$error(\"CHANNELS must be even and divisible by VALID_BANKS\");"
CHECKSUM: "4288686842 2210417233"
ANNOTATION: "ModuleName: tid32_cartesian_fs4_gt_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_tidsm_product.u_tid.g_branch[3].g_order1.u_tid
// Evidence: STATIC_ELABORATION_EF1_PARAMS | Elaboration fixes CHANNELS=32 and VALID_BANKS=8, falsifying the initial guard.
Block 2 "511668577" "$error(\"CHANNELS must be even and divisible by VALID_BANKS\");"
CHECKSUM: "1079475505 2410533324"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-last-mile.pWIWpt/interp_1/properties.txt#a_no_incoming_tail | Stage 1 has no incoming tail or queued tail.
Condition 1 "4106624410" "(pop_head && ((!q0_tail))) 1 -1" (2 "10")
CHECKSUM: "1079475505 2410533324"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-last-mile.pWIWpt/interp_1/properties.txt#a_no_incoming_tail | Stage 1 has no incoming tail or queued tail.
Condition 2 "13887761" "(pop_head && q0_tail) 1 -1" (1 "01")
CHECKSUM: "1079475505 2410533324"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-last-mile.pWIWpt/interp_1/properties.txt#a_no_incoming_tail | Stage 1 has no incoming tail or queued tail.
Condition 2 "13887761" "(pop_head && q0_tail) 1 -1" (3 "11")
CHECKSUM: "1079475505 2410533324"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-last-mile.pWIWpt/interp_1/properties.txt#a_no_incoming_tail | Stage 1 has no incoming tail or queued tail.
Condition 3 "4106624410" "(pop_head && ((!q0_tail))) 1 -1" (2 "10")
CHECKSUM: "1079475505 2410533324"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_enable_low_implies_interp_empty | AXI-Lite datapath enable remains high until interpolators are empty.
Condition 6 "1786844295" "(enable && out_valid && ((!out_ready))) 1 -1" (1 "011")
CHECKSUM: "1079475505 2410533324"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: STATIC_ASYNC_RESET_SIM_GUARD | stalled_last and q_count reset asynchronously on negedge rst_n to 0, so !rst_n && (stalled_last || q_count==2) is unreachable.
Condition 7 "3639183501" "(rst_n && stalled_last) 1 -1" (1 "01")
CHECKSUM: "1079475505 2410533324"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: STATIC_ASYNC_RESET_SIM_GUARD | stalled_last and q_count reset asynchronously on negedge rst_n to 0, so !rst_n && (stalled_last || q_count==2) is unreachable.
Condition 8 "121961774" "(rst_n && (q_count == 2'h2) && q0_end && ((!q1_start))) 1 -1" (1 "0111")
CHECKSUM: "1079475505 2410533324"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-cov100.oppnlm/formal/tail_meta_1/properties.txt#a_interp1_277_unreachable | Full-frontend metadata composition proves Stage 1 q0_end implies q1_start.
Condition 8 "121961774" "(rst_n && (q_count == 2'h2) && q0_end && ((!q1_start))) 1 -1" (5 "1111")
CHECKSUM: "1079475505 2410533324"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-last-mile.pWIWpt/interp_1/properties.txt#a_no_incoming_tail | Stage 1 has no incoming tail or queued tail.
Condition 10 "2118611292" "(pop_head && ((!q0_tail))) 1 -1" (2 "10")
CHECKSUM: "1079475505 2410533324"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-last-mile.pWIWpt/interp_1/properties.txt#a_no_incoming_tail | Stage 1 has no incoming tail or queued tail.
Condition 14 "1856608757" "(((q_count == 2'h2) || ((q_count == 2'b1) && q0_end)) && ((!q0_tail))) 1 -1" (2 "10")
CHECKSUM: "1079475505 2410533324"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-last-mile.pWIWpt/interp_1/properties.txt#a_no_incoming_tail | Stage 1 has no incoming tail or queued tail.
Condition 19 "2439389106" "(drop_head_tail || (can_emit_head && ((!tail_output)) && out_ready && enable)) 1 -1" (3 "10")
CHECKSUM: "1079475505 2410533324"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_enable_low_implies_interp_empty | AXI-Lite datapath enable remains high until interpolators are empty.
Condition 20 "2474396749" "(can_emit_head && ((!tail_output)) && out_ready && enable) 1 -1" (4 "1110")
CHECKSUM: "1079475505 2410533324"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_enable_low_implies_interp_empty | AXI-Lite datapath enable remains high until interpolators are empty.
Condition 22 "3546188172" "(tail_output && out_ready && enable) 1 -1" (3 "110")
CHECKSUM: "1079475505 2410533324"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_enable_low_implies_interp_empty | AXI-Lite datapath enable remains high until interpolators are empty.
Condition 28 "111845688" "(enable && (tail_output || can_emit_head)) 1 -1" (1 "01")
CHECKSUM: "1079475505 2410533324"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_enable_low_implies_interp_empty | AXI-Lite datapath enable remains high until interpolators are empty.
Condition 30 "3656465195" "(out_valid && tail_output) 1 -1" (1 "01")
CHECKSUM: "1079475505 2410533324"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_enable_low_implies_interp_empty | AXI-Lite datapath enable remains high until interpolators are empty.
Condition 32 "3304837916" "(out_valid && (tail_output || (((((!APPEND_TAIL_VECTOR) && (q_count == 2'h2)) && q1_tail) && (!q0_tail))))) 1 -1" (1 "01")
CHECKSUM: "1079475505 2410533324"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_interp1_append_tail_const | Stage 1 elaborates with APPEND_TAIL_VECTOR=1.
Condition 33 "2389087249" "(tail_output || (((((!APPEND_TAIL_VECTOR) && (q_count == 2'h2)) && q1_tail) && (!q0_tail)))) 1 -1" (2 "01")
CHECKSUM: "1079475505 2256758019"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_enable_low_implies_interp_empty | AXI-Lite datapath enable remains high until interpolators are empty.
Condition 5 "1786844295" "(enable && out_valid && ((!out_ready))) 1 -1" (1 "011")
CHECKSUM: "1079475505 2256758019"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: STATIC_ASYNC_RESET_SIM_GUARD | stalled_last and q_count reset asynchronously on negedge rst_n to 0, so !rst_n && (stalled_last || q_count==2) is unreachable.
Condition 6 "3639183501" "(rst_n && stalled_last) 1 -1" (1 "01")
CHECKSUM: "1079475505 2256758019"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: STATIC_ASYNC_RESET_SIM_GUARD | stalled_last and q_count reset asynchronously on negedge rst_n to 0, so !rst_n && (stalled_last || q_count==2) is unreachable.
Condition 7 "121961774" "(rst_n && (q_count == 2'h2) && q0_end && ((!q1_start))) 1 -1" (1 "0111")
CHECKSUM: "1079475505 2256758019"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-cov100.oppnlm/formal/tail_meta_1/properties.txt#a_interp2_277_unreachable | Full-frontend metadata composition proves Stage 2 q0_end implies q1_start.
Condition 7 "121961774" "(rst_n && (q_count == 2'h2) && q0_end && ((!q1_start))) 1 -1" (5 "1111")
CHECKSUM: "1079475505 2256758019"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-cov100.oppnlm/formal/cubic_miter_v3/properties.txt#a_all_handshake_and_markers+a_history_equal+a_count_and_valid_marker | Observational Don't-Care (Formal Miter Proven): Bounded/inductive cubic miter equivalence proves Stage 2 (q_count==2 && q1_start) never diverges from the cleared-marker variant.
Condition 10 "3931790402" "((q_count == 2'h2) && q1_start) 1 -1" (1 "01")
CHECKSUM: "1079475505 2256758019"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-last-mile.pWIWpt/interp_0/properties.txt#a_no_appended_tail | Stage 2 consumes tail metadata and never appends an output tail.
Condition 19 "2474396749" "(can_emit_head && ((!tail_output)) && out_ready && enable) 1 -1" (2 "1011")
CHECKSUM: "1079475505 2256758019"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-last-mile.pWIWpt/interp_0/properties.txt#a_no_appended_tail | Stage 2 consumes tail metadata and never appends an output tail.
Condition 21 "3546188172" "(tail_output && out_ready && enable) 1 -1" (2 "101")
CHECKSUM: "1079475505 2256758019"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-last-mile.pWIWpt/interp_0/properties.txt#a_no_appended_tail | Stage 2 consumes tail metadata and never appends an output tail.
Condition 21 "3546188172" "(tail_output && out_ready && enable) 1 -1" (3 "110")
CHECKSUM: "1079475505 2256758019"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-last-mile.pWIWpt/interp_0/properties.txt#a_no_appended_tail | Stage 2 consumes tail metadata and never appends an output tail.
Condition 21 "3546188172" "(tail_output && out_ready && enable) 1 -1" (4 "111")
CHECKSUM: "1079475505 2256758019"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-cov100.oppnlm/formal/tail_meta_1/properties.txt#a_interp2_74_0_1_unreachable | Full-frontend metadata composition proves Stage 2 next_is_boundary implies q0_end.
Condition 22 "385544075" "(q0_end || next_is_boundary) 1 -1" (2 "01")
CHECKSUM: "1079475505 2256758019"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_enable_low_implies_interp_empty | AXI-Lite datapath enable remains high until interpolators are empty.
Condition 27 "111845688" "(enable && (tail_output || can_emit_head)) 1 -1" (1 "01")
CHECKSUM: "1079475505 2256758019"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-last-mile.pWIWpt/interp_0/properties.txt#a_no_appended_tail | Stage 2 consumes tail metadata and never appends an output tail.
Condition 28 "1514506743" "(tail_output || can_emit_head) 1 -1" (3 "10")
CHECKSUM: "1079475505 2256758019"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-last-mile.pWIWpt/interp_0/properties.txt#a_no_appended_tail | Stage 2 consumes tail metadata and never appends an output tail.
Condition 29 "3656465195" "(out_valid && tail_output) 1 -1" (1 "01")
CHECKSUM: "1079475505 2256758019"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-last-mile.pWIWpt/interp_0/properties.txt#a_no_appended_tail | Stage 2 consumes tail metadata and never appends an output tail.
Condition 29 "3656465195" "(out_valid && tail_output) 1 -1" (3 "11")
CHECKSUM: "1079475505 2256758019"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-last-mile.pWIWpt/interp_0/properties.txt#a_no_appended_tail | Stage 2 consumes tail metadata and never appends an output tail.
Condition 30 "92214852" "(out_valid && ((!tail_output)) && q0_start) 1 -1" (2 "101")
CHECKSUM: "1079475505 2256758019"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_enable_low_implies_interp_empty | AXI-Lite datapath enable remains high until interpolators are empty.
Condition 31 "3304837916" "(out_valid && (tail_output || (((!APPEND_TAIL_VECTOR)) && (q_count == 2'h2) && q1_tail && ((!q0_tail))))) 1 -1" (1 "01")
CHECKSUM: "1079475505 2256758019"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-last-mile.pWIWpt/interp_0/properties.txt#a_no_appended_tail | Stage 2 consumes tail metadata and never appends an output tail.
Condition 32 "2091290270" "(tail_output || (((!APPEND_TAIL_VECTOR)) && (q_count == 2'h2) && q1_tail && ((!q0_tail)))) 1 -1" (3 "10")
CHECKSUM: "1079475505 2256758019"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-cov100.oppnlm/formal/tail_meta_1/properties.txt#a_interp2_85_no_q1_tail_when_q0_tail | Full-frontend metadata composition proves Stage 2 cannot queue consecutive tail vectors.
Condition 33 "2448511376" "(((!APPEND_TAIL_VECTOR)) && (q_count == 2'h2) && q1_tail && ((!q0_tail))) 1 -1" (3 "-110")
CHECKSUM: "1620371992 2116808290"
ANNOTATION: "ModuleName: dsm_axis14_to_core8_cdc"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cdc
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_cdc_frame_start_requires_valid | CDC core_frame_start cannot be sampled with core_ready while core_valid is low.
Condition 1 "2335571838" "(core_valid && core_ready && core_frame_start) 1 -1" (1 "011")
CHECKSUM: "1620371992 2116808290"
ANNOTATION: "ModuleName: dsm_axis14_to_core8_cdc"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cdc
// Evidence: SCOPED_WAIVER_O4_AXIL_STARTUP_PREFILL (tid32_thermo5_axi_lite_axis_frontend_tx.sv:98) | Architectural Startup Prefill Guarantee: AXI-Lite startup_prefill_done requires >=2 beats in Generic FWFT FIFO before core_datapath_enable rises, so stream_started_q==0 empty-read path is unreachable; same guard is natively hit in Parallel prestart_empty.
Condition 6 "696634657" "(stream_started_q && ((!out_valid_q)) && ((!core_drain))) 1 -1" (1 "011")
CHECKSUM: "1620371992 2116808290"
ANNOTATION: "ModuleName: dsm_axis14_to_core8_cdc"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cdc
// Evidence: W277 | The elaborated Generic FIFO drives rd_empty and rd_valid from complementary values of the same registered flag.
Condition 14 "2040014910" "(fifo_rd_empty && ((!fifo_rd_valid)) && (rem_count_q == 4'b0) && ((!out_valid_q))) 1 -1" (1 "0111")
CHECKSUM: "1620371992 2116808290"
ANNOTATION: "ModuleName: dsm_axis14_to_core8_cdc"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cdc
// Evidence: W278 | The elaborated Generic FIFO drives rd_empty and rd_valid from complementary values of the same registered flag.
Condition 14 "2040014910" "(fifo_rd_empty && ((!fifo_rd_valid)) && (rem_count_q == 4'b0) && ((!out_valid_q))) 1 -1" (2 "1011")
CHECKSUM: "29755651 194409295"
ANNOTATION: "ModuleName: dsm_frame_gain_vector"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.u_frame_gain
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_gain_markers_require_valid | Frame-gain input markers are gated by in_valid.
Condition 2 "3847952111" "(in_valid && in_frame_start) 1 -1" (1 "01")
CHECKSUM: "29755651 194409295"
ANNOTATION: "ModuleName: dsm_frame_gain_vector"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.u_frame_gain
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_gain_markers_require_valid | Frame-gain input markers are gated by in_valid.
Condition 3 "3518324077" "(in_valid && in_frame_end) 1 -1" (1 "01")
CHECKSUM: "2341649013 2799043050"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/axil_cfg_r17_v2/properties.txt#a_line333_pending_implies_req_sync2 | Under common reset, cfg_pending_valid implies cfg_req_sync2.
Condition 12 "650566998" "(cfg_req_sync2 && cfg_pending_valid && dpd_config_boundary) 1 -1" (1 "011")
CHECKSUM: "2341649013 2799043050"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-coverage-targets.qtTpNQ/cfg_composed/properties.txt#a_line88_tuple_unreachable | BVALID precludes a full pair of pending or taken write channels.
Condition 21 "3019282608" "(((!s_axil_bvalid)) && (aw_pending || aw_take) && (w_pending || w_take)) 1 -1" (1 "011")
CHECKSUM: "1731802189 237746482"
ANNOTATION: "ModuleName: tid32_thermo5_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_frontend_in_valid_requires_enable | Frontend in_valid requires enable.
Condition 1 "3839548452" "(in_valid && enable) 1 -1" (2 "10")
CHECKSUM: "1731802189 237746482"
ANNOTATION: "ModuleName: tid32_thermo5_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_frontend_i1_buf_start_requires_valid | Elastic FIFO i1_buf_frame_start is gated to 0 when i1_buf_valid is 0.
Condition 3 "4201114614" "(i1_buf_valid && i1_buf_ready && i1_buf_frame_start) 1 -1" (1 "011")
CHECKSUM: "481764990 4052689512"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_no_counter_saturation+a_no_counter_underflow | Outstanding word counter is bounded in [0,43] and never saturates or underflows.
Condition 3 "287317426" "(outstanding_words_q != 8'b0) 1 -1" (1 "0")
CHECKSUM: "481764990 4052689512"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut
// Evidence: SCOPED_WAIVER_O5_CONSERVATIVE_DRAIN_GUARD (tid32_thermo5_axi_lite_axis_frontend_tx.sv:104) | Conservative Drain Guard Timing Corner: defensive AND-term preventing premature drain on a single-cycle CDC bubble while entire downstream pipeline is empty; blocking behavior is covered whenever core_valid=1 or outstanding>0.
Condition 12 "3696473966" "(ingress_closed_c3 && core_data_empty && (outstanding_words_q == 8'b0) && ((!core_valid)) && ((!(|pa_valid)))) 1 -1" (2 "10111")
CHECKSUM: "481764990 4052689512"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_core_data_empty_implies_not_core_valid | core_data_empty implies !core_valid.
Condition 12 "3696473966" "(ingress_closed_c3 && core_data_empty && (outstanding_words_q == 8'b0) && ((!core_valid)) && ((!(|pa_valid)))) 1 -1" (4 "11101")
CHECKSUM: "481764990 4052689512"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_pa_valid_implies_outstanding_nonzero | Conservation proof guarantees |pa_valid implies outstanding_words_q != 0.
Condition 12 "3696473966" "(ingress_closed_c3 && core_data_empty && (outstanding_words_q == 8'b0) && ((!core_valid)) && ((!(|pa_valid)))) 1 -1" (5 "11110")
CHECKSUM: "481764990 4052689512"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_active_q_low_implies_no_prefill_or_drain | !core_tx_active_q precludes startup_prefill_done and core_draining.
Condition 24 "3998042283" "(core_tx_active_q && (startup_prefill_done || core_draining)) 1 -1" (1 "01")
CHECKSUM: "1079475505 3732153754"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-last-mile.pWIWpt/interp_1/properties.txt#a_no_incoming_tail | Stage 1 has no incoming tail or queued tail.
Branch 11 "296930630" "(pop_head && q0_tail)" (0) "(pop_head && q0_tail) 1"
CHECKSUM: "1620371992 3449220895"
ANNOTATION: "ModuleName: dsm_axis14_to_core8_cdc"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cdc
// Evidence: runs/v18-cov100.oppnlm/formal/cdc_default/properties.txt#a_exact_default_path_unreachable+a_product_residual_legal | 14:8 gearbox residual count remains in {0,2,4,6,8,10,12} (LSB always 0).
Branch 0 "646642398" "(!c_rst_n)" (16) "(!c_rst_n) 0,-,1,default,-,-,-,-,-"
CHECKSUM: "2341649013 636777777"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-coverage-targets.qtTpNQ/cfg_formal_exact/properties.txt#a_write_case_default_unreachable | An OKAY write decodes only explicit register addresses.
Branch 5 "277962118" "(!s_axil_aresetn)" (32) "(!s_axil_aresetn) 0,-,-,-,-,1,0,-,default,-,-,-,-,-,-,-,-,-"
CHECKSUM: "2341649013 636777777"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-coverage-targets.qtTpNQ/cfg_composed/properties.txt#a_mailbox_guard_unreachable | The mailbox cannot change while its request is tracked.
Branch 8 "179740297" "(!s_axil_aresetn)" (2) "(!s_axil_aresetn) 0,0,1,-"
CHECKSUM: "2341649013 636777777"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-coverage-targets.qtTpNQ/cfg_formal_exact/properties.txt#a_coeff_read_default_unreachable | Coefficient reads pass the masked-address decoder.
Branch 10 "1439685947" "(addr & 8'hf8)" (6) "(addr & 8'hf8) default"
CHECKSUM: "4288686842 4166231873"
ANNOTATION: "ModuleName: tid32_cartesian_fs4_gt_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_tidsm_product.u_tid.g_branch[0].g_order1.u_tid
// Evidence: STATIC_ELABORATION_EF1_PARAMS | Elaboration fixes CHANNELS=32 and VALID_BANKS=8, falsifying the initial guard.
Branch 0 "2816089372" "((((CHANNELS < 2) || ((CHANNELS % 2) != 0)) || (VALID_BANKS < 1)) || ((CHANNELS % VALID_BANKS) != 0))" (0) "((((CHANNELS < 2) || ((CHANNELS % 2) != 0)) || (VALID_BANKS < 1)) || ((CHANNELS % VALID_BANKS) != 0)) 1"
CHECKSUM: "4288686842 4166231873"
ANNOTATION: "ModuleName: tid32_cartesian_fs4_gt_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_tidsm_product.u_tid.g_branch[1].g_order1.u_tid
// Evidence: STATIC_ELABORATION_EF1_PARAMS | Elaboration fixes CHANNELS=32 and VALID_BANKS=8, falsifying the initial guard.
Branch 0 "2816089372" "((((CHANNELS < 2) || ((CHANNELS % 2) != 0)) || (VALID_BANKS < 1)) || ((CHANNELS % VALID_BANKS) != 0))" (0) "((((CHANNELS < 2) || ((CHANNELS % 2) != 0)) || (VALID_BANKS < 1)) || ((CHANNELS % VALID_BANKS) != 0)) 1"
CHECKSUM: "4288686842 4166231873"
ANNOTATION: "ModuleName: tid32_cartesian_fs4_gt_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_tidsm_product.u_tid.g_branch[2].g_order1.u_tid
// Evidence: STATIC_ELABORATION_EF1_PARAMS | Elaboration fixes CHANNELS=32 and VALID_BANKS=8, falsifying the initial guard.
Branch 0 "2816089372" "((((CHANNELS < 2) || ((CHANNELS % 2) != 0)) || (VALID_BANKS < 1)) || ((CHANNELS % VALID_BANKS) != 0))" (0) "((((CHANNELS < 2) || ((CHANNELS % 2) != 0)) || (VALID_BANKS < 1)) || ((CHANNELS % VALID_BANKS) != 0)) 1"
CHECKSUM: "4288686842 4166231873"
ANNOTATION: "ModuleName: tid32_cartesian_fs4_gt_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_tidsm_product.u_tid.g_branch[3].g_order1.u_tid
// Evidence: STATIC_ELABORATION_EF1_PARAMS | Elaboration fixes CHANNELS=32 and VALID_BANKS=8, falsifying the initial guard.
Branch 0 "2816089372" "((((CHANNELS < 2) || ((CHANNELS % 2) != 0)) || (VALID_BANKS < 1)) || ((CHANNELS % VALID_BANKS) != 0))" (0) "((((CHANNELS < 2) || ((CHANNELS % 2) != 0)) || (VALID_BANKS < 1)) || ((CHANNELS % VALID_BANKS) != 0)) 1"
CHECKSUM: "481764990 2457382502"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_no_counter_saturation+a_no_counter_underflow | Outstanding word counter is bounded in [0,43] and never saturates or underflows.
Branch 4 "2439108191" "(!core_aresetn)" (2) "(!core_aresetn) 0,2'b10 ,0,-,-,-"
CHECKSUM: "481764990 2457382502"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_no_counter_saturation+a_no_counter_underflow | Outstanding word counter is bounded in [0,43] and never saturates or underflows.
Branch 4 "2439108191" "(!core_aresetn)" (4) "(!core_aresetn) 0,2'b01 ,-,0,-,-"
CHECKSUM: "1079475505 1118683432"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-last-mile.pWIWpt/interp_1/properties.txt#a_no_incoming_tail | Stage 1 has no incoming tail or queued tail.
Toggle 1to0 in_tail "net in_tail"
CHECKSUM: "1079475505 1118683432"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-last-mile.pWIWpt/interp_1/properties.txt#a_no_incoming_tail | Stage 1 has no incoming tail or queued tail.
Toggle 0to1 in_tail "net in_tail"
CHECKSUM: "1079475505 1118683432"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-last-mile.pWIWpt/interp_1/properties.txt#a_no_incoming_tail | Stage 1 has no incoming tail or queued tail.
Toggle 1to0 q0_tail "logic q0_tail"
CHECKSUM: "1079475505 1118683432"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-last-mile.pWIWpt/interp_1/properties.txt#a_no_incoming_tail | Stage 1 has no incoming tail or queued tail.
Toggle 0to1 q0_tail "logic q0_tail"
CHECKSUM: "1079475505 1118683432"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-last-mile.pWIWpt/interp_1/properties.txt#a_no_incoming_tail | Stage 1 has no incoming tail or queued tail.
Toggle 1to0 q1_tail "logic q1_tail"
CHECKSUM: "1079475505 1118683432"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-last-mile.pWIWpt/interp_1/properties.txt#a_no_incoming_tail | Stage 1 has no incoming tail or queued tail.
Toggle 0to1 q1_tail "logic q1_tail"
CHECKSUM: "1079475505 1118683432"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-last-mile.pWIWpt/interp_1/properties.txt#a_no_incoming_tail | Stage 1 has no incoming tail or queued tail.
Toggle 1to0 drop_head_tail "net drop_head_tail"
CHECKSUM: "1079475505 1118683432"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=8,COEFF_FRAC=14,APPEND_TAIL_VECTOR=1,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp1_centered.u_interp_1
// Evidence: runs/v18-last-mile.pWIWpt/interp_1/properties.txt#a_no_incoming_tail | Stage 1 has no incoming tail or queued tail.
Toggle 0to1 drop_head_tail "net drop_head_tail"
CHECKSUM: "1079475505 2573592528"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-last-mile.pWIWpt/interp_0/properties.txt#a_no_appended_tail | Stage 2 consumes tail metadata and never appends an output tail.
Toggle 1to0 out_tail "net out_tail"
CHECKSUM: "1079475505 2573592528"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-last-mile.pWIWpt/interp_0/properties.txt#a_no_appended_tail | Stage 2 consumes tail metadata and never appends an output tail.
Toggle 0to1 out_tail "net out_tail"
CHECKSUM: "1079475505 2573592528"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-last-mile.pWIWpt/interp_0/properties.txt#a_no_appended_tail | Stage 2 consumes tail metadata and never appends an output tail.
Toggle 1to0 tail_pending_q "logic tail_pending_q"
CHECKSUM: "1079475505 2573592528"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-last-mile.pWIWpt/interp_0/properties.txt#a_no_appended_tail | Stage 2 consumes tail metadata and never appends an output tail.
Toggle 0to1 tail_pending_q "logic tail_pending_q"
CHECKSUM: "1079475505 2573592528"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-last-mile.pWIWpt/interp_0/properties.txt#a_no_appended_tail | Stage 2 consumes tail metadata and never appends an output tail.
Toggle 1to0 tail_output "logic tail_output"
CHECKSUM: "1079475505 2573592528"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-last-mile.pWIWpt/interp_0/properties.txt#a_no_appended_tail | Stage 2 consumes tail metadata and never appends an output tail.
Toggle 0to1 tail_output "logic tail_output"
CHECKSUM: "1079475505 2573592528"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-last-mile.pWIWpt/interp_0/properties.txt#a_no_appended_tail | Stage 2 consumes tail metadata and never appends an output tail.
Toggle 1to0 tail_fire "net tail_fire"
CHECKSUM: "1079475505 2573592528"
ANNOTATION: "ModuleName: dsm_interp_x2_centered_cubic_vector ( parameter W=16,LANES=16,COEFF_FRAC=14,APPEND_TAIL_VECTOR=0,HOLD_STATE_ON_DISABLE=0,ACC_W=33 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_interp2_centered.u_interp_2
// Evidence: runs/v18-last-mile.pWIWpt/interp_0/properties.txt#a_no_appended_tail | Stage 2 consumes tail metadata and never appends an output tail.
Toggle 0to1 tail_fire "net tail_fire"
CHECKSUM: "3336381305 1196405843"
ANNOTATION: "ModuleName: dpd_vector16_memory_poly"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "3336381305 1196405843"
ANNOTATION: "ModuleName: dpd_vector16_memory_poly"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "3336381305 1196405843"
ANNOTATION: "ModuleName: dpd_vector16_memory_poly"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "3336381305 1196405843"
ANNOTATION: "ModuleName: dpd_vector16_memory_poly"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "3336381305 1196405843"
ANNOTATION: "ModuleName: dpd_vector16_memory_poly"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "3336381305 1196405843"
ANNOTATION: "ModuleName: dpd_vector16_memory_poly"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1620371992 3419508351"
ANNOTATION: "ModuleName: dsm_axis14_to_core8_cdc"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cdc
// Evidence: runs/v18-cov100.oppnlm/formal/cdc_default/properties.txt#a_exact_default_path_unreachable+a_product_residual_legal | 14:8 gearbox residual count remains in {0,2,4,6,8,10,12} (LSB always 0).
Toggle 1to0 rem_count_q [0] "logic rem_count_q[3:0]"
CHECKSUM: "1620371992 3419508351"
ANNOTATION: "ModuleName: dsm_axis14_to_core8_cdc"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cdc
// Evidence: runs/v18-cov100.oppnlm/formal/cdc_default/properties.txt#a_exact_default_path_unreachable+a_product_residual_legal | 14:8 gearbox residual count remains in {0,2,4,6,8,10,12} (LSB always 0).
Toggle 0to1 rem_count_q [0] "logic rem_count_q[3:0]"
CHECKSUM: "935837611 1908431749"
ANNOTATION: "ModuleName: thermo5_vector_registered_ready_fifo ( parameter W=16,LANES=32,META_W=1 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.u_interp2_to_tid_fifo
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_i2_fifo_meta_zero | u_interp2_to_tid_fifo ties in_meta to 1'b0.
Toggle 1to0 in_meta "net in_meta[0:0]"
CHECKSUM: "935837611 1908431749"
ANNOTATION: "ModuleName: thermo5_vector_registered_ready_fifo ( parameter W=16,LANES=32,META_W=1 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.u_interp2_to_tid_fifo
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_i2_fifo_meta_zero | u_interp2_to_tid_fifo ties in_meta to 1'b0.
Toggle 0to1 in_meta "net in_meta[0:0]"
CHECKSUM: "935837611 1908431749"
ANNOTATION: "ModuleName: thermo5_vector_registered_ready_fifo ( parameter W=16,LANES=32,META_W=1 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.u_interp2_to_tid_fifo
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_i2_fifo_meta_zero | u_interp2_to_tid_fifo ties in_meta to 1'b0.
Toggle 1to0 out_meta "net out_meta[0:0]"
CHECKSUM: "935837611 1908431749"
ANNOTATION: "ModuleName: thermo5_vector_registered_ready_fifo ( parameter W=16,LANES=32,META_W=1 ) "
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.u_interp2_to_tid_fifo
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_i2_fifo_meta_zero | u_interp2_to_tid_fifo ties in_meta to 1'b0.
Toggle 0to1 out_meta "net out_meta[0:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 1to0 dpd_active_taps [0] "logic dpd_active_taps[2:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 0to1 dpd_active_taps [0] "logic dpd_active_taps[2:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 1to0 dpd_active_taps [1] "logic dpd_active_taps[2:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 0to1 dpd_active_taps [1] "logic dpd_active_taps[2:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 1to0 dpd_active_taps [2] "logic dpd_active_taps[2:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 0to1 dpd_active_taps [2] "logic dpd_active_taps[2:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 1to0 cfg_mailbox_q [384] "logic cfg_mailbox_q[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 0to1 cfg_mailbox_q [384] "logic cfg_mailbox_q[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 1to0 cfg_mailbox_q [385] "logic cfg_mailbox_q[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 0to1 cfg_mailbox_q [385] "logic cfg_mailbox_q[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 1to0 cfg_mailbox_q [386] "logic cfg_mailbox_q[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 0to1 cfg_mailbox_q [386] "logic cfg_mailbox_q[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 1to0 cfg_pending_core [384] "logic cfg_pending_core[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 0to1 cfg_pending_core [384] "logic cfg_pending_core[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 1to0 cfg_pending_core [385] "logic cfg_pending_core[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 0to1 cfg_pending_core [385] "logic cfg_pending_core[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 1to0 cfg_pending_core [386] "logic cfg_pending_core[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 0to1 cfg_pending_core [386] "logic cfg_pending_core[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 1to0 cfg_active_core [384] "logic cfg_active_core[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 0to1 cfg_active_core [384] "logic cfg_active_core[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 1to0 cfg_active_core [385] "logic cfg_active_core[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 0to1 cfg_active_core [385] "logic cfg_active_core[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 1to0 cfg_active_core [386] "logic cfg_active_core[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 0to1 cfg_active_core [386] "logic cfg_active_core[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 1to0 cfg_for_dpd [384] "logic cfg_for_dpd[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 0to1 cfg_for_dpd [384] "logic cfg_for_dpd[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 1to0 cfg_for_dpd [385] "logic cfg_for_dpd[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 0to1 cfg_for_dpd [385] "logic cfg_for_dpd[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 1to0 cfg_for_dpd [386] "logic cfg_for_dpd[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The admitted COMMIT image and reset images select one tap in this elaboration.
Toggle 0to1 cfg_for_dpd [386] "logic cfg_for_dpd[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+mailbox_hold | Simulation guard mailbox_hold captures cfg_mailbox_q, whose tap bits [386:385] are proven 2'b00 by a_mailbox_one_tap.
Toggle 1to0 mailbox_hold [385] "logic mailbox_hold[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+mailbox_hold | Simulation guard mailbox_hold captures cfg_mailbox_q, whose tap bits [386:385] are proven 2'b00 by a_mailbox_one_tap.
Toggle 0to1 mailbox_hold [385] "logic mailbox_hold[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+mailbox_hold | Simulation guard mailbox_hold captures cfg_mailbox_q, whose tap bits [386:385] are proven 2'b00 by a_mailbox_one_tap.
Toggle 1to0 mailbox_hold [386] "logic mailbox_hold[386:0]"
CHECKSUM: "2341649013 3144726526"
ANNOTATION: "ModuleName: thermo5_dpd_axi_lite_cfg"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_cfg
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+mailbox_hold | Simulation guard mailbox_hold captures cfg_mailbox_q, whose tap bits [386:385] are proven 2'b00 by a_mailbox_one_tap.
Toggle 0to1 mailbox_hold [386] "logic mailbox_hold[386:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[0].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[0].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[0].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[0].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[0].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[0].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[1].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[1].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[1].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[1].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[1].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[1].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[2].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[2].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[2].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[2].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[2].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[2].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[3].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[3].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[3].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[3].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[3].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[3].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[4].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[4].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[4].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[4].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[4].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[4].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[5].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[5].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[5].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[5].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[5].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[5].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[6].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[6].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[6].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[6].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[6].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[6].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[7].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[7].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[7].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[7].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[7].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[7].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[8].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[8].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[8].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[8].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[8].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[8].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[9].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[9].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[9].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[9].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[9].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[9].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[10].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[10].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[10].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[10].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[10].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[10].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[11].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[11].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[11].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[11].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[11].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[11].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[12].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[12].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[12].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[12].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[12].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[12].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[13].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[13].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[13].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[13].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[13].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[13].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[14].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[14].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[14].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[14].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[14].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[14].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[15].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[15].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [0] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[15].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[15].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [1] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[15].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1144032098 322109729"
ANNOTATION: "ModuleName: dpd_memory_poly_core"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[15].u_dpd
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 active_taps [2] "net active_taps[2:0]"
CHECKSUM: "1731802189 492359641"
ANNOTATION: "ModuleName: tid32_thermo5_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 dpd_active_taps [0] "net dpd_active_taps[2:0]"
CHECKSUM: "1731802189 492359641"
ANNOTATION: "ModuleName: tid32_thermo5_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 dpd_active_taps [0] "net dpd_active_taps[2:0]"
CHECKSUM: "1731802189 492359641"
ANNOTATION: "ModuleName: tid32_thermo5_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 dpd_active_taps [1] "net dpd_active_taps[2:0]"
CHECKSUM: "1731802189 492359641"
ANNOTATION: "ModuleName: tid32_thermo5_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 dpd_active_taps [1] "net dpd_active_taps[2:0]"
CHECKSUM: "1731802189 492359641"
ANNOTATION: "ModuleName: tid32_thermo5_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 dpd_active_taps [2] "net dpd_active_taps[2:0]"
CHECKSUM: "1731802189 492359641"
ANNOTATION: "ModuleName: tid32_thermo5_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 dpd_active_taps [2] "net dpd_active_taps[2:0]"
CHECKSUM: "1731802189 492359641"
ANNOTATION: "ModuleName: tid32_thermo5_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_interp2_no_tail_out | Stage 2 never emits an output tail vector.
Toggle 1to0 i2_tail "logic i2_tail"
CHECKSUM: "1731802189 492359641"
ANNOTATION: "ModuleName: tid32_thermo5_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut.u_frontend
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_interp2_no_tail_out | Stage 2 never emits an output tail vector.
Toggle 0to1 i2_tail "logic i2_tail"
CHECKSUM: "481764990 3783265453"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 dpd_active_taps [0] "logic dpd_active_taps[2:0]"
CHECKSUM: "481764990 3783265453"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 dpd_active_taps [0] "logic dpd_active_taps[2:0]"
CHECKSUM: "481764990 3783265453"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 dpd_active_taps [1] "logic dpd_active_taps[2:0]"
CHECKSUM: "481764990 3783265453"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 dpd_active_taps [1] "logic dpd_active_taps[2:0]"
CHECKSUM: "481764990 3783265453"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 1to0 dpd_active_taps [2] "logic dpd_active_taps[2:0]"
CHECKSUM: "481764990 3783265453"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut
// Evidence: runs/v18-cov100.oppnlm/formal/one_tap_v2/properties.txt#a_mailbox_one_tap+a_product_image_one_tap | The product one-tap selector feeds these port bits through the mapped DPD hierarchy.
Toggle 0to1 dpd_active_taps [2] "logic dpd_active_taps[2:0]"
CHECKSUM: "481764990 3783265453"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_outstanding_bound | Exact word conservation bounds outstanding_words_q below 32 (EF1) / 64 (MASH11).
Toggle 1to0 outstanding_words_q [5] "logic outstanding_words_q[7:0]"
CHECKSUM: "481764990 3783265453"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_outstanding_bound | Exact word conservation bounds outstanding_words_q below 32 (EF1) / 64 (MASH11).
Toggle 0to1 outstanding_words_q [5] "logic outstanding_words_q[7:0]"
CHECKSUM: "481764990 3783265453"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_outstanding_bound | Exact word conservation bounds outstanding_words_q below 32 (EF1) / 64 (MASH11).
Toggle 1to0 outstanding_words_q [6] "logic outstanding_words_q[7:0]"
CHECKSUM: "481764990 3783265453"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_outstanding_bound | Exact word conservation bounds outstanding_words_q below 32 (EF1) / 64 (MASH11).
Toggle 0to1 outstanding_words_q [6] "logic outstanding_words_q[7:0]"
CHECKSUM: "481764990 3783265453"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_outstanding_bound | Exact word conservation bounds outstanding_words_q below 32 (EF1) / 64 (MASH11).
Toggle 1to0 outstanding_words_q [7] "logic outstanding_words_q[7:0]"
CHECKSUM: "481764990 3783265453"
ANNOTATION: "ModuleName: tid32_thermo5_axi_lite_axis_frontend_tx"
INSTANCE: dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut
// Evidence: runs/v18-cov100.oppnlm/formal/lifecycle_1_v5/properties.txt#a_outstanding_bound | Exact word conservation bounds outstanding_words_q below 32 (EF1) / 64 (MASH11).
Toggle 0to1 outstanding_words_q [7] "logic outstanding_words_q[7:0]"

// ----------------------------------------------------------------------------
// Functional & Cross Covergroup Exclusions
// ----------------------------------------------------------------------------
CHECKSUM: "2046368108 1557560086"
ANNOTATION: "/home/ray/workspace/dsm_ip/verification/uvm/env/thermo5/thermo5_sku_coverage.svh, 38"
covergroup thermo5_sku_uvm_pkg::thermo5_sku_coverage::reset_mailbox_cg
	// Closure IDs: F011,F012 | FORMAL_RESET_EDGE_PENDING_ACK_EXCLUSIVE | Exact reset-edge sample in common and independent reset harnesses
	coveritem "x_reset_pending_mailbox"
		bins {{"asserted"}, {auto[1]}, {"ack"}}
		bins {{"asserted"}, {auto[1]}, {"idle"}}
CHECKSUM: "1382122964 814284521"
ANNOTATION: "/home/ray/workspace/dsm_ip/verification/uvm/env/thermo5/thermo5_sku_coverage.svh, 59"
covergroup thermo5_sku_uvm_pkg::thermo5_sku_coverage::restart_fifo_config_cg
	// Closure IDs: F005,F006 | FORMAL_RESTART_OCCUPANCY_INCONCLUSIVE | Scoped SW-contract waiver: requires SW to observe STATUS.RUN_ACTIVE==1 before STOP and poll idle STATUS before RUN; backed by restart_fifo_sync (3/3 proven), lifecycle_{1,3}_v5 (14/14 proven), v18-restart-epoch (STATUS freshness + 3-domain persistence + 8/8 dual-SKU UVM bit-true replays), and BMC depth-555 zero-CEX on a_idle_has_stopped_ingress (documented formal convergence boundary, non-RTL defect).
	coveritem "cp_fifo"
		bins "full", "partial"
	// Closure IDs: F007,F008,F009,F010 | FORMAL_RESTART_OCCUPANCY_INCONCLUSIVE | Scoped SW-contract waiver: requires SW to observe STATUS.RUN_ACTIVE==1 before STOP and poll idle STATUS before RUN; backed by restart_fifo_sync (3/3 proven), lifecycle_{1,3}_v5 (14/14 proven), v18-restart-epoch (STATUS freshness + 3-domain persistence + 8/8 dual-SKU UVM bit-true replays), and BMC depth-555 zero-CEX on a_idle_has_stopped_ingress (documented formal convergence boundary, non-RTL defect).
	coveritem "x_restart_fifo_config_epoch"
		bins {{"drained_restart"}, {"full"}, {"applied_commit"}}
		bins {{"drained_restart"}, {"full"}, {"reset_image"}}
		bins {{"drained_restart"}, {"partial"}, {"applied_commit"}}
		bins {{"drained_restart"}, {"partial"}, {"reset_image"}}
CHECKSUM: "3130498988 2659995385"
ANNOTATION: "/home/ray/workspace/dsm_ip/verification/uvm/env/thermo5/thermo5_sku_coverage.svh, 178"
covergroup thermo5_sku_uvm_pkg::thermo5_sku_coverage::restart_fifo_state_cg
	// Closure IDs: F001,F002 | MONITOR_SAMPLING_LITERAL_EMPTY | Scope is the sole monitor sample site; separate live-occupancy group retains the silicon obligation
	coveritem "cp_fifo_state"
		bins "full", "partial"
	// Closure IDs: F003,F004 | MONITOR_SAMPLING_LITERAL_EMPTY | Scope is the sole monitor sample site; separate live-occupancy group retains the silicon obligation
	coveritem "x_restart_fifo_state"
		bins {{"restart"}, {"full"}}
		bins {{"restart"}, {"partial"}}
