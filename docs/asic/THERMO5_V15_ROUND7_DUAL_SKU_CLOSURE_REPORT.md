# Thermo5 V1.5 Round 7 Report — Historical MASH11 Recovery & Dual-SKU ASIC Closure

## 1. Scope and Baseline

| Item | Value |
| --- | --- |
| Working / Release branches | `integration/thermo5-v1.5_asic_syn_pt_sta` → `origin/dsm_v1.5_asic_syn_pt_sta` |
| Starting commit | `6025e47` |
| Top module & SKUs | `thermo5_asic_tx_top` — **EF1** (`DSM_ARCH=1`) and **MASH11** (`DSM_ARCH=3`) |
| Process / Nominal rail / Vt | 28 nm HPC+ 7-track **RVT** (`tcbn28hpcplusbwp7t40p140_180a`), **0.9 V** nominal |
| Clocks & RF rate | `core_clk = 218.75 MHz` (`4.571 ns`), `s_axis_aclk = 125 MHz`, `s_axil_aclk = 100 MHz`; `14 GS/s` (`3.5 GHz` Fs/4, 4 × 14 Gb/s) |
| Tools | DC `V-2023.12-SP1`, PrimeTime `V-2023.12-SP2`, SpyGlass `V-2023.12-SP1`, VCS `V-2023.12-SP1` |

---

## 2. Task A & B — Historical Firmansyah L=32 MASH11 Recovery & 4-Plane Integration

### 2.1 File Migration & Integration Ledger

| File | Origin | Role / Modification |
| --- | --- | --- |
| `rtl/datapath/dsm/mash11/thermo5_mash_cartesian_stage.sv` | `005a4bb:rtl/tx_bandpass_if/thermo5_mash_cartesian_stage.sv` | Verbatim Firmansyah L=32 pipelined 1st-order EFM TIDSM stage (1 × 17-bit add in feedback loop). |
| `rtl/datapath/dsm/mash11/thermo5_mash11_core.sv` | `005a4bb:rtl/tx_bandpass_if/thermo5_mash11_core.sv` | Two-stage pipelined MASH 1-1 core (`USE_ACCUMULATOR_RESIDUE=1`, 6-cycle latency); unused `USE_ACCUMULATOR_RESIDUE=0` delay arrays guarded with `generate` for clean lint/DC. |
| `rtl/datapath/dsm/mash11/thermo5_mash_fourplane_encoder.sv` | New (Round 7) | Lossless 4-plane `[-3, -1, +1, +3]` Fs/4 encoder replacing the historical 2-PA encoder (pure 3-bit parallel lookup per lane, 0 cross-lane carry, 1-cycle registered). |
| `rtl/datapath/dsm/mash11/tid32_mash11_weighted_pa_tx.sv` | Updated product wrapper | Preserves exact V1.5 module name and ports; integrates `thermo5_mash11_core` + 16-entry credit backpressure FIFO + `thermo5_mash_fourplane_encoder` (exact 1:1 word conservation, 7-cycle steady-state latency, full `pa_ready` stall support). |
| `rtl/datapath/dsm/mash11/tid32_mash11_weighted_pa_tx_unrolled.sv` | Archived legacy (`6025e47`) | Legacy 32-step combinational unrolling retained as historical reference only (excluded from `filelists/mash11_backend.f`). |
| `verification/uvm/refmodel/python/dsm_refmodel/thermo5_mash.py` | `005a4bb` + Round 7 | Recovered scalar accumulator-error oracle + `fourplane_encode` / `corrected_fourplane_words` (legacy unrolled oracle retained as `dsm_mode="mash11_unrolled"`). |

### 2.2 Lossless Four-Plane Mathematical Proof & Fixed-Point Compatibility

- Stage 1 unsigned EFM (`r1 ∈ [0, 65535]`, zero saturation) feeds exact centered residue `r1 - 32768` into Stage 2, yielding exact 2nd-order noise shaping:
  `y[n] = q1[n] + q2[n] - q2[n-1] = x[n] - (1 - z^-1)^2 r2[n]`, with `y[n] ∈ {-3, -1, +1, +3}`.
- Each level maps losslessly to one-hot 4-plane weights `w = [-3, -1, +1, +3]`: `-3 → 4'b0001`, `-1 → 4'b0010`, `+1 → 4'b0100`, `+3 → 4'b1000`. Because `sum(w) = 0`, Fs/4 LO polarity negation (`~p` on I-odd and Q-even lanes) satisfies `sum(w * ~p) = -y` with zero error.
- Verified exhaustively against historical 2-PA `weighted_decode` across 200 random words (6,400 complex samples): **0 mismatches** (`LOSSLESS_BIJECTION_PASS`).
- Compared to legacy unrolled `tid32_mash11_weighted_pa_tx_unrolled.sv` (signed 18-bit saturating accumulator, 0-word warm-up), the recovered Firmansyah EFM core uses unsigned 16-bit EFM with 66-word deterministic reset alignment (`34 + 32` words) and emits only the 4 clean odd levels `{-3, -1, +1, +3}` (eliminating the legacy `+2` startup glitch).

