# Execution frontier

## Repository state (2026-12-09)

- V1.8 signoff branch: `dsm_v1.8_dv_consolidation`, consolidated from
  `dsm_v1.8_asic_gls_final_release` and `refactor/thermo5-v1.8_dv_consolidation`
  by fast-forward. Use it for review and portfolio walkthroughs.
- V1.9 (`dsm_v1.9_sw_driver_dv`, 2026-12-09): follow-up steps 1–6 complete
  and tagged `thermo5-v1.9-sw-driver`. 108/108 VCS runs, V1.9 covergroups
  100%, host quality gate PASS, testpoint check 0 errors, V1.8 stateful 4/4
  and `make v15-infrastructure` 50/50. Root cause confirmed: early source
  gaps after a drained restart latch `core_underflow`; the earlier
  attribution to the RUN toggle was corrected.
  [Report](../../verification/v19-sw/REPORT.md)
- Decided (2026-12-09): V1.9 stays a separate branch and is not merged into
  `dsm_v1.8_dv_consolidation`. No RTL guard for RUN during DRAINING: the
  frozen RTL stays unchanged and the driver enforces the contract. Any RTL
  fix needs explicit approval and its own branch.
- V1.9 DV refactor (`dsm_v1.9_dv_refactor`, 2026-12-10): Phases 0, A,
  B, C (formal moved to `verification/formal`), D1/D3 and E (`dv-*` Make
  targets) are done. At `23ea526` all eleven gates pass against `13df631`,
  including strict URG with the approved exclusions, GLS on both SKUs,
  checker mutation and representative formal reruns. The fault-detection
  runner was fixed (stale mutant paths). Open: owner decision on D4 agent
  renames (files have uncommitted owner edits) and on the
  `thermo5-v1.9-dv-refactor` tag. [Plan](v19-dv-refactor-plan.md)
- Next action: close the three OPEN V1.8 gates (`V18-SYS-06`, `V18-SYS-07`,
  `V18-SYS-11`) or record their dispositions. Optional V1.9 follow-ups:
  bound the minimum gap-free window after a restart, and run the driver on a
  CPU model.

## Current execution state — V1.8 Verification Plan & Requirement Traceability Audit (2026-12-08)

- **SPEC & Hierarchical VPLAN Rebuilt**: Updated [SPEC.md](../../SPEC.md), [thermo5-tx-system-verification-spec.md](../../verification/thermo5-tx-system-verification-spec.md), [VPLAN.md](../../VPLAN.md), [PRODUCT_METRICS.md](../../evidence/PRODUCT_METRICS.md), and [RESUME_VERIFICATION.md](../../evidence/RESUME_VERIFICATION.md) to reflect frozen V1.8 **EF1** (`DSM_ARCH=1`) and **Pipelined MASH11** (`DSM_ARCH=3`) RTL (`c4033e0` / `59b3655`).
- **Programmatic Traceability & Completeness Audit (`audit_v18_vplan_traceability.py --check`, 0 errors)**:
  - `12/12` high-level requirements (`REQ-01..REQ-12`) and `36` fine-grained features (`FEAT-01..FEAT-36`) mapped across **46 deduplicated testpoints** (`20 Block`, `14 Subsystem`, `12 IP/System`; `100.0%` checker-linked): **`13 PROVEN`, `27 PASS`, `3 APPROVED_WAIVER`, `3 OPEN`**.
  - Reconciled **108/108** historical Excel testpoints (`94 IN_SCOPE_MAPPED`, `14 OUT_OF_SCOPE_NA`) and **41/41** product verification points in [THREE_WAY_PLAN_MAPPING.csv](../../verification/v18-audit/THREE_WAY_PLAN_MAPPING.csv).
  - Remaining `3 OPEN` gates are genuine SoC/backend signoffs: `V18-SYS-06` (SpyGlass Lint/CDC warnings), `V18-SYS-07` (SoC parent common-reset & RDC), and `V18-SYS-11` (Timed SDF GLS).
- **Evidence**: [Completeness Audit](../../verification/v18-audit/COMPLETENESS_AUDIT.md) · [Detailed Testpoint Matrix](../../verification/v18-audit/DETAILED_TESTPOINT_MATRIX.csv)

## Previous execution state — V1.8 100% Approved Coverage Closure (2026-12-08)

- **Code & Functional Coverage (100.00% Approved Adjusted)**: Project Owner approved Plan A scoped waivers (`2026-12-08 09:12 SGT`) covering all `10,829` remaining code bins (`10,780` formal/static + `49` scoped O1–O6, plus `11` newly `HIT`, `0` `OPEN`) and all `38` functional/cross bins (`F001–F038` `APPROVED_SCOPED_WAIVER`).
- **URG Strict Verification**: All 4 configurations (`ef1/parallel`, `ef1/axi_lite`, `mash11/parallel`, `mash11/axi_lite`) passed `urg -full64 -excl_strict` against `approved_el/*_approved.el` with `rc=0`, `0` warnings, `0` errors, and **100.00%** across Line, Cond, Branch, Toggle, FSM States/Transitions, and Group. Golden RTL (`rtl/`) remains untouched.
- **Retained Obligations**: (1) SoC parent integration check for `s_axil_aresetn`/`s_axis_aresetn`/`core_aresetn` common-reset assertion (`F012`/`F038`); (2) SW driver contract (`STATUS.RUN_ACTIVE==1` before `STOP`, poll `idle STATUS` before `RUN`) with documented BMC depth-555 formal boundary on `a_idle_has_stopped_ingress` (`F005–F010`, `F024–F029`).
- **Evidence**: [V1.8 Closure Report](../../evidence/v18-cov100-closure/REPORT.md)

## Previous execution state — V1.8 Restart STATUS freshness (2026-12-07)

Both SKUs prove that idle STATUS captures the current STOP's drain
stamp and that the software-controlled RUN request remains low through
the stopped interval. The conservative proof keeps the live CSR path
and allows any native drain timing on the pinned digital clock grid.
The quiescent-storage induction step is proven for both SKUs at
AXI-Lite sampling edges. The base case at the idle response and the
unconditional idle-to-accepted-RUN guarantee remain open. Eight
concrete dual-SKU replays exercised the empty hold window and passed
bit-true recovery.

[Epoch proof and replay evidence](../../evidence/v18-restart-epoch/REPORT.md)

## Previous execution state — V1.8 100% coverage attempt (2026-12-07)

The signed-gain campaign passed 48 cases and added 144 native Toggle
hits. The code ledger has 10,840 raw misses, of which 10,340 have
scoped technical recommendations and 500 require further evidence.
No exclusions are approved. Functional/Cross are 400/420 and 192/210.
The new Restart bridge proved four helpers in each SKU. The drain-
to-STATUS pointer age and the accepted RUN endpoint remain open.
Parent common reset still needs the actual SoC implementation.

[Latest closure attempt and native evidence](../../evidence/v18-last-mile/REPORT.md)

## Previous execution state — V1.8 targeted coverage closure (2026-12-07)

The new legal coverage union adds 2,508 code hits and native FSM
state and transition coverage is complete in all four scopes. The code
ledger holds 10,984 raw misses, with 9,208 scoped technical waiver
recommendations and 1,776 items requiring further evidence. The
independent approval count is zero. Product raw Functional/Cross
remain 400/420 and 192/210. The Restart endpoint and parent reset
evidence remain the proof gates for 14 of those missing bins.

[Targeted closure results and bin ledger](../../evidence/v18-targeted-closure/REPORT.md)

## Previous execution state — V1.8 final formal coverage review (2026-12-07)

The read-empty endpoint at accepted RUN is inconclusive at depth 164
for EF1 and 156 for MASH11 after four independently proved helpers
were promoted in each conservative free-feedback job. Both concrete
depth-108 nonempty STOP-to-RUN witnesses passed the UVM replay. The
next proof obligations are write pointer convergence at drain,
freshness of synchronized idle STATUS and preservation to RUN.

Actual parent reset implementation and signed waiver decisions
remain open. Raw coverage is 400/420 functional and 192/210 cross
with 12 Restart bins, two parent-dependent bins and 24 technical
recommendations awaiting disposition. Actual approvals are zero.

[Formal coverage status and evidence](../../evidence/v18-final-formal/FINAL_DUAL_SKU_COVERAGE_REPORT.md)

## Previous execution state — V1.8 product functional-bin review (2026-12-07)

The refreshed four-scope URG evidence has 400/420 functional and 192/210
cross bins. The bin ledger records 24 ready for independent review, 12
awaiting the Restart occupancy proof and two awaiting the parent reset
implementation. Actual approvals are zero. The legality-aware log audit
found zero unexpected diagnostics in 1,412 legal RTL executions and
separately accepted 76 expected diagnostic cases.

[Final functional coverage review](../../evidence/V18_FUNCTIONAL_COVERAGE_CLOSURE.md)

## Previous execution state — V1.8 DV consolidation (2026-12-07)

The independent consolidation branch is based on the frozen DV tag.
The layout and shared test implementation preserve 53 registered UVM
test names. The 78-case base compares equal at the native bin level.
The new five-family campaign accepted 936 legal cases and 64 expected
underflow controls. The expanded raw coverage and waiver review have
their own evidence index. The published DV/ASIC tags and engineering
open items still apply.

[Consolidation audit](../../verification/THERMO5_V18_DV_CONSOLIDATION.md)

## Previous execution state — V1.8 final DV portfolio freeze (2026-12-07)

The independent review pack classifies all 540 candidate rows. The
DPD arithmetic and COMMIT/stall crosses reached 60/60 and 2/2 for both
AXI-Lite products. Both Restart Formal witnesses reached real nonempty
FIFO, STOP, idle STATUS and accepted RUN. Endpoint proofs remain
inconclusive. Parent CDC/RDC and independent approvals remain open.
The portfolio evidence is frozen with the engineering status open.

[Final DV evidence](../../evidence/V18_FINAL_DV_CLOSURE.md)

## Previous execution state — V1.8 DV Portfolio Candidate (2026-12-07)

Both SKUs passed 24/24 multistage stateful seeds, five targeted legal
cases and a separately classified expected negative frame case.
Raw AXI-Lite Toggle coverage gained 600 items per SKU. The common
assertion/local synchronized release mailbox proof is non-vacuous.
The live MASH11 alignment transition proof and instance audit are
ready for independent review. Approved exclusions remain zero.
The unbounded restart and parent CDC/RDC gates remain open.

[Candidate and remaining gates](../../evidence/V18_DV_PORTFOLIO_CANDIDATE.md)

## Previous execution state — V1.8 final DV closure (2026-12-06)

Both Parallel builds hit all six reset/FIFO phase crosses. A legal
block-level COMMIT plus independent AXI-Lite reset now has a Formal
counterexample and VCS replay for pending without synchronized request.
Common-reset applicability and unbounded drained-restart closure remain
open. The VCS restart checker samples the actual accepted RUN write and
observes the FIFO pointers and gearbox. Coverage waivers remain at zero.

Gate 3 passed 100/100 seeds in each SKU, including the 102,400-beat
stress tier. The full campaigns, RAL and checker qualification, directed
arithmetic, and raw URG details are indexed in the final DV report.
The academic freeze and engineering signoff status still apply.

[Verification results and reproduction](../../evidence/V18_FINAL_DV.md)

## Previous execution state — V1.8 lifecycle coverage publication (2026-12-06)

Each SKU passed 37/37 VCS/UVM cases and 32/32 mapped testpoints. New legal
sequences hit all COMMIT/RUN/frame, FIFO/backpressure/reset and STOP/TLAST/
outstanding bins. Mailbox reset hit four legal combinations. Pending plus
ACK is mutually exclusive by a shared block proof. Raw Restart bins still
include nonempty FIFO states outside the checked drained-restart path.
Current approvals remain at zero. ASIC signoff and DFT qualification remain open.

[Latest coverage counters, disposition and reproduction](../../evidence/V18_COVERAGE_FOLLOWUP.md)


## Previous execution state — V1.8 verification closure follow-up (2026-12-06)

EF1 and Pipelined MASH11 passed all 30 current executions and 25
checker-linked testpoints per SKU. The independent frame-start
negative case passes in parallel mode. The previous combined
malformation remains available as a diagnostic. MASH11's 17-credit
capacity now proves unboundedly by composition of two same-source
proofs, giving 12/12 scoped adapter assertions.

All five requested checker fault classes were detected in both
current AXI-Lite builds. Four historical VCS Commit replay controls
produced matching diagnostic/status outcomes and waveforms.
The five added lifecycle crosses have raw open bins. Existing
RDC/CDC, timing and pre-layout signoff gates remain open.

[Latest results and exact remaining cross bins](../../evidence/V18_VERIFICATION_CLOSURE.md)

**Next:** Review legal coverage of remaining reset/mailbox, STOP
and restart combinations. Retain the previous combined malformed-frame
result and the MASH encoder proof for disposition. Parent reset and
the FIFO electrical paths remain open.


## Previous execution state — V1.8 Product Evidence Refresh (2026-12-06)

Golden RTL and SKU configuration match `c4033e0`. Fresh EF1 and
Pipelined MASH11 regressions each accepted 22/23 cases. The parallel
negative stream adds an interpolator assertion after the expected CDC
alignment assertion in both SKUs. AXI-Lite negative recovery passed.
Failed-case VDBs are outside both aggregate reports. Current RTL
and physical signoff gates remain open.

C3 in the experimental EF2 Round 23 campaign is a reachable but
observationally irrelevant condition, included in the original 258
owner-approved waivers. The current MASH encoder proof supports an
independent review of the legacy +2 startup bin. The MASH adapter credit
capacity remains inconclusive to depth 33. Both current SpyGlass runs
report open `Ar_resetcross01` findings under the block reset contract.

[Product Metrics](../../evidence/PRODUCT_METRICS.md)
[Evidence audit and reproduction](../../evidence/PRODUCT_EVIDENCE_AUDIT.md)
[Raw coverage matrix](../../evidence/COVERAGE_FINAL_MATRIX.csv)

**Next:** Split the combined parallel malformed-frame stimuli, map open
reset/restart and MASH coverage bins to legal tests or reviewed proofs, and
review parent reset sequencing and the functional FIFO electrical paths.
The academic freeze remains in force and DFT qualification remains open.

Matched EF1/MASH11 communication modeling and VCS first-word latency
now have independent results. The four-seed current benchmark
reproduces the historical EF1 ablation row. The Round 7 same-stimulus
recheck differs under the current receiver. The audited regression
has 21 mapped testpoints, of which 20 pass per SKU.
[Benchmark and verification completeness](../../evidence/V18_SPECIAL_A_B.md)


## Previous execution state — V1.8 R0 baseline audit (2026-12-05)

R0 is complete with open downstream gates. Reviewed the exact EF1 Round 1
and sized MASH11 Post-DFT netlists. The baseline audit matched 604 path/hash
references and 23 handoff files. V1.7 functional LEC is chained through
the promoted clock-gated mapping. A direct RTL-to-final proof remains
R4 work. PrimeTime exported four Pre-layout SDF candidates from the
selected netlists and corner SDCs. VCS annotation and Min/Max timing GLS
remain open. The academic release and DFT qualification status are
preserved.

[Frontend signoff matrix](../../../asic/release/signoff_summary/FRONTEND_SIGNOFF_MATRIX.md),
[open issue register](../../../asic/release/known_issues/OPEN_ISSUES_REGISTER.csv),
and [artifact manifest](../../../asic/release/manifest/BASELINE_ARTIFACT_MANIFEST.json).
Local raw evidence is under `runs/v18_r0_baseline.1TnnZu/`.

The GitHub cleanup retained six branches and archived four historical
architectures at their original tips. The V1.2 branch now includes the
Round 12b review document. The V1.8 release index records the milestone
and archive tags. R1 continues on the existing V1.8 product baseline.

**Next:** R1 P0 trace the Generic AFIFO Gray-pointer and common-reset
crossings on exact product inputs, then close applicable findings. R2 P0
audit the shared functional FIFO reset driver and full constraint
coverage. Preserve the frozen pair until a revised implementation has
its own bound evidence.

## Previous milestone — V1.8 ASIC repository layout (2026-12-05)

The working branch organizes ASIC flows under `asic/synthesis/`,
`asic/sta/`, `asic/lec/`, `asic/power/`, `asic/dft/` and `asic/gls/`.
The release index is `asic/release/README.md`. The frozen
`thermo5-v1.8-academic` tag and its local archive retain the original
release evidence. Compatibility paths are recorded in the
[physical migration map](physical-migration-map.json).

The post-move VCS regression passed four zero-delay cases per SKU
with the same vectors, netlist hashes and result counters as the frozen
release. The inherited audit matched 604 hash references and 23 handoff
files. Infrastructure passed 49 tests. The next release-integration
decision remains acceptance of the academic scope. Timing GLS is waiting
for matched SDF. Migration evidence is under `runs/v18_layout.LzaxEv/`.

## Frozen execution state — Thermo5 V1.8 Academic/Portfolio freeze (2026-12-05)

V1.8 uses commit `19deda4` as the baseline. EF1 is the Round 1 Post-DFT
candidate and MASH11 is the sized Post-DFT candidate. The audit matched
604 inherited path/hash references, 23 package files and the standard-cell
model. VCS zero-delay UVM passed 4/4 cases per SKU with zero oracle
mismatches. The prior eight independent serial patterns per SKU remain
separate V1.7 evidence. Max/Min timing GLS remains open pending matched
SDF. DFT maintains `DFT_QUALIFICATION_COMPLETE_OPEN`.

The [release manifest](../../../asic/release/manifest/thermo5-v18-release-manifest.json),
[GLS report](../../../asic/release/signoff_summary/THERMO5_V18_DUAL_SKU_GLS_FINAL_REPORT.md) and
[open issue register](../../../asic/release/known_issues/THERMO5_V18_OPEN_ISSUE_REGISTER.md)
define the academic freeze. The next integration decision is acceptance
of the academic release scope. Formal release still requires DFT DRC,
FIFO electrical, parent timing/CDC/RDC, pipelined MASH11 evidence, timing
GLS and physical closure.

