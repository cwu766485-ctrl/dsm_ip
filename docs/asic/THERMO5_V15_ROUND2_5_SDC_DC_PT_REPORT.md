# Thermo5 V1.5 Round 2–5 Report: SDC, Design Compiler Synthesis, and PrimeTime Multi-Corner STA

## Scope and Revision

| Item | Value |
| --- | --- |
| Branch | `integration/thermo5-v1.5_asic_syn_pt_sta` |
| Round 1 static-closure commit | `a891af3` (InferLatch fixed; SpyGlass lint 0 Fatals / 0 Errors across legacy, EF1, MASH11) |
| Top module | `thermo5_asic_tx_top` (`DSM_ARCH=1` EF1, `DSM_ARCH=3` four-plane MASH11) |
| Target technology | 28nm HPC+ 7-track RVT standard-cell library (`tcbn28hpcplusbwp7t40p140_180a`, NLDM) |
| Tools | Synopsys DC `V-2023.12-SP1`, PrimeTime `V-2023.12-SP2`, SpyGlass `V-2023.12-SP1`, VCS `V-2023.12-SP1` |

---

## 1. Round 1 Static Closure & Branch Reconciliation Summary

1. **InferLatch Root Cause & Fix (`a891af3`):**
   - **Location:** `rtl/interface/axis/tid32_thermo5_axis_frontend_tx.sv` (lines 75–80), signal `lp_source_frame_open_q` (legacy AXI-Stream wrapper; not instantiated by `thermo5_asic_tx_top`).
   - **Root Cause:** `always_ff` reset `lp_source_frame_open_q <= 1'b0`, with `else if (ENABLE_LOW_POWER_CTRL && INTERP_CENTERED_CUBIC && lp_source_accept)`. When either parameter is `0` (e.g., `thermo5_frozen_asic`), the clock-edge update branch is constant `0`, causing SpyGlass to infer an async-reset-only latch (`InferLatch`, `SYNTH_12608`, `STARC05-1.3.1.3`).
   - **Fix:** Wrapped in `if (ENABLE_LOW_POWER_CTRL && INTERP_CENTERED_CUBIC)` generate block and tied `lp_source_frame_open_q = 1'b0` in the `else` branch. **100% bit-true preserving.**
   - **Verification:** SpyGlass `lint/lint_rtl` **0 Fatals, 0 Errors, 0 InferLatch** on `thermo5_frozen_asic`, `thermo5_asic_tx_top` (EF1), and `thermo5_asic_tx_top` (MASH11); `make v15-infrastructure` (49/49 PASS); `make v15-core-regression` (EF1 + MASH11 PASS); `make v15-asic-smoke` (EF1 + MASH11 directed + 256-QAM OFDM PASS).
2. **Branch Relationship:**
   - `integration/thermo5-v1.5_asic_syn_pt_sta` already incorporates `7f65486` (merging Round 21 `500dad4` / CDC `Ac_glitch03` ECO `4bb4c40` into `dsm_v1.4_coverage_closure` `8c01fae`).
   - The two newer commits on `codex/thermo5-round13-closure` (`1411629`, `1188e77` — Round 23 EF2 formal proofs & `approved258.el`) contain **zero RTL changes** (`git diff 4bb4c40..1188e77 -- rtl/` is empty).

---

## 2. Round 2: SDC Constraint Engineering

Shared pure-SDC 2.1 file: `asic/constraints/thermo5_asic_tx_top.sdc` (identical pinout for EF1 and MASH11).

| Clock Domain | Port | Period (ns) | Freq (MHz) | Setup Uncert. (ns) | Hold Uncert. (ns) | Provisional I/O Delay max/min (ns) |
| --- | --- | --- | --- | --- | --- | --- |
| AXI-Lite | `s_axil_aclk` | 10.000 | 100.00 | 0.200 | 0.050 | 2.000 / 0.200 |
| AXI-Stream | `s_axis_aclk` | 8.000 | 125.00 | 0.200 | 0.050 | 1.600 / 0.150 |
| Core / RF | `core_clk` | 4.571 | 218.75 | 0.150 | 0.050 | 0.900 / 0.100 |

- Asynchronous clock groups declared across all three domains (`set_clock_groups -asynchronous`).
- No blanket reset false paths; recovery/removal checks retained on all three active-low resets.
- Boundary environment: `input_transition = 0.100 ns`, `load = 0.015 pF`, `max_transition = 0.250 ns`, `max_fanout = 32`.
- **Validation:** `check_timing` reports **0 unconstrained endpoints, 0 missing clock/port constraints, 0 warnings** in PrimeTime for both SKUs.

---

## 3. Round 3: Design Compiler Synthesis (`ssg0p72v125c`)

Script: `asic/dc/run_dc_thermo5_asic.tcl` (generates mapped Verilog netlist, `.ddc`, `.sdc`, `.svf`, and full QoR/area/timing/DRC reports).

| Metric | EF1 (`compile_ultra`) | MASH11 (`compile -map_effort medium`) |
| --- | --- | --- |
| Unmapped cells / Latches | **0 / 0** | **0 / 0** |
| Cell Area (µm² / mm²) | `649,638` (`0.650 mm²`) | `434,970` (`0.435 mm²`) |
| Leaf Cells (Comb / Seq) | `724,269` (`537,881` / `186,388`) | `534,321` (`481,719` / `52,602`) |
| `core_clk` Setup WNS / TNS (ns) | **`0.00` / `0.00`** (0 viols, 68 levels) | **`-19.09` / `-4865.58`** (1900 viols, 687 levels)* |
| `s_axis_aclk` Setup Slack (ns) | **`+5.31`** (0 viols) | **`+5.65`** (0 viols) |
| `s_axil_aclk` Setup Slack (ns) | **`+6.95`** (0 viols) | **`+7.00`** (0 viols) |
| Hold WNS / TNS (all clocks) | **`0.00` / `0.00`** (0 viols) | **`0.00` / `0.00`** (0 viols) |
| Max Cap / Max Trans Viols | `0` / `1` (`0.26` vs `0.25 ns`) | `0` / `0` |

