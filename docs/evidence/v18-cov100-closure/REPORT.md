# Thermo5 V1.8 Coverage Closure Report (`v18-cov100-closure`)

Date: 2026-12-08 09:15 SGT
Golden RTL (`rtl/`): **Unmodified** (`git diff --stat rtl/` empty)
Official Waiver Signoff: **APPROVED (`Project Owner`, 2026-12-08 09:12 SGT)** — Plan A (`10,829` code waivers + `38` functional/cross scoped waivers), validated across all 4 configurations with `urg -full64 -excl_strict` (**0 errors, 0 warnings, 0 dropped covered bins, 100.00% Code & Group**).

## 1. Raw vs Officially Approved Adjusted Coverage

| Config | Raw Line | Raw Cond | Raw Branch | Raw Toggle | Approved Line | Approved Cond | Approved Branch | Approved Toggle | Approved FSM | Approved Group |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `ef1/parallel` | 2501/2651 | 461/540 | 360/432 | 85780/90334 | **2501/2501 (100.00%)** | **461/461 (100.00%)** | **360/360 (100.00%)** | **85780/85780 (100.00%)** | **13/13, 22/22 (100.00%)** | **100.00%** |
| `ef1/axi_lite` | 2876/2886 | 627/677 | 525/536 | 96376/96554 | **2876/2876 (100.00%)** | **627/627 (100.00%)** | **525/525 (100.00%)** | **96376/96376 (100.00%)** | **13/13, 22/22 (100.00%)** | **100.00%** |
| `mash11/parallel` | 2474/2627 | 485/575 | 385/461 | 86084/90932 | **2474/2474 (100.00%)** | **485/485 (100.00%)** | **385/385 (100.00%)** | **86084/86084 (100.00%)** | **16/16, 26/26 (100.00%)** | **100.00%** |
| `mash11/axi_lite` | 2849/2862 | 652/712 | 550/565 | 96682/97152 | **2849/2849 (100.00%)** | **652/652 (100.00%)** | **550/550 (100.00%)** | **96682/96682 (100.00%)** | **16/16, 26/26 (100.00%)** | **100.00%** |

- **Code Ledger (`CODE_BIN_CLOSURE.csv.gz`, 10,840 baseline missing bins)**: `HIT = 11`, `APPROVED = 10,829`, `OPEN = 0`.
- **Functional/Cross Ledger (`FUNCTIONAL_BIN_CLOSURE_LEDGER.csv`, 38 uncovered bins)**: Raw `400/420 (95.24%)` Functional + `192/210 (91.43%)` Cross; `APPROVED_SCOPED_WAIVER = 38`, `OPEN = 0`.

## 2. Code Waiver Rationale Summary (`10,829` Approved Bins)

