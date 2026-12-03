# Thermo5 V1.5 Round 8.1 — Final Handoff Audit & Baseline Freeze

## 1. Executive Freeze Signoff

| Field | Value |
| --- | --- |
| Release Stage | **Thermo5 V1.5 Frozen Baseline (Round 8.1 Final Handoff Audit)** |
| **V1.5 Release Status** | **`CONDITIONAL_RELEASE` — Explicitly Approved to Enter V1.6 (Formality LEC + Activity-Based Power Analysis)** |
| Working / Release Branches | `integration/thermo5-v1.5_asic_syn_pt_sta` / `origin/dsm_v1.5_asic_syn_pt_sta` |
| Top Module & Official SKUs | `thermo5_asic_tx_top` — **EF1** (`DSM_ARCH=1`) and **Firmansyah L=32 Pipelined MASH11** (`DSM_ARCH=3`) |
| Process / Nominal Rail / Vt | 28 nm HPC+ 7-track **RVT** (`28nm_HPCplus_7T_RVT_NLDM`), **0.9 V** nominal (`±5% OCV` in PrimeTime) |
| Clocks & Target Rate | `core_clk = 218.75 MHz` (`4.571 ns`), `s_axis_aclk = 125 MHz`, `s_axil_aclk = 100 MHz`; `14 GS/s` (`3.5 GHz` Fs/4, 4 × 14 Gb/s) |
| Tools | Synopsys DC `V-2023.12-SP1`, PrimeTime `V-2023.12-SP2` |
| Machine-Readable Manifest | [`docs/asic/data/thermo5-v15-final-handoff-manifest.json`](data/thermo5-v15-final-handoff-manifest.json) |

**Scope Boundary:** V1.5 is frozen after this audit. Formality LEC and Activity-Based Power Analysis belong to **V1.6**; DFT/ATPG/BIST belong to **V1.7**; GLS belongs to **V1.8**. No new synthesis, area re-optimization, RTL changes, or SDC relaxations are performed in Round 8.1.

---

## 2. EF1 `-8.8 ps` Internal Reset Removal ECO Evaluation (Item 2)

- **Root Cause:** In Round 8 PrimeTime STA, all 26 EF1 FFG removal violations (`-8.8 ps` at `ffg0p99vm40c`, `-5.4 ps` at `ffg0p99v125c`) share the single launch flop `g_product_u_core/u_cdc/u_c_reset/sync_q_reg_1_` (`DFCNQD2BWP7T40P140`) driving net `srst_n` (fanout `32`) to 26 `u_cdc/*_reg/CDN` pins.
- **Single-Pass ECO Test:** Evaluated `asic/dc/run_dc_r8p1_ef1_reset_eco.tcl` inserting one legal RVT buffer (`BUFFD4BWP7T40P140`) on `g_product_u_core/u_cdc/u_c_reset/sync_q_reg_1_/Q` without re-synthesis.
- **Result & Freeze Decision (Not Adopted):** In `ffg0p99vm40c` (`runs/v15_r8p1_eco/ef1/reports/timing_hold.rpt`), unloading `sync_q_reg_1_/Q` reduced its `CP->Q` delay from `0.09 ns` to `0.05 ns`, which cancelled the `+0.03 ns` `BUFFD4` delay (`0.05 + 0.03 = 0.09 ns` arrival vs `0.10 ns` required; `-0.01 ns` across the same 26 paths). Per Round 8.1's non-iteration freeze rule, the ECO netlist is **not adopted**. The Round 8 EF1 netlist (`runs/v15_r8_dc/ef1/netlist/thermo5_asic_ef1_syn.v`) remains frozen, and the `-8.8 ps` internal reset removal is handed off to ICC2 P&R CTS/hold closure.

---

## 3. Physical Design Handoff List (Item 3)

All synchronous Setup, synchronous Hold, async Reset Recovery, and `max_capacitance` checks pass across all 5 corners for both SKUs (`0` unconstrained endpoints). The remaining pre-CTS physical-implementation items below are handed off to **ICC2 P&R (HFNS / CTS / post-CTS hold)** with original violation reports preserved:

