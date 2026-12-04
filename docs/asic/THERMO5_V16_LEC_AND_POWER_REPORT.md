# Thermo5 V1.6 — Dual-SKU Formality LEC & Activity-Based Power Analysis Report

## 1. Executive Summary

| Field | Value |
| --- | --- |
| Release Stage | **Thermo5 V1.6 — Formality LEC & Activity-Based Power Analysis** |
| Branch & Base Commit | `dsm_v1.6_asic_lec_power` (branched from `a457be10` / `integration/thermo5-v1.5_asic_syn_pt_sta`) |
| Top Module & Official SKUs | `thermo5_asic_tx_top` — **EF1** (`DSM_ARCH=1`) and **Firmansyah L=32 Pipelined MASH11** (`DSM_ARCH=3`) |
| Frozen Baseline Inputs | `82/82` SHA-256 hashes verified against [`thermo5-v15-final-handoff-manifest.json`](data/thermo5-v15-final-handoff-manifest.json) |
| Process / Nominal Rail / Vt | 28 nm HPC+ 7-track **RVT** (`28nm_HPCplus_7T_RVT_NLDM`), **0.9 V** nominal |
| Clocks | `core_clk = 218.75 MHz`, `s_axis_aclk = 125 MHz`, `s_axil_aclk = 100 MHz` |
| Tools | Formality `V-2023.12-SP3`, VCS `V-2023.12-SP1_Full64`, Verdi `fsdb2saif V-2023.12-SP2`, PrimeTime PX (`pt_shell`) `V-2023.12-SP2` |
| Machine-Readable Manifest | [`docs/asic/data/thermo5-v16-lec-power-manifest.json`](data/thermo5-v16-lec-power-manifest.json) |

### Signoff Summary

| SKU | Formality RTL-to-Netlist LEC | 256-QAM Active Power (`tt0p9v25c`) | 256-QAM Active Power (`ffg0p99v125c`) | 256-QAM Active Power (`ssg0p81v125c`) | Idle Muted (`tt0p9v25c`) | Sequential SAIF Annotation |
| --- | --- | --- | --- | --- | --- | --- |
| **EF1** | **PASS** (`186,695` compare pts, `0` fail, `0` abort) | **200.8 mW** | **357.3 mW** | **180.8 mW** | **131.6 mW** | **99.98%** (`100.0%` PI) |
| **MASH11** | **PASS** (`119,784` compare pts, `0` fail, `0` abort) | **132.5 mW** (`-34.0%`) | **237.5 mW** (`-33.5%`) | **119.5 mW** (`-33.9%`) | **82.5 mW** (`-37.3%`) | **99.97%** (`100.0%` PI) |

**Explicit V1.6 Scope Boundary:** V1.6 covers **only** Formality RTL-to-Netlist LEC and Activity-Based Power Analysis. **DFT, ATPG, BIST, and Gate-Level Simulation (GLS) are intentionally out of scope** for V1.6 and deferred to V1.7/V1.8.

---

## 2. Formality RTL-to-Netlist LEC

- **Scripts:** `asic/fm/run_fm_thermo5_asic.tcl` and `asic/fm/run_fm_dual_sku.py`.
- **Methodology:**
  - Enabled `synopsys_auto_setup true` and loaded the exact chronological V1.5 SVF chain (`r7.svf` followed by `r8_incr.svf`) before reading the Golden RTL (`filelists/{ef1,mash11}_asic.f` + `+define+SYNTHESIS`) and frozen Round 8 gate-level netlist (`runs/v15_r8_dc/{ef1,mash11}/netlist/thermo5_asic_{ef1,mash11}_syn.v`).
  - Exported RTL-to-gate register maps (`write_register_mapping -prime_power -rtlname`) from the verified Formality sessions (`192,042` lines for EF1; `125,079` lines for MASH11) for downstream PrimePower SAIF annotation.

| SKU | Status | Total Passing Compare Points | Ports | DFFs | Latches | Failing | Aborted | Black Boxes | Unmatched Compare Points |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **EF1** | **PASS** (`Verification SUCCEEDED`) | **186,695** | 307 | 186,388 | 0 | 0 | 0 | 0 | 0 |
| **MASH11** | **PASS** (`Verification SUCCEEDED`) | **119,784** | 307 | 119,477 | 0 | 0 | 0 | 0 | 4 reference / 0 implementation |

