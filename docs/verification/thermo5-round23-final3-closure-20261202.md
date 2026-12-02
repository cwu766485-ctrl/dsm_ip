# Thermo5 Round 23 — Final Three Condition Bins (C3, C2, C1) & Coverage Evidence Audit (2026-12-02)

## 1. Executive Summary

Round 23 executes the four targeted closure tasks on branch `codex/thermo5-round13-closure` (base commit `500dad4`, production RTL unchanged, zero redundant 503-VDB re-runs):

| Task | Target | Method | Proof / Audit Result | Candidate Disposition |
|---|---|---|---|---|
| **Task 1 (C3)** | `u_interp_2:66:0/1` (`q_count != 2 && q1_start`) | Control-Only Sequential Equivalence Miter (`W=16, LANES=16, APPEND_TAIL_VECTOR=0`, normalized + arbitrary-perturbation variants, 0 assumptions) | **22/22 assertions PROVEN unboundedly**, **4/4 covers HIT** (`c_c3_bin_hit_on_orig` depth 6 confirms local reachability) | `INVALID_SLOT_OBSERVATIONAL_IRRELEVANCE` (**WAIVER_CANDIDATE**, explicitly NOT unreachability) |
| **Task 2 (C2)** | `u_cdc:231:0/1/1` (Gearbox before first frame start) | 6-stage inductive FIFO visibility proof (`L0..L2c -> a_c2_fifo_vis_at_startup -> a_c2`) on real Generic FIFO pointers/syncs/empty + Prefill Gray sync + 14:8 Gearbox (`W=1`, zero FIFO visibility assumptions) | **8/8 assertions PROVEN unboundedly, `c_c2` UNCOVERABLE** (`20:20:10`); bounded hold depth 75 with 0 falsifications (`70:56:32` = `100/125/218.75 MHz`) | `FORMAL_PROVEN_C2_FIFO_VISIBILITY` (**WAIVER_CANDIDATE**) |
| **Task 3 (C1)** | `dut:100:1/0/1/1/1` (L104 on V1.4 merge) | 6-way predicate decomposition (`{fifo_rd_valid, rem_count_q!=0, out_valid_q} x {core_datapath_enable=0,1}`), reusing proven Outstanding Conservation | **7/7 assertions PROVEN unboundedly, 5/5 covers UNCOVERABLE** (`20:20:10`); bounded hold depth 69–93 with 0 falsifications (`70:56:32`) | `FORMAL_PROVEN_C1_PREDICATE_DECOMP` (**WAIVER_CANDIDATE**) |
| **Task 4** | 623/629 (501 positive VDBs) vs 626/629 (503 VDBs) | Exact URG diff + UVM test/log audit of negative tests | **PASS**: all 3 extra bins (`dut:180:1/0`, `u_cdc:218:1/0`, `u_cdc:224:1/1`) are protocol-error detection branches hit solely by expected-pass `thermo5_sku_axil_illegal_frame_test` (`UVM_ERROR=0, UVM_FATAL=0`, explicit detection + reset recovery checks) | **AUDITED_VALID** (zero coverage from failing tests) |

**Strict URG `-excl_strict` Check on `docs/verification/data/thermo5-r23/thermo5_r23_candidates258.ANALYSIS_ONLY.el` (255 approved + 3 Round 23 candidates):**
- **0 Warnings, 0 Errors, 0 covered-bin harm**
- **Line:** `3046/3046` (**100.00%**)
- **Branch:** `531/531` (**100.00%**)
- **Condition:** `626/626` (**100.00%**)
- **Toggle:** `93676/93676` (**100.00%**)
- **FSM / Functional:** **100.00% / 100.00%**
- **Approved waivers remain `255`** until explicit project-owner approval of these 3 new Round 23 candidates.

## 2. Detailed Evidence per Task