| SKU | Constraint | Corners Affected | Count | Worst Value | Root Cause & Scope | Preserved Report Path |
| --- | --- | --- | --- | --- | --- | --- |
| **EF1** | Async Reset Removal (`**async_default**`) | `ffg0p99vm40c`, `ffg0p99v125c` | `26` paths | **`-8.8 ps`** (`-5.4 ps` @ 125C) | Single startpoint `u_cdc/u_c_reset/sync_q_reg_1_` (`DFCNQD2`) -> `u_cdc/*_reg/CDN` under `0.95` early OCV (`0.09 ns` vs `0.10 ns` req); pre-CTS zero-wireload | `runs/v15_r8_pt/ef1/ffg0p99vm40c/timing_hold.rpt` |
| **EF1** | `max_fanout (>32)` | All 5 corners | `49` nets | **`33`** vs `32` | 1 `u_async_fifo`, 1 `u_cdc_to_frame_gain_fifo`, 20 DPD (`g_lane_*`), 27 TIDSM (`g_branch_*`) high-fanout data/enable nets | `runs/v15_r8_pt/ef1/ssg0p81vm40c/constraints.rpt` |
| **EF1** | `max_transition (>0.25 ns)` | `ssg0p81v125c` only (`0` on other 4) | `23,656` pins | **`0.26 ns`** vs `0.25 ns` | 17,256 TIDSM + 4,527 DPD + 1,873 cfg/cdc pins (`494` `/CDN`) at 125C cold/slow tail | `runs/v15_r8_pt/ef1/ssg0p81v125c/constraints.rpt` |
| **MASH11** | `max_transition (>0.25 ns)` | `ssg0p81vm40c`, `ssg0p81v125c` (`0` on TT/FFG) | `36,684` (`-40C`) / `59,738` (`125C`) | **`0.30 ns`** (`-40C`) / **`0.32 ns`** (`125C`) | Pre-CTS `/CDN` reset-tree (`34,751` `/CDN` @ `-40C`; `36,991` `/CDN` @ `125C`), requiring P&R HFNS | `runs/v15_r8_pt/mash11/ssg0p81vm40c/constraints.rpt` |
| **Both** | Parent I/O & RF Macro Timing | Chip integration | — | Provisional SDC budgets | External I/O delays, real parent common-epoch reset SGDC, and physical RF TX macro `.lib`/timing remain outside block OOC signoff | `asic/constraints/thermo5_asic_tx_top.sdc` |

---

## 4. Dual-SKU 10-Deliverable Consistency Audit Matrix (Item 4)

