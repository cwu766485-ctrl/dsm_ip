# Thermo5 V1.8 Hierarchical Verification Plan (VPLAN)

This document is the canonical **Thermo5 V1.8 Verification Plan** for the two official product SKUs: **EF1** (`DSM_ARCH=1`) and **Pipelined MASH11** (`DSM_ARCH=3`).

- Product Specification: [SPEC.md](SPEC.md) · [Digital/RF Interface Spec](interface/THERMO5_DIGITAL_RF_INTERFACE_SPEC.md)
- System Verification Spec: [thermo5-tx-system-verification-spec.md](verification/thermo5-tx-system-verification-spec.md)
- Machine-Auditable Traceability Package:
  - [Detailed 3-Level Testpoint Matrix (46 deduplicated testpoints)](verification/v18-audit/DETAILED_TESTPOINT_MATRIX.csv)
  - [Requirement Traceability Matrix (`REQ-01..12` & `FEAT-01..36`)](verification/v18-audit/REQUIREMENT_TRACEABILITY_MATRIX.csv)
  - [3-Way Plan Mapping (`108` Excel ↔ `46` Detailed ↔ `41` Product Matrix)](verification/v18-audit/THREE_WAY_PLAN_MAPPING.csv)
  - [Active Test Suite Inventory](verification/v18-audit/TEST_CASE_INVENTORY.csv)
  - [Programmatic Completeness Audit](verification/v18-audit/COMPLETENESS_AUDIT.md)

---

## 1. Product Scope & Explicit Exclusions

### 1.1 Official V1.8 Targets
- **SKUs**: `EF1` (`DSM_ARCH=1, STEP=7168, TIDSM_ORDER=1`) and `Pipelined MASH11` (`DSM_ARCH=3, THERMO5_ASIC_MASH11`).
- **Control & Integration Modes**: Parallel (`tid32_thermo5_axis_frontend_tx`), AXI4-Lite (`tid32_thermo5_axi_lite_axis_frontend_tx`), and ASIC Digital/RF Boundary (`thermo5_asic_tx_top`).
- **Frozen Parameters**: `W=16`, `GAIN_W=16`, `DPD_MAX_TAPS=1`, `INTERP_TAPS=2`, `INTERP_CENTERED_CUBIC=1`, `BYPASS_DPD=0`, `FPGA_USE_XPM_FIFO=0`, `ENABLE_LOW_POWER_CTRL=0`.

### 1.2 Excluded / Out-of-Scope Configurations (`N/A`)
Experimental **EF2** (`DSM_ARCH=2`), legacy **BP-EFDSM2** (`dsm_ip_axi_top`) and **Cartesian x4/TI64**, non-product **4-tap DPD**, **FPGA XPM/GT/SerDes** wrappers, alternative **polyphase** interpolation, legacy **combinational MASH11**, out-of-contract diagnostic reproducers, and historical refactor equivalence checks are excluded from V1.8 signoff (14 historical Excel items marked `OUT_OF_SCOPE_NA`).

---

## 2. Three-Level Verification Architecture

| Level | Count | Scope & Primary Methodology |
| :--- | :---: | :--- |
| **Block** (`V18-BLK-01..20`) | 20 | Reset sync, depth-16 Gray-pointer async FIFO, 14:8 gearbox, frame gain, 1-tap DPD arithmetic & elastic buffer, centered-cubic x2, AXI4-Lite CSR/RAL & 4-phase CDC mailbox, EF1 8-bank TIDSM, MASH11 2-stage core + 17-credit FIFO + 4-plane encoder, continuous RF mute boundary, `outstanding_words_q` SVA, and checker/oracle mutation qualification. |
| **Subsystem** (`V18-SUB-01..14`) | 14 | Ingress-to-PA flow control & backpressure, starvation/underflow, misaligned `frame_start`, early `TLAST`, 4-plane atomicity, `COMMIT` phase vs `RUN`/boundary/stall, `60/60` DPD×Gain×Profile arithmetic cross, common-reset sweeps, pending-`COMMIT` reset abort, graceful `STOP`/drain, drained `RUN` restart, multistage stateful lifecycle, and frame replacement. |
| **IP / System** (`V18-SYS-01..12`) | 12 | Full-chain 4-plane bit-true (Parallel & AXI-Lite), Gate 3 (`200` seeds) & consolidation (`1,000` seeds) random stress, long counter soak, ASIC RTL dual-SKU smoke (`thermo5_asic_tx_top`), 256-QAM OFDM RF EVM/SNDR benchmark, SpyGlass Lint/CDC/RDC, pre-layout CG/LEC/Power, DFT/ATPG, Zero-Delay GLS (`8/8`), Timed SDF GLS, and coverage closure governance. |

---

## 3. UVM, RAL, SVA, Formal, and ASIC Verification Strategy

1. **UVM & Independent Oracles**: `thermo5_sku_env` pairs `thermo5_pa_scoreboard` and `thermo5_unified_scoreboard` with independent Python bit-true reference models. Checker fidelity is qualified by 6 event-boundary fault injections + 1 PA pin-sample bit-flip mutation (`V18-BLK-20`).
2. **RAL & Predictor**: `thermo5_axil_regmodel` (`CONTROL`, `STATUS`, `TAPS`, `IP_ID`, `COEFF_10..3C`) + `thermo5_axil_success_predictor` + `thermo5_axil_register_predictor` verify write-fire timing, WSTRB byte-merge, AR read snapshots, `SLVERR`/`DECERR`, W1C, and mailbox order.
3. **SVA & VC Formal**: `thermo5_sku_outstanding_guard_sva` is bound in simulation; VC Formal proves unbounded invariants for DPD payload hold (`33/33`), Parallel LP-off (`15/15`), MASH11 adapter (`12/12`), MASH11 encoder (`64/64`), lifecycle (`14/14`), cubic miter (`20/20`), AXI-Lite config (`3/3`), CDC default (`2/2`), tail metadata (`4/4`), and Restart STATUS freshness + quiescent step.
4. **ASIC & GLS**: `make v15-asic-smoke` validates `thermo5_asic_tx_top`; Zero-Delay Post-DFT GLS passes `4/4` cases per SKU (`9,866` words, `0` mismatches).

