# Thermo5 V1.8 Digital RF Transmitter IP Specification

This specification defines the **Thermo5 V1.8** digital RF transmitter IP for the two official product SKUs: **EF1** (`DSM_ARCH=1`) and **Pipelined MASH11** (`DSM_ARCH=3`).

- Frozen RTL baseline: commit `c4033e0` (V1.8 DV consolidation & 100% Approved Coverage Closure at `59b3655`)
- Authoritative Digital/RF boundary spec: [THERMO5_DIGITAL_RF_INTERFACE_SPEC.md](interface/THERMO5_DIGITAL_RF_INTERFACE_SPEC.md)
- Product baseline & hashes: [PRODUCT_BASELINE.json](evidence/PRODUCT_BASELINE.json)
- Verification plan & audit: [VPLAN.md](VPLAN.md) · [Completeness Audit](verification/v18-audit/COMPLETENESS_AUDIT.md)

---

## 1. Official Product Scope & Exclusions

### 1.1 Official Product SKUs & Wrappers

| SKU / Wrapper | Parameter / Define Binding | Primary Role | Filelist |
| :--- | :--- | :--- | :--- |
| **EF1 Parallel** (`tid32_thermo5_axis_frontend_tx`) | `DSM_ARCH=1`, `TIDSM_ORDER=1`, `STEP=7168`, `DPD_MAX_TAPS=1`, `INTERP_TAPS=2`, `INTERP_CENTERED_CUBIC=1`, `ENABLE_LOW_POWER_CTRL=0` | Streaming 1-bit Cartesian TIDSM TX | `filelists/common.f` + `filelists/ef1_backend.f` |
| **EF1 AXI-Lite** (`tid32_thermo5_axi_lite_axis_frontend_tx`) | Same + AXI4-Lite CSR & 4-phase CDC mailbox | Software-controlled EF1 TX | `filelists/common.f` + `filelists/ef1_backend.f` |
| **EF1 ASIC Top** (`thermo5_asic_tx_top`) | `DSM_ARCH=1`, integrates `tid32_thermo5_axi_lite_axis_frontend_tx` + `thermo5_raw64_continuous_tx` | Pre-layout ASIC Digital/RF boundary | `filelists/ef1_asic.f` |
| **MASH11 Parallel** (`tid32_thermo5_axis_frontend_tx`) | `DSM_ARCH=3`, `THERMO5_ASIC_MASH11`, L=32 2-stage Firmansyah core + 16-entry credit FIFO + 4-plane `[-3,-1,+1,+3]` encoder | Streaming 4-plane weighted MASH11 TX | `filelists/common.f` + `filelists/mash11_backend.f` |
| **MASH11 AXI-Lite** (`tid32_thermo5_axi_lite_axis_frontend_tx`) | Same + AXI4-Lite CSR & 4-phase CDC mailbox | Software-controlled MASH11 TX | `filelists/common.f` + `filelists/mash11_backend.f` |
| **MASH11 ASIC Top** (`thermo5_asic_tx_top`) | `DSM_ARCH=3` (`THERMO5_ASIC_MASH11`) + `thermo5_raw64_continuous_tx` | Pre-layout ASIC Digital/RF boundary | `filelists/mash11_asic.f` |

### 1.2 Explicitly Excluded / Out-of-Scope Configurations

The following paths exist in the repository for historical, experimental, or FPGA-only prototyping reasons and are **excluded** from V1.8 official product signoff (`N/A` in V1.8 traceability):
- Experimental **EF2** (`DSM_ARCH=2`, `rtl/datapath/dsm/experimental/ef2/`).
- Legacy **BP-EFDSM2** (`dsm_ip_axi_top`) and **Cartesian x4/TI64** prototypes.
- Non-product **4-tap DPD** (`DPD_MAX_TAPS=4`).
- **FPGA-only** XPM FIFO (`FPGA_USE_XPM_FIFO=1`, `dsm_xpm_async_fifo`), QSFP/GT14 parent (`thermo5_qsfp_gt14_parent`), and SerDes loopback.
- Alternative **Polyphase** interpolator (`INTERP_CENTERED_CUBIC=0`, `dsm_interp_x2_polyphase_vector`).
- Legacy unrolled/combinational MASH11 (`tid32_mash11_weighted_pa_tx_unrolled`).

---

## 2. Architecture, Clocks, and Datapath Contract

### 2.1 Clock Domains & Rate Matching

