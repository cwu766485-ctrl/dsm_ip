# Thermo5 V1.7 lightweight DFT and ATPG

**Release status is `DFT_QUALIFICATION_COMPLETE_OPEN`.** The dual-SKU
insertion and qualification runs produced independently auditable
artifacts. ATPG coverage, serial pattern replay, and remaining
Post-DFT DRC and STA findings keep the DFT release open.
The [release manifest](data/thermo5-v17-dft-release-manifest.json)
identifies each run, file, and checksum.

## Pre-layout synthesis, LEC and power closure

V1.7 is based on the frozen V1.6.1 ASIC handoff commit `31022eb`.
The [V1.6.1 manifest](data/thermo5-v16p1-release-manifest.json) binds
both SKUs to the audited clock-gated inputs, four pre-DFT Formality
passes, ten functional PrimeTime corners, 82 frozen input checks and the
corrected PrimePower comparison. The original no-gating PPA reference is
frozen at `thermo5-v1.6-original-baseline`.

## DFT and ATPG qualification

Design Compiler V-2023.12-SP1 linked the frozen DDCs and inserted
uncompressed scan. Each timing corner library exposed 162 `SDF*` scan
cell candidates and 12 `CKLNQ*` integrated clock gates. The production
Verilog cell model contains the mapped functional cell names and the scan
cell family. TestMAX V-2023.12-SP5, Formality V-2023.12-SP3, PrimeTime
V-2023.12-SP2 and VCS V-2023.12-SP1 are used for independent qualification.

| Metric | EF1 | MASH11 |
| --- | ---: | ---: |
| Pre-DFT DRC findings | 12,707 | 8,785 |
| Native Post-DFT DRC findings | 811 | 811 |
| Valid scanned DFFs | 182,732 / 182,732 | 115,821 / 115,821 |
| Scanned DFF ratio | 100.00% | 100.00% |
| Dedicated scan chains | 48 | 32 |
| Chains by core / AXIS / AXI-Lite clock | 45 / 2 / 1 | 29 / 2 / 1 |
| Shortest / longest chain | 581 / 3,882 | 581 / 3,747 |
| ICG test enables traced to `test_se` | 5,596 / 5,596 | 3,635 / 3,635 |
| Cell area before / after scan (µm²) | 669,256.21 / 755,571.57 | 467,352.79 / 520,882.06 |
| Cell area overhead | +12.90% | +11.45% |

The native chain tables match the exported STIL inventory. Chains use
one original root clock and one edge. The scan reports show zero lockup
links. DFT Compiler inserted two set/reset AutoFix points per SKU to
override the uncontrolled derived asynchronous controls during test.
Functional mode drives test controls low. Shift drives `test_se`,
`test_reset_disable` and `scan_enable` high. Capture holds the first two
high and drops `scan_enable`. The tester protocol holds the external
active-low resets inactive during capture. The scan pulse is 45–55 ns
in a 100 ns period, the unload strobe is 90 ns, and the capture output
comparison strobe is 40 ns.

The two product protocols preserve dedicated scan-out ports. A pre-shift
vector samples the initial chain-tail bits before the first shift. TestMAX
traced all 48 EF1 and 32 MASH11 chains using their bound tester protocol.
The inserts retain an unused `test_mode` input from the initial tool
setup. The functional equivalence run holds this input and all active
test controls low and excludes only the dedicated scan-out compare points.

The unchanged native post-DFT reports each contain 809 `C26` findings
and one each of `C17` and `C18`. These identify `core_aresetn` used as
data on paths sampled by `core_clk` and a path to the `rf_payload`
primary output. These are retained as open DFT findings, distinct from
the repaired uncontrollable reset/set checks.

### Functional Formality and mode STA

Formality proved the inserted implementations equivalent to their
promoted clock-gated netlists with **188,635** passing compare points
for EF1 and **119,763** for MASH11. Both runs compared all 307 functional
outputs, the DFFs and the ICG latches, with zero failing or aborted
points and no compared black-box points. Together with the inherited
Golden RTL proofs this establishes functional equivalence at the
stated test-control constants.