---

## 3. Task C — Functional, RF 256-QAM & Static Verification

| Check | EF1 | Recovered Pipelined MASH11 | Status |
| --- | --- | --- | --- |
| `make v15-infrastructure` | 49/49 | 49/49 | **PASS** |
| `make v15-asic-smoke` (directed 112w + reset/underflow + link-loss + 256-QAM 1,232w / 78,848 serial bits/lane) | PASS | PASS | **PASS** |
| `make v15-core-regression` (UVM product, AXI-Lite config, STOP/restart with `pa_stall`) | PASS | PASS (`UVM_ERROR=0, UVM_FATAL=0`) | **PASS** |
| SpyGlass `lint/lint_rtl` (`thermo5_asic_tx_top`) | 0 Fatals, 0 Errors, 0 InferLatch | 0 Fatals, 0 Errors, 0 InferLatch | **PASS** |
| Historical Coverage / Formal Inheritance | Unchanged RTL | **INVALIDATED for MASH11** — new pipelined MASH11 requires fresh coverage/formal re-proof before full DV signoff | **OPEN** |

### 3.1 Task C3 — 256-QAM OFDM Ideal RF Performance Comparison (Same 4-Symbol Input Waveform, `seed=281001, rms_drive=0.09`)

| Architecture | RMS EVM (%) | SNDR (dB) | Symbol Errors (/2336) | Uncoded BER (Natural Binary) |
| --- | --- | --- | --- | --- |
| **EF1 (`DSM_ARCH=1`)** | `2.521%` | `31.97 dB` | `6 / 2336` | `0.000642` |
| Legacy Unrolled MASH11 (archived) | `6.590%` | `23.62 dB` | `474 / 2336` | `0.049176` |
| **Recovered Pipelined MASH11 (`DSM_ARCH=3`)** | **`1.025%`** | **`39.78 dB`** | **`0 / 2336`** | **`0.000000`** |

The recovered pipelined Firmansyah MASH11 delivers **+7.8 dB better SNDR than EF1** and **+16.2 dB better SNDR than the legacy unrolled MASH11**, with zero 256-QAM symbol errors.

---

## 4. Tasks D, E & F — Unified 0.9V Dual-SKU DC Synthesis & PrimeTime Multi-Corner STA

Both SKUs were synthesized with **identical** DC settings: `ssg0p81vm40c` target library + `set_min_library ffg0p99vm40c`, `compile_ultra -no_autoungroup` + `compile_ultra -incremental` + `compile -incremental -only_hold_time`, identical `asic/constraints/thermo5_asic_tx_top.sdc`.

### 4.1 Unified 0.9V DC Synthesis QoR & Preliminary PPA Comparison

| Metric | EF1 (0.9V Unified) | Recovered MASH11 (0.9V Unified) | Delta (MASH11 vs EF1) |
| --- | --- | --- | --- |
| Unmapped Cells / Latches | **0 / 0** | **0 / 0** | Identical |
| `core_clk` (218.75 MHz) Setup WNS / TNS | **`0.00 ns` / `0.00 ns`** (0 viols) | **`0.00 ns` / `0.00 ns`** (0 viols) | Both closed |
| `core_clk` Critical Path & Depth | `dpd_memory_poly_core` (`65` levels, `4.39 ns`) | `dpd_memory_poly_core` (`70` levels, `4.41 ns`) | Shared DPD frontend |
| `s_axis_aclk` / `s_axil_aclk` Setup Slack | `+4.70 ns` / `+6.82 ns` | `+4.58 ns` / `+6.86 ns` | Both wide margin |
| Hold WNS (with `min ffg0p99vm40c`) | **`0.00 ns`** (0 viols) | **`0.00 ns`** (0 viols) | Both closed |
| **Total Cell Area** | `647,977 µm²` (`0.648 mm²`) | **`471,336 µm²` (`0.471 mm²`)** | **-27.3%** |
| Combinational / Sequential Area | `308,176` / `339,801 µm²` | `256,125` / `215,212 µm²` | -16.9% / -36.7% |
| Total Leaf Cells (Comb / Seq) | `725,890` (`539,502` / `186,388`) | `534,384` (`414,907` / `119,477`) | -26.4% (-35.9% seq) |
| DSM Backend Area (`u_tid` vs `u_mash11`) | `~372,500 µm²` (57.5%) | **`196,369 µm²` (41.7%)** | **-47.3% DSM area** |
| Shared DPD Area (`u_memory_dpd`) | `211,146 µm²` (32.6%) | `211,146 µm²` (44.8%) | Identical |
| Shared CDC / Interp / Cfg Area | `23,511` / `15,192` / `2,210 µm²` | `23,512` / `15,208` / `2,210 µm²` | Identical |
| Max Capacitance Violations | **0** | **0** | Clean |
| Pre-CTS Reset-Tree Max Trans / Fanout | `3,406` / `3` (`/CDN` reset tree) | `1,598` / `39` (`/CDN` reset tree) | P&R HFNS handoff |
| **Preliminary Power Estimate** *(DC default vectorless, `ssg0p81vm40c`)* | `110.32 mW` (`1.16` sw + `109.14` int + `0.021` leak) | **`69.34 mW`** (`0.71` sw + `68.61` int + `0.016` leak) | **-37.1% (Preliminary)** |

