# Thermo5 V1.8 Verification Completeness Audit

- **Audit Baseline**: Frozen RTL commit `c4033e0` / V1.8 DV consolidation & coverage closure `59b3655`
- **Golden RTL Modified**: **No** (`git diff --stat rtl/` empty)
- **Official Product SKUs**: **EF1** (`DSM_ARCH=1`, `STEP=7168`, `TIDSM_ORDER=1`) and **Pipelined MASH11** (`DSM_ARCH=3`, `THERMO5_ASIC_MASH11`)
- **Programmatic Validator**: [audit_v18_vplan_traceability.py](../../../tools/hw/audit_v18_vplan_traceability.py) (`0` errors)
- **Machine-Readable Summary**: [COMPLETENESS_AUDIT.json](COMPLETENESS_AUDIT.json)

---

## 1. Requirements, Features & Testpoint Completeness

| Metric | Audited Count | Notes |
| :--- | :---: | :--- |
| High-level product requirements (`REQ-01..REQ-12`) | **12 / 12** | 100% mapped across RTM & Detailed Matrix |
| Fine-grained functional features (`FEAT-01..FEAT-36`) | **36** | `12 PROVEN`, `22 PASS`, `2 APPROVED_WAIVER`, `0 OPEN` |
| Deduplicated applicable testpoints (`V18-*`) | **46** | `20 Block`, `14 Subsystem`, `12 IP/System` |
| Testpoint-to-checker linkage rate | **46 / 46 (100.0%)** | Every testpoint binds an explicit scoreboard, RAL/predictor, SVA, or formal/signoff checker |
| Testpoint status breakdown | `13 PROVEN`, `30 PASS`, `3 APPROVED_WAIVER`, `0 OPEN` | `43/46` (`93.48%`) directly proven/passed; `46/46` (`100%`) closed including approved waivers (2026-12-11, see [OPEN_GATE_CLOSURE.md](OPEN_GATE_CLOSURE.md)) |

### 1.1 Breakdown by Level & Test Type

| Level | Count | Test Types (`Normal / Boundary / Exception / Concurrent / Performance`) |
| :--- | :---: | :--- |
| **Block** (`V18-BLK-01..20`) | 20 | `Normal: 4`, `Boundary: 9`, `Exception: 4`, `Concurrent: 2`, `Performance: 1` |
| **Subsystem** (`V18-SUB-01..14`) | 14 | `Normal: 1`, `Boundary: 5`, `Exception: 5`, `Concurrent: 3`, `Performance: 0` |
| **IP/System** (`V18-SYS-01..12`) | 12 | `Normal: 3`, `Boundary: 1`, `Exception: 3`, `Concurrent: 2`, `Performance: 3` |
| **Total** | **46** | **`Normal: 8`, `Boundary: 15`, `Exception: 12`, `Concurrent: 7`, `Performance: 4`** |

---

## 2. Three-Way Plan Reconciliation (`108` Excel ↔ `46` Detailed ↔ `41` Product Matrix)

See [THREE_WAY_PLAN_MAPPING.csv](THREE_WAY_PLAN_MAPPING.csv) and [REQUIREMENT_TRACEABILITY_MATRIX.csv](REQUIREMENT_TRACEABILITY_MATRIX.csv).

- **Historical 108-point Excel (`TP-DSM-001..TP-DSM-108`)**: **108 / 108 (100%)** reconciled:
  - **14** classified `OUT_OF_SCOPE_NA` (`Current_V18_Status = N/A`): `TP-DSM-013, 014` (4-tap DPD), `TP-DSM-021` (out-of-contract early restart reproducer), `TP-DSM-031, 044, 072` (experimental EF2), `TP-DSM-049, 051, 068, 069, 070` (FPGA-only XPM/SerDes/GT parent), `TP-DSM-059` (polyphase interpolator alternative), `TP-DSM-071` (historical Round 15 refactor equiv), `TP-DSM-089` (legacy combinational MASH11).
  - **94** classified `IN_SCOPE_MAPPED` and deduplicated into the **46** V1.8 testpoints (eliminating block/subsystem/alias overlaps without inflating counts).
  - **Factual corrections**: `TP-DSM-005` now reflects implemented UVM RAL (`thermo5_axil_regmodel.svh`); `TP-DSM-107` and `TP-DSM-108` now bind V1.6.1 CG/LEC/Power, V1.7 ATPG/serial replay, and V1.8 Zero-Delay GLS evidence while keeping Timed SDF GLS `OPEN`.
- **Canonical 41-point Product Matrix (`TP-01..TP-41`)**: **41 / 41 (100%)** mapped into the 46 V1.8 testpoints.

---

## 3. Raw vs. Approved Adjusted Coverage (`v18-cov100-closure`)

Official waiver signoff (`Project Owner`, `2026-12-08 09:12 SGT`, Plan A) closed `10,829` code bins (`10,780` formal/static + `49` O1–O6, plus `11` newly `HIT`, `0 OPEN`) and `38` functional/cross bins (`F001–F038`), verified across all 4 elaborations with `urg -full64 -excl_strict` (`0` errors, `0` warnings, `0` dropped covered bins).

| Configuration | Raw Line | Raw Cond | Raw Branch | Raw Toggle | Raw FSM | Approved Adjusted Code & Group |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| `ef1/parallel` | 2501/2651 (94.34%) | 461/540 (85.37%) | 360/432 (83.33%) | 85780/90334 (94.96%) | 13/13, 22/22 | **100.00%** |
| `ef1/axi_lite` | 2876/2886 (99.65%) | 627/677 (92.61%) | 525/536 (97.95%) | 96376/96554 (99.82%) | 13/13, 22/22 | **100.00%** |
| `mash11/parallel` | 2474/2627 (94.18%) | 485/575 (84.35%) | 385/461 (83.51%) | 86084/90932 (94.67%) | 16/16, 26/26 | **100.00%** |
| `mash11/axi_lite` | 2849/2862 (99.55%) | 652/712 (91.57%) | 550/565 (97.35%) | 96682/97152 (99.52%) | 16/16, 26/26 | **100.00%** |