| # | Deliverable Category | EF1 (`DSM_ARCH=1`) | MASH11 (`DSM_ARCH=3`) | Consistency Status |
| --- | --- | --- | --- | --- |
| 1 | **Golden RTL** | 20 RTL files (`rtl/top/asic/thermo5_asic_tx_top.sv` + `ef1` backend + common) | 22 RTL files (`rtl/top/asic/thermo5_asic_tx_top.sv` + pipelined `mash11` + common) | **VERIFIED** (SHA-256s in manifest) |
| 2 | **Filelist / Params / Defines** | `filelists/ef1_asic.f`, `configs/sku/ef1.yaml`, defines: none | `filelists/mash11_asic.f`, `configs/sku/mash11.yaml`, `+define+THERMO5_ASIC_MASH11` | **VERIFIED** |
| 3 | **Final Netlist (`_syn.v`)** | `runs/v15_r8_dc/ef1/netlist/thermo5_asic_ef1_syn.v` (`101,301,582` B, `d17ea77d...`) | `runs/v15_r8_dc/mash11/netlist/thermo5_asic_mash11_syn.v` (`71,397,467` B, `a04c7eb3...`) | **VERIFIED** (`0` unmapped, `0` latches) |
| 4 | **Final DDC (`.ddc`)** | `runs/v15_r8_dc/ef1/netlist/thermo5_asic_ef1.ddc` (`48,152,576` B, `03d28cbd...`) | `runs/v15_r8_dc/mash11/netlist/thermo5_asic_mash11.ddc` (`34,562,048` B, `3a97a749...`) | **VERIFIED** |
| 5 | **Formal & Exported SDC** | `asic/constraints/thermo5_asic_tx_top.sdc` (`0bef2d9c...`) & `thermo5_asic_ef1.sdc` (`216,917` B) | `asic/constraints/thermo5_asic_tx_top.sdc` (`0bef2d9c...`) & `thermo5_asic_mash11.sdc` (`216,917` B) | **VERIFIED** (identical formal SDC) |
| 6 | **Round 7 Baseline SVF** | `runs/v15_r7_dc_0p9v/ef1/netlist/thermo5_asic_ef1.svf` (`3,792,896` B, `7e287c36...`) | `runs/v15_r7_dc_0p9v/mash11/netlist/thermo5_asic_mash11.svf` (`3,118,336` B, `7cd2b822...`) | **VERIFIED** |
| 7 | **Round 8 Incremental SVF** | `runs/v15_r8_dc/ef1/netlist/thermo5_asic_ef1_r8_incr.svf` (`9,984` B, `49c2c2e0...`) | `runs/v15_r8_dc/mash11/netlist/thermo5_asic_mash11_r8_incr.svf` (`9,984` B, `c64bc96c...`) | **VERIFIED** |
| 8 | **Logical Library Manifest** | `28nm_HPCplus_7T_RVT_NLDM` 0.9V (5 `.db` basenames, `0.95/1.05` OCV; no local PDK paths) | Identical 5 `.db` logical libraries & `0.95/1.05` OCV | **VERIFIED** |
| 9 | **DC & 5-Corner PT Reports** | `runs/v15_r8_dc/ef1/reports/*`, `runs/v15_r8_pt/ef1/<5 corners>/*` | `runs/v15_r8_dc/mash11/reports/*`, `runs/v15_r8_pt/mash11/<5 corners>/*` | **VERIFIED** |
| 10 | **SHA-256 Manifest** | `docs/asic/data/thermo5-v15-final-handoff-manifest.json` | `docs/asic/data/thermo5-v15-final-handoff-manifest.json` | **VERIFIED** |

---

## 5. V1.6 Formality LEC Ordered SVF Guidance Chain (Item 5)

Because Round 8 ran incremental closure starting from the Round 7 mapped `.ddc`, V1.6 Formality **must** load both SVF files in exact chronological order (`r7.svf` then `r8_incr.svf`) before `read_verilog` / `match`:

- **EF1 SVF Chain:**
  1. `runs/v15_r7_dc_0p9v/ef1/netlist/thermo5_asic_ef1.svf` (`3,792,896` B, SHA-256 `7e287c3607df6360a70798da43ac30f0a14581bfc16f4af91621ab0ff73e4d34`)
  2. `runs/v15_r8_dc/ef1/netlist/thermo5_asic_ef1_r8_incr.svf` (`9,984` B, SHA-256 `49c2c2e019a924b3fc487f3789a23a2e67a5a0fdb0cc73206075afdad70c9b33`)
- **MASH11 SVF Chain:**
  1. `runs/v15_r7_dc_0p9v/mash11/netlist/thermo5_asic_mash11.svf` (`3,118,336` B, SHA-256 `7cd2b8220e95ee58a951788e1fe2b50b7771bbdb29ed8a6cb99e8ad581f622f4`)
  2. `runs/v15_r8_dc/mash11/netlist/thermo5_asic_mash11_r8_incr.svf` (`9,984` B, SHA-256 `c64bc96c480ea6c1068daa059b7ab6df58d01becaf980f1faa931795bf48374e`)

Example V1.6 `fm_shell` SVF load:
```tcl
set_svf [list \
  runs/v15_r7_dc_0p9v/<sku>/netlist/thermo5_asic_<sku>.svf \
  runs/v15_r8_dc/<sku>/netlist/thermo5_asic_<sku>_r8_incr.svf \
]
```

