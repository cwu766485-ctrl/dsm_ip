# Thermo5 V1.8 benchmark and verification completeness

Source anchor `c4033e0`. The product scope is EF1 and Pipelined MASH11.
The evidence below separates ideal communication modeling, timed RTL
behavior and inherited pre-layout implementation measurements.
[Product source binding](PRODUCT_BASELINE.json)
[Product Metrics](PRODUCT_METRICS.md)

## A. EF1 versus Pipelined MASH11

Both models used the same four historical held-out seeds (281001, 281003,
281005 and 281007), 12 256-QAM OFDM symbols per seed, 0.10 RMS input,
centered cubic x2/x2, identity DPD, and 584 active subcarriers
(249.512 MHz). Each path used the same ideal 14 GS/s Fs/4 reconstruction
and 4,097-tap filters, with its actual PA weights. Known model alignment
was removed from the two streams. Demodulation used one complex gain per
SKU and seed. EVM and SNDR are means over seeds. BER pools 224,256
uncoded natural-binary bits per row.

| Result | EF1 product STEP 7168 | Pipelined MASH11 | EF1 STEP 5120 sensitivity |
| --- | ---: | ---: | ---: |
| Mean RMS EVM | 3.267% | 2.491% | 3.443% |
| Worst seed RMS EVM | 3.320% | 2.504% | 3.483% |
| Mean SNDR | 29.718 dB | 32.072 dB | 29.261 dB |
| Uncoded bit errors | 697 / 224,256 | 41 / 224,256 | 947 / 224,256 |
| Uncoded BER | 3.108e-3 | 1.828e-4 | 4.223e-3 |
| Lower / upper ideal adjacent leakage | −20.97 / −19.99 dBc | −20.01 / −19.23 dBc | −20.01 / −19.14 dBc |

The product-point MASH11 lowers mean EVM by 0.776 percentage points
and increases mean SNDR by 2.354 dB. Bit errors fall by a factor of 17
on this finite set. Lower and upper adjacent leakage are higher by
approximately 0.96 and 0.76 dB. Leakage integrates each equal-width band
adjacent to the main band directly around the ideal 3.5 GHz Fs/4 carrier
using a Blackman-windowed 16,384-point spectral estimate with 50% overlap.
The numbers describe this ideal digital leakage metric. Calibrated RF
ACLR remains unverified. STEP is active in EF1. The current MASH11
recurrence has no equivalent STEP control, so the EF1 STEP 5120 row is
a sensitivity check. This run does not tune either architecture.
[Per-seed data and source hashes](v18-special-audit/HELDOUT_QAM.json)

The older EF2 result of 2.464% EVM, 32.168 dB SNDR, and 21/224,256
bit errors belongs to the historical EF2 model. The earlier Round 7
EF1/MASH11 report used one seed, four symbols, and RMS 0.09. A current
receiver rerun at that profile yielded 3.436%/2.526% EVM and
29.279/31.951 dB SNDR. The Round 7 report records 2.521%/1.025% and
31.97/39.78 dB. Exact equivalence of the recorded Round 7 processing
and the replay has yet to be established. Keep the Round 7 numbers
with their archived report.
[Historical EF1/EF2 comparison](../verification/thermo5-tx-design-ablation.md)
[Round 7 report](../asic/THERMO5_V15_ROUND7_DUAL_SKU_CLOSURE_REPORT.md)
[Current receiver at Round 7 stimulus settings](v18-special-audit/ROUND7_PROFILE_RECHECK.json)

### RTL latency, throughput and inherited PPA

| Result | EF1 | Pipelined MASH11 |
| --- | ---: | ---: |
| First accepted AXIS beat to first observed RF word, RTL | 246.286 ns | 264.571 ns |
| Continuous payload, RTL | 1,232 words, 1 word/core cycle | 1,232 words, 1 word/core cycle |
| Rate at the test clock | 7.0 Gcomplex samples/s, 14.0 Gb/s/lane | 7.0 Gcomplex samples/s, 14.0 Gb/s/lane |
| Selected Post-DFT mapped cell area | 755,571.57 µm² | 520,882.06 µm² |
| TT full-load total power, Post-CG | 214.3 mW | 138.0 mW |
| TT idle total power, Post-CG | 26.3 mW | 22.4 mW |
| Selected Post-DFT setup WNS, slow / fast | +0.001548 / +2.340667 ns | +0.009308 / +2.362145 ns |
| Selected Post-DFT worst hold WNS | +0.030321 ns | +0.030321 ns |

