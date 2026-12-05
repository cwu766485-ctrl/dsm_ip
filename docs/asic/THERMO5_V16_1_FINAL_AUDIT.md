# Thermo5 V1.6.1 Clock Gating Final Audit

The experiment covers functional clock gating on the archived EF1 and
MASH11 netlists. The V1.6 baseline remains frozen at `be56b5a4`.
The final audit verifies 82 V1.5 handoff hashes, reuses synthesis and
Formality evidence, verifies the 10 existing CG timing reports, and
recomputes full-load power using the exact VCS capture window.
The experiment retains conditional status pending parent CDC/RDC and
test-mode and physical signoff. See the [audit data and SHA-256 index](data/thermo5-v16p1-cg-manifest.json).

## 1. Design Compiler

Both CG runs reached their completion marker with zero unmapped cells,
zero non-ICG latches and zero unresolved references. Each instantiated
module or leaf reference resolves to the mapped hierarchy or its setup
library. Summed leaf areas reconcile to the DC total within 0.1 µm².

| Area metric (µm²) | EF1 Original | EF1 CG | MASH11 Original | MASH11 CG |
| --- | ---: | ---: | ---: | ---: |
| Combinational | 429,484.71 | 327,263.84 | 324,001.72 | 252,831.38 |
| Buf/inv (included in combinational) | 146,197.48 | 167,694.85 | 83,461.80 | 100,004.88 |
| MUX cells (included in combinational) | 64,028.99 | 6,038.86 | 46,335.18 | 6,452.32 |
| Noncombinational | 339,808.92 | 341,992.36 | 215,217.41 | 214,521.41 |
| ICG (included in noncombinational) | 0.00 | 8,226.12 | 0.00 | 5,343.45 |
| Total cell area | 769,293.63 | 669,256.21 | 539,219.13 | 467,352.79 |

Mapped MUX counts fell from 91,505 to 5,286 on EF1 and from 65,355 to
5,891 on MASH11. The MUX area reduction accounts for 58.0% and 55.5%
of the respective net area reductions. The connectivity audit identifies
1,574 EF1 and 1,603 MASH11 explicit register-feedback MUXes (direct or
buffered Q-to-MUX-to-D) in the Original mappings and zero in CG. That
pattern counts identifiable feedback MUXes. The broader MUX and
combinational deltas also include restructuring and remapping. Increased
buffer/inverter and added ICG area offset part of the savings.

| Module (DC gate-bank location) | EF1 ICG / gated registers | MASH11 ICG / gated registers |
| --- | ---: | ---: |
| DSM and Fs/4 DUC | 4,268 / 136,576 | 2,307 / 73,766 |
| DPD | 801 / 25,414 | 801 / 25,414 |
| Interpolators | 51 / 1,632 | 51 / 1,632 |
| FIFO and elastic | 390 / 12,108 | 390 / 12,108 |
| CDC gearbox | 22 / 666 | 22 / 666 |
| AXI-Lite | 29 / 758 | 29 / 758 |
| Other | 35 / 1,064 | 35 / 1,064 |
| **Total** | **5,596 / 178,218 (97.53%)** | **3,635 / 115,408 (99.64%)** |

The enable audit links the DC register-bank report to the mapped ICG
instances and PrimeTime checks. Functional enable correctness is covered
by the Golden RTL equivalence proofs. Both mappings retain 49 named CDC
and reset synchronizer registers on ungated clocks. Functional TE is
tied low. The V1.7 handoff is to wire TE to the DFT scan control, verify
gate opening during scan shift, define the capture mode and check its
timing and ATPG behavior. The two archived DC async-timing report
errors came from an unsupported reporting option. PrimeTime provides
the recovery and removal evidence.

## 2. PrimeTime STA

| SKU | Corner | Setup WNS / TNS (ns) | Hold WNS / TNS (ns) | ICG setup / hold WNS (ns) |
| --- | --- | ---: | ---: | ---: |
| EF1 | `ffg0p99v125c` | +2.261085 / 0 | +0.027161 / 0 | +2.667413 / +0.036365 |
| EF1 | `ffg0p99vm40c` | +2.371145 / 0 | +0.023261 / 0 | +2.734695 / +0.031999 |
| EF1 | `ssg0p81v125c` | +0.566798 / 0 | +0.069035 / 0 | +2.161056 / +0.099965 |
| EF1 | `ssg0p81vm40c` | +0.094775 / 0 | +0.059905 / 0 | +1.976383 / +0.116975 |
| EF1 | `tt0p9v25c` | +1.641778 / 0 | +0.041326 / 0 | +2.500611 / +0.060002 |
| MASH11 | `ffg0p99v125c` | +2.267549 / 0 | +0.025495 / 0 | +2.691174 / +0.036365 |
| MASH11 | `ffg0p99vm40c` | +2.377639 / 0 | +0.023261 / 0 | +2.756248 / +0.031999 |
| MASH11 | `ssg0p81v125c` | +0.565998 / 0 | +0.069035 / 0 | +2.198406 / +0.100896 |
| MASH11 | `ssg0p81vm40c` | +0.094738 / 0 | +0.059905 / 0 | +2.019424 / +0.117797 |
| MASH11 | `tt0p9v25c` | +1.647768 / 0 | +0.041326 / 0 | +2.528085 / +0.060002 |