- **Functional & Cross Raw Totals**: `400/420 (95.24%)` functional bins and `192/210 (91.43%)` cross bins (`38` `APPROVED_SCOPED_WAIVER`, `0 OPEN`).

---

## 4. Regression Scale & Qualification Volume

| Campaign / Suite | Executions | Verified Volume / Scope |
| :--- | :---: | :--- |
| Base Regression (`TEST_INVENTORY.csv`) | 78 (39/SKU) | 11 Parallel + 28 AXI-Lite per SKU |
| Gate 3 Random Campaign | 200 (100/SKU) | **1,546,240** input beats & **692,715,520** checked output bits/SKU (0 mismatches) |
| Stateful Lifecycle Campaign | 48 (24/SKU) | **192** applied DPD configs & **6,078,464** checked bits/SKU (0 mismatches) |
| Directed DPD Arithmetic Suite | 128 (64/SKU) | `60/60` DPD×Gain×Profile + `2/2` COMMIT×Boundary×Stall + complex coeffs |
| Consolidation Campaign & Zero-Error Audit | 1,000 | **1,412** legal + **76** expected diagnostic logs audited (0 unexpected errors) |
| Restart Epoch Replays | 8 (4/SKU) | 112 4-plane words/case across 4/16/64/256-cycle idle holds |
| Zero-Delay Post-DFT GLS | 8 (4/SKU) | **9,866** 4-plane words, 0 mismatches (`thermo5_asic_tx_top`) |
| Infrastructure & Oracle Unit Tests | 50 | `make v15-infrastructure` `50/50 PASS` |

---

## 5. Waiver Interface Contracts & Retained Obligations

1. **SoC Parent Common-Reset Integration Obligation (`F012`, `F038`, `axil_cfg_r17_v2`)**:
   - `V18-BLK-12` (`APPROVED_WAIVER`): Mailbox `Pending × Idle` at reset edge is formally unreachable under common reset, whereas independent AXI-Lite reset during live `COMMIT` produces a 1-cycle transient.
   - **Retained Obligation**: SoC parent integration MUST verify that `s_axil_aresetn`, `s_axis_aresetn`, and `core_aresetn` are asserted together from a common source (see `V18-SYS-07`).
2. **SW Graceful-Stop / Drained Restart Driver Contract (`F005–F010`, `F024–F029`)**:
   - `V18-SUB-12` (`APPROVED_WAIVER`): Non-empty FIFO occupancy bins during legal restart are waived under the SW protocol contract, backed by `v18-restart-epoch` unbounded `STATUS` freshness, quiescent-storage induction step, `8/8` UVM replays, and BMC depth-555 zero-CEX on `a_idle_has_stopped_ingress` (documented formal convergence boundary, non-RTL defect).
   - **Retained Obligation**: SW driver MUST observe `STATUS.RUN_ACTIVE == 1` before issuing `STOP` and poll `idle STATUS` (`RUN_ACTIVE == 0 && DRAINING == 0`) before issuing `RUN`.
3. **Scoped Code Exclusions (`A`, `B`, `C`, `O1–O6`, `10,829` bins)**:
   - `A` (`9,916`): Elaboration-fixed parameters (`DPD_MAX_TAPS=1`, `ENABLE_LOW_POWER_CTRL=0`, MASH11 zero companion).
   - `B` (`860`): Unbounded formal microarchitectural invariants (`lifecycle_{1,3}_v5`, `mash11_internal3`, `cdc_default`, `tail_meta_{1,3}`, `axil_cfg_r17_v2`).
   - `C` (`4`): Miter observational don't-care (`cubic_miter_v3` `20/20` proven).
   - `O1–O6` (`49`): Parallel unconnected `core_data_empty` (100% hit in AXI-Lite), Stage-2 inactive slot masking, Parallel `ENABLE_LOW_POWER_CTRL=0` streaming enable, AXI-Lite 2-beat startup prefill guarantee, conservative `core_data_empty` drain guard, and cross-config identical interpolator/assert guard.

---

## 6. Open Items (`0 / 46`) & Supplemental Verification Plan

Closure of the three former open gates on 2026-12-11 is recorded in
[OPEN_GATE_CLOSURE.md](OPEN_GATE_CLOSURE.md):
1. **`V18-SYS-06` (SpyGlass Lint & CDC) — PASS**: 0 errors and 0 unwaived warnings on both SKUs; each of the 105/115 lint and 17 CDC warnings carries a reviewed line-level waiver ([ledger](SPYGLASS_DISPOSITION_LEDGER.csv)). Parent CDC constraints stay an SoC integration item.
2. **`V18-SYS-07` (Parent Common-Reset & RDC) — PASS on the reference parent**: `asic/integration/thermo5_soc_reset_ref.sv` removes the five cross-domain mailbox crossings; the remaining same-domain reset-to-non-reset crossings are waived in five groups; 32/32 reference-parent simulations. The SoC must implement the same reset contract.
3. **`V18-SYS-11` (Timed SDF Min/Max GLS) — PASS (Pre-layout)**: EF1 and MASH11 Max/Min 16/16 bit-true with every timing violation classified and 0 unexplained. Residual: Post-P&R SDF is outside this release; MASH11 ssg setup slack is +0.009308 ns after the V1.7 ECO (EF1 +0.001548 ns), confirmed by a 2026-12-11 PrimeTime rerun ([status reconciliation](../v110-review/STATUS_RECONCILIATION.md)).
