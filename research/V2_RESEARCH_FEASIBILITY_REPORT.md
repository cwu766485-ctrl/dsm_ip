# DSM V2.0 Research Phase 0

## Exact Saturation-Aware Hierarchical Prefix Sharing for Multibranch Time-Interleaved Digital DSM

**Date:** 2026-12-19 (Asia/Shanghai)
**Research branch:** `dsm_v2.0_research`
**Frozen product reference:** `7c787bbc70a1c8c871ea2a2d23d9b6d6c59c5679` (V1.11 deployment readiness)
**Decision:** proceed with a bounded V2.1 independent hierarchical prefix investigation. Continue V2.2 shared-low correction as a comparative research hypothesis contingent on V2.1 synthesis and exact control validation. No candidate PPA claim or product integration is justified at Phase 0.

The independent worktree preserves the original `dsm_vfinal_release` checkout and the V1.11 deployment branch. All models, monitor, extraction logic and derived metrics are under `research/`. Historical netlists, SAIFs, DC reports and signoff records are opened read-only. New tool outputs are in isolated ignored `runs/phase0/` directories. The 44 checked V1.10 frozen source/configuration hashes match at the V1.11 reference. V1.10 functional LEC bound the frozen RTL to both clock-gated netlists (183,039 EF1 and 116,128 MASH11 equivalent points). See `docs/verification/v110-review/STATUS_RECONCILIATION.md` and `docs/asic/data/thermo5-v16p1-release-manifest.json`.

## Evidence levels

| Scope | Status | Evidence |
| --- | --- | --- |
| Candidate arithmetic identity and width/count bounds | THEORETICAL | [Sharing cost model](analysis/sharing_cost_model.md) |
| Four independent mathematical implementations and frozen product oracle | SIMULATED | [Validation results](models/validation_results.json) |
| Six profiles at the actual EF1 accepted `sat_offset` input | SIMULATED | [Clipping statistics](analysis/clipping_statistics.csv), VCS logs |
| 28 nm functional clock-gated ASIC area, mapped registers, mapped gates, STA and activity-based power | SYNTHESIZED | [Baseline manifest](baseline/baseline_manifest.json) and normalized evidence |
| Candidate physical implementation | BLOCKED | Outside Phase 0; no candidate RTL or physical design |
| Product FPGA historical deployment readiness | IMPLEMENTED | Frozen V1.11 deployment evidence in `docs/RELEASE_READINESS_REPORT.md`; no new Phase 0 implementation |
| Board/silicon measurements | BLOCKED / MEASURED unavailable | This phase has no fresh hardware measurements |
| Cross-check against the named `dsm_v2_feasibility.py` | BLOCKED | Reference script was not present in accessible project files; independent implementations were cross-checked against exact serial and frozen product matrix oracles |

## 1. Actual 28 nm baseline

**SYNTHESIZED.** The baseline is the signed, hash-bound post-clock-gating/pre-DFT DC mapping, TSMC 28 nm HPC+ RVT 7-track, 0.9 V nominal, core 218.75 MHz. Selecting the functional mapping isolates architecture from scan overhead and permits matched historical activity analysis. It is a different mapping stage from the final post-DFT release; candidate comparison must use the same functional synthesis settings. Cell area is mapped library area, not layout footprint. The extractor reconciles both total and noncombinational area to the historical DC reports within 0.1 µm².

| Module/instance | Inclusive area (µm²) | Chip area | Sequential area (µm²) | Combinational area (µm²) | Physical DFFs |
| --- | ---: | ---: | ---: | ---: | ---: |
| EF1 ASIC top | 669,256.21 | 100.00% | 341,992.36 | 327,263.85 | 182,732 |
| EF1 `tid32_thermo5_fs4_multipa_tx` | 426,213.47 | 63.68% | 268,227.57 | 157,985.90 | 140,684 |
| EF1 `tid32_cartesian_fs4_gt_tx` (branch 0) | 106,040.51 | 15.84% | 67,056.89 | 38,983.62 | 35,171 |
| MASH11 ASIC top | 467,352.79 | 100.00% | 214,521.41 | 252,831.38 | 115,821 |
| `thermo5_mash11_core` | 222,671.78 | 47.65% | 140,261.13 | 82,410.65 | 73,514 |
| `thermo5_mash_cartesian_stage` stage 1 | 109,517.16 | 23.43% | 68,567.37 | 40,949.79 | 35,938 |
| `thermo5_mash_cartesian_stage` stage 2 | 108,792.74 | 23.28% | 68,872.64 | 39,920.10 | 36,098 |

