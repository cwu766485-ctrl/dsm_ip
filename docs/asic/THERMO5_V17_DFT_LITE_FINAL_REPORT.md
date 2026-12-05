# Thermo5 V1.7 Round 2 DFT Lite final report

**Release status is `DFT_QUALIFICATION_COMPLETE_OPEN`.** EF1 and MASH11 remain
pre-layout scan candidates for V1.8 GLS. The release gate tracks serial
pattern replay, the 96% stuck-at floor, chain and test-clock integrity,
and open DRC and STA findings. The original 99% coverage target remains
in the scorecard. The scope is academic and portfolio-level DFT.

The [Round 2 release manifest](data/thermo5-v17-dft-lite-release-manifest.json)
records the measured results and SHA-256 inventory. The [Round 1 report](THERMO5_V17_DFT_ATPG_REPORT.md)
and [Round 1 manifest](data/thermo5-v17-dft-release-manifest.json) retain
the initial qualification evidence.

## Baseline verification

The working branch is `dsm_v1.7_asic_dft_atpg` at Round 1 baseline
`5ef2a4d`, descended from V1.6.1 handoff freeze `31022eb`.
The V1.6 original baseline and V1.6.1 audit tags resolve to `75ad944`
and `eaaf129`, respectively. The V1.6 LEC/power, V1.6.1 release and
V1.7 Round 1 manifests match their committed versions. Fresh hashing
matched all 103 records in the Round 1 manifest and all eight promoted
Verilog, DDC, SDC and SVF input records. The inheritance audit also
rechecked 82 frozen V1.5, 227 V1.6.1 final-audit and 29 closure-review
records. The promoted release supplies four Formality passes, ten
functional PrimeTime reports and corrected PrimePower results.

## VCS pattern replay

The original eight serial patterns and expected values were kept fixed.
The TestMAX sample uses the same netlist and standard-cell model hashes
as independent VCS. The optimized sample differs only in STIL metadata.
Its converted VCS data differs only in the date and source pathname,
so the original-pattern replay also covers the optimized sample.

| Independent shift-only probe | EF1 | MASH11 |
| --- | ---: | ---: |
| Known scan-tail comparisons at zero delay | 189,940 | 123,987 |
| Mismatches after SPF polarity correction | 0 | 0 |
| Inverting chains | 4–8, 10 | 24, 29 |

The first version of the shift-only checker treated every chain as
noninverting. Rescoring the original VCS waveforms with the SPF's
`ScanInversion` removed all apparent shift failures. The committed
probe uses that polarity in its scoreboard. This probe uses an
independent pseudorandom scan drive and performs no capture operations.

The native replay mismatch occurs on the first 40 ns comparison,
before the capture pulse. At the original failure timestamps
(388,640 ns EF1; 375,040 ns MASH11), the zero-delay `+nospecify`
waveforms match all 161 EF1 and 286 MASH11 previously failing outputs.
The clocks are low, `scan_enable` is low, both test overrides are
high, and all three external resets are inactive. The same outputs
match in a separate diagnostic with a synthetic 1 ps scan-state
propagation delay and specify timing suppressed.

**Disposition.** The unannotated VCS replay is sensitive to the
library's specify module-path behavior. A MASH11 control run with
`+notimingcheck` retained the 286 original mismatches at the first
comparison. The same first comparison has zero mismatches with
`+nospecify`, which also suppresses specify module-path handling.
The replay retains the original pattern strobes, clocks, comparisons,
and cell model. The synthetic delay is a diagnostic profile only.

| VCS zero-delay replay using the original cell model and `+nospecify` | Patterns completed | Mismatches |
| --- | ---: | ---: |
| EF1 selected scan netlist | 8 / 8 | 0 |
| MASH11 selected sized scan netlist | 8 / 8 | 0 |
| MASH11 Round 1 control | 8 / 8 | 0 |

All runs completed the final serial unload. The selected replay
waveforms confirmed active ICG bypass and reset override, inactive
external resets, and the appropriate scan enable at each clock edge.
The archived VCS waveforms and tool logs are indexed by SKU in the
release manifest. V1.8 timing-aware GLS requires the matching
implementation SDF.

## Stuck-at ATPG coverage