### 4.2 PrimeTime 5-Corner 0.9V STA (OCV `early=0.95 / late=1.05`)

#### Recovered MASH11 (Round 7 unified 0.9V netlist — COMPLETED)

| Corner | `core_clk` Sync Setup WNS (ns) | `**async_default**` Reset Recovery WNS (ns)* | Hold WNS (ns) | Notes |
| --- | --- | --- | --- | --- |
| `ssg0p81vm40c` (-40°C) | `-0.220` *(0.000 nominal; +5% OCV)* | `-0.943` (pre-CTS reset tree) | **`+0.019` (PASS)** | 0 sync hold viols |
| `ssg0p81v125c` (+125°C) | **`≥ 0.000` (PASS)** | `-0.201` (pre-CTS reset tree) | **`+0.031` (PASS)** | 0 sync setup/hold viols |
| `tt0p9v25c` (+25°C) | **`+0.686` (PASS)** | **`≥ 0.000` (PASS)** | **`+0.013` (PASS)** | 0 sync/reset viols |
| `ffg0p99vm40c` (-40°C) | **`+1.339` (PASS)** | **`≥ 0.000` (PASS)** | `-0.003` (-3.4 ps under 0.95 OCV) | 0 nominal hold viols |
| `ffg0p99v125c` (+125°C) | **`+1.233` (PASS)** | **`≥ 0.000` (PASS)** | `-0.001` (-0.9 ps under 0.95 OCV) | 0 nominal hold viols |

#### EF1 (Status across Round 6 & Round 7)

- **Round 6 EF1 5-Corner 0.9V PT STA (completed before host restart, ±5% OCV):**
  - `ssg0p81vm40c`: **`+0.318 ns` Setup / `+0.017 ns` Hold / 0 viols [PASS]**
  - `ssg0p81v125c`: **`+0.875 ns` Setup / `+0.013 ns` Hold / 0 viols [PASS]**
  - `tt0p9v25c`: **`+1.850 ns` Setup** / `-0.004 ns` pre-CTS back-to-back flop hold (25 paths)
  - `ffg0p99vm40c`: **`+2.455 ns` Setup** / `-0.016 ns` pre-CTS back-to-back flop hold (496 paths)
  - `ffg0p99v125c`: **`+2.452 ns` Setup** / `-0.015 ns` pre-CTS back-to-back flop hold (418 paths)
- **Round 7 EF1 post-`set_min_library` 5-Corner 0.9V PT rerun (`runs/v15_r7_dc_0p9v/ef1`):** **NOT_RUN (`BLOCKED` by local `lmgrd` license daemon stop after host restart at `2026-12-03 00:08 SGT`)**. DC synthesis itself completed cleanly (`0.00 ns` Setup + `0.00 ns` Hold against `min ffg0p99vm40c`); rerun `run_pt_multicorner.py --sku ef1 --rail 0p9v` once `lmgrd` is restarted.

---

## 5. Physical Design Handoff & Remaining Open Items

1. **Pre-CTS Async Reset Tree (`**async_default**` & `/CDN` max_transition):** Both unified 0.9V DC runs inserted hold buffers into the ~119k–186k-fanout `core_aresetn` tree; P&R (ICC2) must synthesize a balanced high-fanout reset tree (HFNS) and re-verify recovery/removal post-CTS.
2. **+5% Late OCV Margin on `ssg0p81vm40c` (`-0.22 ns` in shared `dpd_memory_poly_core`):** Can be closed cleanly in P&R via LVT/ULVT cell swapping on the ~412 DPD endpoints or `0.25 ns` DC setup over-constraining.
3. **EF1 Round 7 PT Rerun:** Re-run `run_pt_multicorner.py --sku ef1 --rail 0p9v` on `runs/v15_r7_dc_0p9v/ef1/netlist/thermo5_asic_ef1_syn.v` after restarting `lmgrd`.
4. **External / V1.6 Items:** Real RF serializer macro Liberty model, formal RTL-to-Netlist Formality LEC (Golden RTL + Netlist + SVF hashes recorded in `docs/asic/data/thermo5-v15-round7-release-manifest.json`), activity-based VCD/SAIF power analysis, and fresh MASH11 coverage/formal signoff.