The four independent EF1 children total 424,162.03 µm², with 2051.434 µm² local top-level offset/clip/control logic. All four retain the same 33,760 matrix DFFs. The matrix DFF area alone is 251,444.48 µm² (37.57% chip, 59.00% multibranch module). MASH11's two stage matrix DFFs account for 125,722.24 µm², or 26.90% chip area. This is direct evidence that the matrix is a primary **area** bottleneck.

The frozen EF1 four-branch parent contains 4,624 mapped full-adder cells, 0 half-adder cells, 116 MUX cells, 142,216 identified buffer cells, and 3,620 inverter cells. Branch 0 contains 1,156 full adders, 29 MUXes and 35,538 buffers. MASH11 core has 2,797 full adders, 0 half adders, 208 MUXes and 75,894 buffers. Explicit FA/HA cell counts are a mapped-cell metric; the word-level operator count cannot be uniquely reconstructed after decomposition. Reference-by-reference quantities and exact register bit indices are in [cell reference inventory](baseline/cell_reference_inventory.csv) and [register inventory](baseline/register_inventory.csv). Sequential area includes ICG cells, whereas DFF count excludes them. Buffer/inverter classification uses mapped library reference prefixes; full reference counts are available for alternate classification.

Feedback replication accounts for 256 physical bits and 476.672 µm² direct DFF area per EF1 branch. Relative to one residual per axis, the extra 224 bits/branch imply 1,668.352 µm² across four branches in direct register cost. Feedback arithmetic and buffering cannot be uniquely allocated after mapping. MASH11 uses stage feedback directly rather than EF1's dedicated local registers. The actual direct local clock fanout reaches 1,026 leaf clock-pin loads on `clk` in each EF1 branch. Local gated-clock loads and general input-pin fanout are listed in [fanout inventory](baseline/fanout_inventory.csv); hierarchical ports and their downstream buffers are excluded from the local-net count.

### Power

**SYNTHESIZED.** Fresh PrimePower V-2023.12-SP2 replay at `tt0p9v25c`, using the frozen functional netlist, corrected full-load 256-QAM OFDM SAIF, and the matching Formality RTL/gate name map. Total power reproduces the previous corrected results to reported precision. SAIF annotation coverage is 23.53% of nets for EF1 and 20.35% for MASH11, with propagation supplying other activity. Duplicate mapping warnings are preserved in tool logs; no fresh signoff is claimed. Values are pre-layout estimates on a specified activity window, not measured chip power.

| Scope | Internal (mW) | Switching (mW) | Leakage (mW) | Total (mW) |
| --- | ---: | ---: | ---: | ---: |
| EF1 ASIC | 186.6 | 27.3 | 0.4641 | 214.3 |
| EF1 four-branch module | 149.0 | 16.5 | 0.300 | 165.0 |
| EF1 branch 0 | 37.0 | 4.06 | 0.0749 | 41.2 |
| MASH11 ASIC | 117.9 | 19.7 | 0.3231 | 138.0 |
| MASH11 core | 79.7 | 8.93 | 0.158 | 88.8 |
| MASH11 stage 1 | 39.1 | 4.40 | 0.0771 | 43.6 |
| MASH11 stage 2 | 39.0 | 4.35 | 0.0778 | 43.4 |

The clock-network report includes register clock-pin internal power. Changing the PrimePower `power_clock_network_include_register_clock_pin_power` reporting variable and subtracting internal power isolates the register clock-pin toggling contribution when output does not toggle: approximately 121.12 mW EF1 and 73.199 mW MASH11 across the chip (precision limited by report rounding). Clock-network total including that contribution is 141.6 mW and 86.0 mW, respectively. Per-module isolation of this clock-pin-only component is BLOCKED; per-module total internal power is available. The large clock component supports the hypothesis that fewer pipeline bits matter for power. See [power breakdown](baseline/power_breakdown.csv).

### Timing

**SYNTHESIZED.** Fresh PrimeTime V-2023.12-SP2 pre-layout STA at `ssg0p81vm40c` with original SDC and early/late derates 0.95/1.05. The global 100 worst max paths and 100 worst internal DSM register-to-register paths were collected for each SKU (400 rows). All reported slacks are positive and the tool's global report finds no setup or hold violations. At the report's 0.01 ns precision:

| SKU | Top 100 global minimum / maximum slack | DSM internal top 100 minimum / maximum slack |
| --- | --- | --- |
| EF1 | +0.09 / +0.11 ns | +2.87 / +2.94 ns |
| MASH11 | +0.09 / +0.11 ns | +2.67 / +2.77 ns |