## Previous execution state — Thermo5 V1.7 DFT Lite Round 2 (2026-12-05)

**Release status is `DFT_QUALIFICATION_COMPLETE_OPEN`.** Both selected
Post-DFT candidates passed eight independent zero-delay VCS serial
patterns with zero mismatches. The VCS profile uses the original
standard-cell model and `+nospecify` without SDF. Scan-only VCS checked
189,940 EF1 and 123,987 MASH11 tail samples with zero mismatches after
applying protocol scan inversion.

EF1 retains the Round 1 scan implementation. MASH11 selects the DPD
lane 11 inverter resize. The exported candidate passed 119,763
functional Formality points, all six setup/hold timing checks, exact
scan ordering, and frozen-pattern TestMAX requalification. Slow
functional setup is +9.308 ps. Both MASH11 external fault-simulation
runs detected 3,665,511 faults. The original ATPG metrics remain
96.48% EF1 and 97.26% MASH11.

The [Round 2 manifest](../../asic/data/thermo5-v17-dft-lite-release-manifest.json)
and [final report](../../asic/THERMO5_V17_DFT_LITE_FINAL_REPORT.md) bind
the selected netlists and [V1.8 handoff](../../asic/THERMO5_V18_GLS_HANDOFF.md).
Raw DRC warnings, functional FIFO electrical violations, the original
99% target and inherited CDC/RDC, reset and physical checks remain
open. The V1.8 resolver exposes the post-DFT inputs only in explicit
candidate mode while the formal handoff gate is open.

## Previous execution state — Thermo5 V1.7 lightweight DFT Round 1 (2026-12-05)

V1.7 branches from V1.6.1 handoff freeze `31022eb`. DC inserted
48 EF1 chains and 32 MASH11 chains covering 100% of the mapped DFFs,
with every ICG controlled by the dedicated test bypass. Functional
Formality passed for both SKUs. PrimeTime reported all 12
SKU/mode/corner combinations. TestMAX traced all chains and measured
96.47% EF1 and 97.25% MASH11 stuck-at test coverage.

**DFT qualification is open.** Native Post-DFT DRC retains 811
clock-as-data findings per SKU. MASH11 slow functional setup is
−10.276 ps, and functional/shift electrical checks remain open.
Independent VCS serial replay failed on both SKUs. The 99% ATPG target
remains unmet. The [DFT and ATPG report](../../asic/THERMO5_V17_DFT_ATPG_REPORT.md)
and the [manifest](../../asic/data/thermo5-v17-dft-release-manifest.json)
bind these outcomes to the delivered netlists, mode SDCs and tester files.

**Next:** Use the frozen candidate evidence for V1.8 GLS fault
isolation and carry open DFT checks into the final release criteria.
Inherited Mailbox timing, reset/CDC/RDC, pipelined MASH11 verification
refresh, and extracted physical checks remain open.

## Previous execution state — Thermo5 V1.6.1 ASIC promotion (2026-12-05)

The V1.6.1 audit commit `eaaf129` is integrated into the V1.6 ASIC mainline
by merge `7b4cddb`. The original mapping is frozen at
`thermo5-v1.6-original-baseline`, and the experiment audit is frozen at
`thermo5-v1.6.1-cg-audit`. The promoted rate and configuration evidence
is indexed by the [release manifest](../../asic/data/thermo5-v16p1-release-manifest.json).
Both SKUs are **APPROVED_FOR_DFT_HANDOFF** at the pre-layout boundary.

Verified 82 original input hash records, 227 final-audit hashes, 29 closure
artifact hashes and all eight promoted implementation-file hashes.
Inherited four Formality PASS reports, ten PrimeTime corner results, and
the corrected PrimePower capture windows and power measurements.

**Open:** Per SKU, 121 setup/hold endpoints are covered by inherited
asynchronous groups, including 99 mailbox capture endpoints. Parent
held-data Mailbox timing and common-epoch reset, mapped RDC and the four
additional reported mailbox bits, minimum pulse-width and constant/reset
untested checks, and the independent pipelined MASH11 verification refresh
remain in the ledger. No new RDC waiver or RDC run was performed.
CTS and extracted physical closure remain deferred.

**Next:** Start V1.7 from the frozen integration commit and qualify scan
controls, scan chains and stuck-at ATPG on both promoted implementations.

## Previous execution state: Thermo5 V1.6.1 — Conditional Clock-Gating Experiment (`dsm_v1.6.1_asic_clock_gating`) (2026-12-05)

The V1.6.1 experiment uses the closed V1.6 Baseline (`be56b5a4`) and an
independent synthesis run. The audit verified all 82 frozen V1.5 manifest
entries. Product RTL, SDC and filelists retain their frozen hashes.

- **Clock-Gated DC Synthesis (`asic/dc/run_dc_v16p1_clock_gating.tcl`, functional ICG with `TE` tied low):**
  - **EF1 CG:** `5,596` ICG cells (`97.53%` gated registers, `178,218 / 182,732`), `669,256.21 µm²` (**-13.00%** vs Baseline `769,293.63 µm²`), `0` unmapped, `0` non-ICG latches.
  - **MASH11 CG:** `3,635` ICG cells (`99.64%` gated registers, `115,408 / 115,821`), `467,352.79 µm²` (**-13.33%** vs Baseline `539,219.13 µm²`), `0` unmapped, `0` non-ICG latches.
- **Post-Gating Formality LEC (`fm_shell` V-2023.12-SP3):**
  - **EF1 CG:** **PASS** (`183,039` compare pts). **MASH11 CG:** **PASS** (`116,128` compare pts); the four unmatched reference DFFs are the same `core_pending_q_reg[3:0]` DC optimized out in the Baseline.
- **Post-Gating 5-Corner PrimeTime STA (`0.9 V ±5% OCV`):**
  - **Both EF1 CG and MASH11 CG PASS ALL 5 CORNERS WITH 0 VIOLATIONS** (`ef1` worst setup `+0.0948 ns`, hold `+0.0233 ns`; `mash11` worst setup `+0.0947 ns`, hold `+0.0233 ns`).
  - Functional ICG enable checks pass at all 10 SKU/corner combinations. The
    worst enable hold slack is `+0.031999 ns` on both SKUs. PrimeTime marks
    the tied-low `TE` checks as `constant_disabled`.
- **Mapped CDC/RDC remains open.** The block-level screen confirmed the same
  49 named synchronizer registers per SKU on ungated clocks, and 13 CDC
  warnings per mapping. RDC reports 21,146 → 19,672 findings on EF1 and
  21,171 → 19,658 on MASH11. Both CG mappings report four additional AXI-Lite
  mailbox bits under the block SGDC.
- **Activity-Based Power Comparison (`tt0p9v25c` / `ffg0p99v125c`, `100.0%` PI / `99.98%` EF1 & `99.97%` MASH11 Seq SAIF):**
  - **EF1 (Baseline → CG @ `tt0p9v25c`):** Full `204.9 → 214.3 mW` (`+4.59%`), `50%` `162.6 → 119.7 mW` (**-26.4%**), `10%` `139.1 → 37.8 mW` (**-72.8%**), idle `131.6 → 26.3 mW` (**-80.0%**).
  - **MASH11 (Baseline → CG @ `tt0p9v25c`):** Full `135.2 → 138.0 mW` (`+2.07%`), `50%` `105.0 → 79.4 mW` (**-24.4%**), `10%` `88.0 → 30.2 mW` (**-65.7%**), idle `82.5 → 22.4 mW` (**-72.8%**).
  - Final power uses the exact VCS full-load capture window. Six duty and
    idle SAIF bodies matched after reconversion. The audit records power
    by component and module, effective RF energy per bit, and clock activity.
- **Final ASIC audit:** Both SKUs have zero reported constraint violations
  in all five corners. Typical-corner detail accounts for the untested
  checks, including 99 mailbox capture endpoints per SKU under inherited
  asynchronous grouping. See the [Clock Gating Final Audit](../../asic/THERMO5_V16_1_FINAL_AUDIT.md).
- **Preserved Scope & Backlog:** Pre-CTS zero-wireload caveat applies; DFT/ATPG/BIST/GLS out of scope; invalidated historical MASH11 DV/Coverage/FPV/CDC/RDC/XSim/Vivado OOC items remain mandatory pre-tapeout TODOs.
- **EF1 FPGA OOC regression (Vivado 2026.1):** Full implementation completed
  on the default causal EF1 wrapper. The routed report showed two
  core-to-AXI-Lite status synchronizer paths timed between independent
  clocks (`-0.247 ns` WNS, `+0.007 ns` WHS). Applying two targeted
  first-stage exceptions to the same routed checkpoint gave `+0.171 ns`
  WNS and `+0.025 ns` WHS with zero setup and hold violations. The
  inter-stage paths and the 10 ns configuration mailbox bound remain timed.
- **Report & Manifest:** [`THERMO5_V16_1_CLOCK_GATING_REPORT.md`](../../asic/THERMO5_V16_1_CLOCK_GATING_REPORT.md), [`thermo5-v16p1-cg-manifest.json`](../../asic/data/thermo5-v16p1-cg-manifest.json).

**Next:** Resolve and review the mapped CDC/RDC reports against the parent
common-epoch reset contract before promoting the CG netlists. V1.7 must
connect and verify `TE` for scan shift and capture. ICC2 post-CTS STA and
power, and the independent pipelined-MASH11 DV/coverage/FPV backlog, remain
product signoff gates.

## Previous execution state: Thermo5 V1.6 Complete — Dual-SKU Formality LEC & Activity-Based Power Analysis (`dsm_v1.6_asic_lec_power`) (2026-12-03)

Completed V1.6 on `dsm_v1.6_asic_lec_power` (branched from frozen V1.5 Round 8.1
`a457be10` / `integration/thermo5-v1.5_asic_syn_pt_sta`; `82/82` V1.5 SHA-256
inputs verified; zero RTL/SDC/filelist changes):

- **Formality RTL-to-Netlist LEC (`asic/fm/`, ordered SVF `r7 -> r8_incr`, `fm_shell` V-2023.12-SP3):**
  - **EF1:** **PASS** (`Verification SUCCEEDED`, `186,695` passing compare points = `307` ports + `186,388` DFFs, `0` failing, `0` aborted, `0` black boxes, `0` unmatched).
  - **MASH11:** **PASS** (`Verification SUCCEEDED`, `119,784` passing compare points = `307` ports + `119,477` DFFs, `0` failing, `0` aborted, `0` compared black boxes). Four unmatched reference DFFs correspond to `core_pending_q_reg[3:0]`, removed in Round 7 DC (`OPT-1207`).
- **Activity-Based Power Analysis (`asic/power/`, VCS FSDB `+mda` -> `fsdb2saif` + Formality `set_rtl_to_gate_name` + `pt_shell` PrimePower V-2023.12-SP2):**
  - **SAIF Annotation:** `100.0%` Primary Inputs (`531/531`) and `99.98%` (EF1) / `99.97%` (MASH11) Sequential Registers across all SAIF-annotated runs.
  - **EF1 (`769,294 µm²`):** `active_256qam` **`200.8 mW`** (`tt0p9v25c`), **`357.3 mW`** (`ffg0p99v125c`), **`180.8 mW`** (`ssg0p81v125c`); `idle_muted` `131.6 mW` (`tt0p9v25c`); `vectorless` `134.4 mW` (`tt0p9v25c`).
  - **MASH11 (`539,219 µm²`):** `active_256qam` **`132.5 mW`** (`tt0p9v25c`, **-34.0% vs EF1**), **`237.5 mW`** (`ffg0p99v125c`, **-33.5%**), **`119.5 mW`** (`ssg0p81v125c`, **-33.9%**); `idle_muted` `82.5 mW` (`tt0p9v25c`); `vectorless` `84.4 mW` (`tt0p9v25c`).
  - **Pre-CTS Caveat:** Zero-wireload (`WireAreaForZero`); no SPEF or CTS clock-tree buffers yet.
- **Explicit V1.6 Scope Boundary:** DFT, ATPG, BIST, and GLS were **not** run (deferred to V1.7/V1.8).
- **Standalone Pre-Tapeout Backlog (Invalidated Historical MASH11 DV):**
  Legacy V1.3/V1.4 unrolled-MASH11 DV/coverage/waiver/FPV evidence remains invalidated by Round 7's pipelined MASH11 recovery and **must be re-executed before final product signoff**:
  1. Fresh MASH11 URG code/functional coverage closure & waiver re-audit on `thermo5_mash11_core`.
  2. New MASH11 FPV reachability formal harness (`thermo5_mash11_core` + `thermo5_mash_fourplane_encoder`).
  3. SpyGlass `cdc_verify_struct` and `rdc_verify_struct` on pipelined MASH11 hierarchy.
  4. Windows XSim and Vivado ZU15EG OOC refresh on pipelined MASH11 RTL.
- **Report & Manifest:** [`THERMO5_V16_LEC_AND_POWER_REPORT.md`](../../asic/THERMO5_V16_LEC_AND_POWER_REPORT.md), [`thermo5-v16-lec-power-manifest.json`](../../asic/data/thermo5-v16-lec-power-manifest.json).

**Next:** Proceed to V1.7 (DFT/ATPG/BIST) / ICC2 P&R, and schedule the standalone pipelined-MASH11 DV/Coverage/FPV/CDC/RDC closure campaign before final tapeout signoff.

## Previous execution state: Thermo5 V1.5 Frozen — Round 8.1 Final Handoff Audit Complete (`CONDITIONAL_RELEASE`, Approved for V1.6) (2026-12-03)

Completed Round 8.1 final handoff audit and froze the V1.5 dual-SKU (`ef1`,
pipelined `mash11`) baseline on `integration/thermo5-v1.5_asic_syn_pt_sta` /
`origin/dsm_v1.5_asic_syn_pt_sta`:

- **EF1 `-8.8 ps` Internal Reset Removal ECO Evaluated:** Tested 1-buffer ECO
  (`asic/dc/run_dc_r8p1_ef1_reset_eco.tcl`, `BUFFD4BWP7T40P140` on
  `u_cdc/u_c_reset/sync_q_reg_1_/Q`). Unloading `sync_q_reg_1_` sped `CP->Q`
  (`0.09 -> 0.05 ns`), cancelling the `+0.03 ns` buffer (`0.09 ns` vs `0.10 ns`
  required). Per freeze policy, ECO was not adopted; Round 8 EF1 netlist remains
  frozen and the `-8.8 ps` FFG removal is handed off to ICC2 P&R.
- **10-Deliverable Consistency & Ordered SVF Chain Verified:** Audited Golden
  RTL (20 EF1 / 22 MASH11 files), filelists/YAML/defines, final netlists, DDCs,
  formal SDC, logical library manifest, DC/PT reports, and ordered SVF chains
  (`r7.svf -> r8_incr.svf`) in
  `docs/asic/data/thermo5-v15-final-handoff-manifest.json`.
- **Area Growth & Invalidated MASH11 DV Ledger Recorded:** Documented that
  `>99%` of Round 8 area growth (`+18.72%` EF1 / `+14.40%` MASH11) is legal
  Buf/Inv insertion from `+30 ps` hold + reset buffering (`<1%` setup sizing),
  and recorded all legacy V1.3/V1.4 unrolled-MASH11 coverage/formal artifacts
  invalidated by Round 7's architectural recovery as pre-tapeout TODOs.

**Next:** Enter **V1.6 (Formality LEC + Activity-Based Power Analysis)** using
`docs/asic/data/thermo5-v15-final-handoff-manifest.json` and
[`Round 8.1 Final Handoff Audit`](../../asic/THERMO5_V15_ROUND8_1_FINAL_HANDOFF_AUDIT.md).

## Previous execution state: Thermo5 V1.5 Round 8 Complete — Conditional Front-End Release (2026-12-03)

Completed Round 8 margin-aware incremental DC closure (`asic/dc/run_dc_r8_closure.tcl`)
and 5-corner 0.9 V PrimeTime STA (`±5% OCV`, pure 28nm RVT, frozen RTL &
formal SDC) for both official SKUs (`ef1` and pipelined `mash11`):

- **Setup & Sync Hold (ALL 5 CORNERS PASS FOR BOTH SKUs):**
  - **EF1 (`769,294 µm²`, `110.40 mW` prelim):** `ssg0p81vm40c` **`+0.094 ns`**
    (hold `+0.008 ns`), `ssg0p81v125c` **`+0.506 ns`** (`+0.014 ns`),
    `tt0p9v25c` **`+1.614 ns`** (`+0.0005 ns`), `ffg0p99vm40c` **`+2.360 ns`**
    (0 sync hold; `-8.8 ps` on 26 internal `u_c_reset` removal paths),
    `ffg0p99v125c` **`+2.247 ns`** (`-5.4 ps` removal). `0` max_cap viols.
  - **MASH11 (`539,219 µm²`, -29.9% area, `69.36 mW` prelim):** `ssg0p81vm40c`
    **`+0.094 ns`** (`+0.035 ns`), `ssg0p81v125c` **`+0.519 ns`** (`+0.053 ns`),
    `tt0p9v25c` **`+1.548 ns`** (`+0.032 ns`, **0 viols**), `ffg0p99vm40c`
    **`+2.004 ns`** (`+0.018 ns`, **0 viols**), `ffg0p99v125c` **`+1.943 ns`**
    (`+0.021 ns`, **0 viols**). `0` max_cap viols; `0` async recovery/removal viols.
- **Physical Design Handoff (Conditional Release):** Pre-CTS `/CDN` reset-tree
  `0.26–0.30 ns` slew (`ssg0p81v*`), EF1 `49` max_fanout nets, and EF1's
  `-8.8 ps` FFG internal reset removal are handed off to ICC2 P&R HFNS/CTS.

**Next:** Proceed to **V1.6 (Formality LEC + Activity-Based Power Analysis)**
using the archived Netlist/DDC/SVF pairs in
`docs/asic/data/thermo5-v15-round8-final-manifest.json`.
See [Round 8 Final Closure Report](../../asic/THERMO5_V15_ROUND8_FINAL_CLOSURE_REPORT.md).