### Task 1 — C3 (`u_interp_2:66:0/1`): Control-Only Sequential Equivalence Miter
- **Harness & Scripts:** `dv/uvm/formal/thermo5_round23_c3_ctrl_miter.sv`, `dv/uvm/formal/make_thermo5_round23_c3_variants.py`, `dv/uvm/formal/run_thermo5_round23_c3_ctrl_miter.tcl`.
- **Run artifact:** `runs/thermo5_r23_closure_20261202/task1_c3_ctrl_miter/properties.txt`.
- **What is proven unboundedly (0 assumptions, exact `W=16, LANES=16, APPEND_TAIL_VECTOR=0`, full queue/reset/enable/stall/push/pop RTL preserved):**
  1. `a_queue_ctrl_eq_norm` & `a_queue_ctrl_eq_pert`: Clearing (`q1_start <= 0`) OR arbitrarily perturbing (`q1_start <= free_bit`) `q1_start` whenever `q_count != 2` preserves `q_count`, `q0_{start,end,tail}`, `q1_{end,tail}`, `tail_pending_q`, and valid `q1_start` (when `q_count == 2`).
  2. `a_q1_reload_from_legal_input` (non-vacuous): Whenever `q_count` transitions from `!= 2` to `2`, `orig.q1_start == $past(in_frame_start)` (Q1 marker always comes from the legal input transaction, never from stale history).
  3. `a_io_ctrl_and_meta_eq`: `in_ready`, `out_valid`, `out_frame_start`, `out_frame_end`, `out_tail` are identically equal across `orig`, `norm`, and `pert`.
  4. `a_datapath_mux_and_hist_ctrl_eq`: `can_emit_head`, `same_frame_next`, `next_is_boundary`, `head_final`, `drop_head_tail`, `pop_head`, `push_input`, `tail_output`, `tail_fire` are identically equal.
  5. `a_history_eq` + `g_slot[0..15].a_slot_payload_eq`: `history_i/q` and all 16 lanes of `q0_i/q`, `q1_i/q` are identically equal.
- **Compositional Output Equivalence:** `out_i_vec / out_q_vec` is a pure combinational function `F(can_emit_head, q0_start, same_frame_next, history_i/q, q0_i/q, q1_i/q)` shared identically by `orig`, `norm`, and `pert`. By congruence (`x == y => F(x) == F(y)`), valid output behavior is unboundedly equivalent.
- **Local Reachability Explicit Disclosure:** `c_c3_bin_hit_on_orig` hits at depth 6, `c_divergent_invalid_slot` at depth 6, `c_q1_reloaded_after_diverge` at depth 10. This is strictly an **`INVALID_SLOT_OBSERVATIONAL_IRRELEVANCE`** candidate, NOT an unreachability claim.

### Task 2 — C2 (`u_cdc:231:0/1/1`): Inductive FIFO Visibility Proof
- **Harness & Script:** `dv/uvm/formal/thermo5_round23_c2_fifo_vis_harness.sv`, `dv/uvm/formal/run_thermo5_round23_c2_fifo_vis.tcl`.
- **Model:** Exact unmodified `dsm_async_fifo`, `dsm_reset_sync`, `dsm_axis14_to_core8_cdc`, `thermo5_dpd_axi_lite_cfg`, and `tid32_thermo5_axi_lite_axis_frontend_tx` with `W=1, GAIN_W=1` (abstracting only IQ payload width) and `u_frontend` blackboxed (sound over-approximation). Zero FIFO visibility assumptions.
- **Inductive Chain (`20:20:10`, `runs/thermo5_r23_closure_20261202/task2_c2_v3_20_20_10/properties.txt`):**
  - `a_l0_first_out_has_start` (`PROVEN`, 6s): `(!stream_started_q && out_valid_q) -> out_frame_start_q`.
  - `a_l1_first_pop_state` (`PROVEN`, 6s): before first pop, `rd_bin==0`, `rem_count_q==0`, `wr_bin<=16`, `prefill_count_s` tracks `wr_bin`.
  - `a_l1b_src_wg_s1_nonzero` (`PROVEN`, 2s, `@(posedge source_clk)`): because `T_source > T_core`, `prefill_count_s >= 1 -> wr_gray_rd_sync1_q != 0`.
  - `a_l2a_s_to_wg1` (`PROVEN`, 2s), `a_l2b_c1_to_wg2` (`PROVEN`, 2s), `a_l2c_c2_to_rd_valid` (`PROVEN`, 2s): 1-cycle shift proving `prefill_gray_c2 == 2'b11 -> !rd_empty_q`.
  - **`a_c2_fifo_vis_at_startup`: PROVEN unboundedly (non-vacuous)**; **`a_c2`: PROVEN unboundedly**; **`c_c2`: UNCOVERABLE**.
