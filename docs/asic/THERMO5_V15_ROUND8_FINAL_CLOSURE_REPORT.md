# Thermo5 V1.5 Round 8 — Final Dual-SKU DC Synthesis & PrimeTime STA Closure Report

> [!IMPORTANT]
> **Round 8.1 Freeze Addendum (2026-12-03):** The Round 8 dual-SKU netlists, DDCs, formal SDC, and ordered SVF chains (`r7.svf -> r8_incr.svf`) are **FROZEN** as **`CONDITIONAL_RELEASE`** and approved to enter **V1.6 (Formality LEC + Activity-Based Power Analysis)**. A single-buffer ECO (`asic/dc/run_dc_r8p1_ef1_reset_eco.tcl`) was evaluated for EF1's `-8.8 ps` FFG internal reset removal and not adopted (driver unloading cancelled buffer delay); the item remains in the ICC2 P&R Handoff List. See [`THERMO5_V15_ROUND8_1_FINAL_HANDOFF_AUDIT.md`](THERMO5_V15_ROUND8_1_FINAL_HANDOFF_AUDIT.md) and [`data/thermo5-v15-final-handoff-manifest.json`](data/thermo5-v15-final-handoff-manifest.json).

## 1. Executive Summary & Release Disposition

| Item | Value |
| --- | --- |
| Working / Release branches | `integration/thermo5-v1.5_asic_syn_pt_sta` / `origin/dsm_v1.5_asic_syn_pt_sta` |
| Top module & Official SKUs | `thermo5_asic_tx_top` — **EF1** (`DSM_ARCH=1`) and **Firmansyah L=32 Pipelined MASH11** (`DSM_ARCH=3`) |
| Process / Nominal Rail / Vt | 28 nm HPC+ 7-track **RVT** (`tcbn28hpcplusbwp7t40p140_180a`), **0.9 V** nominal |
| Clocks & Product Target | `core_clk = 218.75 MHz` (`4.571 ns`), `s_axis_aclk = 125 MHz`, `s_axil_aclk = 100 MHz`; `14 GS/s` (`3.5 GHz` Fs/4, 4 × 14 Gb/s) |
| Tools | Synopsys DC `V-2023.12-SP1`, PrimeTime `V-2023.12-SP2` |
| **V1.5 Release Disposition** | **CONDITIONAL RELEASE (Front-End Setup & Sync Hold 100% Closed; Pre-CTS HFNS/Removal Handoff)** |