## Previous execution state: Thermo5 V1.5 Round 7 Complete — Historical MASH11 Recovered & Unified 0.9V Dual-SKU Synthesis Closed (2026-12-03)

Recovered the historical FPGA timing-closed **Firmansyah L=32 two-stage
pipelined MASH 1-1 core** (`005a4bb`) into `rtl/datapath/dsm/mash11/` with a
new lossless 4-plane `[-3,-1,+1,+3]` encoder (`thermo5_mash_fourplane_encoder.sv`)
and credit-FIFO product wrapper (`tid32_mash11_weighted_pa_tx.sv`, archiving
legacy unrolled RTL as `tid32_mash11_weighted_pa_tx_unrolled.sv`):

- **Verification & RF 256-QAM:** `make v15-infrastructure` (49/49 PASS),
  `make v15-asic-smoke` (EF1 + MASH11 directed & 1,232-word 256-QAM PASS),
  `make v15-core-regression` (EF1 + MASH11 UVM PASS), SpyGlass `lint/lint_rtl`
  **0 Fatals / 0 Errors / 0 InferLatch** on both SKUs. Ideal 256-QAM RF SNDR:
  **MASH11 `39.78 dB` (`1.025%` EVM, `0/2336` sym errors)** vs EF1 `31.97 dB`
  (`2.521%` EVM) vs legacy unrolled MASH11 `23.62 dB`.
- **Unified 0.9V DC Synthesis (`ssg0p81vm40c` + `min ffg0p99vm40c`, `compile_ultra`):**
  - **EF1:** `0` unmapped, `0` latches, **`0.00 ns` Setup / `0.00 ns` Hold**,
    `647,977 µm²` (`725,890` cells, `186,388` seq), prelim vectorless power `110.32 mW`.
  - **MASH11:** `0` unmapped, `0` latches, **`0.00 ns` Setup / `0.00 ns` Hold**
    (critical path moved out of MASH into shared DPD `70` levels),
    **`471,336 µm²` (-27.3% vs EF1)** (`534,384` cells, `119,477` seq),
    prelim vectorless power **`69.34 mW` (-37.1% vs EF1)**.
- **PrimeTime 5-Corner 0.9V STA (±5% OCV):**
  - **MASH11 (Round 7):** Completed; 0 sync setup viols on 4/5 corners (`-0.22 ns`
    +5% OCV on `ssg0p81vm40c`), hold `+0.013` to `+0.031 ns` on SSG/TT and
    `-3.4 ps / -0.9 ps` under 0.95 OCV on FFG; pre-CTS reset tree recovery
    handed off to P&R HFNS.
  - **EF1:** Round 6 0.9V PT closed `ssg0p81vm40c` (`+0.318 ns` PASS) and
    `ssg0p81v125c` (`+0.875 ns` PASS); Round 7 post-`min_library` PT rerun is
    `NOT_RUN` (local `lmgrd` stopped after host restart).

**Next:** Restart `lmgrd` and run EF1's Round 7 5-corner PT rerun (`~4 min`),
then enter **V1.6 (Formality LEC + Activity-based Power Analysis)** using the
archived Netlist/SVF manifest (`docs/asic/data/thermo5-v15-round7-release-manifest.json`).
See [Round 7 Report](../../asic/THERMO5_V15_ROUND7_DUAL_SKU_CLOSURE_REPORT.md).

## Previous execution state: Thermo5 V1.5 Round 6 Complete — MASH11 Baseline Reconciled & EF1 0.9V Cleaned (2026-12-02)

- **MASH11 FPGA/ASIC Reconciliation (Tasks A–C):** Proved that all historical
  218.75 MHz FPGA timing-closed MASH11 builds (ZU15EG `+1.315 ns` `20260916`,
  VCU118 `+0.037 ns` `005a4bb`/`a69824d`) used the **two-stage Firmansyah L=32
  pipelined TIDSM core** (`thermo5_mash11_core.sv` +
  `thermo5_mash_cartesian_stage.sv`, 1-adder feedback loop), **not**
  `tid32_mash11_weighted_pa_tx.sv` (`dbc531d`), which was never FPGA
  timing-closed. Task D skipped per owner approval (Option A).
- **EF1 0.9V Nominal Cleanup (Task E):** Added synchronized-reset min input
  delay (`0.250 ns`) in `asic/constraints/thermo5_asic_tx_top.sdc` and
  `--rail 0p9v` in `asic/pt/run_pt_multicorner.py`. Under 0.9V ±5% OCV:
  `ssg0p81vm40c` (`+0.318 ns` setup / `+0.017 ns` hold / **0 viols PASS**),
  `ssg0p81v125c` (`+0.875 ns` setup / `+0.013 ns` hold / **0 viols PASS**),
  **0** max_trans / **0** max_cap / **0** external reset removal violations
  across all 5 corners (only `-4` to `-16 ps` pre-CTS zero-wireload
  back-to-back flop hold at `tt0p9v`/`ffg0p99v`).

**Next:** (1) EF1 is ready for V1.6 (Formality LEC + Power Analysis); (2) for
MASH11, replace the unrolled loop in `tid32_mash11_weighted_pa_tx.sv` with
the proven Firmansyah L=32 pipelined core + four-plane `[-3,-1,+1,+3]` encoder.
See [Round 6 Report](../../asic/THERMO5_V15_ROUND6_MASH11_RECONCILIATION_REPORT.md).

## Previous execution state: Thermo5 V1.5 Rounds 2–5 (SDC + DC Synthesis + PrimeTime Multi-Corner STA) Complete (2026-12-02)

Completed V1.5 Rounds 2–5 on `integration/thermo5-v1.5_asic_syn_pt_sta` for
both `ef1` (`DSM_ARCH=1`) and `mash11` (`DSM_ARCH=3`) on `thermo5_asic_tx_top`
using TSMC 28nm HPC+ 7T RVT NLDM libraries:

- **Round 2 (SDC):** `asic/constraints/thermo5_asic_tx_top.sdc` (100 / 125 /
  218.75 MHz, async clock groups, provisional I/O budgets, recovery/removal
  retained). PrimeTime `check_timing`: **0 warnings, 0 unconstrained endpoints**.
- **Round 3 (DC Synthesis, `ssg0p72v125c`):**
  - **EF1 (`compile_ultra`):** `0` unmapped, `0` latches, `649,638 µm²`
    (`724,269` cells, `186,388` seq), `core_clk` WNS `0.00 ns` (68 levels),
    Hold `0.00 ns`, `0` max_cap / `1` minor max_trans (`0.26` vs `0.25 ns`).
  - **MASH11 (`medium` effort):** `0` unmapped, `0` latches, `434,970 µm²`
    (`534,321` cells, `52,602` seq), Hold `0.00 ns`, `0` DRC viols, but
    `core_clk` WNS **`-19.09 ns`** (`687` logic levels; `-8.15 ns` observed in
    `compile_ultra`) due to the 32-sample unrolled combinational `mash_advance()`
    loop in `tid32_mash11_weighted_pa_tx.sv`.
- **Round 4–5 (PrimeTime Multi-Corner STA, OCV ±5%):**
  - **EF1 (0.9V nominal rail):** **PASS** at `ssg0p81vm40c` (`+0.318 ns` WNS)
    and `ssg0p81v125c` (`+0.875 ns` WNS); **0 `reg->reg` hold violations** across
    all corners. (At 0.8V rail: nominal `ssg0p72v125c` `+0.000016 ns` PASS;
    ±5% OCV `-0.221 ns`; `-40°C` cold inversion `ssg0p72vm40c` `-2.119 ns`).
  - **MASH11:** Architectural setup failure across all 5 corners (`-8.22 ns`
    even at `ffg0p88v125c`); **0 `reg->reg` hold violations**.
  - Minor `-0.010` to `-0.098 ns` min-path flags on both SKUs are solely
    external `core_aresetn -> link_fault_q_reg/CDN` removal checks from the
    provisional `0.100 ns` min input delay budget.

**Next:** Proceed to **V1.6 (Formality LEC + Power Analysis)** for EF1, and
schedule microarchitectural pipelining/lookahead reformulation for MASH11 if
218.75 MHz ASIC closure is required. See
[Round 2–5 Report](../../asic/THERMO5_V15_ROUND2_5_SDC_DC_PT_REPORT.md).

## Previous execution state: Thermo5 V1.5 Round 1 Static Closure Complete (2026-12-02)

EF1 and four-plane MASH11 share the retained digital core and the new
`thermo5_asic_tx_top` boundary. Migration checkpoint `118b452` preserved all
V1.4 production RTL bytes (already incorporating Round 21 CDC ECO `4bb4c40`
and V1.4 `8c01fae`; Round 23 on `codex/thermo5-round13-closure` has zero RTL
changes).

- **InferLatch Root-Cause Fix:** Guarded `lp_source_frame_open_q` in
  `rtl/interface/axis/tid32_thermo5_axis_frontend_tx.sv` (lines 75–85) with
  `if (ENABLE_LOW_POWER_CTRL && INTERP_CENTERED_CUBIC)` generate logic, tying
  it to `1'b0` when disabled. Preserves 100% bit-true behavior.
- **SpyGlass Lint (`lint/lint_rtl`):** 0 Fatals, 0 Errors, 0 InferLatch across
  all three targets (`thermo5_frozen_asic`, `thermo5_asic_tx_top` EF1, and
  `thermo5_asic_tx_top` MASH11).
- **VCS & Infrastructure:** `make v15-infrastructure` (49/49 PASS),
  `make v15-core-regression` (EF1 + MASH11 PASS), and `make v15-asic-smoke`
  (EF1 + MASH11 directed + 256-QAM OFDM PASS).
- **Non-blocking FPGA items:** Windows XSim and Vivado GT/OOC remain NOT_RUN
  (deferred; do not block ASIC flow).

**Next:** Execute V1.5 Round 2 (SDC Constraint Engineering), Round 3 (DC
Synthesis on TSMC 28nm HPC+), and Round 4–5 (PrimeTime Multi-corner STA
Closure) for both EF1 and four-plane MASH11 SKUs.
See the [Round 1 report](../../asic/THERMO5_V15_ROUND1_REPORT.md) and
[Digital/RF contract](../../interface/THERMO5_DIGITAL_RF_INTERFACE_SPEC.md).

## Previous execution state: Thermo5 Round 22 final conditions (2026-12-02)

Round 22 uses V1.4 merge `7f65486` and the frozen EF2 AXI-Lite configuration.
Six current-source VCS suites produced 503 VDBs. Native strict URG replay
rebound all 255 existing approvals with exact identity and zero covered-bin
loss. Condition is 626/629 (99.52%) under the Round 21 population policy.
The 597-VDB legal-only population reports 623/629 (99.05%) adjusted.

C1, C2 and C3 remain OPEN. C1 and C2 have inconclusive exact product
properties. Stage 2 and the full front-end chain cover C3, and the
compositional equivalence argument isolates an invalid marker. The full
output-bit tool goal remains inconclusive and C3 awaits separate review and
approval. No new exclusion was applied.

**Next:** Review the single C3 irrelevance request and continue the
product-level startup visibility and restart ordering proof obligations.
See [Round 22 report](../../verification/thermo5-round22-final-three-bin-closure.md).

## Previous execution state: V1.4 integration of Thermo5 Round 21 (2026-12-02)

This branch incorporates the Round 21 CDC ECO, verification updates, and
approved exclusion package from `500dad4`, alongside the existing V1.4
multi-SKU implementation. The source-bound Round 21 EF2 AXI-Lite results
below apply to the frozen Round 21 build. The V1.4 integration has a different
RTL and filelist hash and a different downstream DSM hierarchy. The Round 21
VDBs, exact exclusion paths, and coverage percentages are evidence for
`500dad4`. The integrated V1.4 build requires its own coverage run and
SKU-specific exclusion validation.

The V1.4 EF1 and MASH 1-1 coverage gates remain open. Their last measured
baseline is recorded in the V1.4 history below.

**Next:** Restore VCS license access and run the integrated V1.4 EF1, EF2 and
MASH 1-1 regressions before collecting new per-SKU coverage. Windows XSim,
Vivado ZU15EG OOC, and parent integration checks are pending.

## Previous execution state: Thermo5 Round 21 — Linux IP Verification Signoff Complete (2026-12-02)

Post-ECO checkpoint committed at **`4bb4c40`** on `codex/thermo5-round13-closure`,
followed by formal user approval of the **255 audited exclusion candidates**
(`docs/verification/data/thermo5-r21/thermo5_r21_approved255.el`):

- **Official Approved Coverage (`thermo5_r21_approved255.el`, `urg -excl_strict`, 0 Warnings, 0 covered-bin harm):**
  - Line `3046/3046` (**100.00%**), Branch `531/531` (**100.00%**), Toggle `93676/93676` (**100.00%**), FSM **100.00%**, Functional **100.00%**, Condition `626/629` (**99.52%**).
  - 3 `FORMAL_OPEN` condition bins (`dut:100:1/0/1/1/1`, `u_cdc:231:0/1/1`, `u_interp_2:66:0/1`) remain intentionally unwaived (`Inconclusive != Unreachable`).
- **Linux P0 IP Verification Gate — CLOSED:**
  - SpyGlass Lint (`lint/lint_rtl`): **0 Fatals, 0 Errors**.
  - SpyGlass CDC (`cdc/cdc_verify_struct`): **0 Fatals, 0 Errors** (all 5 `Ac_glitch03` Errors eliminated by registered launch flops).
  - VCS 503-VDB Coverage & 4-Plane Bit-True Closure: **6/6 suites, 503/503 VDBs PASS**.
  - VC Formal: Scoped **9/9 PASS**; Product-Lifecycle (`20:20:10`) **6/6 lemmas + 6/6 assertions PROVEN**; Control-Plane (`70:56:32` = `100/125/218.75 MHz`, non-aligned phases) 1 PROVEN + 2 bounded hold depth 299/244 (0 falsifications); `dsm_frame_gain_vector` Seq-Equiv vs `c8fe429` **4/4 PROVEN unboundedly**.
  - `tools/hw/tests`: **47/47 PASS**.
  - Bound manifest: `docs/verification/data/thermo5-r21/thermo5_r21_bound_signoff_manifest.json`.
- **Remaining External / Top-Level Integration Items (outside Linux IP scope):**
  1. Windows XSim (`.\dv\verif\scripts\run_xsim_thermo5_i2_d1_axis.ps1`) — **NOT_RUN** on Linux host.
  2. Vivado ZU15EG OOC synthesis/timing (`.\syn\run_ooc_thermo5_axil_control.ps1`) — **NOT_RUN** on Linux host.
  3. Parent SoC/FPGA integration signoff: real system reset SGDC for RDC (`Ar_resetcross01`), parent I/O budgets, and board validation.

**Next:** Run Windows XSim and Vivado ZU15EG OOC on the Windows/Vivado workstation against the post-ECO RTL, and hand off the bound signoff package to parent SoC/FPGA integration.

## Previous execution state: Thermo5 Round 19 Waiver Audit & Round 20 Regression (2026-12-01)

Traceable Round 17 checkpoint committed at **`2adcce7`** on
`codex/thermo5-round13-closure`. Completed the 5-point waiver audit and all
Linux-available P0 regressions on `2adcce7`:

- **Round 19 Waiver Audit (`docs/verification/data/thermo5-r17/thermo5_r17_waiver_audit.json`):**
  PASS. 256/256 candidates have traceable evidence; 503/503 VDBs and 10/10
  modified RTL SHA-256 hashes match R16; zero covered-bin harm (`-excl_strict`
  0 warnings); Formal harness scope and per-SKU isolation explicitly audited.
  Approved waivers remain 0 pending user sign-off.
- **Round 20 P0 Regressions on `2adcce7` (`runs/thermo5_r20_closure_20261201/`):**
  - VCS AXI-Lite Product & Generic EF2 bit-true regressions: **PASS** (`RC=0`).
  - Scoped VC Formal (`9/9` jobs): **PASS** (`errors=[]`).
  - Formality RTL-to-RTL LEC vs `c8fe429`: `dpd_vector16_memory_poly` (35,242
    pts), `dsm_interp_x2_centered_cubic_vector`, `tid32_cartesian_ef2_fs4_gt_tx`,
    `thermo5_dpd_axi_lite_cfg` **PASS**; `dsm_frame_gain_vector` 260/260 ports
    PASS (4 internal DFFs differ only on unreachable `s0_valid=0` state).
  - SpyGlass Lint (`lint/lint_rtl`): **PASS** (0 Fatals, 0 Errors).
  - SpyGlass CDC (`cdc/cdc_verify_struct`): **0 unsync**, **5 pre-existing
    `Ac_glitch03` Errors** (combinational launch into 2-FF syncs:
    `tx_active_sync1`, `draining_sync1`, `core_active_s1`, `prefill_gray_c1[0]`,
    `ingress_closed_c1`).
  - SpyGlass RDC (`rdc/rdc_verify_struct`): `10,364` `Ar_resetcross01` without
    parent common-epoch reset SGDC.
  - Windows XSim & Vivado OOC (P1): **NOT_RUN** (unavailable on Linux host).
- **Report:** `docs/verification/thermo5-round19-20-audit-and-regression-20261201.md`.

**Next:** (1) decide whether to register the 5 combinational CDC launch nets to
close SpyGlass `Ac_glitch03`; (2) user sign-off on the 256 exclusion candidates
to promote Approved `.el`; (3) run Windows XSim & Vivado OOC before final
signoff commit.

## Previous execution state: Thermo5 code-coverage closure Round 17 (2026-12-01)

Verification-only round (no product RTL changed). Closed 31 of the 34 remaining
non-candidate bins from Round 16 (3 via legal deterministic VCS witnesses; 28
via non-vacuous VC Formal proofs with zero black boxes).

- **Raw code coverage (503 VDBs = 500 R16 + 3 R17 legal witnesses, same RTL):**
  262 → **259** Raw open bins (Line 3041/3053 = 99.61%, Branch 531/536 = 99.07%,
  Condition 621/673 = 92.27%, Toggle 93666/93856 = 99.80%, FSM 100%, Functional
  100%). Approved waivers remain 0 (official Raw = Adjusted).