TestMAX V-2023.12-SP5 ran one optimization per SKU on the released
scan netlist. The single change was an increase in the basic ATPG abort
limit from 10 to 50. Native protocol transformation, tester controls,
fault model, network, and `add_faults -all` were held fixed. The same
uncollapsed fault populations reconcile by class.

| Uncollapsed class or metric | EF1 Round 1 | EF1 Round 2 | MASH11 Round 1 | MASH11 Round 2 |
| --- | ---: | ---: | ---: | ---: |
| Detected (DT) | 4,989,986 | 4,990,359 | 3,665,121 | 3,665,511 |
| Undetectable (UD) | 2,430 | 2,630 | 2,438 | 2,638 |
| ATPG untestable (AU) | 180,575 | 180,575 | 101,611 | 101,611 |
| Not detected (ND) | 2,061 | 1,488 | 2,162 | 1,572 |
| Total | 5,175,052 | 5,175,052 | 3,771,332 | 3,771,332 |
| Test coverage | 96.47% | **96.48%** | 97.25% | **97.26%** |
| Internal patterns | 10,048 | 10,100 | 7,667 | 7,736 |
| Internal sequential replay | 8 / 8 | 8 / 8 | 8 / 8 | 8 / 8 |

Possible detects and excluded faults are zero in the TestMAX summaries.
The increase recovered 373 EF1 and 390 MASH11 detections. Each run
also classified 200 further faults as undetectable. The dominant AU
population stayed fixed. Sampled AU faults include fixed external
reset inputs and inactive scan cell clear pins. ND samples include
unobserved pins in interpolation arithmetic; these are samples
and do not classify the entire ND population. The test protocol
fixes the three external resets high in capture and holds
`test_reset_disable` high in both test modes. The fault list retains
the effects of those constraints. Coverage clears 96% by 0.48 and
1.26 percentage points, respectively. Gaps to the original 99% target
are 2.52 and 1.74 percentage points. Both remain below 98%.

MASH11 control and ECO fault simulation replayed the same 7,736
frozen full STIL patterns against 3,771,332 faults. Each detected
3,665,511 faults and reported 97.21% with the external-pattern
fault classification. That metric uses 576 UD faults. The original
ATPG report classified 2,638 as UD and published 97.26%. The two
external runs had identical classes and both passed all eight
representative patterns in TestMAX sequential simulation. This
requalifies the frozen tester data after sizing.

## Post-DFT DRC disposition

TestMAX traced all 48 EF1 and 32 MASH11 chains again. The DC cell
lists agree in exact order with each SKU's original and optimized
serial STIL, covering 182,732 and 115,821 scan cells, respectively.
All chains use one positive-edge root, and the DC inventory reports
zero lockup links. The three tester clocks use a 45–55 ns pulse in
a 100 ns cycle. The ICG bypass reaches 5,596 EF1 and 3,635 MASH11
test enables from `test_se`. AutoFix gates two derived
set/reset controls per SKU. D2/D3 appear in the input DRC and
are absent from the native post-DFT report. The test-mode control values are
`test_se=1`, `test_reset_disable=1` and
`scan_enable=1` in shift, with `scan_enable=0` in capture.

| Native DC rule | EF1 | MASH11 | Root cause and disposition |
| --- | ---: | ---: | --- |
| C17 | 1 | 1 | The external `core_aresetn` participates in the combinational RF mute/payload path through the top-level output logic. Open. |
| C18 | 1 | 1 | Test DRC observes `rf_payload` reached by both that reset-as-clock path and newly captured state. Open. |
| C26 | 809 | 809 | All affected CP/D points are in `g_product_u_core/u_frontend/u_frame_gain`. The external reset reaches the frame-gain data cone, while the cells capture on `core_clk`. Open. |
| Total | 811 | 811 | Native findings retained. |

TestMAX completed the tester-protocol DRC and again reported 809 C26
warnings per SKU. Its build warnings separately include B7, B8, B9,
B10 and N20. External resets are constrained inactive during capture.
The raw clock-as-data observations are retained without waivers.

## Post-DFT STA summary

