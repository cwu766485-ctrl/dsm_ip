# Thermo5 V1.8 Product Metrics

**Audit entry `c4033e0` (V1.8 DV closure & VPLAN audit at `59b3655`). EF1 and Pipelined MASH11 are the product SKUs.**
The product RTL (`rtl/`) matches `c4033e0` unmodified. Pre-layout ASIC/DFT qualification remains `DFT_QUALIFICATION_COMPLETE_OPEN`, Pre-layout timed SDF GLS passes on both SKUs and corners (V18-SYS-11); the SoC must implement the reference parent reset contract (V18-SYS-07); MASH11 ssg setup slack is +0.009308 ns after the V1.7 ECO (EF1 +0.001548 ns), confirmed by a 2026-12-11 PrimeTime rerun. Current status of every open item: [status reconciliation](../verification/v110-review/STATUS_RECONCILIATION.md).
[Source and configuration binding](PRODUCT_BASELINE.json)
[Machine-readable metrics](PRODUCT_METRICS.json)
[Evidence and SHA-256 manifest](EVIDENCE_MANIFEST.json)
[Matched benchmark and verification completeness](V18_SPECIAL_A_B.md)

## V1.8 100% Approved Coverage Closure & VPLAN Traceability Audit (2026-12-08)

- **Approved Adjusted Coverage (`urg -full64 -excl_strict`, 0 errors/warnings)**: **100.00%** Code (Line/Cond/Branch/Toggle/FSM) & Group across all 4 product configurations (`ef1/parallel`, `ef1/axi_lite`, `mash11/parallel`, `mash11/axi_lite`).
- **Raw Coverage Retained**: `400/420 (95.24%)` functional bins and `192/210 (91.43%)` cross bins; `10,829` code exclusions and `38` functional/cross scoped waivers (`F001–F038`) approved by Project Owner (`2026-12-08 09:12 SGT`).
- **Hierarchical VPLAN & Traceability Audit**: `12/12` high-level requirements, `36` fine-grained features, and `46` deduplicated applicable testpoints (`20 Block`, `14 Subsystem`, `12 IP/System`, `100.0%` checker-linked): `13 PROVEN`, `30 PASS`, `3 APPROVED_WAIVER`, `0 OPEN`. Reconciled `108/108` historical Excel items (`94` in-scope mapped, `14` `N/A`) and `41/41` product VPs.
- **Retained Obligations**: (1) SoC parent common-reset assertion check (`F012/F038`); (2) SW `RUN_ACTIVE`-before-`STOP` / `idle`-before-`RUN` driver contract (`F005–F010/F024–F029`, BMC depth-555 formal boundary).
[V1.8 Coverage Closure Report](v18-cov100-closure/REPORT.md) · [Completeness Audit](../verification/v18-audit/COMPLETENESS_AUDIT.md)

## Historical Pre-Approval Functional Coverage Checkpoint (2026-12-07)

> Superseded by the 2026-12-08 approved closure above. "Approved exclusions
> are zero" describes this checkpoint only.

The post-consolidation review reports 400/420 raw functional bins and
192/210 raw cross bins across the four product configurations. The 38
remaining entries retain individual dispositions. Actual approvals
are zero. The frozen metrics below retain their original scope.
[Functional coverage review](V18_FUNCTIONAL_COVERAGE_CLOSURE.md)
[Current Restart STATUS and empty-storage proof](v18-restart-epoch/REPORT.md)
[Parent-reset boundary and waiver review](v18-final-formal/FINAL_DUAL_SKU_COVERAGE_REPORT.md)
[Latest native code coverage and 100% closure attempt](v18-last-mile/REPORT.md)

## Final DV portfolio freeze

EF1 and Pipelined MASH11 passed 60/60 directed DPD gap tests each.
The independent arithmetic cross is 60/60 and the COMMIT × Boundary ×
Stall cross is 2/2 per AXI-Lite SKU. Each SKU gained 3,425 raw
Toggle hits in its AXI-Lite population. Raw coverage denominators
remain intact and approved exclusions are zero.

Both SKU Formal models reached a real nonempty FIFO → STOP →
drained STATUS → accepted RUN witness at depth 108. The end-to-end
unbounded proof remains open. The parent common-reset contract
is specified at the ASIC boundary and the production SoC reset
tree is outside the delivered RTL.
[Final DV evidence and independent waiver review](V18_FINAL_DV_CLOSURE.md)
[Current raw coverage matrix](COVERAGE_FINAL_MATRIX.csv)

## Prior DV Portfolio Candidate