- **3 new legal Raw hits** (added to `DIRECT_CASES` in
  `dv/uvm/sim/run_thermo5_code_coverage_closure.py`):
  - `u_interp_1:66:0/1` (`fr_b33_g11_rp3`: `frame_replacement_test` beat-33/11-cycle gap, `run_phase=3`)
  - `u_cdc:127:1/1/0/1` (`gs_b25_g20`: `graceful_stop_test` mid-packet beat-25/20-cycle gap, 0 underflow)
  - `u_cfg:333:1/0/1` (`bp_s10_o24`: `boundary_phase_test` on 112-word 3-frame stream, `start_after_beats=10, offset=24`)
- **28 newly proven unreachable bins (VC Formal V-2023.12-SP2, zero black boxes):**
  - `thermo5_product_lifecycle_fpv_harness`: 6/6 base+conservation lemmas PROVEN
    (exact per-stage real-word conservation `outstanding_words_q == real_words_in_flight <= 28`),
    6/6 target assertions PROVEN non-vacuous, `c_dut_218_0_1` UNCOVERABLE ->
    closes 9 `OUTSTANDING_COUNTER_BOUND`, 8 `ENABLE_LIFECYCLE_INVARIANT`,
    `dut:98:1/1/1/1/0`, `dut:130:0/1/1`, `dut:218:0/1` (**20 bins**).
  - `thermo5_frontend_tail_metadata_fpv_harness`: 8/8 compositional 1-cycle
    inductive metadata lemmas across full `tid32_thermo5_frontend_tx` (including
    elastic FIFOs + 11-stage DPD) PROVEN; 3/3 target assertions PROVEN, 3/3 target
    covers UNCOVERABLE -> closes 2 `LEGAL_TAIL_ASSERTION_CONTEXT` + 1
    `STAGE2_TAIL_PROTOCOL` (**3 bins**).
  - `thermo5_axil_cfg_r17_harness`: 3/3 assertions PROVEN non-vacuous, 3/3 target
    covers UNCOVERABLE -> closes `u_cfg:190` default branch, `u_cfg:93:0/1/1`,
    `u_cfg:333:0/1/1` (**3 bins**).
  - `thermo5_cdc_data_empty_harness` (Generic FIFO `fifo_rd_valid == !fifo_rd_empty`):
    closes `u_cdc:127:0/1/1/1` and `127:1/0/1/1` (**2 bins**).
- **Disposition (`docs/verification/data/thermo5-r17/thermo5_r17_open_bin_disposition_summary.json`):**
  **256 `EXCLUSION_CANDIDATE`**, **3 `FORMAL_OPEN`** (bounded unreachable to
  depth 59–75 in product formal, zero counterexamples: `u_cdc:231:0/1/1`,
  `dut:98:1/0/1/1/1`, `u_interp_2:66:0/1`), **0 `OPEN`**.
- **Strict `-excl_strict` URG what-if (0 warnings, `runs/thermo5_r17_closure_20261201/`):**
  - 256-candidate `.el`: Line **100%** (3041/3041), Branch **100%** (531/531),
    Toggle **100%** (93666/93666), FSM **100%**, Condition **99.52%** (621/624; 3 open).
  - 259-bin `.el`: **100.00%** across every DUT code metric (0 open bins).
- **Checks:** 47/47 `tools/hw/tests` Python unit tests PASS; 3 VC Formal suites
  PASS; 503-VDB URG Raw + 2 strict `-excl_strict` URG runs PASS (0 warnings).
- **Not run / remaining:** Independent review & approval of the 256 exclusion
  candidates (waivers applied = 0); unbounded proof for the 3 bounded-depth
  `FORMAL_OPEN` bins; Windows XSim, Vivado OOC, SpyGlass, LEC on the Round 15/16
  RTL revision. Nothing committed.
- **Report:** Section 11 of
  `docs/verification/thermo5-code-coverage-closure-round15-20261126.md`;
  evidence `docs/verification/data/thermo5-r17/`.

## Previous execution state: Thermo5 code-coverage closure follow-up (2026-11-27)

Builds on Round 15 and the qualified-TLAST follow-up (298 open bins). Product
RTL changed again (behavior-preserving for contract-legal input): CDC
frame-end counter → pending flag; redundant `have_head` term removed from the
centered-cubic interpolator. New deterministic `cadence` suite found the
first legal product witness for single-entry pop+push (beat 32, 11-cycle gap).

- `run_thermo5_code_coverage_closure.py`: 500/500 VDBs PASS; Raw open bins
  298 → 262 (Line 12, Branch 5, Cond 55, Toggle 190). Approved waivers 0.
- Disposition: 228 EXCLUSION_CANDIDATE, 20 FORMAL_OPEN, 14 OPEN.
- Strict URG what-if on the same 500 test VDBs: 34 bins remain after
  hypothetical removal of the 228 candidates; removing all 262 yields
  100% for each DUT code metric. Exact per-instance denominator deltas
  reconciled with no covered bins removed. Official status remains open.
  See Round 15 report Section 10 and
  `runs/thermo5_r16_waiver_whatif_20261127_nmFtum/`.
- Checks: refactor miter 0 mismatches (19 parameterizations, contract-legal
  CDC stimulus); generic-FIFO EF2 SKU regression PASS; DC elaboration PASS;
  Python 47/47; scoped CDC formal PASS; CDC frame-end contract FPV PASS_PROVEN.
- Not run on this revision: Windows XSim, Vivado OOC, SpyGlass, LEC.
- Report: Section 9 of
  `docs/verification/thermo5-code-coverage-closure-round15-20261126.md`;
  evidence `docs/verification/data/thermo5-r16/`. Nothing committed.

**Next:** (1) product-lifecycle formal with per-stage occupancy helper
invariants (outstanding bound + enable-low-implies-empty; 17 bins);
(2) legal witnesses or proofs for the 14 OPEN timing bins; (3) independent
review of the 228 exclusion candidates, then strict `.el` + Adjusted URG;
(4) XSim and Vivado OOC on this RTL revision before commit.

## Previous execution state — qualified early TLAST follow-up (2026-11-27)

- In the Thermo5 AXI-Lite wrapper, early TLAST sets the sticky error and
  payload continues in the current packet. Only legal 32-beat-boundary
  markers enter the CDC. UVM checks enforce exact frame tails and packet drain.
- Five directed VCS cases and the generic VCS regression passed. XSim passed
  the generic parallel causal EF1 and AXI-Lite centered-cubic EF2 tests.