Every corner has zero reported max-transition, max-capacitance and
min-pulse-width violations, and `check_timing` reports no unconstrained
endpoint or missing-clock warnings. Gate-enable checks resolve to the
three intended clocks at all ten combinations. The EF1 per-domain totals
are 5,335 core, 240 AXI-Stream and 21 AXI-Lite. MASH11 has 3,374 core,
240 AXI-Stream and 21 AXI-Lite. The functional check at every ICG E pin
is timed. Each tied-low TE arc is constant-disabled.

| Qualification detail | EF1 | MASH11 |
| --- | ---: | ---: |
| Pulse-width checks met, per corner | 747,724 | 474,197 |
| Untested pulse-width checks, per corner | 619,476 | 343,988 |
| Typical-corner untimed pulse-width checks on async reset pins | 597,080 | 329,436 |
| Typical-corner constant-disabled pulse-width checks | 22,396 | 14,552 |

The typical-corner detail accounts for all 124 untested setup checks and
all 124 untested hold checks per SKU. The frozen SDC declares the three
domains asynchronous, producing 121 excluded endpoints per check,
including 99 held-data mailbox capture endpoints. Three constant data
pins account for the other checks. Parent integration must supply real
mailbox timing and common-epoch reset evidence. The ASIC audit retains
those integration gates. The FPGA replay has a separate 10 ns mailbox
bound and two targeted status synchronizer exceptions.

## 3. Formality

| SKU | Original passing points | CG passing points | Original unmatched ref / impl | CG unmatched ref / impl |
| --- | ---: | ---: | ---: | ---: |
| EF1 | 186,695 | 183,039 | 0 / 0 | 0 / 5,596 |
| MASH11 | 119,784 | 116,128 | 4 / 0 | 4 / 3,635 |

All four archived runs completed with `Verification SUCCEEDED`, no
failing or aborted points, no unverified matched points and no compared
black-box pins. All 307 output ports passed in each run. The manifest
binds the read netlists and ordered SVF chains to the original DC inputs.
The four MASH11 reference-only points are `core_pending_q_reg[3:0]`,
removed by DC in both mappings. Implementation-only points are the
inserted ICG latches and use Formality's reverse-gating mode. Proof
settings use `SYNTHESIS`, Synopsys auto-setup and its synthesis
interpretation for undriven signals. The proof scope is functional mode.

## 4. PrimePower

The original full-load SAIF extended the VCS stop marker by 116.571 ns
(EF1) or 121.143 ns (MASH11). That suffix appears as unknown activity on
the primary clocks and `rf_payload`. The updated converter bounds
`fsdb2saif` with the VCS markers and verifies the exported duration.
The six reconverted duty and idle SAIF bodies matched their archives.
Both SKU/mapping pairs reuse the same corrected full-load SAIF at the
typical and hot-fast corners. Historical full-load values in the
original reports record the earlier window.

| SKU | Scenario | Window (µs) | Valid RF words | Valid RF bits |
| --- | --- | ---: | ---: | ---: |
| EF1 | Full | 5.485714 | 1,200 | 307,200 |
| EF1 | 50% | 11.170284 | 1,215 | 311,040 |
| EF1 | 10% | 55.641136 | 1,215 | 311,040 |
| EF1 | Idle | 2.352000 | 0 | 0 |
| MASH11 | Full | 5.485714 | 1,200 | 307,200 |
| MASH11 | 50% | 11.174856 | 1,215 | 311,040 |
| MASH11 | 10% | 55.645707 | 1,215 | 311,040 |
| MASH11 | Idle | 2.352000 | 0 | 0 |

Valid output is measured at the four-plane digital RF boundary.
The accumulated high time of `rf_payload` divided by the simulated
core period gives payload words wholly inside the power window. Each
word has 256 RF bits. The duty-case checker increments at the first
capture boundary, which explains the one-word difference between its
logged index delta and the SAIF high-time count. Energy per bit is
average total power × SAIF duration ÷ effective RF bits. Idle energy
per bit is undefined.