---

## 4. Coverage Closure & Retained Signoff Obligations

- **Raw Coverage**: `400/420 (95.24%)` functional, `192/210 (91.43%)` cross, plus raw Line/Cond/Branch/Toggle/FSM per configuration.
- **Approved Adjusted Coverage (`2026-12-08 09:12 SGT`)**: **100.00%** across all 4 configurations (`ef1/parallel`, `ef1/axi_lite`, `mash11/parallel`, `mash11/axi_lite`) validated via `urg -full64 -excl_strict` (`0` errors, `0` warnings) with `10,829` code and `38` functional/cross approved waivers ([REPORT.md](evidence/v18-cov100-closure/REPORT.md)).
- **Retained Interface & SW Obligations**:
  1. **SoC Parent Common-Reset Check (`F012/F038`)**: Verify `s_axil_aresetn`, `s_axis_aresetn`, and `core_aresetn` share a common assertion source at SoC integration (`V18-SYS-07`).
  2. **SW Driver Protocol (`F005–F010/F024–F029`)**: Observe `STATUS.RUN_ACTIVE == 1` before `STOP` and poll `idle STATUS` before `RUN` (formal BMC depth-555 zero-CEX convergence boundary documented).

---

## 5. Completeness Summary & Exit Criteria

- **Audited Totals**: `12/12` high-level `REQ`s, `36` fine-grained `FEAT`s, `46` deduplicated applicable testpoints (`100.0%` checker-linked): **`13 PROVEN`, `30 PASS`, `3 APPROVED_WAIVER`, `0 OPEN`**.
- **Exit Gates (`0 OPEN`, 2026-12-11)**: `V18-SYS-06` (Lint/CDC, reviewed line waivers), `V18-SYS-07` (reference parent reset, RDC and simulation) and `V18-SYS-11` (Pre-layout timed SDF GLS, 16/16) closed; see [OPEN_GATE_CLOSURE.md](verification/v18-audit/OPEN_GATE_CLOSURE.md). `0 OPEN` counts exit gates only; the release register keeps open backend, DFT and integration items ([status reconciliation](verification/v110-review/STATUS_RECONCILIATION.md)). Backend residuals: Post-P&R SDF, missing PVT corners, SoC implementation of the reset contract; MASH11 ssg setup slack is +0.009308 ns after the V1.7 ECO (EF1 +0.001548 ns), confirmed by a 2026-12-11 PrimeTime rerun.
- **Automated Audit Command**: `python3 tools/hw/audit_v18_vplan_traceability.py --check` (`0` errors) and `make v15-infrastructure` (`50/50` PASS).

## 6. V1.9 Software-Driver Verification (branch `dsm_v1.9_sw_driver_dv`)

V1.9 adds software-side verification on the frozen RTL. A C reference driver
runs in the UVM environment through DPI-C and drives the real AXI-Lite agent.
Testpoints `V19-SW-01..20` are listed in
[TESTPOINTS.csv](verification/v19-sw/TESTPOINTS.csv) and checked by
`tools/hw/check_v19_testpoints.py`.

- **Legal lifecycle:** 20 seeds per SKU, two epochs, four commits per epoch,
  all bit-true (`V19-SW-02/03`); performance samples (`V19-SW-14`).
- **Misuse classes:** A, hardware rejections with exact checks (`V19-SW-04`);
  C, driver guards that issue no bus access (`V19-SW-05`); B, out-of-contract
  RUN/STOP sequences, including RUN during DRAINING at three FIFO levels,
  followed by a bit-true recovery (`V19-SW-06..08`).
- **Random firmware and software quality:** constrained-random driver calls
  checked by a C reference model (`V19-SW-12`); gcov, valgrind, strict
  warnings, bus-fault sweep and mutation (`V19-SW-13`).
- **Integration constraint:** source gaps right after a drained restart
  latch `core_underflow` (`V19-SW-11`, characterization).
- **Usability:** an example application written from the programming guide
  (`V19-SW-15`), C++/32-bit portability (`V19-SW-16`), fault-pin visibility
  and one-call recovery on a real `core_underflow` (`V19-SW-17`).
- **Bus errors:** `thermo5_resync` and a resync-then-retry policy, swept over
  every access with lost and landed faults on the host (`V19-SW-18`); HAL
  injection of bus errors, CPU gaps and slow handshakes on the RTL
  (`V19-SW-19`).
- **Mid-call reset:** `THERMO5_E_LOST`, `thermo5_verify` and readbacks after
  every idle commit and drain; a reset at every access on the host, and
  between driver accesses on the RTL (`V19-SW-20`).
- **Result:** 160/160 regression runs, V1.9 covergroups 100%, host quality
  gate PASS.
- **Commands:** `make v19-sw-quality` and `make v19-sw-regression`.
- **Report:** [V1.9 software-driver report](verification/v19-sw/REPORT.md).