- The 322-VDB frozen EF2 product remerge has 298 Raw open bins. See
  [the Round 15 follow-up](../../verification/thermo5-code-coverage-closure-round15-20261126.md#8-qualified-tlast-follow-up--2026-11-27)
  and `runs/thermo5_early_tlast_filter_20261127/coverage_followup/` for exact
  counts. The extra reset/COMMIT and cadence tests did not change the gaps.
- CDC end-remaining proof passed with continuous source and ready; the
  arbitrary-stall experiment was INCONCLUSIVE at depth 124. Scoped
  interpolator metadata/reset proofs passed, and product composition still
  needs evidence. The product outstanding-counter proof was INCONCLUSIVE.
- Next, prove FIFO phase-to-residual alignment and counter capacity with
  local invariants, then replay product witnesses for queue/lifecycle corners.
  The 226 exclusion candidates require independent review and final approval.
  Applied waivers remain zero. Vivado OOC routed timing is pending.

## Earlier execution state: Thermo5 TX code-coverage closure Round 15 (2026-11-26)

Working checkout: `workspace/dsm_ip`, branch
`codex/thermo5-round13-closure`, base HEAD
`c8fe4299e4d87ead3daca41800ce6c331e6c0ea6` plus the uncommitted Round 14
testbench changes. **Product RTL changed (structural, behavior-preserving);**
algorithm parameters, product interfaces, waivers, and exclusions are
unchanged. Nothing committed or merged.

- RTL: parameter-dead logic is no longer elaborated (DPD core/wrapper split
  with `MAX_TAPS>1`-only pair-1 sum and history; EF2 `PAIR_LOOKAHEAD`
  alternatives in generate blocks; 12-slot CDC residual and removal of the
  impossible immediate-end arm; interpolator tail state only for
  `APPEND_TAIL_VECTOR=1`; generate-selected disable policies; elaboration-time
  parameter guards). DPD lane status counters moved to the UVM/XSim TB tops.
- Refactor equivalence vs `c8fe429` RTL: 19 parameterizations, 11,524,835
  cycle compares, 0 mismatches. Product closure regression 248/248 PASS;
  generic-FIFO EF2 SKU regression, EF2 pair look-ahead, 1/4-tap nonlinear DPD
  bit-true, DPD block tests, DC elaboration, Python 47/47 PASS. Scoped formal
  PASS except DPD identity (still INCONCLUSIVE, as in Round 13).
- Raw code coverage (same runner, `run_thermo5_code_coverage_closure.py`):
  13,984 → 296 open bins; Line 98.99%, Cond 91.34%, Toggle 99.79%, Branch
  98.52%, FSM 100%. Raw = Adjusted; approved waivers 0. 296 bins classified:
  226 EXCLUSION_CANDIDATE, 11 DECISION_PENDING, 13 FORMAL_OPEN, 46 OPEN.
- Finding: an early (illegal) TLAST at gearbox residual phase 0/6/4 places
  `core_frame_end` 1-2 core words late versus the TB sample-accurate model
  (pre-existing; legal TLAST exact). Needs a design decision.
- Not run: XSim, Vivado OOC timing/resources, SpyGlass, XPM formal, LEC.
- Report: `docs/verification/thermo5-code-coverage-closure-round15-20261126.md`;
  evidence: `docs/verification/data/thermo5-r15/`.

**Next:** (1) decide early-TLAST frame-end behavior; (2) independent review of
the 226 exclusion candidates, then strict `.el` + Adjusted URG; (3) complete
the outstanding-counter and stage-2 tail proofs; (4) legal witnesses or proofs
for the 46 OPEN interpolator-cadence/lifecycle bins; (5) Windows XSim and
Vivado OOC rerun on the changed RTL before any commit.

## Previous execution state: Thermo5 UVM new-hardware addendum (2026-11-24)

Working checkout: `workspace/dsm_ip`, branch
`codex/thermo5-round13-closure`, base HEAD
`c8fe4299e4d87ead3daca41800ce6c331e6c0ea6`. This task made verification-only
changes; product RTL, algorithm parameters, waivers, and exclusions are
unchanged. No PR was merged.

- Added read-only probes for the centered-cubic x2+x2 tail flow and strengthened
  the 112-word, two-frame AXI-Lite test. It requires two stage-1 tail fires,
  two stage-2 tail accepts, two stage-2 tail drops, zero incorrect observed
  `q1_tail` contexts, and an independent four-plane bit-true scoreboard pass.
- Added this scenario to `thermo5-axil-product-vcs-regression`. The legal URG
  merge now excludes expected-negative VDBs; those VDBs are merged into a
  separate negative-only report.
- Fresh VCS regression results: Generic FIFO 6 legal tests plus the expected
  negative test PASS; AXI-Lite Product Top 8 legal scenarios, 2 expected-
  negative scenarios, parameter guard, legal URG merge, and negative URG
  merge PASS. The new tail case observed `2/2/2` fire/accept/drop events and
  compared 112 output words across all four PA planes.
- The legal URG report contains no assertion failures, but the two legal
  `q1_tail` properties still have zero attempts. The negative-only report
  records one expected failure per interpolator. The optional queue
  pop/push optimization event also remains unhit in the directed tail test.
- Full Round 13 Raw code-coverage baseline remains 13,955 uncovered bins.
  This focused regression did not refresh the homogeneous 232-VDB signoff set.
  Real XPM, GT/board integration, Vivado physical closure, and Formal were not
  run.
- Report:
  `docs/verification/thermo5-uvm-new-hardware-closure-round14-20261124.md`.
  Machine-readable source/vector/raw-log hashes:
  `docs/verification/data/thermo5-r14/thermo5_uvm_frame_tail_closure_manifest.json`.

**Next:** retain the legal `q1_tail` attempt status as OPEN; pursue only a
legitimate product scenario or supported proof that closes that obligation.
Continue the separate raw-code, real-XPM, physical integration, and Formal
workstreams without treating this targeted UVM pass as full signoff.

## Previous execution state: V1.4 bit 17/18 and Cubic trace replay (2026-11-26)

EF1 and MASH 1-1 AXI-Lite Product Top, Centered Cubic x2+x2 and one
DPD tap with Generic FIFO. Both are at Condition 663/706 (93.91%),
eight raw hits short of Gate A at the current denominator. COMMIT
L333 tuple `1,0,1` is credited for both. Standalone and SKU-local URG
confirm both directions of both DPD counters at bit 17 for both SKUs
and at bit 18 for MASH. Current Adjusted Toggle is 95,364/96,648
for EF1 and 76,180/77,440 for MASH. The SKUs have 1,430 and 1,404
unresolved code bins. The product owner deferred further natural
high-bit runs due to execution cost. EF1 bit 18 and MASH bit 19
were stopped before validation and their partial VDBs are excluded.
All missing reachable counter directions remain OPEN.

Four Cubic Formal witnesses replayed in VCS in the actual frontend
chain. The 28 following Product Top cases passed all PA oracle checks
but produced no new DUT code hits. Both queued-tail safety properties
are inconclusive. The CDC L151 continuous-ingress proof still has open
applicability with source gaps, and all three source-gap proof
passes are inconclusive on L151. COMMIT L333 `0,1,1` remains open.
Legal-only URG found no DUT assertion failures over 121 EF1 and
123 MASH cases, with both Cubic `q1_tail` assertions unattempted.

The original 106-candidate independent review packet was published on
`dsm_v1.4_coverage_closure` at `7dfdf7a`. Claude Code is the independent
reviewer and the product owner is the final approver. The 48 static
follow-up entries are a separate review batch. No new waiver applied.

The integrated EF1 Cubic pilot covered public RUN/prefill at depth
48. Both exact replacement goals were inconclusive at depth 99.

**Next:** refine the integrated public Cubic witness, continue CDC
and COMMIT proof work, and reconcile review results by exact candidate
ID. Resume
high-bit simulation only when its execution cost is acceptable. Both gates and final sign-off remain OPEN.
See `docs/dsm_v14_directed_coverage_followup.md`.

## Previous execution state: V1.4 coverage closure (2026-11-26)

Coverage work is now on `dsm_v1.4_coverage_closure`, starting at
Round 6 commit `ecef4a3`. Twelve two-packet Product Top simulations
passed all stream checks, with zero exact target pop/push events and no
new RTL code hits. Four formal runs provided 24 additional exact
waiver candidates. All remain pending review. Official Condition is
93.77% for each SKU. The combined Condition candidate set would bring
both to 95.11% if approved. Continue with product-constrained Cubic
queue and COMMIT witnesses, then remaining Line/Branch and directional
Toggle. See `docs/dsm_v14_coverage_closure.md`.

## Previous execution state: Round 6 product coverage (2026-11-26)

**Gate A and Gate B remain OPEN.** The in-packet STOP replay checked
56 PA words against the oracle and hit DPD L141 across all 16 instances
in both products. 220 checked VCS cases contribute to the SKU-local URG
merges. Both configurations retained the original 643 exact Condition
hits and added 19. Gate A needs nine more hits per SKU at the current
denominator. Ten proof-backed Condition and 72 static Line candidates
await independent review and have not been deducted. Eighty follow-up
COMMIT cases passed without new code hits. Continue with an integrated
boundary witness, stage-specific Cubic and CDC control proofs, and the
counter Toggle campaign. See `docs/dsm_v13_round6_execution_report.md`.

## Previous execution state: EF1 and MASH AXI-Lite closure focus (2026-11-26)

EF1 and MASH AXI-Lite Line, Branch and Toggle clear 95% adjusted.
Condition is 91.08% for each, with 63 open and 28 additional hits needed
at the current adjusted denominator. EF2 is outside this sign-off scope.
Both builds passed the complex/gain/reset and boundary-phase cases.
The single-tap DPD and AXI-Lite write proofs passed within the documented
scopes. See `docs/dsm_v13_round5_axil_closure_report.md` for exact RTL gaps
and evidence. Next target the simultaneous downstream-stall/empty-DPD
tuple and the different interpolation queue/tail contracts.

## Previous execution state: DSM V1.3 Round 5 code coverage follow-up (2026-11-26)

**95% closure is OPEN.** The directed arithmetic and coefficient transport
matrix passed 21 VCS checks and six cumulative URG merges. The instance
audit reconciled raw URG counts and applied scoped static/fixture waivers
to the adjusted ledger. EF1 and MASH AXI-Lite Line exceed 97% adjusted, and both Branch scores exceed 95%.
EF2 arithmetic, interpolation conditions and DPD directional Toggle remain
the largest groups to address. See `docs/dsm_v13_round5_code_coverage_followup.md`.
The next validation step is to map each remaining arithmetic and counter
predicate to a legal checked stimulus or conclusive proof.

## Previous execution state: DSM V1.3 Round 5 code coverage (2026-11-26)

Round 5 branch `work/dsm-v13-mash-uvm-round5` is based on Round 4
`2d2364f575d15bd2a3dafed4d45473db8cabbff1`. **Closure and sign-off are OPEN.**
The baseline parser audit maps 2,463 module-page report rows to actual module
names and identifies legacy identity collisions; exact instance bins and
raw denominators remain unverified. In particular 804 rows from `dpd_poly.v`
are reported for module `dpd_sat_signed`. No Round 5 code waivers applied.

Six rebuilt configurations passed 50 Round 4, 15 historical Round 3 random,
and 31 Round 3 directed replays. Six configuration-local cumulative URG merges passed and show no
percentage decline against the replayed Round 4 selection. The legacy MASH
core VDB was reused. Exact bin non-regression and the complete historical
command inventory are OPEN; raw cumulative coverage remains below 100%.
Product testbench coefficient ties and AXI-Lite writable coefficients are
distinct and must be considered in reachability and product-level stimulus.
See `docs/dsm_v13_round5_report.md` and
`docs/verification/data/dsm-v13-round5/`.

Next: extract and reconcile native instance bins and denominators, replay the
remaining history, then apply directed/formal methods with independent
checkers and reviewed exclusions. Do not claim 100% from aggregate percentages.

## Previous execution state: DSM V1.3 Round 4 module/formal coverage closure (2026-11-26)

Working checkout: `workspace/dsm-v13-mash-uvm-round4`, branch
`work/dsm-v13-mash-uvm-round4`, based on Round 3 commit
`9ae4e3fc574c34149930dca055d83528458be553`. Round 3 and CDC/RDC worktrees
remain untouched. Seven dirty Thermo5 Round 12 CSVs were preserved and excluded
from Round 4 changes.

**Round 4 current-source verification: PASS.** Six Product/AXI-Lite
elaborations were rebuilt and 50 saved directed positive/negative VCS cases
were replayed. Seven separate URG merges passed (9, 10, 7, 7, 8, 9, and 1
VDBs respectively); positive runs have zero UVM warnings/errors/fatals. The
separate MASH wrapper/core VDB remains isolated. Eight block-level
DPD/interpolator checker runs pass. Full-width MASH sequential Formal proved
5/5 assertions, hit 4/4 operational covers, and reported all 5/5 unreachable
candidate covers as `uncoverable`; RTL, harness, TCL, runner, property, engine,
and log hashes were checked.

**Adjusted functional coverage: PASS.** All six Product/AXI-Lite
configurations are 100.00% in the adjusted group view with zero adjusted
mandatory-cross misses. Raw URG remains unchanged: EF1 Product 100%, EF2
Product 100%, MASH Product 98.20%, EF1 AXI-Lite 97.22%, EF2 AXI-Lite 97.39%,
MASH AXI-Lite 96.63%; it retains 22 group-bin misses and eight cross-bin
misses. The adjusted view explicitly excludes 10 full-width Formal-proven
MASH candidate bins and 12 partial/full restart bins outside the
user-confirmed contract. Every raw bin remains visible. RUN may be reasserted
only after a successful STATUS read reports RUN_ACTIVE=0 and DRAINING=0, with
ingress FIFO empty; each legal restart test checks this state and the
four-plane scoreboard. The early-RUN reproducer still records a word-45
mismatch and remains outside passing merges. The three Product-only AXI-Lite
applicability rows remain `NOT_APPLICABLE`.

**Raw code coverage: OPEN.** The current selected-DUT inventory has 2,463 raw
open bins versus 2,500 in Round 3; 75 exact prior raw keys no longer appear.
No Product/AXI-Lite configuration meets final Line/Branch/Condition/Toggle
targets. MASH wrapper/core remains at Line 90.16% and Branch 71.43% even though
Condition/Toggle are above target. Standalone DPD polynomial orders close
Line/Branch/Condition but not Toggle; memory-polynomial, EF2-specific, and
interpolator raw holes remain. No RTL behavior changed.

Round 3 disposition is 110 `HIT`, 3 `NOT_APPLICABLE`, 14
`APPROVED_EXCLUSION`, 2,493 `OPEN`, and 1 `OPEN_UNMAPPED`; the original 2,621
rows remain represented. Exact 22 Round 3 raw FSM-transition holes were hit;
one extra matrix-only row remains `OPEN_UNMAPPED`. Machine evidence and the
detailed report are in
`docs/verification/data/dsm-v13-round4/` and `docs/dsm_v13_round4_report.md`.

**Publication:** initial Round 4 change set `cf06143` is committed and pushed
to `origin/work/dsm-v13-mash-uvm-round4`; this closure follow-up is in the local
Round 4 worktree. No merge was performed. Seven pre-existing dirty Round 12
CSV edits remain unstaged and untouched.

**Remaining:** functional convergence is achieved only in the documented
adjusted view; raw code coverage and final DV sign-off remain OPEN. PowerShell/
XSim, CDC/RDC, STA/PPA, MATLAB latency alignment, serializer DV-L2, and board/
RF sign-off remain NOT RUN or OPEN.
PowerShell/XSim, CDC/RDC, STA/PPA, MATLAB latency alignment, serializer DV-L2,
and board/RF sign-off remain NOT RUN or OPEN.

## Previous execution state: DSM V1.3 Round 3 coverage-driven closure (2026-11-25)

Working tree: `workspace/dsm-v13-mash-uvm-round3`, branch
`work/dsm-v13-mash-uvm-round3`, based on Round 2 HEAD
`83bbb608fafa6406a1406c19669dd050c7a0e03d`. Round 2 and the active CDC/RDC
worktrees remain untouched. Seven pre-existing dirty Thermo5 Round 12 CSVs in
this worktree were preserved and are not part of the Round 3 change set.

**Platform upgrades and simulation: PASS.** Added Product-only constrained
random and state-driven reset/held-output scenarios, three-SKU AXI-Lite
register-access regression, Round 2 OPEN-record baseline audit, exact Round 3
coverage disposition/evidence generation, and a real-RTL MASH 1-1 formal
reachability harness. Seven independent VCS/URG configurations passed with
56 test VDBs in the final merge and 47 UVM report summaries showing zero
warnings/errors/fatals. Product random passed 12/12 campaigns (9,216 accepted
AXIS beats, 16,128 matched PA words); AXI-Lite smoke passed 3/3. Python
reference tests passed 74/74. Formal proved 3/3 assertions and hit 4/4 required
covers with no waiver.

**Coverage disposition: OPEN.** The frozen Round 2 audit retained all 2,887
OPEN records. Exact fresh raw-bin/functional-bin evidence closes 266; 2,621
remain OPEN. The raw current inventory still contains 2,500 uncovered RTL
code bins. Six Product/AXI-Lite functional scores are 90.26%–94.35%; 27
functional-bin records and 22 cross records remain OPEN. Every code metric is
unchanged or improved over Round 2, but no waiver/exclusion was applied and
the final targets are not met. MASH raw weighted levels `-4`, `-2`, `0`, and
`+4` remain visible despite formal unreachability evidence.

Evidence and detailed deltas are in `docs/dsm_v13_round3_report.md` and
`docs/verification/data/dsm-v13-round3/`. XSim, MATLAB bit-true alignment,
CDC/RDC, synthesis/PPA, physical serializer and board/RF checks remain NOT
RUN or OPEN. No 100,000-beat stress seed was run; random budgets were reduced
to four short Product campaigns per SKU and one AXI-Lite smoke per SKU.

**Next:** keep final sign-off OPEN. Continue with exact reset/FIFO and
configuration/RUN holes, MASH input-range cross analysis, then module-level
RTL hole closure. Use per-batch URG deltas to decide whether additional seeds
are useful; stop broad random additions when they produce no new hits. Do not
apply a waiver or claim DV-L2 serializer sign-off without independent review
and physical integration evidence.

## Previous execution state: DSM V1.3 Multi-SKU UVM Round 2 (2026-11-25)

Working tree: `workspace/dsm-v13-mash-uvm-round2`, branch
`work/dsm-v13-mash-uvm-round2`, based on Round 1 HEAD
`522eb372436e68b17cdfa87bc38aaecdcc4831eb`. Round 1 and the active CDC/RDC
worktrees were left untouched. Round 1 evidence integrity was verified at
327/327 source entries, 229/229 raw-log hashes, and 151/151 captured-artifact
hashes; its source manifest SHA is
`8860bee616e4c605b9c061982f132074807d4e5f0ce8785bbee9ac074edcc8b7`.
Round 1 raw reports remain unchanged.

**Round 2 implementation and simulation: PASS.** VCS/URG V-2023.12-SP1 final3
completed for EF1 Product, EF1 AXI-Lite, EF2 Product, EF2 AXI-Lite, MASH
Product, MASH AXI-Lite, and MASH wrapper/core. All seven URG merges passed;
38 simulation logs have zero positive UVM warnings/errors/fatals. Python
reference tests passed 74/74. Nine random campaigns (1 smoke / 1 standard /
1 stress seed per Product SKU) accepted 333,120 AXIS beats and matched 582,960
PA words with 10,410 TLAST markers. Expected queues drained; legal flush and
pending counts are zero. Requested 10/50/10 seeds per SKU were reduced to
1/1/1 due runtime cost of 100,000-beat stress seeds.

MASH 1-1 Product candidate is selected at the existing Thermo5 Product top
with `DSM_ARCH=3` and its existing AXI-Lite wrapper. The four-plane logical
weights `{-3,-1,+1,+3}` are a candidate code contract; physical PA/polarity,
serializer mapping, MATLAB latency alignment, and board acceptance remain
OPEN. No new CDC path was added; CDC/RDC sign-off was not run.

**Coverage disposition: OPEN.** Fresh raw/adjusted DUT metrics are equal and
there are no approved waivers/exclusions. Group scores range 74.06%–88.66%;
2,887 coverage-hole matrix rows remain OPEN, including 2,787 exact RTL
line/branch/condition/toggle/FSM detail rows, 40 functional-group gaps, and
31 cross gaps. Six serializer-position/reset rows are NOT_INTEGRATED. The
MASH raw weighted-level bins remain visible; the reachability note is not a
formal proof. Evidence data audit returns 0; fail-closed closure audit returns
2 with the expected OPEN status. Formal, CDC/RDC, synthesis/PPA, serializer
physical integration, and board/RF checks were not run. PowerShell/XSim tools
are unavailable in this Linux environment, so the required XSim script could
not be run.

Reports and machine evidence are in the Round 2 `docs/dsm_v13_*` files and
`docs/verification/data/dsm-v13-round2/`. Final Python, evidence, and audit
checks have run; `git diff --check` passed. RTL/contract commit `dbc531d` and
DV/evidence commit `341cfef` were pushed to
`origin/work/dsm-v13-mash-uvm-round2`. No merge was performed.

## Previous execution state: DSM V1.3 Multi-SKU UVM Round 1 (2026-11-25)

Working tree: `workspace/dsm-v13-mash-uvm-round1`, branch
`work/dsm-v13-mash-uvm-round1`, based on `c8fe4299e4d87ead3daca41800ce6c331e6c0ea6`.
This is an isolated DV worktree; the active CDC/RDC worktree was not touched.
Product RTL remains unchanged.

Fresh VCS/URG V-2023.12-SP1 runs completed for EF1 Product, EF2 Research,
MASH 1-1 block experiment, and separate EF1/EF2 AXI-Lite configurations. The
unified elaboration-time selector selected one architecture per run. All
positive UVM tests passed with zero warnings/errors/fatals; the protocol
negative test observed its expected sticky error. The Python reference suite
passed 72/72. Ten MASH seeds completed 39,400 vector rows and checked 35,432
accepted transactions. EF1 and EF2 captured all four 64-bit PA planes for the
56-word replay and passed the independent comparison.

The original default Thermo5 top and `thermo5-vcs-regression` entrypoint were
also rebuilt and passed for EF1 and EF2. The selector unifies SKU elaboration
and regression invocation; MASH still uses a separate block-level UVM agent,
not a shared Product class environment.

Coverage has been split into hardware-only DUT instance-subtree code metrics
and UVM functional metrics. The complete URG dashboard includes UVM/testbench
objects and is labeled as such; it is not presented as DUT-only coverage. DUT
code closure is OPEN for every configuration. EF1/EF2 UVM covergroup scores
range from 45.10% to 53.10%; MASH's custom histogram observed 5/7 combined
levels, with two bins still OPEN. Details and source report hashes are in
`docs/dsm_v13_hardware_coverage.md` and `docs/verification/data/dsm-v13-round1/`.

Round 1 report: `docs/dsm_v13_round1_report.md`. SKU contract and MASH Product
integration gaps: `docs/dsm_v13_sku_contract.md`. Per-run log and source hashes,
coverage dashboards, assertion results, and captured signal metrics are indexed
in `docs/verification/data/dsm-v13-round1/`.

Current disposition:

- **PASS:** stated EF1/EF2 directed Product matrix, EF1/EF2 AXI-Lite tests,
  MASH legacy block-level experiment, Python suite, and captured digital PA
  bit-true checks.
- **OPEN:** MASH Product Top and its AXIS/AXI-Lite/FIFO/lane/PA/serializer
  contracts; MASH RTL versus MATLAB latency alignment; all code coverage target
  gaps and uncovered functional bins; requested longer standard/stress random
  budgets.
- **NOT RUN:** Formal, CDC/RDC, synthesis/PPA, standard calibrated RF metrics,
  hardware BER, and physical board tests.

Next: obtain an approved MASH Product SKU contract (numeric scale/rounding,
input and lane mapping, PA code/serializer mapping, AXI-Lite behavior, latency,
throughput, reset/epoch semantics). Then integrate at Product Top without
changing EF1/EF2 contracts, extend the independent scoreboard to all metadata
and PA outputs, and close exact per-SKU coverage holes. Keep this work on its
branch until separately reviewed; do not merge as part of this DV task.

## Previous execution state: Thermo5 TX Round 14 integration preflight (2026-11-07)

The requested order is PR #42, then PR #43, followed by a single-source
regression and refreshed Raw URG baseline. Neither PR has been merged yet.

- PR #42 (`codex/thermo5-r12-waiver-whatif`) is Draft/Open against `thermo5`
  at base `73577475230a9c4e51273ac7071437f0a7373d48`; head is
  `644458deaf7481673c80177f1621efbff9252419`. Its 54-file diff contains no
  product RTL. It adds verification tests/checkers and Round 12 evidence. GitHub
  reports no CI statuses and no submitted reviews.
- PR #43 (`codex/thermo5-round13-closure`) is Draft/Open stacked on PR #42;
  head is `89d81f39dd600a47f2be64f255086ea481e22d0b`. Its 13-file diff adds
  the Round 13 audit, report, and manifest. It has no CI statuses or submitted
  reviews. The branch is mergeable against its current base.
- The Round 13 pre-merge product source remains the same compile source
  `a03c2ddf2b997a3aff7ea54acdd2f6e2f6cdcce0`, fingerprint
  `9f5e2d49d42795bb4b38f62b909cc690dcb726f1217efcdc4cd50029a0d4184a`, and
  Centered-Cubic x2+x2 / EF2 ORDER=2, STEP=5120, 20-bit / one-tap Identity DPD /
  AXI-Lite / Generic FIFO configuration. All 97 source inputs and 3,040 files
  across one Design plus 232 Test VDBs were previously hash-verified.
- Pre-merge checks on this checkout: Python hardware/coverage unit suite 47/47
  PASS; direct SystemVerilog Unified Scoreboard mutation test 6/6 injected
  faults detected with zero unexpected UVM errors/fatals. The Round 13 audit
  generator was exercised end-to-end against the same source/VDB manifests and
  now reports the later successful VCS/URG evidence while retaining the first
  failed Formal attempt as a separate historical record.
- A first VCS invocation explicitly set `VCS_ARCH_OVERRIDE=linux` and failed
  before compile because that architecture directory does not exist. The
  documented environment without this override passed `vcs -ID`; the mutation
  regression then compiled and passed. The failed invocation is not a test
  failure or design result.
- Current Round 13 official coverage is carry-forward until Round 14 regenerates
  it: Branch 524/637, Condition 657/849, Line 3338/3796, Toggle 91288/104480,
  FSM states 13/13 and transitions 22/22. Raw equals Adjusted; approved waivers
  and exclusions are both zero. This is not 100% code coverage or signoff.

**Next:** finish the final PR diff/evidence review, mark PR #42 ready and merge
it under the explicit Round 14 integration request; retarget PR #43 to `thermo5`,
review its final delta, and merge it. Then freeze the merged source/config/tool
manifest, run the required product regressions, regenerate Raw URG using only
matching VDBs, and record exact per-bin deltas. Keep all waiver approvals
pending independent review; no Raw or Adjusted denominator changes are allowed.

## Previous execution state: Thermo5 TX Linux DV Final Signoff Round 13 (2026-11-07)

## Previous execution state: Thermo5 TX Linux DV Final Signoff Round 13 (2026-11-07)

Working checkout: branch `codex/thermo5-round13-closure`, HEAD
`fd65aae8fead67b736205610e59d1f706088774a`. Product compile-source commit
`a03c2ddf2b997a3aff7ea54acdd2f6e2f6cdcce0`, fingerprint
`9f5e2d49d42795bb4b38f62b909cc690dcb726f1217efcdc4cd50029a0d4184a`.
Configuration remains Centered-Cubic x2+x2, EF2 ORDER=2 / STEP=5120 /
20-bit, DPD_MAX_TAPS=1 / Identity reset, AXI-Lite, Generic FIFO. Current
checkout revalidates all 97 compile-input hashes (0 mismatch). The same
homogeneous official coverage input is 1 Design VDB + 232 Test VDBs; all 3,040
VDB files match their manifest.

VCS V-2023.12-SP1_Full64, URG V-2023.12-SP1, VC Formal V-2023.12-SP2, and
Python 3.12.13 are operational under Rocky 8.10 / WSL2. Fresh Generic
Centered-Cubic/EF2 and AXI-Lite product regressions passed. System random
110/110, DPD/gain/profile 60/60, COMMIT-boundary/PA-stall 2/2,
reset-pending-COMMIT 8/8, direct SV scoreboard mutations 6/6, Python model
64/64, and hardware utilities 45/45 passed. These fresh build VDBs are kept
separate from official coverage; the Round 12 232-test VDB set is same-source
carry-forward evidence, not a claim that all 232 tests were freshly rerun.

Raw and official Adjusted URG were regenerated on the same validated VDB
manifest. Raw=Adjusted because approved Waivers=0 and Exclusions=0:
Branch 524/637, Condition 657/849, Line 3338/3796, Toggle 91288/104480;
FSM states 13/13, transitions 22/22. There are 13,955 Raw uncovered code bins.
A historical analysis-only What-if with 361 candidate exclusions leaves
13,594 open bins; it is not official Adjusted. Exact Raw inventory:
`docs/verification/data/thermo5-r12/thermo5-tx-coverage-open-bins.csv.gz`.

Four stale candidate properties have fresh current-source focused Formal
results PROVEN, but exact URG mapping and independent reviewer approval remain
pending. 361 other candidates remain pending review; four interpolator
candidates remain unresolved. No exclusion is active. Outstanding-counter
Formal remains INCONCLUSIVE; full-chain DPD Identity remains INCONCLUSIVE; two
legal `q1_tail` assertions at centered interpolator stages 1 and 2 remain
without legal attempts. Legal-only assertion URG has 13 successes and zero
failures; expected-negative assertion failures are isolated.

**Decision: Linux DV / Code Coverage signoff OPEN (RAW_100_OPEN).** Strict 100%
Adjusted coverage is not achieved. No product RTL or frozen algorithm changed.
Real XPM, GT Wizard, Vivado timing/PPA, FPGA, board/RF, and physical QAM256
signoff remain NOT RUN.

Detailed report:
`docs/verification/thermo5-tx-linux-final-signoff-round13-20261107.md`.
Machine-readable source/VDB/formal/regression and log-hash index:
`docs/verification/data/thermo5-r13/thermo5_tx_r13_final_coverage_manifest.json`.
Candidate review with current-source proof hashes:
`docs/verification/data/thermo5-r13/thermo5_tx_r13_final_waiver_reproof_review.csv`.
The initial Round 13 snapshot below has been superseded where it described the
tool environment and current run status; it remains as historical context.

## Superseded execution snapshot: Thermo5 TX Final Coverage Closure Round 13 (2026-11-07)

## Previous execution state: Thermo5 TX Linux DV closure Round 12 (2026-11-06)

Latest integrated `thermo5` base is `73577475230a9c4e51273ac7071437f0a7373d48`;
the tested closure branch is `codex/thermo5-linux-dv-signoff-closure` at
`a03c2ddf2b997a3aff7ea54acdd2f6e2f6cdcce0`, three verification-only commits
ahead. All 21 product RTL hashes match the integrated base. Product profile:
Centered-Cubic x2+x2, EF2 ORDER=2 / STEP=5120 / 20-bit, DPD_MAX_TAPS=1 with
Identity reset image, AXI-Lite, Generic FIFO. The 97-input compile manifest
fingerprint is `9f5e2d49d42795bb4b38f62b909cc690dcb726f1217efcdc4cd50029a0d4184a`.

Gate 1 Functional criteria PASS at this product SHA: 230 legal product tests
plus two separate expected-negative tests pass; Python reference tests are
64/64; legally applicable Functional Coverage is 436/436 across 16/16 groups;
the seven named system crosses pass; all 232 expected queues drain; and direct
SV Unified Scoreboard mutation detection passes 6/6. Legal assertion
regression has zero failures, with two `q1_tail` properties still uncovered
and without attempts.

Fresh same-input Raw/Adjusted URG: Branch 524/637, Condition 657/849, Line
3338/3796, Toggle 91288/104480, FSM states 13/13 and transitions 22/22.
Adjusted equals Raw because there are zero approved waivers and zero active
Exclusions. There are 13,955 open code-bin records grouped into 415 OPEN
root-cause tasks; the inherited plan says 416, so the task-ledger discrepancy
remains explicit. The fail-closed gate is `RAW_100_OPEN`.

Separate Round 12 What-if analysis (not official coverage/signoff) used the
same one Design VDB + 232 Test VDBs and a strict analysis-only `.el` containing
361 exact candidate bins (normalized SHA-256
`9a4c29b2ec8ac8392057621a0d65f43fdd9a40abdda9140623e9a94702ee7fbb`). The final
Raw/Adjusted inventories were rerun and matched. URG reports show Branch 524/536,
Condition 657/741, Line 3338/3644, Toggle 91288/104480, FSM states 13/13 and
transitions 22/22. The remaining exact OPEN set is 13,594 bins: Branch 12,
Condition 84, Line 306, Toggle 13,192. GitHub has 371 waiver rows versus 369
local; the two remote-only rows are current Raw HITs, not missing candidates.
No official waiver status or exclusion changed. Full report:
`docs/verification/thermo5-tx-round12-waiver-what-if-20261106.md`.

Waiver audit: two old candidates are archived as Raw hits; 369 remain PENDING
(361 configuration candidates, four Formal candidates, four stale-context
unresolved), 0 approved, 0 rejected. The generated `.el` has no active
directives. No independent Reviewer approval is recorded.

Formal: product AXI-Lite outstanding saturation/underflow run is
INCONCLUSIVE (all five assertions and both guard Covers unresolved at effort
limit). The separate DPD counter budget proof passes in its scoped harness.
DPD Identity arithmetic/output-under-stall proof passes in its scoped leaf
harness, but excludes config mailbox/CDC/full TX chain. COMMIT → Pending →
Apply → ACK → DONE and full-chain DPD Identity remain OPEN. Do not infer FPGA
or physical signoff: real XPM/GT Wizard, integrated CDC/RDC, Vivado PPA/timing,
board/RF and physical QAM256 were not run.

Full report and machine evidence:
`docs/verification/thermo5-tx-linux-final-closure-round12-20261106.md` and
`docs/verification/data/thermo5-r12/`. VDBs and tool logs are under ignored
`runs/thermo5_linux_dv_signoff_gate1/source_a03c2/`.

Next: review the 361 What-if candidates and the 13,594-bin root-cause ledger;
start with the 12 remaining Branch bins, then targeted Conditions and Lines.
Audit the 8,312 fixed-configuration Toggle candidates before proposing any
exact exclusions; keep the high-counter and 130 CDC residual Toggle bins
open pending stimulus or reachability evidence. Reconcile the 415/416 task
count, obtain independent exact-bin waiver approval, and split the outstanding
counter proof into product-bound lemmas without strengthening legal stimulus
assumptions. Keep full-chain Commit/DPD and the two `q1_tail` attempts open.

## Previous execution state: Thermo5 Branch Consolidation (2026-11-06)

`thermo5` now contains PR #40 and #41. PR #40 merged as
`f8b14df743eeb6facfd0378b402f1670a6cf9b0f`; PR #41 merged as
`8fddad5ba59814d9a0b95a9d94b88e7036efc16f` (tree
`76b082af1c94a1082f3c68cc64fa42c1b63c6838`). PRs #27–#39 were commented as
superseded by the integrated snapshots and closed. Their remote branch refs
remain intact and recoverable; the available GitHub connector has no branch
ref deletion operation.

The branch/patch audit and final post-merge record are in
`docs/verification/thermo5-branch-consolidation-audit-20261106.md`,
`docs/verification/thermo5-branch-consolidation-postmerge-20261106.md`, and
their adjacent JSON manifests. All 404 paths touched by PR #27–#39 are present
in the final tree; 278 blobs match exactly and 303/404 reverse-patch checks
pass. The remaining 101 files evolved and are not mechanically proven by the
original patches; their refs remain recoverable. Parallel PR #36/#37 Formal
changes were reviewed with their inconclusive/scoped limits preserved. The
independent dirty Formal worktree and stash are unchanged.

The requested post-merge Linux matrix passed from the exact product source
SHA: Generic FIFO and AXI-Lite VCS, System Random 110/110, DPD/Gain/Profile
60/60, randomized Reset 24/24 and COMMIT 24/24, and Python 64/64. All 96
compile-input file hashes and all 21 product RTL hashes match the final
merged source; the compile fingerprint is
`08e62a87420ee9a9acce7724d2cca3c909f8cb7265dac22563522ac97a74b300`.

The retained same-manifest Raw/Adjusted URG remains valid for this unchanged
source fingerprint: Branch 524/637, Condition 657/849, Line 3338/3796,
Toggle 91112/104480, FSM states 13/13 and transitions 18/22. Legal applicable
Functional Coverage is 436/436 and all seven named system crosses remain
closed. Waivers remain 371 pending, 0 approved, 0 active exclusions; the gate
is still `RAW_100_OPEN`. Counter Formal remains INCONCLUSIVE; scoped
frame-tail/DPD evidence does not close full-chain proof. Direct SV scoreboard
mutation, real XPM/GT Wizard, Vivado PPA/timing, and physical RF/QAM256 remain
open or not run. No RTL or frozen algorithm changed during consolidation.

No force push or remote branch deletion was performed. The five independent
long-lived/history branches remain preserved: `main`, `thermo5`, `thermo3`,
`dsm`, and `dv-de-portfolio-20261006`.

## Previous execution snapshot: TX Final Verification Convergence Round 11 (2026-11-06)

Working branch `codex/thermo5-final-verification-round11`; local simulation source commit `d823654cba715e9093bb8cc08e6d819e8ae1365f`; the published code commit
`cd9532a7d805f2f60250f2ef687a15711a9c485e` has the identical source tree `244b49c4daf1561806d7f02d6dfb560227757571` and is directly stacked
on PR #40 HEAD `330815a5db5a26af50de81aff0c304dea714ead3`. PR #40 remains
Draft/Open and unmerged. Its 266 changed paths include all 255 unique paths
from PRs #27–#39. Product RTL, frozen TX algorithm, RX, and AI-DPD are unchanged.

Product profile: Centered-Cubic x2+x2; EF2 ORDER=2, STEP=5120, 20-bit state;
DPD_MAX_TAPS=1 with Identity reset image; AXI-Lite; Generic FIFO. VCS
V-2023.12-SP1_Full64, URG V-2023.12-SP1, VC Formal V-2023.12-SP2_Full64,
Python 3.12.13. The 96-file compile-input fingerprint is
`08e62a87420ee9a9acce7724d2cca3c909f8cb7265dac22563522ac97a74b300`; all
listed compile files and all 21 Product RTL files match the current source.

Status:

- **Source and regression baseline: PASS for the stated package.** Fresh Generic
  FIFO and AXI-Lite product VCS suites passed. System Random passed 110/110;
  DPD/Gain/Profile 60/60; randomized Reset/COMMIT 24/24 each; Python tests
  64/64. The previous 195-path/193-test discrepancy is resolved: two inputs
  were design VDBs, not test VDBs. Current coverage uses 449 test VDBs plus one
  fresh design VDB. 231 retained test VDBs match the current compile-input
  fingerprint; 218 test VDBs are from fresh current-source campaigns.
- **Named Functional Coverage crosses: PASS.** All seven crosses are closed at
  60/60, 2/2, 4/4, 1/1, 1/1, 1/1 and 1/1. Source-gap/PA-stall/FIFO-full and
  RUN/prefill/source-gap use `(Epoch, Packet ID)` state. STOP/TLAST/Drain
  requires strict STOP < accepted TLAST < Drain. Cross-packet and TLAST-before-
  STOP negative checks passed. Legal applicable bins are 436/436; 16/16 groups
  report 100%.
- **Unified Scoreboard: PARTIAL.** Source/CDC metadata and indexing, all 32 EF2
  lanes, configuration event causality, Reset Epoch clearing, and drain checks
  are implemented/exercised. Offline Python mutation tests pass for missing,
  duplicate, reordered, wrong-Frame-ID and early-Apply traces. Direct SV
  Unified Scoreboard mutation injection remains OPEN.
- **DUT Code Coverage: OPEN.** Same-manifest Raw and Adjusted are identical:
  Branch 524/637, Condition 657/849, Line 3338/3796, Toggle 91112/104480,
  FSM states 13/13 and transitions 18/22. 14,135 records remain OPEN across
  416 root-cause tasks. Waivers: 371 PENDING, 0 APPROVED, 0 rejected, 0 active
  exclusions. Gate remains `RAW_100_OPEN`.
- **Assertions/Formal: OPEN.** Legal-only URG: 13 successes, zero failures, two
  uncovered and two without attempts. Both no-attempt properties are the
  centered interpolator `q1_tail` assertion at line 310. Expected-negative
  URG separately records three checker-confirmed RTL assertion failures.
  Focused AXI-Lite cfg Formal passes 4/4 assertions with zero assumptions and
  black boxes; outstanding-counter assertions/target Covers remain
  INCONCLUSIVE. Scoped `q1_tail` and DPD Identity evidence does not close Raw
  bins or prove the full chain. No INCONCLUSIVE result is waived.
- **Outside Linux / NOT_RUN:** real XPM and GT Wizard simulation, Vivado routed
  timing/PPA/power, physical RF and QAM256 BER.

Round 11 report and machine-readable source, VDB, coverage, Formal, assertion,
waiver, and log-hash evidence:
`docs/verification/thermo5-tx-final-verification-round11-20261106.md` and
`docs/verification/data/thermo5-r11/thermo5-tx-final-verification-round11-20261106.json`.
Raw logs, VDBs, and full URG trees remain under ignored `runs/`.

PR #41 is open as a Draft stacked on PR #40 and is mergeable; it has not been
merged. Next, review direct SV scoreboard mutation checks, reachable code-bin
closure, counter guard Formal, full-chain DPD Identity Formal, and independent
review of any exact waiver candidate. Do not call this a final Linux, FPGA, or
physical signoff.

## Previous execution snapshot: TX final integration and staged Oracle (2026-11-04)

Working branch `codex/thermo5-final-integration` now has implementation commit
`7e1ab1930921be1b293d8c59323611ef0b3f9359`, based on integrated branch head
`d2b5a1217707514d6d48047ff66f25f7c651000a`. The local cumulative branch
contains the recent UVM event-bus/unified-scoreboard and Formal/waiver changes.
It is not merged into or pushed to `thermo5`.

The independent Python monitor-trace Oracle now checks accepted CDC samples
against source AXIS transactions, reconstructs the 32-lane EF2 input from
source/frame configuration and checks it, then checks four-plane PA output.
It does not use DUT internal DSP values to build expected data. On the retained
product-profile traces, 228/228 replays passed: 13,328 CDC words, 13,328 EF2
words and 13,328 PA words matched; zero unexpected underflows. Python tests
passed 61/61. Fresh VCS V-2023.12-SP1 Generic-FIFO core and AXI-Lite product
regressions passed at this source SHA; exact commands and log hashes are in
`thermo5-tx-final-integration-20261104.md` and its JSON evidence.

Roadmap status:

- **P0 PASS locally:** one reproducible integration SHA and fresh product
  regressions. Upstream branch integration is not performed.
- **P1 PARTIAL:** UVM has a transaction event bus, epoch/index-aware
  scoreboard and CDC source checker; the independent Python replay now checks
  CDC, EF2 and PA stages. EF2 numeric prediction is offline rather than in a
  live UVM expected queue, so the requested unified online stage checker is
  still open.
- **P2 PARTIAL:** the 110-seed system suite and separate DPD, COMMIT and reset
  campaigns pass, but do not form a complete Cartesian system-cross matrix.
  DPD is Identity in the 110-seed baseline, and the long-frame STOP plus PA
  stall pairing remains an unresolved testbench deadlock.
- **P3 OPEN:** Raw/Adjusted DUT coverage is 524/637 Branch, 657/849 Condition,
  3338/3796 Line and 91112/104480 Toggle; no waivers are approved and the
  gate remains `RAW_100_OPEN`. Two legal `q1_tail` DUT assertions remain
  unattempted. Outstanding-counter and full-chain DPD Identity Formal remain
  inconclusive/open. The current Raw URG functional audit passes 412/412
  legal-product rows (206 distinct bins, 13 groups); the new system cross
  matrix is still partial. No real XPM, GT Wizard, FPGA timing/PPA or physical
  RF signoff was run.

The detailed snapshot records Raw and Adjusted as identical, 371 pending waiver
candidates, exact assertion separation, Formal scope, mutation outcomes, and
all remaining boundaries. Do not describe this as complete FPGA or TX
signoff. Next: close the online EF2 expected queue and unresolved legal
scenario pairing, then continue exact-bin coverage/Formal/waiver review. The
source-level status and evidence index are in
`docs/verification/thermo5-tx-final-integration-20261104.md`.

## Previous execution state: TX UVM observation event bus (2026-11-04)

Started from PR #38 head `184c68b6d704998f5126a75a8f86d7577bb69a1a` on the
independent branch `codex/thermo5-tx-platform-observation`. Implementation
commit `8a70597245a7ff18fd7eabb1bda714d0974be4f5` adds passive CDC, DSP, and
EF2-input observers and a typed UVM event bus carrying accepted AXIS, AXI-Lite,
PA, and internal observation events to Functional Coverage and JSONL Trace.
The Control Agent is now referenced by the Virtual Sequencer. No product RTL,
default algorithm, RX, AI-DPD, or FPGA implementation changed.

VCS V-2023.12-SP1 product-config compile and the AXI-Lite random-packet test
passed at seed 491802: UVM errors/fatals 0, source/CDC/EF2/PA counts
32/56/56/56, Register Predictor mismatches 0. The JSONL Trace replay passed
56/56 PA words with zero underflow; the Python suite passed 60/60. Evidence:
`thermo5-tx-observation-bus-round1-20261104.md` and its JSON manifest.
The non-AXI bit-true test also passed at seed 491803 with 56/56 PA words
matched by the existing static scoreboard and matching event-bus counts.

This is a partial platform milestone. The online dynamic expected queue and
stage-by-stage independent checks are still open. The existing PA Scoreboard
still checks the static bit-true vectors; the Python model remains offline.
Legacy configuration/status Trace sampling is not yet fully routed through
the event bus. The one-test event-kind coverage is not a product coverage
signoff. Continue with a transaction/epoch manager and independent expected
queue before expanding scenario Cross Coverage.

## Previous execution state: Thermo5 TX Linux coverage/formal closure (2026-11-03)

The product remains frozen at RTL source SHA
1236d49c72360aa62e316aea147528d93a1b3705: Centered-Cubic x2+x2, EF2
ORDER=2/STEP=5120/20-bit state, DPD_MAX_TAPS=1 with Identity reset image,
AXI-Lite and Generic FIFO. No RX, AI-DPD, product RTL/algorithm or Vivado
physical implementation work is in scope.

The two focused Condition Formal dispositions are published as Draft PR #33,
`codex/thermo5-tx-focused-condition-formal-closure`, stacked on PR #32 head
`96ac24b622a1d21b344de79e4d19adc555ee6a92`. PR #33 remains unmerged.

The scoped 16-lane DPD vector output stall-hold proof (33/33 assertions, 17
non-vacuous, 3/3 Covers) is the subject of Draft PR #34,
`codex/thermo5-tx-dpd-payload-hold-formal`, stacked on PR #33 and not merged.

Draft PR #36 is a separate outstanding-counter follow-up stacked on PR #35.
Its product-bound outstanding-counter
properties and exact saturation/underflow guard Covers remain INCONCLUSIVE;
the two Raw Branch records remain OPEN and are not waived.

Draft PR #38, `codex/thermo5-tx-cdc-data-empty-formal`, is stacked on PR #37
and not merged. On
clean code SHA `dffcd94f95ed6dd455dd892b49391e102594cb4b`, VC Formal proved the
exact `0/1/1/1/1` Condition tuple at
`dsm_axis14_to_core8_cdc.sv:113` unreachable because the production Generic
FIFO defines `rd_valid = !rd_empty`. Source acceptance, nonempty FIFO data and
`core_data_empty` Covers were reached; the exact tuple Cover was uncoverable.
The Raw bin remains visible and unhit; no URG or denominator change was made.
No waiver is approved and no exclusion is active. Report and hashes are in
`thermo5-tx-cdc-data-empty-formal-20261103.md` and its JSON evidence.

Draft PR #37, `codex/thermo5-tx-frame-tail-condition-formal`, is stacked on
PR #35 and not merged. On clean verification-source SHA
`2715b7a99042b3cd261884e53a82f287fe243ec6`, VC Formal V-2023.12-SP2 passed a
composed two-stage centered-cubic metadata proof and a separate runtime-reset
proof. The two exact reset-low line-309 Condition Covers are uncoverable with
non-vacuous reset-empty assertions and queue-full/runtime-reset witnesses. The
stage-2 active line-309 Condition Cover is uncoverable in the composed
interpolator chain under the 56-sample DSP-frame / 448-sample packet contract,
with non-vacuous frame-start, packet-end, tail and output Covers. The composed
proof omits the intervening elastic FIFOs and DPD pipeline, so all three Raw
rows remain present and OPEN pending independent waiver review; no `.el`, Raw
or Adjusted change was made. Exact mapping, commands and hashes are in
`thermo5-tx-frame-tail-condition-formal-20261103.md` and its JSON evidence.
It proves the vector leaf protocol only; full-chain DPD Identity remains OPEN.

A follow-up branch `codex/thermo5-tx-dpd-identity-stall-formal` is stacked on
PR #34 and is being published as a separate Draft PR. On clean Formal-input
commit `e21c1ece205b633809e1dfd84d275936294b6378`, a composed production
`dpd_memory_poly` proof verifies the one-tap Q14 Identity datapath under
arbitrary output stalls: 41/41 internal base lemmas and 4/4 final output,
latency, and saturation assertions prove; 4/4 endpoint/stall/recovery Covers
are reached. The single legal source payload-hold assumption is non-vacuous;
there are zero black boxes and zero selected setup violations. This remains a
DPD leaf proof: AXI shadow/COMMIT, mailbox, CDC, pending/active epoch, and full
TX composition remain OPEN. Full detail and hashes are in
`thermo5-tx-dpd-identity-stall-formal-20261103.md` and its JSON evidence.

### Current Raw/Adjusted coverage

The latest same-list Raw/Adjusted URG report uses one design VDB and 247 unique
test VDB trees: 243 legal positive, two expected negative, and two additional
legal directed cases. It is retained mixed-provenance evidence, not 247 fresh
runs from one verification-source SHA. The prior STATUS-mismatched 16-point
gap sweep is excluded. Raw equals Adjusted: approved waivers=0 and active
Exclusions=0. Results are Branch 525/637, Condition 658/849, Line 3351/3796,
Toggle 84340/104480, FSM states 13/13, transitions 17/22, and legal applicable
functional bins 392/392. The gate remains RAW_100_OPEN. The 20,893-record
open-bin snapshot has two subsequent exact reachability dispositions; 20,891
other code records remain OPEN. Raw/Adjusted hits and denominators are
unchanged, and no code-coverage delta was gained over the 246-test checkpoint.

### Assertion closure update

A separate legal-positive assertion URG report over 243 positive VDBs has 13
DUT successes and zero failures. Two DUT properties have no legal attempts:
assert(q1_tail) at rtl/interp/dsm_interp_x2_centered_cubic_vector.sv:310,
one for each Centered-Cubic stage. A separate corrected illegal-frame test
(seed 420102) observed the CDC frame-alignment assertion once and each stage's
frame-tail assertion once, then checked sticky protocol-error recovery by
public reset. UVM warnings/errors/fatals were zero. The fail-closed checker
tools/hw/check_thermo5_axil_illegal_frame.py verifies exact instances/counts
and rejects unexpected RTL assertion failures; its four mutation-focused unit
tests pass. Legal and expected-negative assertion outcomes remain separate.

### Formal and waivers

The local one-tap Identity DPD leaf proof passed 5/5 assertions and 3/3 Covers,
with zero black boxes and no environment assumptions. It fixes the Q14 unity
coefficient image and ties out_ready high; it does not cover stalls or AXI
commit/epoch control. Full-chain DPD Identity remains INCONCLUSIVE/OPEN. The
continuous-source outstanding-counter proofs and exact guard Covers remain
INCONCLUSIVE. A final extended product-bound run used a 22-minute global limit
and completed in 1,364.76 seconds: saturation/underflow assertions were
INCONCLUSIVE at depths 231/122, and the exact guard Covers at depths 196/126.
The proof used zero assumptions and zero black boxes; the source/core/output
activity Covers were reached. The two Raw Branches remain OPEN. All 371 waiver
candidates remain PENDING, with zero approvals and no active `.el`
Exclusions.

The waiver inventory was rebound in Review Round 7 after the focused Formal
Review JSON was updated. The audit uses the 247-test Raw ledger and current
compile/VDB manifests; 371 candidates remain pending (361 configuration and
10 Formal candidates), with zero approvals and zero active `.el` directives.
See `docs/verification/thermo5-tx-waiver-review-round7.md`.

Two earlier exact Raw Condition roots are `PROVEN_UNREACHABLE` by focused
VC Formal runs against the same 247-test Raw report. At
`dpd_vector16_memory_poly.sv:93`, the DPD ready/valid tuple `0/1` has a proven
non-vacuous `!out_valid -> in_ready` assertion and reached input/output/stall
activity Covers; the exact bad-tuple Cover is uncoverable. At
`thermo5_dpd_axi_lite_cfg.sv:93`, the `write_fire` tuple `0/1/1` has a proven
non-vacuous BVALID exclusion assertion and reached normal write/response
Covers; its exact tuple Cover is uncoverable. Both Raw bins remain unhit and
retained, with zero waivers and no `.el` exclusions. The former monolithic DPD full-output hold proof was INCONCLUSIVE at depth 15
and a later aggregate attempt at depth 294. A scoped vector-leaf proof now
splits the 512-bit payload into 16 lane properties and proves all lane payload
holds, metadata hold and lane-valid lockstep (33/33 assertions; 17 payload/
metadata assertions non-vacuous; 3/3 Covers; no assumptions or black boxes).
This closes the vector leaf's stall-hold protocol only; full-chain DPD Identity
arithmetic and COMMIT/CDC/epoch behavior remain OPEN. Raw URG remains unchanged.
See `thermo5-tx-dpd-payload-hold-formal-20261103.md` and its evidence JSON.

A separate composed one-tap Identity DPD leaf proof now closes local arithmetic,
sample alignment, output latency, and no-saturation under arbitrary output
stalls. It proves 41 internal lemmas in the base run, then keeps the four final
output/saturation goals active; all four prove and all four endpoint/stall/
recovery Covers hit. The legal source payload-hold assumption is non-vacuous;
zero black boxes and zero selected setup violations. The AXI shadow/COMMIT,
mailbox, CDC, pending/active epoch, and full TX proof remain OPEN. See
`thermo5-tx-dpd-identity-stall-formal-20261103.md` and its evidence JSON.

A further 311.08-second VC Formal run on branch `codex/thermo5-tx-outstanding-capacity-formal` added arbitrary legal AXIS source bubbles and a candidate 29-slot pipeline bound. The generated-array EF2 hierarchical reference that previously caused a false counterexample was removed after VC Formal trace checking identified it as UNDRIVEN. The corrected full run has zero setup issues and zero black boxes; the legal source-hold assumption is non-vacuous and arbitrary source-bubble Cover reaches depth 4. However, all five assertions remain INCONCLUSIVE at depths 34-46, and both exact guard Covers remain INCONCLUSIVE at depths 34/38. The candidate slot constant is not proof evidence. Both exact Raw Branches stay OPEN; Raw URG is unchanged, all waivers remain pending, and there is no coverage delta. Evidence is indexed in `docs/verification/thermo5-tx-outstanding-capacity-formal-followup-20261103.md` and its adjacent JSON.

### Checks, evidence, and next action

Checks: targeted illegal-frame VCS test PASS with exact expected failures;
the integrated AXI-Lite negative Make target and independent log checker PASS;
hardware utility tests 42/42 PASS; Formal Identity no-stall leaf proof PASS
within scope; composed DPD Identity under-stall leaf proof PASS within scope;
focused DPD ready/valid and AXI-Lite write-fire exact-bin Formal
dispositions PASS;
same-list Raw/Adjusted URG and gate PASS (RAW_100_OPEN); extended
counter Formal completed INCONCLUSIVE; `py_compile`, JSON validation, and
`git diff --check` PASS. Full UVM regression was not rerun.
Exact logs, VDBs and tool reports remain under ignored runs/; compact hashes
and commands are in the
assertion/DPD follow-up document and current Linux system signoff evidence JSON.
The extended outstanding Formal property matrix and tool/log hashes are indexed
in `docs/verification/thermo5-tx-outstanding-formal-extended-20261103.md` and
its adjacent JSON evidence file.

Do not spend more random seeds on the unchanged coverage gaps. Next, review the
three line-309 Condition records against the exact product metadata pass-through
through both elastic FIFOs and the DPD pipeline; keep the Raw rows OPEN and all
waivers pending until that review is recorded. Then select the next exact
Reset/State-Hold root by source position. Continue to treat the outstanding
counter as INCONCLUSIVE, with both guard goals OPEN and no source-gap or
PA-stall bound. The line-93 DPD condition root is formally dispositioned; its
Raw miss remains visible. Real XPM, GT Wizard, FPGA PPA/routed timing and
physical RF/QAM256 remain outside Linux signoff. Do not merge PRs or modify
the frozen TX algorithm.

## Previous execution state: TX branch consolidation and cleanup (2026-11-02)

## Previous execution state: Thermo5 TX branch consolidation and cleanup (2026-11-02)

TX Coverage Closure Round 1 (PR #24) and System UVM Phase 0–2 (PR #25) have
both been merged into `thermo5`. PR #24 merged at
`b42986ee31a8af5dc76cf6263454838ec23ba1b6`; PR #25 merged at
`50d4455a98c18f230ffe83f4263e9b92e652e440`. PR #25's correction commit
`7345a62340af7c97e1dadbae7f3af903fc26f836` fixed the CI indentation error;
the Python reference suite passed 51/51, and the GitHub digital-verification
and repository-hygiene workflows passed.

System UVM Phase 0–2 remains **PARTIAL**. Open items include timed source-gap
behavior, reset inside a partially assembled DSP frame, Python STOP/Drain
state assertions, an independent core STATUS predictor, constrained-random
stimulus/seed replay, and Formal/Mutation checks. No DUT code coverage or
final system signoff is claimed. See the PR #25 evidence index and report.

**Workspace cleanup:** `make -C dv/uvm/sim clean` removes generated VCS/URG
VDBs, VC Formal learn/runtime directories, simulator compilation caches,
Verdi/VC Formal scratch files, and waveform dumps. It retains logs, vectors,
manifests, and reports under `runs/` for auditability. VDBs must be
regenerated with VCS before another URG merge. `.gitignore` covers recurring
tool outputs. The cleanup command and post-clean scan passed locally.

**Next:** close the listed Phase 2 verification gaps in a new reviewable
change; keep future coverage/signoff claims tied to exact source and tool
evidence.

## Previous execution state: TX System UVM Phase 0–2 (2026-11-02)

Earlier frontier snapshots and Round 1 history follow.
## Previous execution state: TX coverage closure Round 1 (2026-11-01)

Round 1 is **PARTIAL / RAW_100_OPEN** on baseline `88c9682501fd60bb14e6ea9b1f569f8eeb97e708`. Product source SHA remains `19d295360aa6438f4af20e7a6ab44bfebf2fc1ea`: Centered-Cubic x2+x2, EF2 ORDER=2/STEP=5120/20-bit state, DPD_MAX_TAPS=1 Identity DPD, Generic FIFO, AXI-Lite TX.

Current Raw and Adjusted URG used the same design VDB plus 27 test VDBs; zero exclusions are active, so Adjusted equals Raw. Coverage: Branch 525/637, Condition 610/849, Line 3351/3796, Toggle 84343/104480; FSM states 13/13, transitions 22/22; legal applicable Functional Coverage 210/210. Tracked VDB/report manifests, Raw/Adjusted summaries and gate output are under `docs/verification/data/thermo5-tx-round1-*`; the VDB payload and full tool logs remain local under `runs/thermo5_coverage_closure_round1/` and are SHA-indexed in the closure report.

The mailbox stability branch at `thermo5_dpd_axi_lite_cfg.sv:364` is hit only by a separate expected-negative fault test. It is under `ifndef SYNTHESIS`, not synthesized product logic. The outstanding saturation/underflow guard branches at `tid32_thermo5_axi_lite_axis_frontend_tx.sv:203-204` remain OPEN: legal traffic peaked at 28 outstanding; existing VC Formal assertion/cover results are INCONCLUSIVE. The legal 112-word stress test is bit-true and records 112 core accepts and 112 output accepts.

A current-Raw-URG join lists all 131 exact OPEN condition bins in 71 task groups: 127 Reset Release/State Hold and 4 Interpolator Empty/Blocked. Every joined bin remains Not Covered; Condition is unchanged at 610/849. No broad seed sweep is planned without a new exact-bin stimulus hypothesis.

The waiver pipeline is fail-closed. There are 371 PENDING candidates, zero approved/rejected, and no active `.el` Exclusions. Legal-only assertions have 13 DUT successes, zero failures, two uncovered and two without-attempt records; the latter identify the two stages of the malformed frame-end defense. Expected negative assertions are reported separately. Raw union assertions include two expected negative DUT assertion failures and must not be called a legal Assertion PASS.

**Checks:** hardware utility tests 31/31 PASS; Python `compileall` PASS; exact condition audit 71/131 PASS; existing VCS V-2023.12-SP1 compile and legal/negative runs are recorded with hashes. A new compile attempt on 2026-11-01 could not obtain a VCS license and was not counted as PASS. No new uncompiled counter-guard test was retained.

**Next:** when a VCS/VC Formal license is available, finish the two outstanding counter guard roots with either a real exact legal witness or a separate fault-injection Negative Regression plus independent checker, and do not treat it as legal coverage. Then create new exact-condition stimulus hypotheses and refresh the VDB manifests. Keep Line/Toggle specialization for a later round; RX, AI-DPD and Vivado remain out of scope.

## Previous execution state: 13-test TX coverage refresh and audited closure queue (2026-10-31)

The frozen product RTL is at SHA `19d295360aa6438f4af20e7a6ab44bfebf2fc1ea`: Centered-Cubic x2+x2, EF2 ORDER=2/STEP=5120, 20-bit state, 32 chronological lanes, DPD_MAX_TAPS=1, identity reset image, AXI-Lite product frontend, and Generic FIFO for Linux. No product algorithm, RX, or AI-DPD RTL changed. Verification files and documentation are worktree changes; their exact compile inputs are hash-bound in the current VCS source manifest.

A fresh VCS V-2023.12-SP1 compile and 13 focused positive UVM tests passed, including the new legal AXI-Lite one-tap DPD saturation test (seed 620131). The test writes a legal non-identity coefficient image, checks all four output planes against generated Python bit-true vectors, observes 56 words/one TLAST, and exercises I/Q positive and negative saturation on all 16 DPD lanes (873 saturated samples in the model). Existing 12 tests were replayed on the same fresh compile. Their merge-to-13 delta is +80 Branch, +16 Condition, +144 Line, +654 Toggle. Full UVM regression was not repeated.

The current AXI-Lite frontend Raw URG has 210/214 scoreable functional records covered; all 210 legal positive records are hit. Four zero-hit Raw records are two illegal-only bins duplicated in type/monitor views; the separate negative regression hits them (49 bad-frame and 1 malformed-early hit). Twelve pre-existing URG-model Illegal/Excluded records remain visible. No functional bin or denominator was removed.

Raw DUT code coverage and adjusted coverage are identical, with zero approved waivers and zero active `.el` exclusions. The fail-closed gate is `RAW_100_OPEN`:

| Metric | Raw covered / total | Unhit |
|---|---:|---:|
| Branch | 520/637 (81.6327%) | 117 |
| Condition | 601/849 (70.7892%) | 248 |
| Line | 3,334/3,796 (87.8293%) | 462 |
| Toggle | 83,575/104,480 (79.9914%) | 20,905 |
| FSM states / transitions | 13/13; 22/22 | 0 |
| DUT assertions | 13 success / 15 attempted | 2 uncovered; 2 without attempts |

The current-source ledger retains all 21,732 unhit Raw records in 470 grouped tasks: 48 Branch, 107 Condition, 114 Line, 201 Toggle. Five exact records are `PROVEN_UNREACHABLE` under their reviewed source-bound Formal evidence; all remain in Raw. They are the aligned 32-beat CDC end false arm, CDC outer-case default, AXI-Lite write-case default Branch, coefficient-read default Branch, and the matching default Line. The other 21,727 records and 465 tasks remain OPEN. Root-cause labels are triage only. Current review artifacts and checksums are linked from `docs/verification/data/thermo5-tx-coverage-closure-index.json`.

Formal status is deliberately limited. The full identity-DPD payload equivalence property remains INCONCLUSIVE at depth 252. A new identity-only DPD saturation harness proves four no-clamp assertions and finds the four clamp Covers uncoverable under the reset-loaded unity coefficient, but AXI-Lite permits runtime coefficient writes; therefore this result does not disposition product Raw bins. The legal AXI-Lite stress test now hits those clamp paths. The PAIR_LOOKAHEAD exact-parameter run reported two proven assertions and two uncoverable Covers, but VC Formal explicitly marked both goals tautological; all four corresponding Raw branch bins remain OPEN. The source-bound Formal review closes five exact records; the AXI-Lite tuple condition assertion lacks a non-vacuous witness and stays OPEN.

Mutation verification passed at VCS V-2023.12-SP1: baseline bit-true test PASS; `late_gain` and EF2 `plane_swap` mutants were both detected by the independent `[BITTRUE]` scoreboard. This demonstrates those checker paths only, not all fault classes. A 16-cycle AXI source gap still fails the independent checker with 54 underflows (112 output words, no protocol errors); the interface has no maximum-gap contract, so this remains OPEN.

Scope remains focused frontend coverage, not full-system TX signoff. The separate one-test behavioral GT Parent report has no payload checker. Real XPM and GT Wizard simulation, full parent TX payload checking, EF2 identity Formal convergence, remaining reachable Branch/Condition/Line/Toggle closure, FPGA PPA, and physical QAM256 BER remain OPEN. Do not claim final signoff or 100% Raw/adjusted code coverage.

**Next:** use the source-position task table to target the highest-value legal Branch/Condition gap with an independent checker and DUT event. If a round produces no new valid Raw hits, stop seed sweeping and investigate reachability or monitor/bin mapping. Keep all candidate branches OPEN until exact evidence closes them.

## Previous execution state: Phase 0 and Phase 1 Linux complete (2026-10-30)

The working branch `codex/thermo5-tx-final-closure` started at exact PR #7
head `f5394c3eaa6d283caf91c5c64b08a7d83c714a57`; PR #2–#7 ancestry is
continuous, and none were merged. Phase 0 source/evidence reconciliation and
Phase 1 Linux architecture studies are complete. PR #8 is open as a draft
stacked on PR #7 and is not merged; do not merge it.

The product contract is unchanged: Centered-Cubic x2+x2, EF2 ORDER=2,
STEP=5120, 20-bit state, 32 chronological lanes, four planes, one-tap identity
DPD, Generic FIFO for Linux. No product algorithm/default, RX, AI-DPD, or
candidate parameter was changed. PR #7 product Raw remains 81.99%:
line 3,190/3,796, condition 583/846, branch 440/637, toggle 86,951/104,478,
FSM 13/13 states and 22/22 transitions; the then-reported functional tally was
170/174 raw and 170/170 applicable positive bins. A later complete Group
Report extraction found 40 omitted EF2 cross-bin records and corrected the
active count to 210/214, without changing URG data or the denominator. Raw
equals adjusted; there are zero waivers and zero
exclusions; status stays `RAW_100_OPEN`. No product VDB was regenerated or
merged during this study.

The common QAM256 benchmark used four development and four disjoint held-out
seeds, 12 symbols per seed, RMS 0.10, 4096 FFT, 512 CP, 584 active tones,
250 MHz bandwidth, 4097-tap receiver, and STEP=5120 for all four primary
architecture cells. Held-out EF2 + centered-cubic measured BER 21/224,256,
EVM 2.464%, SNDR 32.168 dB; causal interpolation measured about 20.8% EVM and
0.215 BER. First-order STEP=7168 remains a separate sensitivity point. These
are model-only rankings with no accepted product BER/BLER target.

The DPD ILA used development data to produce signed Q2.14 two-/four-tap images,
then tested four held-out seeds. The fitted 2-tap and 4-tap BER were
4.756e-5 and 7.135e-5 versus identity 4.162e-5; the BER confidence intervals
overlap. The fitted images passed 93,184-sample VCS bit-true RTL/oracle miters
with zero digital output saturation, but neither was promoted. Their PA/output
power and adjacent-band proxy results are in the ablation report/data; proxy
metrics are not standard ACLR or calibrated RF results.

The PAIR_LOOKAHEAD miter passed 4,096 cycles including directed exact negative
tie, positive and negative clamp, stalls, bubbles, and a drained midstream
reset; handshake/data and four EF2 states matched. Existing scoped Formal
equivalence is retained, but same-device synthesis timing/PPA was not run.

Checks for this follow-up: Python 3.12 unittest 44/44 PASS; fitted 2-tap and
4-tap DPD VCS miters PASS; PAIR_LOOKAHEAD VCS miter PASS; ablation and DPD
held-out model runs PASS; compact CSV/JSON/PSD/SVG package and SHA-256 evidence
manifest generated. Full product coverage/regression was intentionally not
repeated because its simulation inputs are unchanged from the source-linked
PR #7 evidence.

**Next:** review PR #8. Phase 2–6 TX coverage/formal closure, DPD identity
proof convergence, real XPM/GT Wizard, FPGA PPA/routed timing, and physical
QAM256 BER remain later OPEN work. Vivado is not available in this Linux flow.

The Gate 0–3 notes immediately below preserve the earlier closure checkpoints
for traceability; their source/configuration scopes do not change here.

Gate 0 remains **PASS for Linux Generic/behavioral scope** at verification
source `04550289e1ecb5fa0e38168869d4f2539929cb80`. Gate 1 equivalence tests
remain **PASS**…20636 tokens truncated…oreboard and code coverage | Generic and XPM bit24 long-stream simulation + separate URG + 16-lane audit PASS; raw coverage remains OPEN | Both FIFO builds passed 16,777,222 four-plane bit-true words, all16 counter resets, signed endpoints, and zero UVM errors/fatals. Same-binary URG confirms bit24 toggles both ways in all16 DPD lanes for each FIFO. Raw scores: generic87.01% (line87.09, condition76.46, toggle85.50, FSM100, branch73, assertion100); XPM80.18% (line76.99, condition67.89, toggle82.91, FSM90.91, branch62.37, assertion100). Bits25-31 remain reachable/open (224 directional misses per FIFO); raw coverage is not closed. XPM VDB used 2.5 GB oracle files staged on WSL ext4. Partial seeds610705-610708 remain excluded. |
| Exact XPM reset bins | Previous 464-trial phase grid PASS; fresh edge-observed 400-trial search PASS; target remains OPEN | New pre/post-`posedge core_clk` observation reports 5,464 stage1 edges, zero stage1+`rd_rst_i` edges, zero `stage1_valid->invalid` hits. Search is not a formal unreachability proof; no waiver. |
| Counter and other coverage gaps | Partial coverage remains OPEN | Bit23 and bit24 are closed on both FIFO models by same-binary URG and 16/16 lane-direction audits. Bits25-31 remain reachable/open. Generic interpolation clamp/condition bins and XPM vendor line/condition/branch/toggle gaps remain open. Do not waive reachable counters. |
| AXI-Lite configuration edge | Functional cases closed; raw coverage adjudicated, physical signoff OPEN | Current raw score98.21%; line315 tuples hit in separate legal tests; exact line88/write-default/parameter-guard dispositions are in the waiver ledger. OOC route and integrated CDC/RDC remain open. |
| Scoped VC Formal | Per-topic proofs PASS; full identity payload and FWFT OPEN | Fresh split-source results dated Oct19: reset3/3, bounded counter3/3, unbounded counter35/35, generic CDC7/7 with9/9 covers, interpolation16/16 with5/5 covers, XPM reset2/2, and XPM residual7/7 with9/9 covers PASS. The identity job has5 proven/13 inconclusive assertions after fixing stale s6 references. XPM FWFT proves state encoding and covers stage1/read; its reset-transition cover remains inconclusive. Fresh run manifests are under `runs/thermo5_formal_harness_split*20261019/`. |
| Exact missing-bin audit | AUDITED_OPEN | `runs/thermo5_coverage_reasons_20261007/`: every missing code/condition/signal and reason; exact XPM FSM transitions. Not an URG exclusion/signoff report. |
| SpyGlass | Zero errors/blackboxes; review OPEN |39 warnings +4 synthesis warnings; two physical reset-use/RDC items remain. See lint review. |
| Two real bug reconstructions | Fixed/faulty controls PASS | Both XSim and VCS reproduce historical AXI-Lite commit mechanisms on isolated copies. See bug walkthrough. |
| Fault injection | Four XSim mutants detected; VCS-UVM mutation status OPEN | Fresh XSim evidence `runs/thermo5_fault_detection_xsim_20261009/summary.txt`: PA-plane swap, stall corruption, late gain and stale FIFO reset all detected. New runner `dv/uvm/sim/run_thermo5_fault_detection_vcs.py`; the focused AXI-Lite VCS test now passes, but the separate VCS mutation suite has not been rerun. |
| Clean local CI syntax | PASS; hosted current-source CI OPEN | New clean scratch-copy syntax check `runs/thermo5_clean_ci_syntax_20261009/`; it is not a clean licensed regression nor a GitHub Actions result. Workflow syntax list includes the new runner/helper. |
| ASIC DC mapping | PASS | `runs/thermo5_asic_retest_20261006_2016/`: mapped Verilog/DDC/SDC/SVF, zero unmapped cells,544463 cells,170605 sequential; area507779.648216 library units. |
| ASIC pre-layout timing | Partial; constraints OPEN | Setup slack clk125 +6.79ns / clk218 +1.76ns; minimum reported hold0.00ns. Max-capacitance and zero leakage-target violations remain. TT/ideal clocks/assumed I/O budgets are not physical signoff. |
| RTL/netlist Formality LEC | PASS | `runs/thermo5_fm_restored_20261007_retry1/`:170869 matched compare points,0 unmatched,26148 SVF commands accepted/0 rejected. No DUT hierarchy blackbox paths. All170869 compare points equivalent, zero failing/aborted; PASS manifest and unchanged mapped artifacts. |
| Required Windows checks | Existing P0/IP smoke PASS; OOC12/14 | P0 XSim7/7 and IP smoke recorded PASS. Fresh Oct7 OOC reproduces mb_ef2 -0.093ns / mb_mash22 -0.688ns FAIL_TIMING; `syn/reports/ooc_xc7z020clg400_1_20261007_112340/summary_all.csv`. |
| FPGA parent/GT/board | OPEN | Direct route WNS +0.264ns / WHS +0.011ns under provisional budgets; two GT CDC-11 paths, real I/O, RX recovery, serial deskew and board/RF output remain OPEN. |

## Current-source package and exact remaining ledger

The Oct8 Rocky licensed package completed on its then-current dirty source with
digest `0e1d0d9040bb4f7aba2905295cf7f117d432a2fdf1b2ebfe38300674ca1089f8`
(202 RTL/DV source files). Coverage, scoped formal and historical bug controls
all PASS. Its same-binary 131075-word closure measured generic87.49% and
XPM80.27%. Bit18/19/20/21/22 long streams passed on generic and real XPM.
Latest bit22 raw URG scores are generic87.16% and XPM80.12%; reviewed adjusted
views are bit21-only at99.66%/96.71%, not100%. `sample_count[22:0]` toggles
both ways in all16 counters/FIFO. Later bit23 evidence is recorded separately;
bits31:24 remain reachable/open (256 directions/FIFO). The 4,194,309-word
integer oracle first matched all eight
files of its MATLAB-validated fixture. Seeds610078/610079 then passed
4,194,309 four-plane output words with zero UVM errors/fatals and the public
reset/all-counter check. Same-binary URG confirms bit22 in 16/16 instances for
both FIFO builds. Logs and raw reports are under
`runs/thermo5_frozen_regression_fwftmon_20261008/` and
`runs/thermo5_bit22_urg_20261008/`. Hosted current-source CI remains OPEN.
An initial optional bit18 MATLAB vector attempt stopped after about32minutes
near the30-minute resource cap before writing vectors; its record remains at
`runs/thermo5_bit18_20261008/attempt.json`. A later MATLAB process also ran
for about four hours without output and was stopped after its exact command
and empty target were verified. The independent NumPy integer oracle matched
all eight outputs of a MATLAB fixture and generated 262150 words. Same-source
generic and XPM VCS tests passed; exact same-binary URG confirms bit21 in both
directions for all16 DPD counters/FIFO. The bit21 logs show 2,097,158 output
words checked and all16 lane counters cleared. Full details:
`docs/verification/thermo5-reachability-closure-20261008.md`.

## Remaining priority

1. Current generic/XPM raw counter remainder:224 reachable directions across
   bits31:25 in all16 DPD counters; later high bits remain OPEN until hit.
   Generic retains four interpolation
   clamp lines and four branch arms; valid-payload proof does not cover invalid
   startup payload evaluation.
2. Current XPM adjusted view still has vendor line/condition/branch/toggle
   bins and one FWFT transition OPEN. Nineteen exact vendor candidates did not
   map to native signatures and are not excluded. Current manifests/reports:
   `runs/thermo5_bit21_reviewed_exclusions_20261008/`.
3. Historical Oct7 XPM candidate counts (15 lines,32 conditions,461 toggle
   directions,50 branches,one FWFT transition) are superseded by the bit21
   exact raw/adjusted inventory. Do not reuse those old counts as current.
   Historical CSVs remain under
   `runs/thermo5_followup_long_20261007/remaining_final/`; current vendor
   signature mappings and unreviewed records remain OPEN.
4. Keep the XPM FWFT `stage1_valid->invalid` transition OPEN. A same-source
   16-phase post-state sweep, 100 prefetch-only reset-request points and48
   full-prefix phase points left that transition uncovered; the latter did
   close `both_stages_valid->invalid`. Do not force internal pins or exclude
   the remaining bin; refine the public-reset arrival window and trace
   `rd_rst_i`/FWFT state at each core edge.
5. The parent drives both public reset requests in one epoch. A source-only or
   core-only **full-chain** reset is outside that parent contract. The legal
   common-assert/core-first-release test now hits line52 tuple `1/0`; remaining
   line57/59 rows stay OPEN as listed in the exact delta report.
6. Generic and real-XPM bit23 streams PASSed seeds610080/610081: 8,388,611
   four-plane output words each, all16 counter resets, zero UVM errors/fatals,
   and separate same-binary URG deltas showing both bit23 directions in all16
   lanes. The chunked bit24 oracle completed 16,777,222 words and passed its
   MATLAB fixture, record-count and SHA-256 checks. Generic seed610704 now
   PASSes four-plane bit-true replay, all16 counter reset checks, signed
    endpoints and zero UVM errors/fatals (CPU11512.180s). Generic URG has now
    completed with exit0; `bit24_delta_audit/summary.json` reports 16/16
    `.u_dpd` lane counters toggling bit24 in both directions. The merged raw
    generic score is87.01% (line87.09, condition76.46, toggle85.50, FSM100,
    branch73, assertion100); this is not full code-coverage closure. A fresh
    XPM 56-word bit-true license smoke seed610709 PASSed with zero UVM errors/
    fatals. Initial detached seed610708 spent most wall time blocked in WSL
    `p9_client_rpc` while reading the 2.5 GB vector set from `an external mounted drive`; it was
    stopped after 47 CPU seconds with exit255 and its partial VDB is excluded.
     All eight oracle `.mem` files were staged under
     `/tmp/thermo5_bit24_xpm_610710/vectors`. XPM seed610710 has now PASSed
     16,777,222 four-plane words; its fresh VDB completed XPM-only URG with
     exit0 and the 16-lane audit confirms both bit24 directions in all16
     counters. Raw XPM score after that VDB is80.18%; bits25-31 remain open.
    The first concurrent XPM seed610705 was stopped under memory pressure,
    seed610706 received SIGHUP, and seed610707 exited255 before UVM start due
    license-server connection failure; those VDBs remain excluded. Bits25-31
   remain reachable/open; bit31 is a multi-day estimate, not an unreachable
   proof. Evidence: `runs/thermo5_bit24_oracle_20261012/` and
   `docs/verification/thermo5-bit24-counter-closure-20261012.md`.
7. Coefficient transport VCS/URG was rerun in the interactive licensed shell.
   Functional transfer is PASS, but low16-bit tap0 toggle slices across the
   four payload images remain open. Design legal stimulus that toggles those
   fields without changing the frozen identity output oracle, then rerun both
   builds. VCS-UVM fault-injection suite and clean licensed CI remain separate
   work.
8. Review physical lint/RDC, ASIC cap/leakage constraints and measured stalled
   throughput; actual mapped LEC is already PASS and needs no repeated run until
   implementation changes.
9. Board clocks/pins/parent I/O/RX/serial deskew/RF output remain independent OPEN
   work. No board is available; digital coverage does not imply board signoff.

Never rename partial adjusted scores or analytical disposition accounting100%.
The source of truth is actual URG plus exact remaining bins and proof contracts.

## Evidence navigation and maintenance

- [Coverage reasons](../../verification/thermo5-coverage-reasons-20261007.md)
- [DV/DE delivery](../../verification/thermo5-dv-de-delivery.md)
- [SpyGlass review](../../verification/thermo5-spyglass-review.md)
- [Two bug walkthroughs](../../verification/commit-bug-case-studies.md)
- [Oct 9 coverage/fault/CI resume](../../verification/thermo5-coverage-resume-20261009.md)
- [Reset/CDC evidence](../../verification/thermo5-reset-cdc-evidence.md)
- Tool commands: `dv/uvm/sim/README.md`, `dv/uvm/formal/README.md`,
  `docs/ai-native/commands.md`. Use unique run directories and source hashes.

Update this frontier and `docs/UPDATE_LOG.md` after a material result or next-action
change. Keep generated reports, vendor/PDK files and licenses out of commits.
Historical plans are under `../inactive/`; their scores/blockers are historical.