The latency includes the test's RUN prefill and control sequence. MASH11
started four core cycles later and both emitted 1,232 consecutive words
at the 218.75 MHz test clock. The parallel payload and 78,848 serialized
bits per lane matched the corresponding oracle in each run. The power
values are from the Post-CG SAIF comparison. Post-DFT power, measured
Fmax, physical serializer timing and arbitrary-load behavior remain open.
[RTL timestamps and logs](v18-special-audit/RTL_TIMING.json)
[Inherited stage-specific PPA](../../asic/release/signoff_summary/THERMO5_V18_FINAL_PPA.md)

Reproduce from the repository root using Python with NumPy and the licensed
VCS environment for RTL timing.

```sh
mkdir -p runs
out=$(mktemp -d "$PWD/runs/v18-qam-compare.XXXXXX")
python3 verification/uvm/refmodel/python/benchmark_thermo5_product_qam.py \
  --output "$out/heldout.json" --jobs 4
python3 verification/uvm/refmodel/python/benchmark_thermo5_product_qam.py \
  --output "$out/round7_profile.json" --seeds 281001 --symbols 4 --rms-drive 0.09
make -j2 v15-asic-smoke V15_OUT="$out/rtl"
```

## B. Verification completeness

The counts below record the initial product refresh. The follow-up
closed the previously failing testpoint and expanded the lifecycle
matrix. [Latest verification closure](V18_VERIFICATION_CLOSURE.md)

The trace matrix enumerates 12 functional requirements and 21 independently
scored scenario testpoints for the current product regression. It separates
short and long bit-true scenarios and combines the three random-packet
seeds under their shared scenario. All 21 testpoints have checker
mappings. The distinct seed count includes directed cases. The three
AXI-Lite random-packet runs use seeds 211–213. Twenty testpoints pass
for each SKU. The remaining testpoint is the
parallel malformed-frame test with the additional interpolator assertion.
The malformed-frame requirement is partially verified because the AXI-Lite
negative test passes. This enumeration is scoped to the audited regression.

| Metric | EF1 | Pipelined MASH11 |
| --- | ---: | ---: |
| Requirements / mapped testpoints | 12 / 21 | 12 / 21 |
| Checker mapping | 21/21 | 21/21 |
| Case classes / distinct seed values / executions | 20 / 22 / 23 | 20 / 22 / 23 |
| Accepted executions | 22/23 | 22/23 |
| Functional coverpoint bins, parallel / AXI-Lite | 50/52, 111/115 | 58/66, 119/129 |
| Cross bins, parallel / AXI-Lite | 24/26, 39/44 | 28/31, 43/49 |
| Raw Line, parallel / AXI-Lite | 2496/2651, 2730/2886 | 2469/2627, 2703/2862 |
| Approved current exclusions | 0 | 0 |
| Explicit scoreboard subset | 1,456 four-plane words, 0 mismatches | 1,456 four-plane words, 0 mismatches |
| Scoped formal assertions | DPD 33/33 | Protocol 11/12, encoder 64/64 |
| Scoped formal covers | DPD 3/3 | Protocol 4/4, encoder 1/1 |

Functional and cross bin totals come from the covergroup-type summaries
in native URG. Unique group types are counted once per elaboration.
The other raw code metrics have separate denominators per SKU and mode
in the matrix. The scoreboard subtotal includes the two nominal
parallel bit-true cases and three AXI-Lite randomized packet cases with
explicit pass counts after their scoreboards drain. Each four-plane
word represents 32 complex sample positions. No RTL defect fix landed
in the current refresh. The records include two historical examples
with commits, the V1.5 AXIS latch fix and the EF2 Round 21 CDC ECO.
The complete project defect population remains unverified.
[Requirement, testpoint and checker trace](v18-special-audit/TRACEABILITY.csv)
[Native URG totals and evidence](v18-special-audit/VERIFICATION_COMPLETENESS.json)
[Raw code and cross matrix](COVERAGE_FINAL_MATRIX.csv)