PrimeTime V-2023.12-SP2 used pre-layout ideal clock networks,
zero wire area, slow `ssg0p81vm40c` and fast `ffg0p99vm40c`
libraries with early/late factors 0.95/1.05. Functional timing retains
the inherited asynchronous groups. Shift uses tester drive at 0 ns,
the 45 ns positive edge, and the 90 ns scan-out strobe. Capture
uses the 40 ns comparison before the 45 ns pulse. Functional I/O
in capture and scan I/O in shift receive tester timing. Shift
intentionally leaves 307 functional endpoints without output delay.
It also leaves the functional `rf_link_ready` input without tester
arrival timing. Functional pin load still applies during shift.

| Mode | EF1 worst setup / hold (ns) | MASH11 worst setup / hold (ns) | EF1 violation rows slow / fast | MASH11 violation rows slow / fast |
| --- | ---: | ---: | ---: | ---: |
| Functional, selected scan candidates | +0.001548 / +0.030321 | +0.009308 / +0.030321 | 22 / 21 | 42 / 21 |
| Shift, refreshed | +44.793610 / +0.044933 | +44.760021 / +0.044933 | 0 / 0 | 0 / 0 |
| Capture, selected scan candidates | +39.693203 / +0.077993 | +39.693203 / +0.077993 | 0 / 0 | 0 / 0 |

Round 1 shift electrical checks saw two unloaded outputs per SKU and
corner, `rf_payload` and `s_axil_rresp[1]`. Round 2 applies the
existing nominal 0.015 pF output load to functional outputs as well as
dedicated scan outputs. The four refreshed shift analyses have zero
reported violation rows. Their timing constraints still compare only
scan outputs.

The Round 1 MASH11 setup path launched from DPD lane 11
`q_s6_reg_0__1_` and reached `q_gr_s7_reg_0__63_` and
`q_gr_s7_reg_0__62_`. The ECO replaced the shared early inverter
`U11634` from `INVD0BWP7T40P140` to `INVD1BWP7T40P140`.
The in-memory trial measured +9.315 ps. A fresh PrimeTime analysis
of the exported sized candidate measured **+9.308 ps** setup and
**+107.915 ps** hold at the slow functional corner. All six ECO
mode/corner runs have positive setup and hold. Test-mode electrical
checks have zero violation rows. The functional reports retain
only the prior FIFO electrical findings. No setup exception was applied.

## Area overhead and functional equivalence

| SKU | Promoted V1.6.1 cell area (µm²) | Scan cell area (µm²) | Increase (µm²) | Overhead |
| --- | ---: | ---: | ---: | ---: |
| EF1 | 669,256.21 | 755,571.57 | 86,315.36 | 12.90% |
| MASH11 | 467,352.79 | 520,882.06 | 53,529.27 | 11.45% |

EF1 uses the Round 1 functional Formality proof with 188,635 passing
compare points. Fresh MASH11 functional Formality passed all
119,763 compare points, including 307 functional outputs. Design
Compiler regenerated the sized DDC and scan reports. An ordered
cell comparison matched all 115,821 scan cells, the native SPF was
byte-identical, and the structurally compared Verilog exports matched
across all 3,709 modules. The fresh DC MASH11 cell area is
520,882.056227 µm², the same area recorded by the Round 1 DC report.

## Open issue register

| ID | Scope | Open condition and evidence needed |
| --- | --- | --- |
| DFT-02 | EF1, MASH11 | C17/C18/C26 native findings. Correlate reset-as-data behavior with tester reset delivery and capture semantics before disposition. |
| DFT-04 | EF1, MASH11 | Functional FIFO max-capacitance/max-transition findings remain under pre-layout loading. |
| DFT-05 | EF1, MASH11 | The 99% ATPG target and 98% preference remain unmet. The agreed 96% floor is met. |
| GLS-01 | EF1, MASH11 | Real timing back-annotation, parent Mailbox held-data timing, common-epoch reset, mapped CDC/RDC and extracted physical checks remain in the downstream ledger. |
| GLS-02 | MASH11 | Pipelined MASH11 URG, FPV, CDC/RDC, XSim and FPGA OOC refresh remain pending. |

## V1.8 GLS handoff

See the [handoff instructions](THERMO5_V18_GLS_HANDOFF.md), including
the portable package inventory and control settings. The Round 2 package
selects the Round 1 EF1 scan netlist and sized MASH11 scan netlist,
with refreshed mode SDCs and both representative STIL sets. Its files
are hash-bound for V1.8 candidate investigation. The existing functional
FIFO electrical violations and raw DFT findings keep the formal release
gate open.
