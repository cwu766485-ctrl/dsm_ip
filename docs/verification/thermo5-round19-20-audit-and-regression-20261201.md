# Thermo5 TX Round 19 Waiver Audit & Round 20 Full Regression Report

- **Date:** 2026-12-01
- **Checkpoint Commit:** `2adcce7` (`codex/thermo5-round13-closure`)
- **Product Scope:** `tid32_thermo5_axi_lite_axis_frontend_tx` (`Centered-Cubic x2+x2`, `EF2 ORDER=2`, `STEP=5120`, `DPD_MAX_TAPS=1`, `Generic FIFO`, `BYPASS_DPD=0`)
- **Waiver Status:** **0 Approved Waivers** (256 `EXCLUSION_CANDIDATE` audited and ready for final user sign-off; 3 bounded-depth `FORMAL_OPEN` bins remain open).

---

## 1. Round 19 Five-Point Waiver Audit

Machine-verified evidence: `docs/verification/data/thermo5-r17/thermo5_r17_waiver_audit.json`.

| Audit Check | Result | Exact Evidence |
|---|---|---|
| **1. Every one of 256 candidates has independent, traceable evidence** | **PASS** | `256/256` candidates classified across 16 explicit categories with zero missing evidence (`candidates_missing_evidence = 0`). 228 from R15/R16 structural/formal rules + 28 from R17 VC Formal proofs. |
| **2. Formal harness audit (over-constraining / circularity / reset)** | **PASS (with explicit scope notes)** | Zero black boxes in all R17 harnesses. Compositional lemmas (`fvassume`) were only promoted **after** being proven in-tool on the exact RTL (no circular assumptions). Legal AXIS hold assumption verified `non_vacuous`. Scope boundaries explicitly documented: (a) `thermo5_product_lifecycle_fpv_harness` enforces the documented SW STOP/restart contract (`thermo5-axil-control.md:82-84`: wait for `STATUS[4:3]==00` before re-asserting `RUN=1`) and uses `LCM=20` multi-clock periods (`axil=20, src=20, core=10`) with shared `rst_n`; (b) `thermo5_axil_cfg_r17_harness` uses shared `rst_n` for `u_cfg:333:0/1/1` (matching the documented common-epoch reset contract). |
| **3. All 503 VDBs match the same RTL baseline & Coverage Model** | **PASS** | `503/503` VDBs present (500 R16 + 3 R17 deterministic witnesses compiled on the exact same `simv`). All `10/10` modified RTL files match their R16 `changed_rtl_sha256` with `0` mismatches. |
| **4. Exclusion rules do not harm any covered bin** | **PASS** | Raw vs `candidates256_exact` vs `all259_exact` (`urg -excl_strict`, **0 warnings**): covered numerators are strictly identical across every metric (`Line 3041`, `Branch 531`, `Cond 621`, `Toggle 93666`). |
| **5. Multi-SKU isolation (EF1 / EF2 / MASH / TAPS / XPM)** | **PASS (enforced)** | The `.el` candidate set is strictly scoped to `tid32_thermo5_axi_lite_axis_frontend_tx` (`EF2`, `DPD_MAX_TAPS=1`, `Generic FIFO`, `Centered-Cubic`). Exclusions are **not** generalized to `EF1`, `MASH`, `DPD_MAX_TAPS>1`, or `XPM FIFO`, which require separate per-SKU exclusion management. |

---

## 2. Round 20 Full Regression Matrix (on Checkpoint `2adcce7`)