| Clock Domain | Nominal Frequency | Width / Rate | Contract |
| :--- | :---: | :--- | :--- |
| `s_axil_aclk` | 100 MHz | 32-bit AXI4-Lite slave | CSR read/write, 4-phase CDC mailbox request |
| `s_axis_aclk` | 125 MHz | 14 complex Q1.15 I/Q samples/beat (`224b` I + `224b` Q) | 1.75 Gcomplex/s; 32-beat legal packet quantum (= 448 samples = 8 DSP frames = 56 core/PA words) |
| `core_clk` | 218.75 MHz | 8 → 16 → 32 complex samples/cycle; 4 × 64-bit PA planes (`256b`) | 7.0 Gcomplex/s; 14 GS/s per serialized lane; `Fs/4 = 3.5 GHz` digital IF |

### 2.2 Datapath Pipeline (Fixed-Point & Bit-True Contract)

1. **Ingress CDC & Gearbox (`dsm_async_fifo`, `dsm_axis14_to_core8_cdc`)**:
   - Depth-16 Gray-pointer Generic async FIFO (`USE_XPM_FIFO=0`).
   - 14:8 gearbox converts 14-sample AXIS beats to 8-sample core words with 7 residual phases; 4 AXIS beats (56 samples) = 7 core words (0 residual).
   - **Startup prefill (AXI-Lite wrapper)**: Requires ≥ 2 accepted source beats (`prefill_gray_c2 == 2'b11`) before `core_datapath_enable` starts gearbox reads from an empty FIFO.
2. **Frame Gain (`dsm_frame_gain_vector`)**:
   - Signed 16-bit `s_axis_tuser_frame_gain` latched at `frame_start` (56-sample DSP frame boundary) and applied across the 8-lane core word.
3. **1-Tap Memory-Polynomial DPD (`dpd_vector16_memory_poly`, `dpd_memory_poly`, `dpd_memory_poly_core`, `dpd_poly`, `dpd_vector_elastic_buffer`)**:
   - `DPD_MAX_TAPS=1`; reset image is Identity (`TAPS=1`, `C1_RE=0x0000_0000_0000_4000` in Q2.14, all other coefficients `0`).
   - Programmable `C1` (linear), `C3` (3rd-order), `C5` (5th-order) complex 64-bit coefficients (`Q2.14` active format) with saturation clamping.
   - Elastic buffer holds payload and `dpd_config_boundary` metadata without loss under downstream backpressure.
4. **Centered-Cubic x2 Interpolation (`dsm_interp_x2_centered_cubic_vector`)**:
   - Two cascaded x2 stages (`8 → 16 → 32` complex samples/cycle), synthesizing frame-tail lookahead at `core_frame_end` (`TLAST`).
5. **Digital Sigma-Delta Modulator & Four-Plane Output**:
   - **EF1 (`tid32_cartesian_fs4_gt_tx` + `tid32_thermo5_fs4_multipa_tx`)**: L=32 pipelined 1st-order Cartesian TIDSM with 8 replicated feedback banks (`VALID_BANKS=8`), `Fs/4` sign translation `[+1, +1, -1, -1]` interleaved I/Q, mapped across 4 atomic 64-bit PA planes.
   - **Pipelined MASH11 (`tid32_mash11_weighted_pa_tx`, `thermo5_mash11_core`, `thermo5_mash_cartesian_stage`, `thermo5_mash_fourplane_encoder`)**: 2-stage Firmansyah L=32 pipelined core (6-cycle core latency), 16-entry credit-governed backpressure FIFO (`STORAGE_CAPACITY = 17` reserving core pipeline + FIFO + encoder register), 7-cycle bypass latency when empty, and lossless 4-plane `[-3, -1, +1, +3]` `Fs/4` encoder (emits odd one-hot plane codes `4'b0001`, `4'b0010`, `4'b0100`, `4'b1000` only).
6. **ASIC Digital/RF Boundary (`thermo5_asic_tx_top` + `thermo5_raw64_continuous_tx`)**:
   - 4-plane atomic handshake: transfer occurs iff `(&pa_valid) && (&pa_ready)`.
   - Continuous RF sink: `rf_payload = send_payload && core_aresetn && rf_link_ready && !rf_stream_fault`; `rf_mute_request = !rf_payload`; mute pattern on `rf_parallel_data` is `64'hAAAA_AAAA_AAAA_AAAA` replicated across planes.
   - `rf_stream_fault` is sticky on `adapter_fault`, `link_fault_q` (`core_tx_active && !rf_link_ready`), `core_underflow`, or `core_protocol_error` until common reset.