| SKU | Scenario | Mapping | Internal (mW) | Switching (mW) | Leakage (mW) | Total (mW) | pJ per valid RF bit |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| EF1 | Full | Original | 186.500 | 17.800 | 0.5545 | 204.9 | 3.659 |
| EF1 | Full | CG | 186.600 | 27.300 | 0.4641 | 214.3 | 3.827 |
| EF1 | 50% | Original | 154.400 | 7.583 | 0.5454 | 162.6 | 5.839 |
| EF1 | 50% | CG | 105.100 | 14.100 | 0.4560 | 119.7 | 4.299 |
| EF1 | 10% | Original | 137.000 | 1.573 | 0.5287 | 139.1 | 24.883 |
| EF1 | 10% | CG | 33.700 | 3.714 | 0.4461 | 37.8 | 6.762 |
| EF1 | Idle | Original | 131.100 | 0.001 | 0.5230 | 131.6 | — |
| EF1 | Idle | CG | 23.700 | 2.135 | 0.4372 | 26.3 | — |
| MASH11 | Full | Original | 120.600 | 14.300 | 0.3838 | 135.2 | 2.414 |
| MASH11 | Full | CG | 117.900 | 19.700 | 0.3231 | 138.0 | 2.464 |
| MASH11 | 50% | Original | 98.500 | 6.092 | 0.3776 | 105.0 | 3.772 |
| MASH11 | 50% | CG | 68.700 | 10.400 | 0.3186 | 79.4 | 2.853 |
| MASH11 | 10% | Original | 86.300 | 1.263 | 0.3682 | 88.0 | 15.743 |
| MASH11 | 10% | CG | 26.500 | 3.379 | 0.3128 | 30.2 | 5.403 |
| MASH11 | Idle | Original | 82.200 | 0.001 | 0.3656 | 82.5 | — |
| MASH11 | Idle | CG | 19.900 | 2.135 | 0.3070 | 22.4 | — |

| Typical-corner workload | EF1 total power change | MASH11 total power change |
| --- | ---: | ---: |
| Full | +4.59% | +2.07% |
| 50% | -26.38% | -24.38% |
| 10% | -72.83% | -65.68% |
| Idle | -80.02% | -72.85% |

Corrected hot-fast full load (Original → CG) is EF1 363.2 → 362.7 mW and MASH11 241.5 → 235.7 mW.

All audited activity scenarios have 100% primary-input SAIF annotation.
Sequential-driven net annotation is above 99.95%. The root-clock toggle
counts match 218.75/125/100 MHz within one transition per captured
clock. CG clock outputs use PrimePower propagation; the full-load
reports list every ICG output with toggle rate and clock domain. The
archived power group also records the clock-network change across duty
cycles. These figures use zero wireload and report out-of-table slew
warnings on the CG runs. Reassess after CTS and parasitic extraction.

| Modeled ICG output toggle rate (arithmetic mean, transitions/ns) | EF1 full → idle | MASH11 full → idle |
| --- | ---: | ---: |
| `core_clk` | 0.429168 → 0.067987 | 0.424663 → 0.107501 |
| `s_axis_aclk` | 0.015225 → 0.000000 | 0.015388 → 0.000000 |
| `s_axil_aclk` | 0.000322 → 0.000000 | 0.000316 → 0.000000 |

At idle, PrimePower propagated zero transitions on 4,766 of 5,596 EF1 and 2,805 of 3,635 MASH11 ICG outputs.

### Module power in the typical corner

Each pair below is Original → CG, in mW. Fs/4 DUC is integrated into the
DSM hierarchy for both SKUs. FIFO and elastic totals sum the mapped
async FIFO and four dedicated FIFO/elastic children.

| SKU | Scenario | DPD | DSM and Fs/4 DUC | FIFO and elastic | AXI-Lite |
| --- | --- | ---: | ---: | ---: | ---: |
| EF1 | Full | 39.100 → 36.800 | 148.000 → 165.000 | 9.959 → 4.380 | 0.341 → 0.022 |
| EF1 | 50% | 28.100 → 27.400 | 121.000 → 86.500 | 7.162 → 1.698 | 0.341 → 0.022 |
| EF1 | 10% | 21.300 → 21.700 | 108.000 → 13.800 | 6.221 → 0.426 | 0.341 → 0.022 |
| EF1 | Idle | 19.500 → 19.900 | 103.000 → 5.190 | 5.788 → 0.193 | 0.341 → 0.022 |
| MASH11 | Full | 39.100 → 36.700 | 78.500 → 89.100 | 9.735 → 4.575 | 0.341 → 0.022 |
| MASH11 | 50% | 28.100 → 27.400 | 64.000 → 46.100 | 7.090 → 1.848 | 0.341 → 0.022 |
| MASH11 | 10% | 21.300 → 21.700 | 56.400 → 6.170 | 6.222 → 0.425 | 0.341 → 0.022 |
| MASH11 | Idle | 19.500 → 19.900 | 54.200 → 1.270 | 5.788 → 0.193 | 0.341 → 0.022 |

### Mixed-workload average

Multiply each scenario's average power by its fraction of elapsed time
and sum the four terms. The calculator reads the audited typical-corner
measurements. Provide time weights in the order full, 50%, 10%, idle.

```bash
python3 asic/power/report_workload_power.py --sku ef1 --weights 25 25 25 25
python3 asic/power/report_workload_power.py --sku mash11 --weights 25 25 25 25
```

Equal weights give the illustrative results below. Supply the actual
time mix to estimate application power.

- EF1 159.550 → 99.525 mW (37.62% reduction).
- MASH11 102.675 → 67.500 mW (34.26% reduction).