> Superseded. Kept as history; "Approved exclusions are zero" and the open
> items below describe this candidate only.

The base VCS regression is 39/39 per SKU. The prior Gate 3 campaign is
100/100 per SKU, and the new multistage software lifecycle campaign is
24/24 per SKU. Each stateful campaign applied 192 configurations and
compared 6,078,464 output bits with zero mismatches. The raw AXI-Lite
merge hit 600 additional Toggle items per SKU. EF1 Parallel is
52/52 functional and 26/26 cross bins. MASH11 Parallel is 60/66
functional and 30/31 cross bins, with the remaining legacy encoder
bins pending review. Approved exclusions are zero.

The candidate closes the scoped common-reset mailbox invariant and
MASH11 live alignment transition proof. The unbounded restart proof,
parent CDC/RDC and remaining coverage review are open.
[DV Portfolio Candidate](V18_DV_PORTFOLIO_CANDIDATE.md)
[Latest raw coverage](COVERAGE_FINAL_MATRIX.csv)

## Earlier verification checkpoints

The 39-case base regression and completed Gate 3 campaign are
recorded with native log digests and frozen SKU identities.
[Base and Gate 3 populations](V18_FINAL_DV.md)
[Historical lifecycle coverage report](V18_COVERAGE_FOLLOWUP.md)

## Historical initial V1.8 RTL refresh snapshot

VCS V-2023.12-SP1, UVM 1.1d and URG V-2023.12-SP1 ran the two SKUs
independently. Each SKU ran 21 positive cases and two negative cases. All positive
cases and each AXI-Lite negative case met the acceptance checks. Each
parallel-config negative case raised an additional interpolator assertion
and is recorded as FAIL. AXI-Lite and parallel configuration are separate
elaborations with separate raw coverage databases. The passing bit-true
cases compared all four output planes against the configuration-specific
Python oracle. A 1,232-word seeded stream passed in both SKUs.

| Measurement | EF1 | Pipelined MASH11 |
| --- | ---: | ---: |
| UVM accepted / total | 22/23 | 22/23 |
| Parallel-config VDBs merged | 8 | 8 |
| AXI-Lite VDBs merged | 14 | 14 |
| ASIC RTL with ideal serializer | 112 and 1,232 words | 112 and 1,232 words |
| Long ASIC RTL stream checked per lane | 78,848 serialized bits | 78,848 serialized bits |
| SpyGlass Lint errors / warnings | 0 / 105 | 0 / 115 |
| SpyGlass CDC errors / warnings | 0 / 17 | 0 / 17 |
| SpyGlass RDC errors / warnings | 10,364 / 4 | 10,492 / 4 |
| Scoped Formal assertion results | Shared one-tap DPD 33/33 proven, 3/3 covers | MASH adapter 11/12 proven, 4/4 covers. Encoder 64/64 proven, 1/1 cover. |

The 1,232-word ASIC RTL test uses a one-symbol 256-QAM OFDM stimulus
and the modeled serializer. The continuous boundary checks for a sticky
stream fault on a mid-stream gap and the test fails on an unexpected fault.
It also compares the parallel words and serial bits with the oracle. This
evidence applies to the tested stimulus, ready behavior and clock rates.
[Case, source, tool and oracle evidence](PRODUCT_METRICS.json)
[ASIC smoke test](../../integration/tests/tb_thermo5_asic_tx_top.sv)

### Raw code and functional coverage

| SKU and control mode | Line | Branch | Condition | Toggle | FSM | URG group score |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| EF1 AXI-Lite | 2730/2886 | 455/536 | 587/677 | 90336/96554 | 35/35 | 94.81% |
| EF1 parallel | 2496/2651 | 355/432 | 439/540 | 84678/90334 | 35/35 | 96.85% |
| MASH11 AXI-Lite | 2703/2862 | 480/565 | 593/712 | 90956/97152 | 41/42 | 93.33% |
| MASH11 parallel | 2469/2627 | 380/461 | 479/575 | 85294/90932 | 41/42 | 93.27% |

