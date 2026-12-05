# Thermo5 V1.6.1 — Automatic Fine-Grained Clock Gating PPA & LEC Report

The [final audit](THERMO5_V16_1_FINAL_AUDIT.md) gives the qualified timing
coverage, corrected full-load power and energy per valid RF bit. The PPA
matrix below records the original experiment and its activity windows.

## 1. Executive Summary

| Field | Value |
| --- | --- |
| Release Stage | **Thermo5 V1.6.1 — Round 1 Automatic Fine-Grained Clock Gating** |
| Disposition | **Conditional experiment**. Functional LEC, STA, and comparative power are complete. Mapped CDC/RDC findings remain open. |
| Branch & Base Commit | `dsm_v1.6.1_asic_clock_gating` (branched from V1.6 frozen baseline `be56b5a4` on `dsm_v1.6_asic_lec_power`) |
| Top Module & Official SKUs | `thermo5_asic_tx_top` — **EF1** (`DSM_ARCH=1`) and **Firmansyah L=32 Pipelined MASH11** (`DSM_ARCH=3`) |
| Product RTL / SDC Changes | **Zero** (`rtl/`, `filelists/`, `asic/constraints/thermo5_asic_tx_top.sdc` unchanged) |
| Process / Nominal Rail / Vt | 28 nm HPC+ 7-track **RVT** (`28nm_HPCplus_7T_RVT_NLDM`), **0.9 V** nominal (`±5% OCV` in PrimeTime) |
| Clocks | `core_clk = 218.75 MHz`, `s_axis_aclk = 125 MHz`, `s_axil_aclk = 100 MHz`; `56 Gbps` raw RF rate (`14 GS/s × 4 planes`) |
| Tools | DC `V-2023.12-SP1` (`Power Compiler`), Formality `V-2023.12-SP3`, PrimeTime/PrimePower `V-2023.12-SP2`, VCS `V-2023.12-SP1_Full64`, Verdi `fsdb2saif V-2023.12-SP2` |
| Machine-Readable Manifest | [`docs/asic/data/thermo5-v16p1-cg-manifest.json`](data/thermo5-v16p1-cg-manifest.json) |

---

## 2. Baseline vs. Clock-Gated PPA Comparison Matrix

| Metric | EF1 Baseline | EF1 CG | MASH11 Baseline | MASH11 CG |
| --- | ---: | ---: | ---: | ---: |
| **Cell Area (µm²)** | 769,293.63 | **669,256.21** (`-13.00%`) | 539,219.13 | **467,352.79** (`-13.33%`) |
| **Setup WNS (5-Corner Worst, ns)** | +0.0940 | **+0.0948** | +0.0940 | **+0.0947** |
| **Hold WNS (5-Corner Worst, ns)** | +0.0005 *(sync)* / -0.0088 *(async)* | **+0.0233** (`0` viols) | +0.0180 (`0` viols) | **+0.0233** (`0` viols) |
| **ICG Cell Count (`CKLNQ*`)** | 0 | **5,596** | 0 | **3,635** |
| **Gated Register Ratio** | 0.00% | **97.53%** (`178,218 / 182,732`) | 0.00% | **99.64%** (`115,408 / 115,821`) |
| **Full Load Power (`100%`, `tt0p9v25c`)** | 200.8 mW | **210.1 mW** (`+4.6%`) | 132.5 mW | **135.1 mW** (`+2.0%`) |
| **Full Load Power (`100%`, `ffg0p99v125c`)** | 357.3 mW | **356.6 mW** (`-0.2%`) | 237.5 mW | **231.6 mW** (`-2.5%`) |
| **50% Load Power (`duty_50`, `tt0p9v25c`)** | 162.6 mW | **119.7 mW** (`-26.4%`) | 105.0 mW | **79.4 mW** (`-24.4%`) |
| **10% Load Power (`duty_10`, `tt0p9v25c`)** | 139.1 mW | **37.8 mW** (`-72.8%`) | 88.0 mW | **30.2 mW** (`-65.7%`) |
| **Idle Power (`0%`, `tt0p9v25c`)** | 131.6 mW | **26.3 mW** (`-80.0%`) | 82.5 mW | **22.4 mW** (`-72.8%`) |
| **Idle Power (`0%`, `ffg0p99v125c`)** | 264.1 mW | **93.9 mW** (`-64.4%`) | 169.7 mW | **71.5 mW** (`-57.9%`) |
| **Leakage Power (`tt0p9v25c` / `ffg0p99v125c`)** | 0.555 / 69.7 mW | **0.464 / 58.2 mW** (`-16.5%`) | 0.384 / 47.8 mW | **0.323 / 40.4 mW** (`-15.5%`) |
| **Energy/bit (`100%` @ `56 Gbps`, `tt0p9v25c`)** | 3.586 pJ/bit | **3.752 pJ/bit** | 2.366 pJ/bit | **2.413 pJ/bit** |
| **Energy/bit (`50%` @ `28 Gbps`, `tt0p9v25c`)** | 5.807 pJ/bit | **4.275 pJ/bit** (`-26.4%`) | 3.750 pJ/bit | **2.836 pJ/bit** (`-24.4%`) |
| **Energy/bit (`10%` @ `5.6 Gbps`, `tt0p9v25c`)** | 24.839 pJ/bit | **6.750 pJ/bit** (`-72.8%`) | 15.714 pJ/bit | **5.393 pJ/bit** (`-65.7%`) |
| **Formality RTL-to-Netlist LEC** | **PASS** (`186,695` pts) | **PASS** (`183,039` pts) | **PASS** (`119,784` pts) | **PASS** (`116,128` pts) |