- **Product Clock Cross-Check (`70:56:32` = `100/125/218.75 MHz`, non-aligned phases `{14 49}`, `{6 34}`, `{0 16}`):** Bounded hold to depth 75 with 0 falsifications (`runs/thermo5_r23_closure_20261202/task2_c2_prod_p0/properties.txt`).

### Task 3 — C1 (`dut:100:1/0/1/1/1`): 6-Way Predicate Decomposition
- **Harness & Script:** `dv/uvm/formal/thermo5_round23_c1_decomp_harness.sv`, `dv/uvm/formal/run_thermo5_round23_c1_decomp.tcl`.
- **Decomposition:** `!core_data_empty == (fifo_rd_valid || rem_count_q != 0 || out_valid_q)` crossed with `core_datapath_enable in {0, 1}`, reusing the previously proven `a_pa_valid_implies_outstanding_nonzero` at the `u_frontend` boundary.
- **Results (`20:20:10`, `runs/thermo5_r23_closure_20261202/task3_c1_20_20_10/properties.txt`):**
  - `a_c1_decomp_complete`: **PROVEN**
  - `a_c1_en1_outval`: **PROVEN** (combinational contradiction with `!core_valid`)
  - `a_c1_en0_outval`: **PROVEN** (`c_c1_en0_outval`: **UNCOVERABLE**)
  - `a_c1_en0_remnz`: **PROVEN** (`c_c1_en0_remnz`: **UNCOVERABLE**)
  - `a_c1_en0_fifo`: **PROVEN** (`c_c1_en0_fifo`: **UNCOVERABLE**)
  - `a_c1_en1_fifo`: **PROVEN** (`c_c1_en1_fifo`: **UNCOVERABLE**)
  - `a_c1_en1_remnz`: **PROVEN** (`c_c1_en1_remnz`: **UNCOVERABLE**)
- **Product Clock Cross-Check (`70:56:32`, non-aligned phases):** `a_c1_decomp_complete` & `a_c1_en1_outval` **PROVEN**; remaining 5 sub-cases hold to depths 69–93 with 0 falsifications (`runs/thermo5_r23_closure_20261202/task3_c1_prod_p0/properties.txt`).

### Task 4 — Coverage Evidence Audit (623/629 vs 626/629)
- Diffing `501 positive VDBs` vs `503 full VDBs` with `thermo5_r21_approved255.el` (`runs/thermo5_r23_closure_20261202/task4_audit/`) identifies the exact 3 extra Condition bins:
  1. `thermo5_sku_uvm_tb.dut:180:1/0` (`cdc_protocol_error | source_error_c2`)
  2. `thermo5_sku_uvm_tb.dut.u_cdc:218:1/0` (`fifo_frame_start && (rem_count_q == 4'b0)`)
  3. `thermo5_sku_uvm_tb.dut.u_cdc:224:1/1` (`fifo_frame_start && (rem_count_q != 4'b0)`)
- All 3 are hit solely by `thermo5_sku_axil_illegal_frame_test` (`axil_illegal_frame_seed420102.log`: `UVM_ERROR : 0`, `UVM_FATAL : 0`, `[SKU_PASS] : 1`, `[NEGATIVE] : 1`), which explicitly checks sticky `protocol_error == 1`, predictor match (`mismatches == 0`), clean AXI-Lite STOP, and public reset recovery (`protocol_error == 0`). Zero coverage originates from any failing test.

## 3. Artifacts & Remaining Approval Gate
- Waiver candidate ledger: `docs/verification/data/thermo5-r23/thermo5_r23_final3_waiver_candidates.csv`
- Analysis-only combined `.el` (100% all metrics, 0 URG warnings): `docs/verification/data/thermo5-r23/thermo5_r23_candidates258.ANALYSIS_ONLY.el`
- **Official Approved Waivers remain `255`** until explicit user approval of the 3 Round 23 candidates.
