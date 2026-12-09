# Thermo5 V1.8 TX Transaction and Verification Specification

## 1. Scope and Official V1.8 Product Configuration

This specification defines the verification contract, transaction rules, checkers, formal scope, and coverage closure governance for **Thermo5 V1.8** across both official product SKUs:
- **EF1** (`DSM_ARCH=1`, `TIDSM_ORDER=1`, `STEP=7168`)
- **Pipelined MASH11** (`DSM_ARCH=3`, `THERMO5_ASIC_MASH11`, L=32 2-stage pipelined core + 16-entry credit FIFO + 4-plane `[-3, -1, +1, +3]` encoder)

Both SKUs are verified in **Parallel** (`tid32_thermo5_axis_frontend_tx`, `ENABLE_LOW_POWER_CTRL=0`), **AXI-Lite** (`tid32_thermo5_axi_lite_axis_frontend_tx`), and **ASIC Digital/RF Boundary** (`thermo5_asic_tx_top`) elaborations with:
- `W=16`, `GAIN_W=16`, `DPD_MAX_TAPS=1`, `INTERP_TAPS=2`, `INTERP_CENTERED_CUBIC=1`, `BYPASS_DPD=0`, `FPGA_USE_XPM_FIFO=0`.
- Clocks: `s_axil_aclk` (100 MHz), `s_axis_aclk` (125 MHz), `core_clk` (218.75 MHz).

Experimental **EF2**, legacy **BP-EFDSM2** / **Cartesian x4**, non-product **4-tap DPD**, **FPGA XPM/GT**, and **polyphase** configurations are outside this specification.

---

## 2. Accepted Transactions, Identifiers, and Scoreboard Rules

- **AXIS beat**: One handshake (`s_axis_tvalid && s_axis_tready`) transfers 14 signed Q1.15 complex I/Q samples (lane 0 earliest). `s_axis_tuser_frame_start` and `s_axis_tuser_frame_gain` are sampled strictly on accepted beats.
- **DSP frame**: Legal `frame_start` occurs at 56-complex-sample boundaries (4 AXIS beats = 7 core words = 0 gearbox residual). The same marker propagates as `dpd_config_boundary` to apply committed DPD coefficients.
- **AXIS packet**: In the AXI-Lite wrapper, legal `s_axis_tlast` occurs at `source_phase_q == 31` (positive multiples of 32 beats = 448 samples = 8 DSP frames = 56 output words). Early `TLAST` asserts sticky `core_protocol_error` without shifting gearbox alignment.
- **Four-plane PA word**: One atomic 256-bit word (`4 × 64b` planes). Transfer occurs iff `(&pa_valid) && (&pa_ready)`. Partial `pa_ready` is legal backpressure requiring all four planes to hold; partial `pa_valid` is an immediate protocol error.
- **Reset epoch**: Common assertion of `s_axil_aresetn`, `s_axis_aresetn`, and `core_aresetn` discards queued/in-flight data, aborts any pending `COMMIT`, restores DPD reset identity (`TAPS=1`, `C1_RE=0x4000`), and restarts epoch-local sequence indices.
- **Bit-true oracle separation**: Expected 4-plane output words are computed independently by the Python reference models (`verification/uvm/refmodel/python/`) from accepted AXIS transactions, frame gains, and reconstructed AXI-Lite commit epochs. DUT active configuration and PA outputs never feed expected-data generation.

---

## 3. Flow Control, Graceful STOP/Drain, Underflow, and Reset Recovery

1. **Startup prefill**: AXI-Lite mode requires ≥ 2 accepted source beats (`prefill_gray_c2 == 2'b11`) before starting the 14:8 gearbox from an empty FIFO.
2. **Underflow**: If the gearbox starts and becomes empty outside drain, sticky `core_underflow` is set. Normal regressions require zero underflow; intentional starvation tests (`thermo5_sku_fifo_empty_test`, `thermo5_sku_axil_starvation_test`) verify sticky `core_underflow`, exact pre-underflow bit-true prefix, and RF mute (`thermo5_asic_tx_top`).
3. **Graceful STOP & drained restart**:
   - Clearing `CONTROL.RUN` closes ingress only after the currently open packet completes its legal `TLAST`.
   - `STATUS.RUN_ACTIVE` and `STATUS.DRAINING` reflect synchronized core drain status (verified with a 4-AXI-clock synchronizer settling window).
   - Software polls `STATUS` for idle (`RUN_ACTIVE==0 && DRAINING==0`) before issuing the next `RUN=1`.
