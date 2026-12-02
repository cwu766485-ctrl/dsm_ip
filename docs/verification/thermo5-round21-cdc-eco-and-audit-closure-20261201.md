# Thermo5 Round 21 — CDC `Ac_glitch03` ECO, 5-Point Audit Closure & Post-ECO Re-Verification (2026-12-01)

The project owner subsequently approved 255 exclusions at checkpoint
`500dad4`. The approved EF2 results are recorded in the
[bound signoff manifest](data/thermo5-r21/thermo5_r21_bound_signoff_manifest.json).
The section below records the audit status before that approval.

## 1. Executive Summary

This report records the Round 21 engineering closure on branch `codex/thermo5-round13-closure` (base commit `2adcce7`), addressing all five audit review points and fixing all five SpyGlass CDC `Ac_glitch03` errors with complete post-ECO re-verification on the new RTL:

- **CDC `Ac_glitch03` ECO:** Registered the four combinational CDC launch signals in `rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv` (`prefill_gray_s_q`, `ingress_closed_s_q`, `core_tx_active_cdc_q`, `core_draining_cdc_q`) prior to their 2-FF synchronizers.
  - **SpyGlass Lint (`lint/lint_rtl`):** **0 Fatals, 0 Errors** (144 warnings, 9 infos).
  - **SpyGlass CDC (`cdc/cdc_verify_struct`):** **0 Fatals, 0 Errors** (19 warnings, 59 infos) — **all 5 `Ac_glitch03` Errors eliminated**.
- **Full Post-ECO 503-VDB Coverage Closure (no pre-ECO VDB reuse):**
  - Updated `dv/uvm/env/thermo5/thermo5_axil_register_predictor.svh` lifecycle status settle window (`+4 -> +6` AXI cycles) to reflect the registered CDC launch flops.
  - Re-ran all 6 suites (**503/503 VDBs PASS**, zero failures).
  - Raw open bins dropped from `259` to **`258`** (`255 EXCLUSION_CANDIDATE`, `3 FORMAL_OPEN`, `0 OPEN`, `0 UNCLASSIFIED`).
  - Fresh post-ECO strict `-excl_strict` URG verification on `candidates255.ANALYSIS_ONLY.el`: **0 Warnings, 0 Errors, 0 covered-bin harm** (`Line 3046/3046 = 100.00%`, `Branch 531/531 = 100.00%`, `Toggle 93676/93866 -> 93676/93676 = 100.00%`, `FSM 100.00%`, `Functional 100.00%`, `Cond 626/629 = 99.52%`).
  - **3 `FORMAL_OPEN` bins intentionally remain unwaived** (`Inconclusive != Unreachable`). **Approved waivers remain `0`** pending explicit user sign-off.

## 2. Resolution of the Five Audit Review Points

### Review Point 1 — Multi-Clock Ratio Independence (`100 / 125 / 218.75 MHz`)
- **Full zero-blackbox DUT (`thermo5_product_lifecycle_fpv_harness.sv`, post-ECO RTL, `20:20:10`):** All 6 base+conservation lemmas PROVEN and promoted; all 6 target assertions PROVEN unboundedly and non-vacuously (`7/7` vacuity non-vacuous); `c_dut_218_0_1` UNCOVERABLE; all 3 witness covers (`c_core_accept`, `c_drain_done`, `c_output_accept`) HIT.
- **Exact product clock ratio (`100 / 125 / 218.75 MHz` = `70:56:32` with non-aligned initial phases `{14 48}`, `{6 34}`, `{0 16}`):**
  - Using sound over-approximation blackboxing of `u_cdc` and `u_frontend` (making `drain_complete`, `core_data_empty`, `core_valid`, `pa_valid`, `source_ready` unconstrained free variables):
    - `a_ingress_closed_implies_run_seen`: **PROVEN unboundedly (non-vacuous)**.
    - `a_h_ctrl_fsm_inv`: **0 falsifications to depth 299** (full `STOP -> DRAIN -> IDLE -> RESTART` cover `c_restart` hit at depth 46, >6x full restart cycle).
    - `a_h_enable_sticky_until_drain`: **0 falsifications to depth 244 (non-vacuous)**.
  - **Structural monotonicity argument:** The 4-phase AXI-Lite RUN/STOP handshake (`SW_WAIT_ACTIVE` waits for `tx_active_sync2 == 1`; `SW_WAIT_DRAIN` waits for `!tx_active_sync2 && !draining_sync2`) guarantees `run_request_q` cannot toggle against an in-flight ack regardless of relative clock frequency or initial phase. All core datapath conservation and enable-low-empty properties are purely single-clock (`core_clk`) given `a_h_enable_sticky_until_drain`.

### Review Point 2 — Honest Common-Epoch Reset / RDC Boundary (`Ar_resetcross01`)
- Without parent SoC/FPGA reset SGDC constraints, SpyGlass RDC reports `10,364` `Ar_resetcross01` crossings across the three reset domains (`s_axil_aresetn`, `s_axis_aresetn`, `core_aresetn`).
- **No artificial equivalent-reset SGDC was added to artificially zero the RDC report.**
- Each clock domain instantiates a local async-assert / sync-release reset synchronizer (`dsm_reset_sync`), and `thermo5_sku_axil_reset_release_source_test` + `thermo5_sku_axil_reset_sweep_test` pass in VCS under independent release skew. However, full RDC sign-off (reset ordering during STOP/Drain/Backpressure and payload isolation across independent partial resets) remains an explicit **parent SoC/FPGA integration contract** to be closed with real system reset SGDC at top-level integration.