The initial four populations used zero approved waivers.
Approved-adjusted fields are empty. Group scores are URG's scores for
the elaborated covergroups. Exact mandatory cross counts are listed
separately in the matrix. See the audit for the remaining crosses and
the legacy MASH startup-bin disposition.
[Historical scope and artifacts](PRODUCT_EVIDENCE_AUDIT.md#coverage-and-formal)

## Design rates and DSP evidence

The interface targets 218.75 MHz core/RF parallel, 125 MHz ingress and
100 MHz AXI-Lite. At the design rate, 32 complex samples per word yield
7.0 Gcomplex samples/s. The four 64-bit planes correspond to 14 Gb/s
serialized per lane, conditional on continuous service. These are
interface design rates. Measured Fmax, physical RF bandwidth and ACLR
are unverified. The smoke test uses a 250 MHz nominal OFDM stimulus with
584 active bins spanning 249.512 MHz by the generator’s definition. The matched RTL smoke recorded first-word latency of 246.286 ns for EF1
and 264.571 ns for MASH11. The latency distribution across traffic
patterns remains pending. The MASH adapter's
seven-cycle value describes the no-stall bypass design point and excludes
front-end assembly, configuration, DPD, RF boundary and serializer.
[Digital/RF interface](../interface/THERMO5_DIGITAL_RF_INTERFACE_SPEC.md)
[Adapter RTL](../../rtl/datapath/dsm/mash11/tid32_mash11_weighted_pa_tx.sv)

The current four-seed, 224,256-bit ideal benchmark measured 3.267% EVM,
29.718 dB SNDR and 697 bit errors for EF1. Pipelined MASH11 measured
2.491% EVM, 32.072 dB SNDR and 41 bit errors. The specialized report
includes lower/upper adjacent leakage, plus EF1 STEP sensitivity.
[Matched DSP benchmark](V18_SPECIAL_A_B.md#a-ef1-versus-pipelined-mash11)

The Round 7 four-symbol ideal digital-RF experiment used 256-QAM OFDM,
seed 281001, and 0.09 target RMS input drive. EF1 measured 2.521% EVM,
31.97 dB SNDR and 6/2,336 symbol errors. Pipelined MASH11 measured
1.025% EVM, 39.78 dB SNDR and 0/2,336 errors. Retain these results
as historical digital-model observations. The separate historical
ZU15EG OOC result is a routed FPGA implementation under its modeled
constraints. Physical PA/DPA performance, board measurements and
measured ASIC frequency have no supporting evidence here.
[Round 7 experiment](../asic/THERMO5_V15_ROUND7_DUAL_SKU_CLOSURE_REPORT.md)
[Scope reconciliation](METRIC_RECONCILIATION.csv)

## Frozen pre-layout ASIC evidence

| Metric | EF1 | Pipelined MASH11 |
| --- | --- | --- |
| Selected netlist | Round 1 Post-DFT | Sized Post-DFT |
| Cell area, Pre-CG → Post-CG → Post-DFT (µm²) | 769,293.63 → 669,256.21 → 755,571.57 | 539,219.13 → 467,352.79 → 520,882.06 |
| Final setup WNS, slow / fast (ns) | +0.001548 / +2.340667 | +0.009308 / +2.362145 |
| Final worst hold WNS (ns) | +0.030321 | +0.030321 |
| Scan area increment vs Post-CG | 12.90% | 11.45% |
| TT idle total power Pre-CG → Post-CG (mW) | 131.6 → 26.3 | 82.5 → 22.4 |
| TT full-load power Pre-CG → Post-CG (mW) | 204.9 → 214.3 | 135.2 → 138.0 |
| Selected netlist zero-delay GLS | 4/4, 0 mismatches | 4/4, 0 mismatches |
| Promoted CG → selected netlist LEC | 188,635 passing points | 119,763 passing points |
| Stuck-at | 96.48% original ATPG | 97.26% original ATPG, 97.21% sized replay |

These figures are inherited from their respective DC, PrimeTime,
PrimePower, Formality, TestMAX and VCS stages. Pre-layout timed GLS
passed on 2026-12-11 (V18-SYS-11). Final Post-DFT power, direct
RTL-to-final LEC, Post-P&R timed GLS, electrical FIFO closure and physical
signoff remain open. See the stage report for all 12 STA rows and
typical-corner dynamic/leakage power.
[Frozen PPA comparison](../../asic/release/signoff_summary/THERMO5_V18_FINAL_PPA.md)
[ASIC stage and corner evidence](../../asic/release/signoff_summary/THERMO5_V18_ASIC_FLOW_SUMMARY.md)
[R0 artifact manifest](../../asic/release/manifest/BASELINE_ARTIFACT_MANIFEST.json)

## Experimental EF2

Round 23 is historical evidence scoped to the experimental EF2
configuration. The owner approved 258 waivers for that scope. Raw
Condition is 626/677 and approved-adjusted Condition is 626/626.
The C3 proof establishes observational irrelevance of a reachable bin.
[Approval, disposition and proof recovery](ef2-round23/README.md)