| Group | Count | Scope | Evidence / Rationale |
| :--- | :---: | :--- | :--- |
| **A. Static Param & Constant Port Bindings** | 9,916 | All 4 configs | Elaboration-fixed `DPD_MAX_TAPS=1`, `ENABLE_LOW_POWER_CTRL=0`, `CHANNELS=32`, MASH11 zero companion (`companion`), `one_tap_v2`, `parallel_lp_{1,3}_v2`, `PARALLEL_DPD_STATIC_INPUT`, `W536`, `identity_composed`, `STATIC_ASYNC_RESET_SIM_GUARD`. |
| **B. Unbounded Formal Micro-Architecture Invariants** | 860 | All 4 configs | `interp_0/1` (tail invariants), `mash11_internal3` (credit-governed no-backpressure & FIFO=2), `lifecycle_{1,3}_v5` (14/14 proven: word conservation & enable-drain), `cdc_default` (even residual count), `tail_meta_{1,3}`, `cfg_formal_exact`/`cfg_composed`/`axil_cfg_r17_v2`, `W539`. |
| **C. Miter Observational Don't-Care** | 4 | All 4 configs | `cubic_miter_v3` (20/20 proven, 2/2 covered): `u_interp_2:66:0/1` stale `q1_start` masked by `q_count==2` has zero observable effect on outputs/handshakes. |
| **O1. Parallel Unconnected Port** | 2 | Parallel (`ef1`, `mash11`) | `u_cdc cond 127:1/1/0/1`: `u_cdc.core_data_empty()` is left unconnected in `tid32_thermo5_axis_frontend_tx.sv:135`; natively 100% hit in AXI-Lite. |
| **O2. Stage 2 Inactive Slot Masking** | 2 | Parallel (`ef1`, `mash11`) | `u_interp_2 cond 85:-/0/1/1`: stale `q1_tail` when `q_count != 2` is masked by `(q_count == 2'h2)` and unobservable. |
| **O3. Parallel Streaming Enable Contract** | 8 | Parallel (`ef1`, `mash11`) | `u_interp_1/2 cond 73:1/1/0, 83:0/1, 85:0/1`: `ENABLE_LOW_POWER_CTRL=0` keeps `core_enable` high during streaming; controlled disable/drain is formally proven in AXI-Lite (`lifecycle_{1,3}_v5`). |
| **O4. AXI-Lite Startup Prefill Guarantee** | 2 | AXI-Lite (`ef1`, `mash11`) | `u_cdc cond 231:0/1/1`: `startup_prefill_done` requires >=2 beats in Generic FWFT FIFO before `core_datapath_enable` rises, precluding empty read when `stream_started_q==0`; same guard hit in Parallel `prestart_empty`. |
| **O5. AXI-Lite Conservative Drain Guard** | 2 | AXI-Lite (`ef1`, `mash11`) | `dut cond 104:1/0/1/1/1`: defensive `core_data_empty` AND-term on a single-cycle CDC bubble while pipeline is empty; blocking effect covered when `core_valid=1` or `outstanding>0`. |
| **O6. Cross-Config Identical Module & Assert** | 33 | Parallel (`ef1`, `mash11`) | `u_interp_1/2` lines `221..228` + `branch 176` (32 bins) are 100% natively hit & bit-true verified in identical AXI-Lite RTL/params; `mash11` `u_interp_1 cond 277:1/1/1/0` (1 bin) is non-synthesizable `` `ifndef SYNTHESIS `` assert guard. |

## 3. Functional & Cross Waiver Signoff (`38` Approved Scoped Bins) {#functional-waiver-signoff}

| Group | Count | Closure IDs | Rationale & Retained Obligations |
| :--- | :---: | :--- | :--- |
| **F1. Monitor Literal Sampling** | 8 | `F001–F004`, `F020–F023` | `restart_fifo_state_cg` samples a fixed literal `empty` in TB; live FIFO occupancy is tracked by `restart_fifo_config_cg`. |
| **F2. Reset Edge Pending×Ack Exclusive** | 2 | `F011`, `F037` | Formally proven unreachable in both common-reset and independent-reset harnesses. |
| **F3. MASH11 Encoder Forbidden Levels** | 14 | `F013–F019`, `F030–F036` | `encoder/properties.txt` proves 4-plane weighted codebook emits odd levels only; even levels & `startup_plus2_code` are mathematically unreachable. |
| **F4. Mailbox Common-Reset Contract** | 2 | `F012`, `F038` | `mailbox_common/properties.txt` proves `asserted,auto[1],idle` unreachable under common reset. **Retained SoC Obligation**: SoC parent integration signoff must verify `s_axil_aresetn`, `s_axis_aresetn`, and `core_aresetn` are asserted together from a common source. |
| **F5. Live Restart Non-Empty Occupancy** | 12 | `F005–F010`, `F024–F029` | Scoped SW-contract waiver (defect-state bins under legal stop/drain/restart protocol). Backed by `restart_fifo_sync` (3/3 proven), `lifecycle_{1,3}_v5` (14/14 proven), `v18-restart-epoch` (unbounded STATUS freshness + 3-domain persistence + 8/8 dual-SKU UVM bit-true replays), and BMC depth-555 zero-CEX on `a_idle_has_stopped_ingress` (documented formal convergence boundary, non-RTL defect). **Retained SW Obligation**: SW must observe `STATUS.RUN_ACTIVE==1` before `STOP` and poll `idle` before `RUN`. |

## 4. Approved Exclusion Files (`urg -excl_strict` Verified)

- `ef1/parallel`: [ef1_parallel_approved.el](file:///home/ray/workspace/dsm_ip/docs/evidence/v18-cov100-closure/approved_el/ef1_parallel_approved.el) (SHA-256: `22c65667ff8c9b82a50a1f2a2e7931def260946db7444cdbaa0026cd5ffafcca`)
- `ef1/axi_lite`: [ef1_axi_lite_approved.el](file:///home/ray/workspace/dsm_ip/docs/evidence/v18-cov100-closure/approved_el/ef1_axi_lite_approved.el) (SHA-256: `53411317c13a0c99c4b5d0d0b996c0f7f9beaf1cc03fe33a0663ff60c49c1be1`)
- `mash11/parallel`: [mash11_parallel_approved.el](file:///home/ray/workspace/dsm_ip/docs/evidence/v18-cov100-closure/approved_el/mash11_parallel_approved.el) (SHA-256: `2ce13c963530ae4d9b4dc785008f1212aa5c04206b6fab46321cd31343f47c92`)
- `mash11/axi_lite`: [mash11_axi_lite_approved.el](file:///home/ray/workspace/dsm_ip/docs/evidence/v18-cov100-closure/approved_el/mash11_axi_lite_approved.el) (SHA-256: `3350356c676e94acac30c3fed1b78536931a7d211d0ab9bff4d6cc94b3a21d06`)