The four unmatched MASH11 reference DFFs are `core_pending_q_reg[3:0]`.
Round 7 DC recorded their removal (`OPT-1207`). The archived Formality
result proves the remaining compare points, including all 307 output ports.
The black-box count refers to the compared design hierarchy. Formality's
`-all` report also lists library-internal models.

---

## 3. Activity-Based Power Analysis Methodology & Results

### 3.1 RTL Switching Activity Capture & Name Mapping

- **Testbench & Runner:** `asic/power/tb_thermo5_asic_power.sv` and `asic/power/run_vcs_activity.sh`.
- **Two Real Scenarios:**
  1. `active_256qam`: 1,232-word 256-QAM RF payload (`make_qam_smoke_vectors.py`), capturing the steady-state pipeline window (`checked == 16` to `1216`, ~`5.49 us` at `218.75 MHz`) with bit-true parallel and serial oracle verification (`THERMO5_ASIC_PAYLOAD_PASS`).
  2. `idle_muted`: 512 `core_clk` cycles (~`2.35 us`) with all 3 clocks running, `rf_link_ready=1`, `rf_payload=0`, `rf_mute_request=1` (`THERMO5_ASIC_IDLE_ACTIVITY_PASS`).
- **Multi-Dimensional Array Capture:** Standard VCD `$dumpvars` and VCS `$set_toggle_region` omit unpacked multi-dimensional SystemVerilog arrays (`a_i`, `c1_im_s0`, etc.), which limited initial sequential register annotation to `7.4%`. Switching to VCS FSDB (`-kdb -debug_access+all`, `$fsdbDumpvars(0, dut, "+mda")`) + Verdi `fsdb2saif`, combined with Formality's `set_rtl_to_gate_name` map (`asic/power/run_pwr_thermo5_asic.tcl`), achieved **100.0% Primary Input** (`531/531`) and **99.98% (EF1) / 99.97% (MASH11) Sequential Register** SAIF annotation in `pt_shell` (`PrimePower` averaged mode).
- **Vectorless Baseline:** Also ran `vectorless` (`tt0p9v25c`, `ffg0p99v125c`) for apples-to-apples comparison.

### 3.2 Multi-Corner Power Matrix (`asic/power/run_power_dual_sku.py`)

| SKU | Scenario | Corner | Internal (mW) | Switching (mW) | Leakage (mW) | Total (mW) | PI / Seq SAIF (%) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **EF1** | `active_256qam` | `tt0p9v25c` | 182.70 | 17.50 | 0.5545 | **200.8** | 100.0% / 99.98% |
| **EF1** | `active_256qam` | `ffg0p99v125c` | 265.40 | 22.10 | 69.7000 | **357.3** | 100.0% / 99.98% |
| **EF1** | `active_256qam` | `ssg0p81v125c` | 155.10 | 14.10 | 11.6000 | **180.8** | 100.0% / 99.98% |
| **EF1** | `idle_muted` | `tt0p9v25c` | 131.10 | 0.0010 | 0.5230 | **131.6** | 100.0% / 99.98% |
| **EF1** | `idle_muted` | `ffg0p99v125c` | 199.10 | 0.0013 | 65.0000 | **264.1** | 100.0% / 99.98% |
| **EF1** | `vectorless` | `tt0p9v25c` | 132.40 | 1.4730 | 0.5026 | **134.4** | 0.0% / 0.0% |
| **EF1** | `vectorless` | `ffg0p99v125c` | 200.50 | 1.8380 | 61.6000 | **264.0** | 0.0% / 0.0% |
| **MASH11** | `active_256qam` | `tt0p9v25c` | 118.10 | 14.00 | 0.3838 | **132.5** | 100.0% / 99.97% |
| **MASH11** | `active_256qam` | `ffg0p99v125c` | 172.00 | 17.70 | 47.8000 | **237.5** | 100.0% / 99.97% |
| **MASH11** | `active_256qam` | `ssg0p81v125c` | 100.30 | 11.30 | 7.8920 | **119.5** | 100.0% / 99.97% |
| **MASH11** | `idle_muted` | `tt0p9v25c` | 82.20 | 0.0010 | 0.3656 | **82.5** | 100.0% / 99.97% |
| **MASH11** | `idle_muted` | `ffg0p99v125c` | 124.60 | 0.0012 | 45.1000 | **169.7** | 100.0% / 99.97% |
| **MASH11** | `vectorless` | `tt0p9v25c` | 83.20 | 0.8934 | 0.3544 | **84.4** | 0.0% / 0.0% |
| **MASH11** | `vectorless` | `ffg0p99v125c` | 126.10 | 1.1150 | 43.2000 | **170.4** | 0.0% / 0.0% |