*\*Note: An initial `compile_ultra` run on MASH11 reached `-8.15 ns` WNS (`~12.72 ns` path delay, ~78.6 MHz Fmax) after 2h10m before being switched to `medium` effort to emit the mapped diagnostic netlist cleanly.*

---

## 4. Round 4–5: PrimeTime Multi-Corner STA Closure

Scripts: `asic/pt/run_pt_thermo5_asic.tcl` and `asic/pt/run_pt_multicorner.py` (OCV derating `early=0.95, late=1.05` with CRPR enabled; plus nominal `1.0/1.0` DC correlation run for EF1).

### 4.1 EF1 — 0.8V Rail (5 Corners)

| Corner | OCV ±5% Setup WNS (ns) | OCV 1.0 Nominal Setup WNS (ns) | Hold/Removal WNS (ns)* | Reg→Reg Hold Viols |
| --- | --- | --- | --- | --- |
| `ssg0p72v125c` | `-0.221` | **`+0.000016` (PASS)** | `-0.058` | **0** |
| `ssg0p72vm40c` | `-2.119` (cold inversion) | `-1.808` | `-0.098` | **0** |
| `tt0p8v25c` | **`+1.086` (PASS)** | **`+1.244` (PASS)** | `-0.037` | **0** |
| `ffg0p88vm40c` | **`+2.085` (PASS)** | **`+2.196` (PASS)** | `-0.019` | **0** |
| `ffg0p88v125c` | **`+2.129` (PASS)** | **`+2.237` (PASS)** | `-0.010` | **0** |

### 4.2 EF1 — 0.9V Nominal Rail SSG Check (OCV ±5%)

| Corner | OCV ±5% Setup WNS (ns) | Hold/Removal WNS (ns)* | Reg→Reg Hold Viols | Status (Setup) |
| --- | --- | --- | --- | --- |
| `ssg0p81vm40c` (-40°C) | **`+0.318`** | `-0.058` | **0** | **PASS (218.75 MHz closed)** |
| `ssg0p81v125c` (+125°C) | **`+0.875`** | `-0.036` | **0** | **PASS (218.75 MHz closed)** |

*\*All min-path flags (`-0.010` to `-0.098 ns`) in both SKUs are external `core_aresetn -> link_fault_q_reg/CDN` removal checks caused by the provisional `set_input_delay -min 0.100 ns` budget (`0.050 ns uncertainty + removal > 0.100 ns`), not internal register-to-register hold violations.*

### 4.3 MASH11 — 0.8V Rail (5 Corners, OCV ±5%)

| Corner | OCV ±5% Setup WNS (ns) | Hold/Removal WNS (ns)* | Reg→Reg Hold Viols | Status |
| --- | --- | --- | --- | --- |
| `ssg0p72v125c` | `-20.264` | `-0.058` | **0** | FAIL (architectural) |
| `ssg0p72vm40c` | `-29.365` | `-0.098` | **0** | FAIL (architectural) |
| `tt0p8v25c` | `-13.535` | `-0.037` | **0** | FAIL (architectural) |
| `ffg0p88vm40c` | `-8.296` | `-0.019` | **0** | FAIL (architectural) |
| `ffg0p88v125c` | `-8.219` | `-0.013` | **0** | FAIL (architectural) |

---

## 5. Engineering Conclusions & Next Steps

1. **EF1 (`DSM_ARCH=1`) — Ready for V1.6 (Formality LEC + Power Analysis):**
   - Closes `218.75 MHz` with **+0.318 ns** (`ssg0p81vm40c`) and **+0.875 ns** (`ssg0p81v125c`) setup margin under ±5% OCV at the 0.9V nominal rail, and matches DC nominal (`+0.000016 ns`) at `ssg0p72v125c`.
   - Zero internal `reg->reg` hold violations across all corners.
   - If 0.8V low-voltage operation down to `-40°C` is required, add LVT/ULVT cell libraries or insert 1 pipeline stage in `dpd_memory_poly_core` (`i_s6_reg -> i_gr_s7_reg`).
2. **MASH11 (`DSM_ARCH=3`) — Architectural Timing Blocker Identified:**
   - Root cause: `rtl/datapath/dsm/mash11/tid32_mash11_weighted_pa_tx.sv` unrolls 32 sequential `mash_advance()` iterations combinationally within a single `4.571 ns` clock cycle (`687` logic levels; `u_interp2_to_tid_fifo/rd_ptr_q_reg -> u_mash11/state_i_q_reg[e2][16]`).
   - Even at `ffg0p88v125c`, WNS is `-8.22 ns` (`medium` effort) and `-8.15 ns` at `ssg0p72v125c` (`compile_ultra`).
   - Requires microarchitectural reformulation (pipelined/lookahead MASH or multi-lane parallelization) before ASIC timing closure at `218.75 MHz`.
3. **Remaining External / SoC Integration Items (Not Blocking V1.6):**
   - Real RF serializer macro Liberty timing model (to replace provisional `0.900 / 0.100 ns` RF I/O budgets and tune `core_aresetn` external removal delay).
   - Windows XSim / Vivado FPGA GT verification (deferred; non-blocking for ASIC).