---

## 3. AXI4-Lite CSR Map & Software Contracts

Base module: `rtl/interface/axi_lite/thermo5_dpd_axi_lite_cfg.sv` (`MAX_TAPS=1` in product builds).

| Offset | Register | Access | Reset Value | Field Definition |
| :--- | :--- | :--- | :--- | :--- |
| `0x00` | `CONTROL` | RW / WO | `0x0000_0000` | `[0] RUN` (RW), `[1] COMMIT` (WO, self-clearing request trigger) |
| `0x04` | `STATUS` | RO / W1C | `0x0000_0000` | `[0] BUSY` (RO), `[1] DONE` (W1C), `[2] ERROR` (W1C), `[3] RUN_ACTIVE` (RO, sync), `[4] DRAINING` (RO, sync) |
| `0x08` | `TAPS` | RW | `0x0000_0001` | `[2:0] ACTIVE_TAPS` (legal range `1..DPD_MAX_TAPS`, i.e., `1` in V1.8 product) |
| `0x0C` | `IP_ID` | RO | `0x5448_3501` | ASCII `"TH5\x01"` |
| `0x10..0x3C` | `COEFF_10..COEFF_3C` | RW | `COEFF_10=0x4000`, others `0` | Six 64-bit complex Q2.14 coefficients (`C1_RE`, `C1_IM`, `C3_RE`, `C3_IM`, `C5_RE`, `C5_IM`, little-endian 32-bit word pairs) |
| Other | Unmapped | — | — | Returns `DECERR` (`2'b11`) on read and write |

### 3.1 Mandatory Software & SoC Integration Contracts

1. **Common-Reset Contract (SoC Integration Obligation)**:
   - `s_axil_aresetn`, `s_axis_aresetn`, and `core_aresetn` MUST be asserted together from a common SoC reset source (`F012`/`F038` scope) and released synchronously per clock domain (`dsm_reset_sync`). Independent AXI-Lite-only reset during a live pending `COMMIT` is outside the product contract.
2. **Graceful STOP & Drained Restart Contract (SW Driver Obligation)**:
   - Each AXIS packet MUST be a positive multiple of `32` beats (`TLAST` at beat phase `31 mod 32`).
   - Software MUST observe `STATUS.RUN_ACTIVE == 1` before issuing `STOP` (`CONTROL.RUN = 0`), and MUST poll `STATUS` until `RUN_ACTIVE == 0 && DRAINING == 0` (idle) before issuing the next `RUN = 1` (`F005–F010`, `F024–F029` scope).
3. **Atomic Configuration Commit Contract**:
   - Writing `CONTROL.COMMIT = 1` when `STATUS.BUSY == 1` or `TAPS` is outside `1..MAX_TAPS` returns `SLVERR` (`2'b10`) and sets sticky `STATUS.ERROR = 1` (W1C).
   - Valid `COMMIT` transfers the 387-bit bundle `{TAPS, C1, C3, C5}` across the 4-phase CDC mailbox and applies atomically on the next `dpd_config_boundary`.

---

## 4. Requirement Taxonomy

All V1.8 product requirements (`REQ-01..REQ-12` and fine-grained `FEAT-01..FEAT-36`) are classified into four engineering categories:
1. **Product Functional**: Bit-true 4-plane payload, frame gain, 1-tap DPD nonlinear arithmetic, centered-cubic interpolation, EF1/MASH11 modulation, and 256-QAM RF EVM/SNDR.
2. **Interface & Protocol**: AXIS valid/ready/TLAST quantum, 4-plane `pa_valid`/`pa_ready` atomicity, AXI4-Lite CSR/RAL/WSTRB/AW-W skew/error responses, and continuous RF mute/link boundary.
3. **Microarchitectural Constraints**: 14:8 gearbox residual conservation, Gray-pointer FIFO full/empty bounds, MASH11 17-credit storage & odd-level encoder codebook, outstanding-word counter bounds, and EF1 8-bank feedback replica equality.
4. **Error & Recovery**: Common-reset discard & clean replay, pending-`COMMIT` abort to reset identity, sticky `core_underflow` / `core_protocol_error` / `rf_stream_fault` reporting and reset recovery, and graceful `STOP`/drain/restart.