### 3.3 Hierarchy Breakdown (`active_256qam` @ `tt0p9v25c`)

| Block | EF1 Power (mW) | EF1 Share | MASH11 Power (mW) | MASH11 Share |
| --- | --- | --- | --- | --- |
| **DSM Core + Encoder** (`g_tidsm_product_u_tid` / `g_mash11_product_u_mash11`) | 145.0 mW | 72.0% | **76.8 mW** | 57.9% |
| **Memory DPD** (`g_memory_dpd_u_memory_dpd`, 16 lanes) | 38.5 mW | 19.2% | 38.4 mW | 29.0% |
| **CDC Gearbox** (`u_cdc`) | 4.51 mW | 2.2% | 4.39 mW | 3.3% |
| **Centered-Cubic Interp x2** (`g_interp2_centered_u_interp_2`) | 2.88 mW | 1.4% | 2.87 mW | 2.2% |
| **Interp2-to-TID FIFO** (`u_interp2_to_tid_fifo`) | 2.65 mW | 1.3% | 2.55 mW | 1.9% |
| **Interp-to-DPD Elastic FIFO** (`u_interp_to_dpd_elastic`) | 1.32 mW | 0.7% | 1.31 mW | 1.0% |
| **Other** (`u_cdc_to_frame_gain_fifo`, `u_rf_word_boundary`, `u_cfg`) | ~1.48 mW | 0.7% | ~1.32 mW | 1.0% |

### 3.4 Key Observations & Pre-CTS Caveats

1. **Vectorless vs. Activity-Based:** Default vectorless estimation (`134.4 mW` EF1 / `84.4 mW` MASH11 at `tt0p9v25c`) underestimates real 256-QAM switching activity by **~33%–37%** (`200.8 mW` EF1 / `132.5 mW` MASH11), because 256-QAM RF symbols drive high bit-toggle rates across the 16-lane DPD and 32-channel DSM.
2. **MASH11 Power Advantage:** Pipelined MASH11 consumes **34.0% less total power** than EF1 at `tt0p9v25c` (`132.5 mW` vs `200.8 mW`) and **33.5% less** at `ffg0p99v125c` (`237.5 mW` vs `357.3 mW`), driven by the 2-stage Firmansyah L=32 core (`76.8 mW` vs `145.0 mW` in EF1's 4-branch TIDSM).
3. **Pre-CTS Caveats:** These numbers use pre-CTS `WireAreaForZero` wireload models without extracted SPEF parasitics or physical CTS clock-tree buffers. Post-P&R routed power (with real wire capacitance and clock-tree buffers) must be re-evaluated after ICC2 CTS/route.

---

## 4. Standalone Pre-Tapeout Backlog (Invalidated Historical MASH11 DV)

Per V1.5 Round 7/8.1, replacing the legacy unrolled MASH11 implementation with the Firmansyah L=32 pipelined core (`thermo5_mash11_core.sv` + `thermo5_mash_cartesian_stage.sv` + `thermo5_mash_fourplane_encoder.sv`) invalidated all historical V1.3/V1.4 unrolled-MASH11 DV, coverage, waiver, and formal reachability artifacts (`docs/dsm_v13_*`, `docs/dsm_v14_*`, `docs/verification/data/dsm-v13-round*/`, `docs/verification/data/dsm-v14-coverage/`, `verification/uvm/formal/dsm_v13_mash11_reachability_harness.sv`). These items remain non-blocking for V1.6 LEC & Power, but **must be completed before final product tapeout signoff**:

1. Run fresh MASH11 URG code/functional coverage closure and re-audit exclusion waivers on the pipelined `thermo5_mash11_core` hierarchy.
2. Author and prove a new MASH11 FPV reachability formal harness targeting `thermo5_mash11_core` + `thermo5_mash_fourplane_encoder`.
3. Run SpyGlass `cdc/cdc_verify_struct` and `rdc/rdc_verify_struct` on the updated MASH11 hierarchy.
4. Refresh Windows XSim and Vivado ZU15EG OOC checks on the pipelined MASH11 RTL.
