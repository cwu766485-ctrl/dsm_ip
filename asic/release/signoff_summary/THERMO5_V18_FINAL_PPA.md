# Thermo5 V1.8 final PPA comparison

> **Frozen V1.8 snapshot (2026-12-05).** Where this page differs, the
> current status is the [status reconciliation](../../../docs/verification/v110-review/STATUS_RECONCILIATION.md).

The comparison uses 28 nm HPC+ 7-track RVT, nominal 0.9 V, 218.75 MHz core,
125 MHz ingress and 100 MHz AXI-Lite. Area is mapped cell area. Slack comes
from pre-layout PrimeTime with ideal clocks and early/late 0.95/1.05
derates. Post-DFT qualification covered two corners. Setup values below
use the common slow/fast corner pair. The Pre-CG and Post-CG minimum hold
values come from their five-corner runs.
[V1.5 closure](../../../docs/asic/THERMO5_V15_ROUND8_FINAL_CLOSURE_REPORT.md)
[V1.6.1 final audit](../../../docs/asic/THERMO5_V16_1_FINAL_AUDIT.md)
[V1.7 candidate manifest](../../../docs/asic/data/thermo5-v17-dft-lite-release-manifest.json)

## EF1

| Metric | Pre-CG | Post-CG | Post-DFT Final |
| --- | ---: | ---: | ---: |
| Cell area (µm²) | 769,293.63 | 669,256.21 | 755,571.57 |
| Setup WNS, slow / fast (ns) | +0.094 / +2.360 | +0.094775 / +2.371145 | +0.001548 / +2.340667 |
| Worst hold / removal (ns) | +0.0005 sync / −0.0088 removal | +0.023261 | +0.030321 |
| Full-load typical dynamic (mW) | 204.300 | 213.900 | Unmeasured |
| Full-load typical leakage (mW) | 0.5545 | 0.4641 | Unmeasured |
| Full-load typical total (mW) | 204.9 | 214.3 | Unmeasured |
| 50% / 10% / idle typical total (mW) | 162.6 / 139.1 / 131.6 | 119.7 / 37.8 / 26.3 | Unmeasured |
| Full-load hot-fast dynamic / leakage (mW) | 293.4 / 69.7 | 304.5 / 58.2 | Unmeasured |
| Full-load hot-fast total (mW) | 363.2 | 362.7 | Unmeasured |
| Measured maximum frequency | Unmeasured | Unmeasured | Unmeasured |
| Passing functional LEC points | 186,695 | 183,039 | 188,635 |
| Stuck-at test coverage | — | — | 96.48% |

## MASH11

| Metric | Pre-CG | Post-CG | Post-DFT Final |
| --- | ---: | ---: | ---: |
| Cell area (µm²) | 539,219.13 | 467,352.79 | 520,882.06 |
| Setup WNS, slow / fast (ns) | +0.094 / +2.004 | +0.094738 / +2.377639 | +0.009308 / +2.362145 |
| Worst hold / removal (ns) | +0.0180 | +0.023261 | +0.030321 |
| Full-load typical dynamic (mW) | 134.900 | 137.600 | Unmeasured |
| Full-load typical leakage (mW) | 0.3838 | 0.3231 | Unmeasured |
| Full-load typical total (mW) | 135.2 | 138.0 | Unmeasured |
| 50% / 10% / idle typical total (mW) | 105.0 / 88.0 / 82.5 | 79.4 / 30.2 / 22.4 | Unmeasured |
| Full-load hot-fast dynamic / leakage (mW) | 193.6 / 47.8 | 195.4 / 40.4 | Unmeasured |
| Full-load hot-fast total (mW) | 241.5 | 235.7 | Unmeasured |
| Measured maximum frequency | Unmeasured | Unmeasured | Unmeasured |
| Passing functional LEC points | 119,784 | 116,128 | 119,763 |
| Stuck-at test coverage | — | — | 97.26% original ATPG, 97.21% sized external-pattern fault simulation |

The slow Post-DFT functional hold WNS is +0.107915 ns for both candidates.
The [implementation report](THERMO5_V18_ASIC_FLOW_SUMMARY.md) includes
all 12 mode/corner rows. The five-corner sources are the
[V1.5 closure](../../../docs/asic/THERMO5_V15_ROUND8_FINAL_CLOSURE_REPORT.md),
[clock-gating comparison](../../../docs/asic/THERMO5_V16_1_CLOCK_GATING_REPORT.md), and
[final CG audit](../../../docs/asic/THERMO5_V16_1_FINAL_AUDIT.md#2-primetime-sta).

Typical power uses matched tt0p9v25c SAIF windows with aligned clock rates,
waveforms and workload. Dynamic sums the reported internal and switching
power. Full/50%/10%/idle total-power changes are +4.59%/−26.38%/−72.83%/−80.02%
for EF1 and +2.07%/−24.38%/−65.68%/−72.85% for MASH11. Gating reduces area
by 13.00% and 13.33% and gates 97.53% and 99.64% of registers respectively.
Scan then adds 86,315.36 µm² (12.90%) for EF1 and 53,529.27 µm² (11.45%)
for MASH11 relative to the gated mapping. Post-DFT power requires matching
activity evidence. The target frequency is the STA analysis condition.
[Corrected PrimePower comparison](../../../docs/asic/THERMO5_V16_1_FINAL_AUDIT.md)
[Scan area and ATPG](../../../docs/asic/THERMO5_V17_DFT_LITE_FINAL_REPORT.md)
