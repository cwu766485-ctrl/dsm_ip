# Thermo5 R0 frontend baseline and signoff audit

> **Frozen V1.8 snapshot (2026-12-05).** Where this page differs, the
> current status is the [status reconciliation](../../../docs/verification/v110-review/STATUS_RECONCILIATION.md).

The [current Product Metrics](../../../docs/evidence/PRODUCT_METRICS.md)
bind the pipelined MASH datapath and its DV evidence. The 18-bit saturating
recurrence is the legacy unrolled implementation. The table below retains
the R0 implementation-stage evidence.

Audit date 2026-12-05 SGT. R0 reviews evidence on the frozen pair. Product
RTL, parameters, SDC and netlists retain their frozen content. The release
is **Academic/Portfolio** and DFT remains **DFT_QUALIFICATION_COMPLETE_OPEN**.
R0 matched 604 inherited path/hash references and all 23 handoff files
with zero missing or mismatched references. The issue register records
15 open issues with severity, module ownership and closeout evidence.

- [Baseline artifact manifest](../manifest/BASELINE_ARTIFACT_MANIFEST.json)
- [Open issue register](../known_issues/OPEN_ISSUES_REGISTER.csv)
- [V1.8 frozen manifest](../manifest/thermo5-v18-release-manifest.json)