All 100 global paths in each SKU originate in DPD logic. The EF1 internal worst path is matrix final column to recursive state MSB (`a_i_reg_31__31__0_` to `v_i_reg_31__16_`); MASH11's worst starts in `u_stage1/v_i_reg_31__1_` and ends in `v_i_reg_19__16_`. The matrix therefore dominates substantial mapped storage and power while the observed global timing limit lies upstream. See [timing path summary](baseline/timing_summary.csv) and complete original new-run path reports.

## 2. Real EF1 RTL input distribution

**SIMULATED.** The research monitor is bound at the real EF1 `sat_offset` input in the frozen ASIC top. Each of six stimuli sends 224 accepted 32-lane words and passes the frozen PA and serial oracle checks (896 plane words and 14,336 serial bits per lane per workload). Samples at the actual input agree exactly with the existing Python upstream bit-true model. QAM, OFDM and tone are deliberately low drive (0.09 FS). Seed, waveform construction, gain/DPD configuration, quantization, PAPR and distribution definitions are in [architecture complexity](analysis/architecture_complexity.md).

| Workload | I min / max | Q min / max | I / Q any-branch clip | Complex PAPR |
| --- | --- | --- | --- | ---: |
| 64-QAM | -4021 / 3964 | -3906 / 3964 | 0 / 0 | 5.63 dB |
| 256-QAM | -3913 / 4138 | -4194 / 3997 | 0 / 0 | 5.71 dB |
| OFDM | -6480 / 7754 | -5703 / 5330 | 0 / 0 | 8.92 dB |
| Single tone | -2950 / 3234 | -2950 / 2950 | 0 / 0 | 0.80 dB |
| Full-scale random | -32768 / 32767 | -32768 / 32767 | 57.91% / 57.46% | 5.76 dB |
| Low-amplitude random | -1157 / 1137 | -1162 / 1175 | 0 / 0 | 5.91 dB |

Full-scale random clips the outer branches most frequently. I branch rates are 28.26%, 6.88%, 6.78%, 29.65%; Q rates are 29.66%, 7.37%, 6.08%, 27.80%. Two-or-more branches clip on 13.66% I and 13.45% Q samples, and at least one axis/branch clips on 81.71% of complex samples. All five other tested profiles have 100% no-clipping probability for all G groups. For the full-scale stream:

| Group G | I no-clip (all branches) | Q no-clip (all branches) |
| ---: | ---: | ---: |
| 2 | 31.17% | 32.06% |
| 4 | 13.67% | 14.34% |
| 8 | 4.80% | 4.80% |
| 16 | 0.45% | 0.45% |
| 32 | 0% | 0% |

The [CSV](analysis/clipping_statistics.csv) additionally records absolute-amplitude histograms/percentiles, per-axis PAPR, each branch, the 16 joint clip patterns, joint I/Q group probabilities, and exact absence of low-slice correction (which can differ from absence of clipping). These are finite RTL stimulus results. The actual signed Q2.14 gain/DPD/interpolator path does not restrict the sat input to the no-clip interval `[-11264,11263]`. Full-scale samples reach both 16-bit rails at unity gain, so exact correction remains mandatory. Low-drive observations alone cannot authorize removal of the saturation path.

## 3. Math and feasibility

**THEORETICAL and SIMULATED.** A0 matrix, B1 hierarchical, C0 split independent and C1 common low with exact per-branch correction all preserve W16/L32/STEP7168, 17-bit modular prefix, quantization and each branch's own 16-bit residual. The independent serial carry oracle agrees with the matrix and every candidate at every prefix and group G=2/4/8/16/32. Directed clipping thresholds and mixed extreme/random continuous streams cover 3,681 accepted model words total, or 147,240 branch-axis-group comparisons (each compares all 32 prefix values plus quantizer bits/residual). Exhaustive scalar low-slice tests cover 262,144 input-branch pairs. The six RTL captures additionally match the frozen clocked product oracle after its accepted-word delay, 5,376 packed plane comparisons. These are model checks with an algebraic identity; cycle-level ready/valid and reset equivalence for any candidate RTL remain open.

The conservative B1 group pipeline has 10,880 to 17,408 prefix bit slots per I or Q across four branches, against the A0 actual matrix storage of 67,520 bits per axis. B1 adds more bit-adder work (5,780–8,772 vs 2,108 theoretical) but substantially reduces storage in the counted schedule. This is a quantified opportunity, not an area result. C1 requires a common low scan and four exact correction/high scans. Its unconditional generic design is larger by the specified bit-add and bit-slot counts than C0/B1. The low-drive probabilities motivate conditional activity suppression but a generic worst-case arithmetic reduction is unsupported. C1 shares only low prefixes, leaving residual updates independent. The MASH11 two-stage baseline may benefit from B1 separately, without assuming four-branch sharing applies.