---

## 6. Round 8 Area Growth Root-Cause Analysis (Item 6)

No area optimization was performed in Round 8.1. Exact Round 7 -> Round 8 `qor.rpt` decomposition proves that **>99% of the area growth is legal buffer/inverter insertion** from `+30 ps` min-delay hold closure against `ffg0p99vm40c` and high-fanout reset-tree DRC buffering (`0.20 ns` max_trans / `24` max_fanout), while setup margin sizing accounts for **<1%**:

| SKU | R7 Cell Area (µm²) | R8 Cell Area (µm²) | Total Delta | Buf/Inv Area Delta | **Buf/Inv Share** | Non-Buf Logic Sizing Delta | **Logic Share** |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **EF1** | `647,976.59` | `769,293.63` | `+121,317.04` (**+18.72%**) | `+120,591.45` | **99.40%** | `+725.59` | **0.60%** |
| **MASH11** | `471,336.49` | `539,219.13` | `+67,882.64` (**+14.40%**) | `+67,238.58` | **99.05%** | `+644.06` | **0.95%** |

*(Area recovery is deferred to post-CTS P&R when real wireload/clock-skew replaces pre-CTS zero-wireload hold guardbands.)*

---

## 7. Invalidated Historical MASH11 Verification Evidence & Pre-Release TODOs (Item 7)

Round 7 replaced the legacy unrolled combinational MASH11 implementation (`tid32_mash11_weighted_pa_tx.sv` from `dbc531d`) with the historical Firmansyah L=32 two-stage pipelined core (`thermo5_mash11_core.sv` + `thermo5_mash_cartesian_stage.sv` + `thermo5_mash_fourplane_encoder.sv`). Accordingly:

- **Invalidated Historical MASH11 Evidence (Do NOT cite for tapeout signoff):**
  - Historical V1.3/V1.4 MASH11 coverage & closure reports/data: `docs/dsm_v13_round{1..6}_*`, `docs/dsm_v13_coverage_*`, `docs/dsm_v13_hardware_coverage.md`, `docs/dsm_v13_multi_sku_uvm_status.md`, `docs/dsm_v13_rf_comparison.md`, `docs/dsm_v14_*`, `docs/verification/data/dsm-v13-round{1..6}/`, `docs/verification/data/dsm-v14-coverage/`, `docs/evidence/FROZEN_SKU_COVERAGE_WAIVERS.csv` (MASH11 entries), and `verification/uvm/sim/dsm_v13_mash11_core_coverage.hier`.
  - Historical MASH11 reachability formal harness: `verification/uvm/formal/dsm_v13_mash11_reachability_harness.sv` and `run_dsm_v13_mash11_reachability_fpv.{py,tcl}` (bound to legacy unrolled state machine).
- **Currently Valid Fresh Evidence on Pipelined MASH11 (Round 7):**
  - `make v15-infrastructure` (`49/49 PASS`), `make v15-asic-smoke` (directed + 1,232-word 256-QAM `PASS`), `make v15-core-regression` (UVM `PASS`), SpyGlass `lint/lint_rtl` (`0` Fatals / `0` Errors / `0` InferLatch), and 256-QAM ideal RF comparison (`39.78 dB` SNDR / `1.025%` EVM / `0/2336` symbol errors).
- **Standalone Pre-Tapeout TODOs (Non-blocking for V1.6 LEC & Power):**
  1. Run fresh MASH11 URG code/functional coverage closure & re-audit exclusion waivers on the pipelined `thermo5_mash11_core` hierarchy.
  2. Author and prove a new MASH11 FPV reachability formal harness targeting `thermo5_mash11_core` + `thermo5_mash_fourplane_encoder`.
  3. Run SpyGlass `cdc/cdc_verify_struct` and `rdc/rdc_verify_struct` on the updated MASH11 hierarchy.
  4. Refresh Windows XSim and Vivado ZU15EG OOC checks on the pipelined MASH11 RTL.