*Energy per nominal payload bit divides total typical-corner power by `56 Gbps` (`14 GS/s × 4 planes`) times the nominal workload duty fraction. This normalization uses the workload label. Idle has no payload-bit denominator.*

---

## 3. Synthesis, LEC, and 5-Corner STA Details

### 3.1 Clock Gating Configuration (`asic/dc/run_dc_v16p1_clock_gating.tcl`)
- **Style:** Integrated latch-based positive-edge ICG (`CKLNQ*`), `-control_point before -control_signal scan_enable`, `-minimum_bitwidth 8`, `-max_fanout 32`. The functional netlist ties ICG `TE` low.
- **Reset & CDC Protection:** The DC exclusions cover reset synchronizers and named CDC synchronizers. FIFO storage remains eligible for gating.
- **Area:** Clock-gated synthesis reduced mapped cell area by **13.00%** (EF1) and **13.33%** (MASH11), consistent with shared ICGs replacing register hold muxes. Typical active leakage dropped by about **16%**.
- **Mapping Integrity:** `0` unmapped cells and `0` non-ICG latches on both SKUs.

### 3.2 Formality LEC (`asic/fm/run_fm_dual_sku.py --mode cg`)
- **EF1 CG:** `Verification SUCCEEDED` — `183,039` passing compare points (`307` ports + `182,732` DFFs), `0` failing, `0` aborted, `0` black boxes, `0` unmatched reference points (`5,596` expected impl `Clock-gate LAT`).
- **MASH11 CG:** `Verification SUCCEEDED` — `116,128` passing compare points (`307` ports + `115,821` DFFs), `0` failing, `0` aborted, and `0` black boxes in the compared hierarchy. There are `3,635` implementation-only `LATCG` points and four unmatched reference DFFs (`core_pending_q_reg[3:0]`). DC recorded removal of these same DFFs in the original and clock-gated flows (`OPT-1207`).

### 3.3 5-Corner PrimeTime STA (`0.9 V ±5% OCV`)

| Corner | EF1 CG Setup WNS | EF1 CG Hold WNS | EF1 CG Viols | MASH11 CG Setup WNS | MASH11 CG Hold WNS | MASH11 CG Viols |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `ssg0p81vm40c` | +0.0948 ns | +0.0599 ns | **0** | +0.0947 ns | +0.0599 ns | **0** |
| `ssg0p81v125c` | +0.5668 ns | +0.0690 ns | **0** | +0.5660 ns | +0.0690 ns | **0** |
| `tt0p9v25c` | +1.6418 ns | +0.0413 ns | **0** | +1.6478 ns | +0.0413 ns | **0** |
| `ffg0p99vm40c` | +2.3711 ns | +0.0233 ns | **0** | +2.3776 ns | +0.0233 ns | **0** |
| `ffg0p99v125c` | +2.2611 ns | +0.0272 ns | **0** | +2.2675 ns | +0.0255 ns | **0** |