| Audit object | EF1 | MASH11 | Evidence and scope |
| --- | --- | --- | --- |
| RTL | DSM_ARCH=1, TIDSM_ORDER=1, STEP=7168 | DSM_ARCH=3, Pipelined Firmansyah MASH11 | thermo5_asic_tx_top at V1.7 baseline 19deda4cd965db074022ad89381332a561161f68. V1.8 academic tag 618b7638f0120ca171147efbfb8d3b1057a2a797. Both use one-tap unity reset DPD, centered cubic x2/x2, Generic FIFO of 16 beats and 100/125/218.75 MHz clocks. [EF1 config](../../../configs/sku/ef1.yaml) [MASH11 config](../../../configs/sku/mash11.yaml) |
| SpyGlass lint / CDC / RDC | Post-CG CDC 13 warnings, RDC 19,672 findings | Post-CG CDC 13 warnings, RDC 19,658 findings | Archived block-structural scope. Each CDC report has four Ac_conv01, two Ac_conv02, two Ac_conv03 and five Reset_sync04 warnings. RDC findings are Ar_resetcross01. Legacy lint uses a different wrapper top and EF2 Round 21 is a separate scope. Final Post-DFT/parent Lint/CDC/RDC and waivers remain OPEN. [CG report](../../../docs/asic/THERMO5_V16_1_CLOCK_GATING_REPORT.md) [Legacy lint](../../../docs/verification/thermo5-spyglass-review.md) |
| DC synthesis | 769,293.63 → 669,256.21 → 755,571.57 µm² | 539,219.13 → 467,352.79 → 520,882.06 µm² | Original mapped → promoted CG → selected Post-DFT. 28 nm HPC+ 7-track RVT, nominal 0.9 V. Original V1.6 tag be56b5a4 and CG audit tag eaaf129b. Mapping, library inventory, constraints and area reports are indexed. [V1.5 handoff](../../../docs/asic/THERMO5_V15_ROUND8_1_FINAL_HANDOFF_AUDIT.md) [PPA](THERMO5_V18_FINAL_PPA.md) |
| Selected Post-DFT Verilog | Round 1, SHA-256 e46c77aae108bb66b1ba9426fa5250e3181ac70655b1e5d066bdba8b79b16c6b | Sized, SHA-256 9b7f614295203396d2a0f6c20f3af5fa021a62b31a4fc144036197893745025e | MASH11 sized one DPD lane 11 inverter. [V1.7 handoff](../../../docs/asic/THERMO5_V18_GLS_HANDOFF.md) |
| PrimeTime STA | Functional, shift and capture at slow/fast | Functional, shift and capture at slow/fast | The final 12 mode/corner rows include open electrical violations. The five-corner Pre-CG/CG results retain their own stage scope. [Candidate matrix](../../../docs/asic/data/thermo5-v17-dft-lite-release-manifest.json) |
| Formality LEC | Promoted CG → Round 1 scan, 188,635 passing points | Promoted CG → sized scan, 119,763 passing points | Golden RTL → CG is separately archived. Final functional proofs set test_se, test_reset_disable, scan_enable and test_mode to zero and exclude scan outputs. This is chained equivalence. The direct Golden RTL → selected Post-DFT miter remains R4 OPEN. [CG audit](../../../docs/asic/THERMO5_V16_1_FINAL_AUDIT.md) [DFT Lite](../../../docs/asic/THERMO5_V17_DFT_LITE_FINAL_REPORT.md) |
| DFT | 48 chains, 182,732 scan cells, 5,596 ICG test enables | 32 chains, 115,821 scan cells, 3,635 ICG test enables | Native warning counts per SKU are C17=1, C18=1 and C26=809. C17/C18 involve reset and rf_payload. C26 involves reset in the frame-gain CP/D cone. The shared rule profile is an R3 starting point. Individual cell/domain dispositions remain OPEN. [DFT Lite](../../../docs/asic/THERMO5_V17_DFT_LITE_FINAL_REPORT.md) |
| TestMAX ATPG | 96.48% original test coverage | 97.26% original ATPG, 97.21% sized external-pattern replay with 3,665,511 detected | Uncollapsed stuck-at. EF1 DT/UD/AU/ND is 4,990,359 / 2,630 / 180,575 / 1,488 out of 5,175,052. MASH11 original is 3,665,511 / 2,638 / 101,611 / 1,572 out of 3,771,332. The sized replay uses the same frozen patterns and detected count with 576 UD under external classification. [Fault reconciliation](../../../docs/asic/THERMO5_V17_DFT_LITE_FINAL_REPORT.md) |
| VCS GLS | 4/4 zero-delay cases, zero mismatches | 4/4 zero-delay cases, zero mismatches | VCS 2023.12-SP1 with original licensed model and +nospecify in the zero-delay profile. The case logs, VCDs and library hash are indexed. The eight independent serial patterns per SKU are separate V1.7 evidence. [GLS report](THERMO5_V18_DUAL_SKU_GLS_FINAL_REPORT.md) |
| SDF | See feasibility below | See feasibility below | Max/Min timed simulation and annotation require their own evidence. |
| PrimePower | Pre-CG / CG activity audited | Pre-CG / CG activity audited | Matched Original/CG SAIF by SKU and workload. Typical full 5.485714 µs and idle 2.352 µs. EF1 50% and 10% windows are 11.170284 and 55.641136 µs. MASH11 50% and 10% are 11.174856 and 55.645707 µs. Final scan power is unmeasured. [Corrected SAIF windows](../../../docs/asic/THERMO5_V16_1_FINAL_AUDIT.md) |

## Selected netlist PrimeTime cross-check

The archived V1.7 pre-layout reports give setup and hold TNS of 0 ns
across the 12 measured mode/corner rows for analyzed checks. Functional
SDC retains the asynchronous groups. The manifest indexes per-run
untested check counts, max-unconstrained endpoint counts and raw report
paths. Functional mode leaves the dedicated scan outputs unconstrained
for max delay. Shift compares scan timing and retains functional output
load.