### Review Point 3 — Unbounded Sequential Equivalence of `dsm_frame_gain_vector` (4 Formality DFFs)
- Built a zero-assumption VC Formal sequential miter comparing current `dsm_frame_gain_vector` against baseline `c8fe429` (`runs/thermo5_r21_cdc_eco_20261201/frame_gain_seq_equiv_fpv/properties.txt`):
  - `a_s0_markers_imply_valid`: **PROVEN (unbounded)**
  - `a_s1_markers_imply_valid`: **PROVEN (unbounded)**
  - `a_out_markers_imply_valid`: **PROVEN (unbounded)**
  - `a_seq_equiv_ctrl_and_markers`: **PROVEN (unbounded)**
  - `2/2` covers HIT, `0` assumptions.
- This replaces the dynamic 11.5M-cycle miter with a rigorous unbounded formal proof that `s0_valid == 0 && s0_frame_start == 1` is unreachable from reset and that all observable outputs and marker states are sequentially equivalent.

### Review Point 4 — Complete Machine-Verifiable Bound Signoff Manifest
- Generated `docs/verification/data/thermo5-r21/thermo5_r21_bound_signoff_manifest.json` binding:
  - All 22 compiled RTL files from `dv/uvm/sim/thermo5_sku_filelist.f` with SHA-256 hashes
  - Frozen SKU parameters, compile defines (`THERMO5_AXIL_CONTROL`, `THERMO5_CENTERED_CUBIC`, `THERMO5_TIDSM_ORDER=2`, `THERMO5_STEP=5120`), and coverage instrumentation (`-cm line+cond+fsm+tgl+branch+assert`)
  - Exact tool versions (`VCS/URG V-2023.12-SP1`, `VC Formal V-2023.12-SP2`, `SpyGlass V-2023.12-SP1`, `Formality V-2023.12-SP3`)
  - Post-ECO `simv` binary SHA-256 and exact 503-VDB inventory
  - Complete waiver ledger (`thermo5_r21_open_bin_disposition.csv`, `thermo5_r21_whatif_bin_mapping.csv`, `thermo5_r21_candidates255.ANALYSIS_ONLY.el`) with SHA-256 hashes and formal proof records.

### Review Point 5 — Post-ECO Re-Verification Matrix

| Check | Post-ECO Status | Evidence |
|---|---|---|
| SpyGlass Lint (`lint/lint_rtl`) | **PASS** (0 Fatals, 0 Errors) | `runs/thermo5_r21_cdc_eco_20261201/spyglass_post_eco_v2/` |
| SpyGlass CDC (`cdc/cdc_verify_struct`) | **PASS** (0 Fatals, 0 Errors, 0 `Ac_glitch03`) | `runs/thermo5_r21_cdc_eco_20261201/spyglass_post_eco_v2/` |
| SpyGlass RDC (`rdc/rdc_verify_struct`) | **OPEN_PARENT_CONTRACT** (10,364 `Ar_resetcross01` without parent SGDC) | Documented honestly; no fake SGDC |
| VCS 503-VDB Coverage & Bit-True Closure | **PASS** (6/6 suites, 503/503 VDBs PASS) | `runs/thermo5_r21_cdc_eco_20261201/cov_closure_v3/` |
| Scoped VC Formal (`9/9` jobs) | **PASS** (`errors=[]`) | `runs/thermo5_r21_cdc_eco_20261201/scoped_formal_post_eco/` |
| Product-Lifecycle VC Formal (`20:20:10`) | **PASS** (6/6 lemmas + 6/6 assertions PROVEN, `c_dut_218_0_1` uncoverable) | `runs/thermo5_r21_cdc_eco_20261201/product_lifecycle_post_eco_20_20_10/` |
| Control-Plane Compositional Formal (`70:56:32` / `100:125:218.75 MHz`) | **PASS/BOUNDED** (1 PROVEN, 2 bounded hold depth 299/244, 0 falsifications) | `runs/thermo5_r21_cdc_eco_20261201/ctrl_plane_35_28_16_fpv/` |
| `dsm_frame_gain_vector` Formal Seq-Equiv | **PASS** (4/4 PROVEN unboundedly, 0 assumptions) | `runs/thermo5_r21_cdc_eco_20261201/frame_gain_seq_equiv_fpv/` |
| Strict URG `-excl_strict` (`candidates255`) | **PASS** (0 Warnings, 0 covered-bin harm, Cond 99.52%, all others 100%) | `runs/thermo5_r21_cdc_eco_20261201/whatif_v3/` |
| `tools/hw/tests` | **PASS** (47/47 unit tests) | `python3.12 -m unittest discover -s tools/hw/tests` |
| Windows XSim (`run_xsim_thermo5_i2_d1_axis.ps1`) | **NOT_RUN** | Unavailable on Linux host |
| Vivado OOC (`run_ooc_thermo5_axil_control.ps1`) | **NOT_RUN** | Unavailable on Linux host |

## 3. Remaining Open Items & Limitations

1. **3 `FORMAL_OPEN` Condition Bins (Unwaived):** `dut:100:1/0/1/1/1`, `u_cdc:231:0/1/1`, `u_interp_2:66:0/1` remain unwaived (Cond = `626/629 = 99.52%`) per audit rule `Inconclusive != Unreachable`.
2. **Approved Waivers = `0`:** `docs/verification/data/thermo5-r21/thermo5_r21_candidates255.ANALYSIS_ONLY.el` remains `ANALYSIS_ONLY` until explicit user sign-off.
3. **Parent Integration & P1 Flows:** Windows XSim, Vivado ZU15EG OOC synthesis/timing, and parent SoC/FPGA reset SGDC RDC closure must be executed on the Windows/Vivado and parent integration environments prior to final release signoff.