Both SKUs pass all 5 corners with **0 total violations** (clearing EF1's prior `-8.8 ps` FFG internal reset removal).

The dedicated PrimeTime flow checks each functional ICG enable for setup
and hold. It records the tied-low test-enable arcs separately as
`constant_disabled`. The functional LEC and STA evidence applies to this
mode.

| SKU | Functional ICGs checked per corner | Worst enable setup (ns) | Worst enable hold (ns) | Functional violations |
| --- | ---: | ---: | ---: | ---: |
| EF1 | 5,596 | +1.976383 | +0.031999 | 0 |
| MASH11 | 3,635 | +2.019424 | +0.031999 | 0 |

### 3.4 Mapped CDC/RDC structural screen

A targeted connectivity check found the same 49 named reset and CDC
synchronizer registers on ungated clocks per SKU in both mappings. A
separate SpyGlass netlist screen used the block's three clocks and three
resets. The signoff state remains open pending disposition under the
[parent common-reset-epoch contract](../interface/THERMO5_DIGITAL_RF_INTERFACE_SPEC.md).
The block SGDC leaves the reset relationships independent for this screen.
Its RDC findings require review of the held-data configuration mailbox
and of resettable control feeding resetless datapath and FIFO state.

All four mappings reported 13 CDC warnings with the same rule counts
(eight convergence and five reset synchronization warnings).

| SKU | Original `Ar_resetcross01` findings | CG findings | Mailbox bits reported only with CG |
| --- | ---: | ---: | --- |
| EF1 | 21,146 | 19,672 | `334`, `384`, `386:385` |
| MASH11 | 21,171 | 19,658 | `334`, `384`, `386:385` |

The new mailbox findings terminate at `cfg_pending_core` in both gated
netlists. The sink clock gates use the same capture condition as the RTL
(`cfg_req_sync2 && !cfg_ack_core && !cfg_pending_valid`). SpyGlass reports
`Qualifier not found` under the block SGDC. The parent reset ordering and
the held-data protocol still require review before CG promotion. Aggregate
counts reflect mapped endpoints and cannot establish path equivalence.

---

## 4. Activity-Based Power & Duty-Cycle Analysis

- **SAIF Generation:** VCS starts the duty captures after payload word 16, checks all 1,232 parallel and serialized words, and appends 1,216 or 10,944 muted `core_clk` cycles after drain. The nominal 50% and 10% labels include small window deviations from payload bubbles and drain. The exact SAIF duration is recorded per SKU and scenario in the manifest. Each Baseline/CG pair uses the same SAIF and PVT.
- **SAIF Annotation:** The 4 Baseline duty runs and 12 CG runs achieved **100.0% Primary Input** (`531/531`) and **99.98% (EF1) / 99.97% (MASH11) Sequential Register** annotation using Formality name maps. PrimePower propagated the activity of the ICG outputs from the annotated design.
- **Takeaways:**
  1. At **50% / 10% / 0% duty cycles**, automatic fine-grained clock gating cuts total power by **26.4% / 72.8% / 80.0%** on EF1 and **24.4% / 65.7% / 72.8%** on MASH11 (`tt0p9v25c`).
  2. In the sustained active typical-corner window, total power rises **4.6%** (EF1) and **2.0%** (MASH11). Hierarchical power shows the DSM block rising from 145.0 to 162.0 mW (EF1) and from 76.8 to 87.2 mW (MASH11). DPD, the CDC gearbox, and the interpolation-to-DSM FIFO each consume less after gating. In the hot fast corner, total active power falls **0.2%** (EF1) and **2.5%** (MASH11).

---

## 5. DFT Readiness, Pre-CTS Caveats, & Preserved MASH11 Backlog

- **V1.7 DFT/ATPG:** The ICG cells provide `TE` pins. V1.7 must connect and validate scan-shift and capture control.
- **Pre-CTS Caveats:** All power and STA numbers use pre-CTS zero-wireload (`WireAreaForZero`) without extracted SPEF parasitics or physical CTS clock-tree buffers.
- **PrimePower model diagnostics:** The CG runs reported out-of-table slew for
  5,599 ramps on EF1 and 3,638 on MASH11, and name-map duplicate notifications
  (`PWR-019`). The saved switching-activity reports show the final mapping
  coverage. Re-evaluate power with post-CTS slews and SPEF before using
  these estimates as physical signoff.
- **Out of Scope in V1.6.1:** DFT scan insertion, ATPG, BIST, GLS, and Round 2 architectural RTL clock gating.
- **Standalone Pre-Tapeout Backlog (Invalidated Historical MASH11 DV):** All legacy V1.3/V1.4 unrolled-MASH11 coverage, waivers, and FPV reachability artifacts remain invalidated by V1.5 Round 7's pipelined MASH11 recovery and **must be re-completed before final product signoff** (URG coverage closure on `thermo5_mash11_core`, new FPV reachability harness, SpyGlass `cdc_verify_struct`/`rdc_verify_struct`, and Windows XSim/Vivado OOC refresh).

## 6. EF1 FPGA OOC Timing Regression

The default causal EF1 wrapper completed full routing at 218.75 MHz on
`xczu15eg-ffvb1156-2-i` in Vivado 2026.1. Its original timing constraints
reported two setup violations (`-0.247 ns` WNS, `-0.489 ns` TNS,
`+0.007 ns` WHS). Both paths launch registered status from `core_clk`
and end at the first AXI-Lite synchronizer stage,
`u_cfg/tx_active_sync1_reg` or `u_cfg/draining_sync1_reg`. Vivado CDC
classified both as two-stage `CDC-3` synchronizers.

The OOC Tcl now applies path-specific exceptions to those two first-stage
crossings. Timing replay on the original routed checkpoint reported
`+0.171 ns` WNS, `+0.025 ns` WHS, and zero setup and hold violations. Both
second-stage paths remained timed, and the held-data mailbox retained its
`10 ns` datapath bound with `+9.212 ns` slack. This evidence qualifies the
existing EF1 route under the corrected block constraints. It uses the
original placement and routing.
