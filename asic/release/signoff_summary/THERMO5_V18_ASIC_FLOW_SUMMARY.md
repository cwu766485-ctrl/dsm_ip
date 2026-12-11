# Thermo5 V1.8 ASIC flow and implementation report

> **Frozen V1.8 snapshot (2026-12-05).** Where this page differs, the
> current status is the [status reconciliation](../../../docs/verification/v110-review/STATUS_RECONCILIATION.md).

V1.8 follows V1.7 DFT Lite at 19deda4. It selects Round 1 EF1 Post-DFT
and sized MASH11 Post-DFT at thermo5_asic_tx_top. The sizing changes a
single DPD lane 11 mapped inverter. Functional LEC covers 307 functional
outputs and 188,635 EF1 / 119,763 MASH11 compare points. The
[verification summary](THERMO5_V18_FINAL_VERIFICATION_SUMMARY.md)
records the selected GLS and tester scopes.

| Stage | Reviewed flow and preserved evidence |
| --- | --- |
| V1.5 | DC baselines and five-corner PrimeTime STA, including ordered Round 7/Round 8 SVFs. [Handoff audit](../../../docs/asic/THERMO5_V15_ROUND8_1_FINAL_HANDOFF_AUDIT.md) |
| V1.6 | Formality equivalence and RTL-to-gate maps, VCS activity capture, FSDB-to-SAIF and PrimePower. [LEC and power](../../../docs/asic/THERMO5_V16_LEC_AND_POWER_REPORT.md) |
| V1.6.1 | Fine-grained ICGs via DC, mapped structural CDC/RDC, five-corner STA, functional enable checks and corrected power windows. [Clock-gating audit](../../../docs/asic/THERMO5_V16_1_FINAL_AUDIT.md) |
| V1.7 | Dedicated scan pins, AutoFix for derived reset controls, native DC map, TestMAX protocol and stuck-at ATPG, Formality and two-corner mode STA, independent VCS serial replay. [DFT Lite](../../../docs/asic/THERMO5_V17_DFT_LITE_FINAL_REPORT.md) |
| V1.8 | Verify the exact candidate netlist, mode SDCs, matching cell model, scan mapping, tester protocol and tool evidence. Exercise the full ASIC boundary in focused UVM GLS. [GLS report](THERMO5_V18_DUAL_SKU_GLS_FINAL_REPORT.md) |

## Final candidate PrimeTime results

WNS values are in ns. Violation counts describe electrical constraint rows
by mode independently of setup and hold slack. Shift uses the refreshed
load model. Capture compares before the tester clock pulse. Functional STA
retains the asynchronous groups.
[Qualification matrix and raw report paths](../../../docs/asic/data/thermo5-v17-dft-lite-release-manifest.json)

| SKU and corner | Functional setup / hold | Shift setup / hold | Capture setup / hold | Functional / shift / capture rows |
| --- | ---: | ---: | ---: | ---: |
| EF1 ssg0p81vm40c | +0.001548 / +0.107915 | +44.793610 / +0.085290 | +39.693203 / +0.154862 | 22 / 0 / 0 |
| EF1 ffg0p99vm40c | +2.340667 / +0.030321 | +44.887802 / +0.044933 | +39.855858 / +0.077993 | 21 / 0 / 0 |
| MASH11 ssg0p81vm40c | +0.009308 / +0.107915 | +44.760021 / +0.085290 | +39.693203 / +0.154862 | 42 / 0 / 0 |
| MASH11 ffg0p99vm40c | +2.362145 / +0.030321 | +44.865875 / +0.044933 | +39.855858 / +0.077993 | 21 / 0 / 0 |

The functional FIFO reports count 21 transition violations for both fast
corners. EF1 slow has 21 transition and one capacitance row. MASH11 slow
has 41 transition and one capacitance row. The slow reset cone includes the
generic ingress FIFO reset-distribution driver and /CDN pins. The native
scan inventory traces 48 chains and 182,732 scan cells for EF1 and 32
chains and 115,821 cells for MASH11. ICG test bypass counts are 5,596 and
3,635. The [open issue register](../known_issues/THERMO5_V18_OPEN_ISSUE_REGISTER.md)
records the 811 per-SKU DC warnings and the remaining integration checks.

The [PPA comparison](THERMO5_V18_FINAL_PPA.md) uses the archived PrimePower
numbers for the two synthesis mappings.

## Merge review

The V1.8 topic branch starts at full V1.7 commit
`19deda4cd965db074022ad89381332a561161f68`. The local
`origin/main` snapshot `8d260dac` is an ancestor. The V1.8 diff covers
GLS DV, flow entry points and release evidence. Product RTL, model,
SKU configuration, filelist and implementation constraints retain their
baseline bytes. Generated root command/log files and two stale run PID
files were removed from version control and remain available in their
historical commit. The academic release tag identifies the reviewed topic
commit. Integration remains a separate main-branch action.