4. **Reset truncation bound**: When reset truncates an incomplete 56-sample DSP frame with `N` accepted 8-sample core words, the safe verifiable PA word count is `min(7, max(0, floor((N - 11)/8) + 1))`. No padded-dependent output word may be compared.

---

## 4. Verification Architecture (UVM, RAL, SVA, Formal, and GLS)

### 4.1 UVM Testbench & Checkers
- **Environment**: `thermo5_sku_env` with `thermo5_sku_virtual_sequencer`, `thermo5_sku_stateful_lifecycle_vseq`, `thermo5_sku_virtual_sequence`.
- **RAL & Predictor**: `thermo5_axil_regmodel` (`CONTROL`, `STATUS`, `TAPS`, `IP_ID`, `COEFF_10..COEFF_3C`), `thermo5_axil_reg_adapter`, `thermo5_axil_success_predictor`, and `thermo5_axil_register_predictor` (write-fire acceptance, WSTRB byte-merge, AR read snapshot, `SLVERR`/`DECERR`, W1C, and 4-phase mailbox order).
- **Scoreboards & Monitors**: `thermo5_pa_scoreboard`, `thermo5_unified_scoreboard`, `thermo5_cdc_core_monitor`, `thermo5_dsp_boundary_monitor`, `thermo5_trace_recorder`, `thermo5_sku_coverage`.
- **RTL/TB Assertions**: `thermo5_sku_outstanding_guard_sva` (bound to `dut.outstanding_words_q`) plus RTL assertions in `dsm_axis14_to_core8_cdc`, `dsm_interp_x2_centered_cubic_vector`, and `tid32_cartesian_fs4_gt_tx`.
- **Checker Qualification**: `thermo5_unified_scoreboard_mutation_test.svh` (6 event-boundary faults detected in both SKUs) + `run_v18_pa_sample_qualification.py` (single-bit PA pin mutation detected in both SKUs) + `test_monitor_trace.py` (offline trace oracle mutation).

### 4.2 Formal Verification Scope (VC Formal)
- Shared 1-tap DPD payload/metadata hold (`33/33` proven, `3/3` covers) & identity no-clamp (`identity_stages`, `one_tap_v2`).
- Centered-cubic tail metadata (`tail_meta_{1,3}`) & observational don't-care miter (`cubic_miter_v3` `20/20` proven).
- Parallel low-power-off (`parallel_lp_{1,3}_v2` `15/15` proven per SKU) & CDC even-residual (`cdc_default` `2/2` proven).
- AXI-Lite CSR/decoder (`axil_cfg_r17_v2` `3/3` proven), lifecycle word conservation (`lifecycle_{1,3}_v5` `14/14` proven per SKU), and common-reset mailbox (`mailbox_common`).
- MASH11 adapter (`mash11_protocol_harness` `12/12` proven, `mash11_internal3`), and MASH11 4-plane encoder (`64/64` per-bit codebook proofs).
- Restart epoch (`v18-restart-epoch` + `restart_fifo_sync` `3/3` proven + `restart_ctrl_cut_v2_1` BMC depth-555 zero-CEX).

### 4.3 ASIC Implementation & GLS Correlation
- **RTL ASIC Smoke**: `integration/tests/tb_thermo5_asic_tx_top.sv` (`make v15-asic-smoke`) on both SKUs.
- **Zero-Delay Post-DFT Functional GLS**: `asic/gls/` (`4/4` cases per SKU, `9,866` 4-plane words, `0` mismatches).
- **Coverage Closure**: Approved Plan A scoped waivers (`2026-12-08 09:12 SGT`, [REPORT.md](../evidence/v18-cov100-closure/REPORT.md)) achieve **100.00% Approved Adjusted** across all 4 configurations (`urg -full64 -excl_strict`, 0 errors, 0 warnings), while retaining Raw metrics and the two documented interface/SW obligations (`F012/F038` SoC common-reset, `F005–F010/F024–F029` SW restart contract).