Both official SKUs (**EF1** and **MASH11**) pass **218.75 MHz** synchronous Setup and synchronous Hold across **all 5 formal 0.9 V PVT corners under ±5% OCV**, with **0 unmapped cells, 0 latches, 0 unconstrained endpoints, 0 max_capacitance violations, and 0 async reset recovery violations**. Minor pre-CTS items (pre-CTS reset-tree `0.26–0.30 ns` slew/fanout and EF1's `-8.8 ps` FFG internal reset removal) are explicitly documented in Section 6 for P&R (ICC2) closure.

---

## 2. Task A — Round 7 Baseline Audit (EF1 & MASH11 Before Round 8)

To establish an exact apples-to-apples baseline before Round 8 optimization, EF1's Round 7 netlist (`runs/v15_r7_dc_0p9v/ef1/netlist/thermo5_asic_ef1_syn.v`) was run through the identical 5-corner 0.9 V PrimeTime STA flow (`±5% OCV`):

| Corner | EF1 R7 Setup WNS (ns) | EF1 R7 Sync Setup (ns) | EF1 R7 Reset Recovery (ns) | EF1 R7 Hold/Removal (ns) | MASH11 R7 Setup WNS (ns) |
| --- | --- | --- | --- | --- | --- |
| `ssg0p81vm40c` | `-1.396` | `-0.220` (`410` DPD paths) | `-1.396` (`26,474` paths) | `+0.019` | `-0.943` (`-0.220` sync, `-0.943` reset) |
| `ssg0p81v125c` | `-0.577` | `≥ 0.000` | `-0.577` (`5,020` paths) | `+0.031` | `-0.201` (`0` sync, `-0.201` reset) |
| `tt0p9v25c` | `+0.405` | `≥ 0.000` | `≥ 0.000` | `+0.013` | `+0.686` |
| `ffg0p99vm40c` | `+1.117` | `≥ 0.000` | `≥ 0.000` | `-0.003` (`223` paths) | `+1.339` (`-0.003` hold) |
| `ffg0p99v125c` | `+0.981` | `≥ 0.000` | `≥ 0.000` | `-0.001` (`32` paths) | `+1.233` (`-0.001` hold) |

**Root Causes Identified in Round 7:**
1. `enable_recovery_removal_arcs` was not enabled during Round 7 DC synthesis, allowing DC to insert slow `DEL025D1` delay cells into the high-fanout `core_aresetn` reset network, causing `-0.94` to `-1.40 ns` async reset recovery violations in PrimeTime.
2. Round 7 DC closed `core_clk` Setup to `0.00 ns` nominal (`ssg0p81vm40c`), leaving `-0.22 ns` deficit when PrimeTime applied `+5%` late OCV derating (`5% × 4.41 ns`).
3. Round 7 DC used `0.05 ns` hold uncertainty without early OCV margin, leaving `-1` to `-3 ps` hold flags on zero-logic paths under PrimeTime `0.95` early OCV.

---

## 3. Tasks B, C & D — Round 8 Margin-Aware Legal Closure Methodology

Script: `asic/dc/run_dc_r8_closure.tcl` (starting from Round 7 mapped `.ddc` under pure 28nm RVT `ssg0p81vm40c` + `set_min_library ffg0p99vm40c`):
- **No RTL edits**, **no formal SDC relaxation**, **no false/multicycle paths**, and **no LVT cell substitution**.
- Enabled `set_app_var enable_recovery_removal_arcs true` so DC explicitly optimizes `**async_default**` reset recovery & removal.
- Applied **synthesis-only guardbands** during incremental optimization:
  - `core_clk` setup uncertainty: `0.150 ns → 0.450 ns` (`+0.300 ns` OCV margin)
  - Hold uncertainty: `0.050 ns → 0.080 ns` (`+0.030 ns` early OCV margin)
  - `max_transition`: `0.250 ns → 0.200 ns` (`50 ps` slew margin)
  - `max_fanout`: `32 → 24`
- Restored exact official `asic/constraints/thermo5_asic_tx_top.sdc` before final reporting and netlist/DDC/SVF export.

---

## 4. Task E — Final Five-Corner 0.9 V PrimeTime STA Summary (±5% OCV)

### 4.1 EF1 (`DSM_ARCH=1`) Final Round 8 PrimeTime Results

| Corner | Setup WNS (ns) | Sync Hold WNS (ns) | Async Recovery WNS (ns) | Async Removal WNS (ns) | Max Cap Viols | Max Trans / Fanout Notes |
| --- | --- | --- | --- | --- | --- | --- |
| `ssg0p81vm40c` | **`+0.094` (PASS)** | **`+0.008` (PASS)** | **`≥ 0.000` (PASS)** | **`+0.008` (PASS)** | **0** | `0` max_trans; `49` max_fanout (`>32`) |
| `ssg0p81v125c` | **`+0.506` (PASS)** | **`+0.014` (PASS)** | **`≥ 0.000` (PASS)** | **`+0.014` (PASS)** | **0** | `0.26 ns` vs `0.25 ns` on DPD/reset; `49` max_fanout |
| `tt0p9v25c` | **`+1.614` (PASS)** | **`+0.0005` (PASS)** | **`≥ 0.000` (PASS)** | **`+0.0005` (PASS)** | **0** | `0` max_trans; `49` max_fanout |
| `ffg0p99vm40c` | **`+2.360` (PASS)** | **0 viols (PASS)** | **`≥ 0.000` (PASS)** | `-0.009` (`26` paths)* | **0** | `0` max_trans; `49` max_fanout |
| `ffg0p99v125c` | **`+2.247` (PASS)** | **0 viols (PASS)** | **`≥ 0.000` (PASS)** | `-0.005` (`26` paths)* | **0** | `0` max_trans; `49` max_fanout |

*\*All 26 EF1 FFG min-path flags are `u_cdc/u_c_reset/sync_q_reg_1_ -> u_cdc/*_reg/CDN` internal removal checks (`-5.4` to `-8.8 ps` under 0.95 early OCV); 0 synchronous hold violations.*

### 4.2 MASH11 (`DSM_ARCH=3`) Final Round 8 PrimeTime Results

| Corner | Setup WNS (ns) | Sync Hold WNS (ns) | Async Recovery WNS (ns) | Async Removal WNS (ns) | Max Cap Viols | Max Trans / Fanout Notes |
| --- | --- | --- | --- | --- | --- | --- |
| `ssg0p81vm40c` | **`+0.094` (PASS)** | **`+0.035` (PASS)** | **`≥ 0.000` (PASS)** | **`+0.035` (PASS)** | **0** | Pre-CTS `/CDN` reset tree `0.30 ns` vs `0.25 ns` |
| `ssg0p81v125c` | **`+0.519` (PASS)** | **`+0.053` (PASS)** | **`≥ 0.000` (PASS)** | **`+0.053` (PASS)** | **0** | Pre-CTS `/CDN` reset tree `0.30 ns` vs `0.25 ns` |
| `tt0p9v25c` | **`+1.548` (PASS)** | **`+0.032` (PASS)** | **`≥ 0.000` (PASS)** | **`+0.032` (PASS)** | **0** | **0 total violations [FULL PASS]** |
| `ffg0p99vm40c` | **`+2.004` (PASS)** | **`+0.018` (PASS)** | **`≥ 0.000` (PASS)** | **`+0.018` (PASS)** | **0** | **0 total violations [FULL PASS]** |
| `ffg0p99v125c` | **`+1.943` (PASS)** | **`+0.021` (PASS)** | **`≥ 0.000` (PASS)** | **`+0.021` (PASS)** | **0** | **0 total violations [FULL PASS]** |

Both SKUs report **0 unconstrained endpoints** and **0 `check_timing` warnings** across all 5 corners.

---

## 5. Task F — Dual-SKU Final QoR & Preliminary PPA Comparison (`0.9 V`, Unified R8 Settings)

| Metric | EF1 (`DSM_ARCH=1`) | MASH11 (`DSM_ARCH=3`) | Delta (MASH11 vs EF1) |
| --- | --- | --- | --- |
| Unmapped Cells / Latches | **0 / 0** | **0 / 0** | Identical |
| DC `core_clk` (218.75 MHz) Setup Slack | **`+0.30 ns`** (`4.10 ns`, `57` levels) | **`+0.30 ns`** (`4.11 ns`, `62` levels) | Identical `+0.30 ns` margin |
| PT Worst Setup (`ssg0p81vm40c`, +5% OCV) | **`+0.094 ns` (PASS)** | **`+0.094 ns` (PASS)** | Both closed |
| Critical Path | `dpd_memory_poly_core` (`c5_im_s3 -> c5i_r4_s4`) | `dpd_memory_poly_core` (`i_s6 -> i_gi_s7`) | Shared DPD frontend |
| `s_axis_aclk` / `s_axil_aclk` Setup Slack | `+4.90 ns` / `+6.79 ns` | `+4.56 ns` / `+6.83 ns` | Wide margin |
| Total Cell Area | `769,294 µm²` (`0.769 mm²`) | **`539,219 µm²` (`0.539 mm²`)** | **-29.9%** |
| Combinational / Sequential Area | `429,485` / `339,809 µm²` | `324,002` / `215,217 µm²` | -24.6% / -36.7% |
| Total Leaf Cells (Comb / Seq) | `1,145,359` (`958,971` / `186,388`) | `788,876` (`669,399` / `119,477`) | -31.1% (-35.9% seq) |
| Shared DPD / CDC / Interp Area | `224,849` / `28,121` / `15,956 µm²` | `224,849` / `26,723` / `15,895 µm²` | Matched |
| DSM Backend Area | `~500,300 µm²` | **`242,961 µm²`** | **-51.4%** |
| Clock Gating | Not enabled (per V1.5 scope) | Not enabled (per V1.5 scope) | Deferred to V1.6+ |
| **Preliminary Power Estimate** *(DC default vectorless, `ssg0p81vm40c`)* | `110.40 mW` (`1.17` sw + `109.20` int + `0.026` leak) | **`69.36 mW`** (`0.72` sw + `68.62` int + `0.018` leak) | **-37.2% (Preliminary)** |

---

## 6. Physical Design Handoff & V1.6 Readiness (Task G)

1. **Pre-CTS Reset-Tree HFNS & Slew Cleanup (ICC2 P&R):**
   - MASH11 `/CDN` reset-tree `0.30 ns` `max_transition` at `ssg0p81v*`, EF1 `0.26 ns` `max_transition` at `ssg0p81v125c`, and `49` `max_fanout` (`>32`) nets on EF1 must be closed during ICC2 high-fanout synthesis (HFNS) and CTS.
2. **EF1 FFG Internal Reset Removal (`-8.8 ps` on 26 `u_c_reset/sync_q_reg_1_ -> u_cdc/*_reg/CDN` paths):**
   - Fix in P&R via 1 small buffer on `u_c_reset/srst_n` (verify `**async_default**` recovery remains positive).
3. **External Interface Budgets:**
   - Replace provisional I/O budgets in `asic/constraints/thermo5_asic_tx_top.sdc` with signed-off RF serializer macro Liberty timing models at SoC integration.
4. **V1.6 Formality LEC & Activity-Based Power Analysis Inputs:**
   - Exact SHA-256 hashes for Golden RTL, SDC, DC/PT scripts, Round 8 final Netlists, `.ddc`, and ordered SVF guidance pairs (`r7.svf` + `r8_incr.svf`) are recorded in `docs/asic/data/thermo5-v15-round8-final-manifest.json`.
   - Note: MASH11 UVM/Formal coverage closure (`OPEN` since Round 7 architectural recovery) remains tracked separately from V1.5 synthesis/STA closure.