| SKU | Mode | Corner | Setup WNS (ns) | Hold WNS (ns) | Max-transition | Max-capacitance | Max unconstrained reported |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| EF1 | functional | ssg0p81vm40c | +0.001548 | +0.107915 | 21 | 1 | 48 |
| EF1 | functional | ffg0p99vm40c | +2.340667 | +0.030321 | 21 | 0 | 48 |
| EF1 | shift | ssg0p81vm40c | +44.793610 | +0.085290 | 0 | 0 | 307 |
| EF1 | shift | ffg0p99vm40c | +44.887802 | +0.044933 | 0 | 0 | 307 |
| EF1 | capture | ssg0p81vm40c | +39.693203 | +0.154862 | 0 | 0 | 48 |
| EF1 | capture | ffg0p99vm40c | +39.855858 | +0.077993 | 0 | 0 | 48 |
| MASH11 | functional | ssg0p81vm40c | +0.009308 | +0.107915 | 41 | 1 | 32 |
| MASH11 | functional | ffg0p99vm40c | +2.362145 | +0.030321 | 21 | 0 | 32 |
| MASH11 | shift | ssg0p81vm40c | +44.760021 | +0.085290 | 0 | 0 | 307 |
| MASH11 | shift | ffg0p99vm40c | +44.865875 | +0.044933 | 0 | 0 | 307 |
| MASH11 | capture | ssg0p81vm40c | +39.693203 | +0.154862 | 0 | 0 | 32 |
| MASH11 | capture | ffg0p99vm40c | +39.855858 | +0.077993 | 0 | 0 | 32 |

A dash means the report has no max-unconstrained warning count.

R2 starts from the same slow-corner FIFO driver in both mapped
implementations, g_product_u_core/u_cdc/g_generic_fifo_u_async_fifo/U2661/ZN.
Both constraint reports show 0.48 ns slew against a 0.25 ns limit, and
both flag one driver capacitance row whose rounded slack is 0.00.
The failure is in the retained raw report. Use higher precision for the
capacitance slack and preserve the target frequency during any ECO.


## SDF export feasibility

The frozen handoff had no SDF. For R0, PrimeTime V-2023.12-SP2 linked
both selected netlists against the matching RVT corner libraries and
functional mode SDCs. Each export used SDF 3.0, Verilog context, six
fractional digits and early/late derates 0.95/1.05. The SDF top is
thermo5_asic_tx_top and the timescale is 1 ns. No routed parasitics were read.

| SKU | Export corner | IOPATH entries | INTERCONNECT entries | Setup/hold entries |
| --- | --- | ---: | ---: | ---: |
| EF1 | ssg0p81vm40c | 626,514 | 1,600,917 | 4,430,448 |
| EF1 | ffg0p99vm40c | 626,514 | 1,600,917 | 4,430,448 |
| MASH11 | ssg0p81vm40c | 422,694 | 1,182,048 | 2,808,896 |
| MASH11 | ffg0p99vm40c | 422,694 | 1,182,048 | 2,808,896 |

The export logs include PTE-003 for disabled arcs. R5 must reconcile
disabled arcs, match instance paths and timing arcs to the timing-capable
Verilog model, retain specify checks, and measure sampled X/Z, annotation
coverage and actual violations. The delivered files are Pre-layout SDF
candidates. SDF presence and entry counts establish export feasibility
only. Min/Max timing GLS executions and annotation coverage remain OPEN.

## Work split and acceptance

| Round | Priority | Result or acceptance check |
| --- | --- | --- |
| R0 | P0 | Bind product and evidence scope. Record source, severity, module ownership and next check for each unresolved issue. |
| R1 | P0 | Start with Generic AFIFO E4 focus, including pointer synchronizers, Gray checks and reset, then mailbox held data and ICG/test controls. Classify every applicable finding as FIXED, PROVEN_SAFE, APPROVED_WAIVER or OPEN using same-revision evidence. |
| R2 | P0 | Resolve FIFO electrical cone first. Audit constraint ownership, then evaluate justified driver sizing or buffering. Require setup/hold WNS ≥ 0, TNS = 0 and zero unresolved electrical violations across required modes/corners. |
| R3 | P1 | Classify every native DRC row by rule, cell, domain and cause. Reconcile tester reset, shift/capture and residual fault inventory. |
| R4 | P0 | Run direct Golden RTL → final Post-DFT LEC and freeze the resulting netlist by SHA-256. A changed netlist invalidates affected evidence. |
| R5 | P1 | Execute two SKUs × six functions × zero-delay/Max/Min. Functions are reset, AXI-Lite, DSM, gated wakeup, FIFO/backpressure and in-flight reset. Require annotation audit, checked oracle and no unexplained violations or X/Z. |
| R6 | P2 | Compare original, CG, DFT and final area/cell/timing/power and audit matched idle, typical and full-load activity. |