PrimeTime evaluated each mode at `ssg0p81vm40c` and
`ffg0p99vm40c` using 0.95/1.05 timing derates. The table takes the
worst setup and hold slack across the two corners in each mode and
counts the violation rows by corner (slow / fast).

| Mode | EF1 setup / hold (ns) | MASH11 setup / hold (ns) | EF1 violation rows | MASH11 violation rows |
| --- | ---: | ---: | ---: | ---: |
| Functional | +0.001548 / +0.030321 | −0.010276 / +0.030321 | 22 / 21 | 44 / 21 |
| Shift | +44.793610 / +0.044698 | +44.760021 / +0.044698 | 2 / 2 | 2 / 2 |
| Capture | +39.693203 / +0.077993 | +39.693203 / +0.077993 | 0 / 0 | 0 / 0 |

The slow MASH11 functional report includes setup violations on
`q_gr_s7_reg_0__63_/D` and `q_gr_s7_reg_0__62_/D` in DPD lane 11.
The functional electrical reports include maximum capacitance and
transition on the remapped FIFO logic. Shift reports two
minimum-capacitance entries per SKU and corner. These entries remain
open. Capture uses independent tester clocks and the pre-pulse
comparison strobe.

### Stuck-at ATPG and serial validation

| TestMAX uncollapsed faults | EF1 | MASH11 |
| --- | ---: | ---: |
| Detected | 4,989,986 | 3,665,121 |
| Undetectable | 2,430 | 2,438 |
| ATPG untestable | 180,575 | 101,611 |
| Not detected | 2,061 | 2,162 |
| Total | 5,175,052 | 3,771,332 |
| Stuck-at test coverage | 96.47% | 97.25% |
| Internal patterns | 10,048 | 7,667 |

Both SKUs fall below the 99% target. The EF1 capture diagnostic that let
ATPG control the ICG bypass in capture while retaining the shift bypass
measured 96.82%. The sampled untestable faults include external reset
inputs and stuck-high scan cell clear pins. The diagnostic did not
replace the fixed-bypass qualification protocol.

TestMAX completed tester DRC and traced both chain inventories. It
still reported 809 `C26` findings per SKU. Internal sequential
simulation replayed eight patterns per SKU with zero failures.

Independent VCS gate-level serial replay failed for both SKUs. EF1
first failed at 388,640 ns on pattern 0, including `test_so48` and
functional outputs. It repeatedly failed through six capture vectors.
The run was stopped after 85,897 mismatch messages. MASH11 first
failed at 375,040 ns on pattern 0, including `test_so32` and
functional outputs. All eight patterns ran and reported 109,933
mismatches. The gate-level comparison discrepancy remains open.

### Netlist and constraints handoff

The manifest lists the Verilog, DDC, formal guidance SVF and exported
DC SDC for each SKU. It also lists each PrimeTime mode SDC at its
reported corner, the native DC SPF, the exact tester SPF used by
TestMAX, and the full and serial validation STIL files. Generated runs
live in the local ignored `runs/` directories. The candidates and
their evidence can be carried into V1.8 GLS investigation.

## Deferred CDC/RDC and functional verification

The inherited asynchronous groups cover 121 setup and hold endpoints
per SKU, including 99 Mailbox capture endpoints. Parent Mailbox held-data
timing, the common-epoch reset contract, mapped CDC/RDC, and the original
untested reset, constant-disabled and minimum pulse-width checks remain
open. The pipelined MASH11 URG coverage and waivers, FPV, CDC/RDC,
XSim and Vivado OOC refresh remain in the verification backlog.

## Physical implementation boundary

All measurements are pre-layout. Placement, CTS, extracted STA/power
and physical scan reordering belong to later implementation work.
Compression, JTAG, MBIST, LBIST and transition ATPG are outside this
lightweight run. See the [scan flow](../../asic/dft/README.md) for the
reproducible commands and tester input assumptions.