| Verification Item | Priority | Status | Exact Evidence / Findings |
|---|---|---|---|
| **VCS DUT Regression** | P0 | **PASS** | `thermo5-axil-product-vcs-regression` (`RC=0`) + `thermo5-centered-cubic-ef2-vcs-regression` (`RC=0`): all legal, negative, STOP/restart, and parameter-guard tests PASS (`UVM_ERROR=0`, `UVM_FATAL=0`). |
| **Bit-true Comparison** | P0 | **PASS** | 4-plane bit-true scoreboards PASS across both AXI-Lite Product and Generic EF2 regressions (including 112-word STOP/restart). |
| **VC Formal** | P0 | **PASS** | Scoped formal `9/9` jobs PASS (`reset`, `counter`, `cdc_residual`, `cdc_data_empty`, `cdc_end_branch`, `ef2`, `ef2_pair`, `frame_tail`, `ef2_product_params`, `errors=[]`) + R17 suites (`axil_cfg_r17_fpv`, `frontend_tail_metadata_fpv_v3`, `product_lifecycle_fpv_v7`) all PROVEN. |
| **SpyGlass Lint** | P0 | **PASS** | `lint/lint_rtl` on `tid32_thermo5_axi_lite_axis_frontend_tx`: **0 Fatals, 0 Errors** (144 style/lint warnings). |
| **SpyGlass CDC** | P0 | **OPEN (5 findings)** | `cdc/cdc_verify_struct`: **0 unsynchronized crossings** (`Ac_unsync01/02 = 0`), but **5 pre-existing `Ac_glitch03` Errors** where 2-FF synchronizers sample combinational expressions instead of registered flops (`tx_active_sync1`, `draining_sync1`, `core_active_s1`, `prefill_gray_c1[0]`, `ingress_closed_c1`). |
| **SpyGlass RDC** | P0 | **OPEN (SGDC/parent scope)** | `rdc/rdc_verify_struct`: `10,364` `Ar_resetcross01` errors reported without parent common-epoch reset ordering constraints across `s_axil_aresetn`, `s_axis_aresetn`, `core_aresetn`, internal `dsm_reset_sync`, and synchronous-reset `dsm_frame_gain_vector`. Requires parent reset-tree SGDC or registered reset-domain isolation. |
| **Formality LEC (RTL-to-RTL vs `c8fe429`)** | P0 | **PASS (4/5 exact, 1/5 port-equiv)** | `dsm_interp_x2_centered_cubic_vector` **PASS**; `dpd_vector16_memory_poly` (35,242 pts) **PASS**; `tid32_cartesian_ef2_fs4_gt_tx` **PASS**; `thermo5_dpd_axi_lite_cfg` **PASS**; `dsm_frame_gain_vector`: `260/260` output ports PASS, `1061/1065` DFFs PASS (4 internal marker DFFs differ only on unreachable `s0_valid=0 && s0_frame_start=1` state; sequentially equivalent in 11.5M-cycle miter). |
| **URG Strict Waiver Check** | P0 | **PASS (pending approval)** | `503` VDBs: Raw `259` open; `candidates256` `-excl_strict` **0 warnings** (`Line/Branch/Toggle/FSM/Func 100%`, `Cond 621/624 = 99.52%`); `all259` `-excl_strict` **0 warnings** (`100%` all metrics). |
| **Windows XSim** | P1 | **NOT_RUN** | Tool not installed on this Linux host; must be run on Windows PowerShell. |
| **Vivado OOC** | P1 | **NOT_RUN** | Tool not installed on this Linux host; must be run on Windows PowerShell. |

---

## 3. Recommended Next Actions Before Final Signoff Commit

1. **Fix the 5 SpyGlass CDC `Ac_glitch03` combinational-launch crossings** in `tid32_thermo5_axi_lite_axis_frontend_tx.sv` (register `core_tx_active`, `core_draining`, `prefill_gray_s`, and `ingress_closed_s` before crossing clock domains) and add parent reset-epoch SGDC for RDC signoff.
2. **User review & approval** of the 256 audited exclusion candidates (`docs/verification/data/thermo5-r17/thermo5_r17_open_bin_disposition.csv`) to promote `candidates256.ANALYSIS_ONLY.el` to an official Approved `.el`.
3. **Run Windows XSim + Vivado OOC** on checkpoint `2adcce7` (or post-CDC-fix revision) before final signoff commit.