The Phase 0 recommendation is to prioritize B1 in V2.1: compare A0 and B1 under identical mapping, clocks, reset, accepted-word timing and backpressure semantics with the same 28 nm library and PPA/activity commands. Continue C0/C1 in V2.2 as exact comparative candidates if the correction implementation demonstrates a tangible cost or activity advantage under both nominal and full-scale traffic. Require model/RTL bit-true equivalence and actual mapped area, timing, power before concluding hardware advantage. Candidate PPA, physical implementation and MEASURED data are BLOCKED in this phase.

## 4. Reproduction and audit trail

The source script catalog, output SHA-256 values, actual tool versions and per-SKU input identities are in [baseline manifest](baseline/baseline_manifest.json). The raw evidence is local under the original checkout and the research worktree. No proprietary library/netlist, raw SAIF or tool log is tracked in Git. Dependencies: Python 3.12.13, NumPy 2.5.5, VCS V-2023.12-SP1, PrimeTime/PrimePower V-2023.12-SP2 and the existing licensed TSMC28 RVT libraries. Historic DC V-2023.12-SP1 used `asic/synthesis/run_dc_v16p1_clock_gating.tcl` (`compile_ultra -no_autoungroup -gate_clock` then `compile_ultra -incremental`); per-SKU `runs/v16p1_cg/dc/<sku>/dc.log`, `reports/area.rpt` and manifest netlist hashes bind the extracted mapping. This stage reads the previously synthesized netlist. No fresh design compilation is necessary to reproduce these mapped inventory metrics.

From the research worktree, with the established Synopsys environment loaded, set `PH0_SOURCE_ROOT` to the local original evidence checkout and `PH0_LIB_DIR` to the local 28nm RVT library directory (the manifest records the Liberty digest). Set `RUN` to a new ignored directory, for example `runs/phase0_reproduce`.

```bash
export PH0_SOURCE_ROOT=/home/ray/workspace/dsm_ip
export PH0_LIB_DIR=/path/to/28nm/RVT/NLDM/library-directory
RUN=runs/phase0_reproduce
mkdir -p "$RUN"
python3 research/baseline/extract.py --source-root "$PH0_SOURCE_ROOT" \
  --lib "$PH0_LIB_DIR/tcbn28hpcplusbwp7t40p140ssg0p81vm40c.lib"
for sku in ef1 mash11; do
  research/baseline/run_pt.sh "$sku" timing "$RUN/${sku}_timing_scoped"
  research/baseline/run_pt.sh "$sku" power "$RUN/${sku}_power_mapped"
done
research/analysis/run_capture.sh "$RUN/capture_final"
python3 research/models/validate.py --capture "$RUN/capture_final" \
  --output research/models/validation_results.json
python3 research/analysis/complexity_counts.py
python3 research/baseline/collect_reports.py --source-root "$PH0_SOURCE_ROOT" --run "$RUN"
```

Actual successful raw reports are at `runs/phase0/{ef1,mash11}_timing_scoped/{top100,dsm_top100,global_timing}.rpt`, `runs/phase0/{ef1,mash11}_power_mapped/{power_summary,power_hierarchy,clock_network,clock_network_without_register_pin,activity_coverage}.rpt`, `runs/phase0/capture_final/{256qam,64qam,ofdm,single_tone,full_scale_random,low_amplitude_random}.{csv,log}`, `runs/phase0/extract_reconciled.log` and `runs/phase0/validation_final_with_oracle.log`. `baseline_manifest.json` hashes those reports. Early diagnostic runs remain in their own directories: the FSDB system task compile needed VCS `-kdb -debug_access+all`; the initial OFDM profile accidentally selected guard zeros and was corrected to the active samples; the default PT path filter omitted positive slack paths and was corrected with an explicit slack threshold; the initial power replay lacked the Formality map and was superseded by the matched replay. Only successful corrected runs are used in reported metrics.

Remaining limitation: the requested `dsm_v2_feasibility.py` was unavailable locally. The independent model identities and frozen product oracle are verified; explicit comparison to that script is pending its delivery. RTL product paths and deployment packages were excluded from edits, so product release/regression signoff need not be regenerated for this independent Phase 0 analysis.
