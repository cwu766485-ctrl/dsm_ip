# Execution frontier

## DSM V2.0 Round 2 feasibility review (2026-12-19)

Research-only branch `dsm_v2.0_research` at `e470bad`; no product change,
commit, new branch, or remote update. Sixteen selected EF1 UVM cases and
all D1/D2/D3/D4 cycle checks passed; 16 pre-FIFO repeat captures matched.
K2/K4/B1 G4/G8 independent RTL comparisons and four mutation detections
passed. Actual standalone 28 nm DC A0, K2, K4 and B1-G8 are available;
C2 group-level mapped overhead argues against generic sharing. Six real
communication buckets cover 8 screen and 32 holdout seeds, paired STEP
and fixed-gain controls; DEM remains a hypothetical channel comparison.
V2.0 review recommends B1-G8 and K4 conditionally, one optional STEP
algorithm, and defers C2/DEM RTL. Candidate full-chip hold/STA, matched
activity power and physical evidence remain open. See
[Round 2 review](../../../research/v2/round2/docs/REVIEW_CN.md).
No transition to V2.1 was performed.

## DSM V2.0 Research Phase 0 (2026-12-19, research branch only)

Independent branch `dsm_v2.0_research` starts at frozen V1.11 `7c787bbc`.
Phase 0 characterized the hash-bound 28 nm pre-DFT clock-gated maps,
replayed matched activity-based power, analyzed 400 timing paths and
captured six EF1 profiles at the actual accepted saturation input. All
six VCS product oracle checks passed. A0/B1/C0/C1 match the frozen matrix
and serial carry oracle across 147,240 branch-axis-group checks. See
[research report](../../../research/V2_RESEARCH_FEASIBILITY_REPORT.md).
The isolated research worktree has no product RTL or deployment edits.
Next research action is to cross-check the owner's `dsm_v2_feasibility.py`
when supplied and evaluate B1 in V2.1 with identical synthesis conditions.
Candidate PPA and board measurements remain BLOCKED in Phase 0. The existing
V1.11 board action below remains the frozen product handoff.

## V1.11 final deployment freeze (2026-12-19)

Final audit based on ea07b489 completed. Original Gate 3 archive SHA256,
all 30 member hashes, both SKU XSA/BIT/ELF/PS init and regenerated golden
identities, six default dry plans and the complete offline checker passed.
Gate 1B (114) and Gate 2 (55) evidence hashes are preserved. The independent
backup is verified; only 22 ignored Python caches were removed. Linux static
checks pass except the pre-existing stale DV inventory and generated
navigation warning. See [final readiness report](../../RELEASE_READINESS_REPORT.md),
[release matrix](../../RELEASE_MATRIX.md) and [cleanup audit](../../REPOSITORY_CLEANUP_AUDIT.md).

Next action: recover the board and confirm the physical part marking, power,
JTAG, DDR and clocks before the Gate 3A?3D bring-up manual. Hardware tests
remain BLOCKED / NOT_RUN. ASIC/product/DV/software and Gate 2/3 inputs stay frozen.

## V1.11 XCZU15EG Gate 3 pre-board readiness (2026-12-18)

Both Gate 2 releases at 8cd311de remain hash-bound and offline-qualified.
Gate 3 adds separate A53 board-test ELFs, a frozen local deployment archive,
JTAG/UART/ILA scripts and a Gate 3A–3D acceptance matrix. Both Vitis probe ELF
links, offline Tcl mocks, UART and ILA positive/negative fixtures, and
both SKU actual RTL BFM stall-before-STOP/underflow recovery tests passed.
The board audit matches the local schematic, vendor DDR preset, signed
XSA and routed I/O/clock data. Physical tests remain BLOCKED / NOT_RUN.
Next action is post-repair board identification, power and JTAG recovery,
then execute the reference ELF and Gate 3 diagnostic per the
[bring-up manual](../../../fpga/zu15eg/gate3/BRINGUP.md).
See the [readiness report](../../verification/v111-gate3-ready/REPORT.md).

## V1.11 XCZU15EG Gate 2 (2026-12-18)

Half-rate PS/DDR/DMA integration is in `fpga/zu15eg/gate2/`. Dual-SKU
PL-side BFM, C-driver DPI and the frozen V1.9 software regression passed.
The independent PL DDR4 example completed 100 writes and 100 reads.
Both PS VIP tests passed 168 exact PA words each, including actual DMA
slave-error readback and reset recovery. The 128-bit control-port widening
error was corrected by selecting 32-bit HPM0. Reduced MMIO capture traffic
and bounded polling resolved the earlier simulator exception.
Both Cortex-A53 applications linked from their matching provisional XSA.
The Gray-counter constraint binds 32 source and 32 sink registers. Its
initial Q-pin max-delay produced path segmentation warnings, so it now
uses sequential instances with the same finite delay and skew bounds.
The independent PS DMA IRQ crossing has a finite bound to its single
first-stage synchronizer receiver; the level interrupt remains asserted
until software clears it.
The first EF1 route has WNS -2.279 ns at the IRQ receiver, WHS +0.010 ns,
zero DRC errors, zero unconstrained endpoints and zero CDC Critical. MASH11
passed the corrected route gate with WNS +0.354 ns, WHS +0.010 ns and Gray
bus-skew margin +8.434 ns. EF1 passed its corrected route gate with WNS
+0.341 ns, WHS +0.010 ns and Gray bus-skew margin +8.522 ns. Both have zero
DRC errors, CDC Critical, unconstrained endpoints and failing timing endpoints.
The first EF1 attempt remains archived. Both SKU BIT/LTX/XSA images and
matching final Cortex-A53 ELFs are generated and hash-verified. The local
handoff archive is available. The frozen AXI-Lite OOC smoke completed with PASS (WNS 0.139 ns, WHS 0.027 ns).
Board checks remain BLOCKED / NOT_RUN.
See the [Gate 2 report](../../verification/v111-gate2/REPORT.md).

## V1.11 XCZU15EG Gate 1B (2026-12-16)

Both half-rate profiles and MASH11 quarter-rate qualified for images. Half-rate WNS is +0.301 ns (EF1) and +0.262 ns (MASH11). Clean full-rate syntheses and critical path estimates are available. Gate 1C can evaluate the centered-cubic pipeline and placement plan.

The matched Generic FIFO simulations pass both half-rate SKUs and
MASH11 quarter-rate, including reset during an active partial frame.
XPM passes FIFO and gearbox tests and reproduces a restart underflow
in the complete SKU wrapper. Keep XPM as an opt-in diagnostic comparison.
See the [Gate 1B report](../../verification/v111-gate1b/REPORT.md) and
[evidence manifest](../../verification/v111-gate1b/evidence.json).
Board access remains blocked by the zero JTAG target count.

## V1.11 XCZU15EG Gate 1A (2026-12-16)

The dual-SKU PL-only wrapper and reproducible Vivado 2026.1 flow are in
`fpga/zu15eg/gate1a/`. EF1 and Pipelined MASH11 each passed the low- and
full-rate XSim protocol checks and Python comparison of 336 PA words per
profile. The two low-rate Vivado implementations resumed from their
optimized checkpoints after the original placement processes stopped.

Both low-rate profiles and both AXIS 125 MHz / core 218.75 MHz profiles
routed. All four meet hold and fail setup. Full-rate setup WNS is -3.156 ns
for EF1 and -2.834 ns for MASH11. Start the next build by addressing the
AXI-Lite clock, FPGA FIFO CDC, and reset release in the wrapper. Evaluate
centered-cubic timing separately before requesting any product RTL change.

JTAG target count is zero. Programming, physical readout, and ILA capture
remain blocked. See the [Gate 1A acceptance report](../../verification/v111-gate1a/REPORT.md)
and [evidence manifest](../../verification/v111-gate1a/evidence.json).

## V1.11 XCZU15EG Gate 0 (2026-12-15)

`dsm_v1.11_fpga_prototyping_software_validation` starts at frozen ASIC
release branch tip `2c81f4b`. The
[Gate 0 architecture](../../architecture/DSM_V111_FPGA_ARCHITECTURE.md)
indexes the board resource, clock and pin specifications. The local
schematic shows a Si5341B management path through PS MIO24/25 and
TCA9548A channel 1. The board configuration and installed part marking
still need hardware confirmation. Vivado checked the XCZU15EG package
functions and reported zero JTAG targets during the read-only probe.
Next board action is to confirm post-repair power, JTAG and the installed
part, then read back the clock generator and verify its reference clocks.

## Repository state (2026-12-11)

- Branches `dsm_v1.9_dv_refactor` (same commit as
  `dsm_v1.8_dv_consolidation`, tag `thermo5-v1.9-dv-refactor`) and
  `dsm_v1.9_slim` (contained in `dsm_vfinal_release`) were deleted from
  GitHub on 2026-12-11; the entries below keep their names as history.
- V1.8 signoff branch: `dsm_v1.8_dv_consolidation`, consolidated from
  `dsm_v1.8_asic_gls_final_release` and `refactor/thermo5-v1.8_dv_consolidation`
  by fast-forward. On 2026-12-10, at the owner's request, it was
  fast-forwarded to `dsm_v1.9_dv_refactor` (`5dd1d6f`); the previous tip
  `8382d81` is tag `archive/dsm_v1.8_dv_consolidation-pre-v19-refactor`.
- V1.9 (`dsm_v1.9_sw_driver_dv`, 2026-12-09): follow-up steps 1–6 complete
  and tagged `thermo5-v1.9-sw-driver`. 108/108 VCS runs, V1.9 covergroups
  100%, host quality gate PASS, testpoint check 0 errors, V1.8 stateful 4/4
  and `make v15-infrastructure` 50/50. Root cause confirmed: early source
  gaps after a drained restart latch `core_underflow`; the earlier
  attribution to the RUN toggle was corrected.
  [Report](../../verification/v19-sw/REPORT.md)
- Decided (2026-12-09, superseded 2026-12-10 for the refactor branch): V1.9
  stays a separate branch. No RTL guard for RUN during DRAINING: the
  frozen RTL stays unchanged and the driver enforces the contract. Any RTL
  fix needs explicit approval and its own branch.
- V1.9 DV refactor (`dsm_v1.9_dv_refactor`, 2026-12-10): Phases 0, A,
  B, C (formal moved to `verification/formal`), D1/D3 and E (`dv-*` Make
  targets) are done. At `23ea526` all eleven gates pass against `13df631`,
  including strict URG with the approved exclusions, GLS on both SKUs,
  checker mutation and representative formal reruns. The fault-detection
  runner was fixed (stale mutant paths). Tagged `thermo5-v1.9-dv-refactor`.
  Next: D4 agent renames after the owner's pending agent/env edits are
  committed. [Plan](../inactive/v19-dv-refactor-plan.md)
- V1.9 slim (`dsm_v1.9_slim`, 2026-12-10, from tag
  `thermo5-v1.9-dv-refactor`): removed 38 unreferenced Vivado run
  directories that `.gitignore` already excluded, retired the DSM IP
  commit-bug runner and formal hooks whose files only exist on `dsm_multi_sku_main`, and
  archived the frontier history. Historical evidence documents stay at
  their paths (archive policy and V1.8 manifest hashes).
- Software usability (`dsm_vfinal_release`, 2026-12-10): example application
  written from the programming guide (`sw/thermo5_driver/examples/`),
  `thermo5_get_faults` / `thermo5_recover` with optional HAL hooks,
  `extern "C"` guards, C++ and `-m32` checks. 120/120 V1.9 runs (new
  `example` and `recover` families 6/6 each), covergroups 100%,
  `make v19-sw-quality` PASS (mutation 23/23), testpoint check 17/17, V1.8
  stateful 4/4, `make v15-infrastructure` 50/50. Tag
  `thermo5-v1.9-sw-usability`. The `dv-equivalence` software baseline
  predates this behavior change (new families, extended pass line);
  regenerate `runs/v19_refactor_baseline` before using that gate.
- Bus-error robustness (`dsm_vfinal_release`, 2026-12-10):
  `thermo5_resync` (read-only state rebuild after `E_BUS`), a resync-then-
  retry policy in `examples/tx_basic.c`, a host sweep with one lost or landed
  fault at every access (140/140 bit-exact; naive retry 16/140 fail), and a
  `bus_fault` family that injects faults, CPU gaps and slow handshakes in the
  DPI HAL (16/16, 95 faults absorbed). 136/136 V1.9 runs, four V1.9
  covergroups 100%, `make v19-sw-quality` PASS (mutation 31/31), testpoint
  check 19/19. Tag `thermo5-v1.9-sw-bus-robustness`. The `dv-equivalence`
  software baseline is still stale (see above).
- Mid-call reset (`dsm_vfinal_release`, 2026-12-10): `THERMO5_E_LOST`,
  `thermo5_verify`, `RUN_ACTIVE` checks in `commit_request`/`commit_wait`/
  `stop_request`, reset-aware `resync` (STATUS read last), readbacks after
  every idle commit and drain in the example. Host: 260 resets, 0
  unreported (8/140 without readbacks). New `reset_midcall` family 16/16;
  160/160 V1.9 runs; five V1.9 covergroups 100%; mutation 40/40; testpoint
  check 20/20. Tag `thermo5-v1.9-sw-reset-midcall`.
- V1.8 open gates (`dsm_vfinal_release`, 2026-12-11): `V18-SYS-06` PASS
  (SpyGlass lint/CDC 0 unwaived, 117 reviewed line waivers); `V18-SYS-07`
  PASS on the reference parent `asic/integration/thermo5_soc_reset_ref.sv`
  (RDC 0 unwaived, 32/32 simulations, 128 reset epochs); `V18-SYS-11` PASS:
  timed GLS on the Pre-layout SDF, EF1 and MASH11 Max/Min 16/16 bit-true
  with every violation classified, 0 unexplained. Audit: 13 PROVEN,
  30 PASS, 3 APPROVED_WAIVER, 0 OPEN.
  [Closure](../../verification/v18-audit/OPEN_GATE_CLOSURE.md)
- V1.9 closed as-is (2026-12-11, owner decision). Tag `thermo5-v1.9-final`.
  Deferred, not planned: D4 agent renames, the minimum gap-free window
  after a restart, the driver on a CPU model, regenerating the stale
  `dv-equivalence` software baseline.
- Owner accepted `SPYGLASS_DISPOSITION_LEDGER.csv` and the five parent RDC
  groups (RDC-01 to RDC-05) on 2026-12-11.
- Project closed (2026-12-11, owner decision), tag `thermo5-vfinal`. No
  active work. Backend items outside this repository's flows: Post-P&R
  SDF, SoC implementation of the reset contract.
- Reopened 2026-12-11 as V1.10 review remediation after an external
  read-only review (F1 to F13). Phase 1 (status and evidence) done:
  [status reconciliation](../../verification/v110-review/STATUS_RECONCILIATION.md),
  `docs/evidence/V110_EVIDENCE_MANIFEST.json`; F1 resolved by a PrimeTime
  rerun (MASH11 ssg setup +0.009308 ns, the -0.010 ns was the pre-ECO
  value). Phase 2 done 2026-12-12: five-corner STA 30/30, bounded CDC
  STA 780 crossings per SKU, port SGDC, in-run GLS classifier with
  backpressure and gated_wakeup (zero-delay 12/12, timed 24/24). Owner
  scoped DFT out (DFT-02/04/05, R1-ICG-01). R4-LEC-01 closed the same day:
  frozen RTL to the functional pre-DFT netlists, EF1 183,039 and MASH11
  116,128 points equivalent. Closed 2026-12-12 (owner decision) as
  a pre-layout digital IP release: F6 to F10 dispositioned in the status
  reconciliation, FPGA refresh out of scope. No active work. Optional
  later: coverage rerun at the current TB; F11 needs an RTL change.
- Ingress FIFO depth study (2026-12-14): 91,136 Generic-FIFO/gearbox
  RTL cases across depths 8, 16 and 32. At two-beat prefill, the
  all-sampled-phase, zero-source-backpressure limits are 4, 18 and 46
  core cycles respectively. Keep the frozen depth 16. Increasing depth
  alone leaves the startup gap sensitivity at fixed prefill. The study
  measures nominal-ratio block behavior and sequential area, with no
  new DC signoff. [Results](../../architecture/thermo5-datapath.md#depth-comparison)
- Synopsys follow-up (2026-12-14): VCS reproduced the full matrix byte
  for byte, passed 336/336 ASIC RTL cases and matched 303/303
  zero-delay gate replays. The DC depth-16 block is 19,092.948 µm²,
  47.75% below depth 32. Matched typical-corner PrimePower estimates
  are 1.809 mW active for depth 16 and 2.557 mW for depth 32.
  Five-corner PrimeTime found positive setup and bounded CDC slack
  for every depth, with small hold and electrical violations on
  the standalone pre-hold-repair mappings. Production depth stays
  16. [Synopsys results](../../architecture/thermo5-datapath.md#synopsys-reproduction-and-asic-rtl-behavior)
- UVM stimulus integrity (2026-12-14): active AXIS and AXI-Lite agents
  now check sequencer intent against monitored pins and account for
  driver retirement, backpressure and reset. VCS qualification passed
  16/16 cases, including real driver mutations. Product base,
  supplementary, constrained-random and DPI regressions passed, as
  did both source-reset release cases and 12/12 zero-delay GLS cases.
  The RTL and frozen signoff inputs retain their previous revision.
  [Usage and scope](../../../verification/uvm/README.md#stimulus-integrity)

## Current execution state — V1.8 Verification Plan & Requirement Traceability Audit (2026-12-08)

- **SPEC & Hierarchical VPLAN Rebuilt**: Updated [SPEC.md](../../SPEC.md), [thermo5-tx-system-verification-spec.md](../../verification/thermo5-tx-system-verification-spec.md), [VPLAN.md](../../VPLAN.md), [PRODUCT_METRICS.md](../../evidence/PRODUCT_METRICS.md), and [RESUME_VERIFICATION.md](../../evidence/RESUME_VERIFICATION.md) to reflect frozen V1.8 **EF1** (`DSM_ARCH=1`) and **Pipelined MASH11** (`DSM_ARCH=3`) RTL (`c4033e0` / `59b3655`).
- **Programmatic Traceability & Completeness Audit (`audit_v18_vplan_traceability.py --check`, 0 errors)**:
  - `12/12` high-level requirements (`REQ-01..REQ-12`) and `36` fine-grained features (`FEAT-01..FEAT-36`) mapped across **46 deduplicated testpoints** (`20 Block`, `14 Subsystem`, `12 IP/System`; `100.0%` checker-linked): **`13 PROVEN`, `30 PASS`, `3 APPROVED_WAIVER`, `0 OPEN`** (after the 2026-12-11 closure).
  - Reconciled **108/108** historical Excel testpoints (`94 IN_SCOPE_MAPPED`, `14 OUT_OF_SCOPE_NA`) and **41/41** product verification points in [THREE_WAY_PLAN_MAPPING.csv](../../verification/v18-audit/THREE_WAY_PLAN_MAPPING.csv).
  - 2026-12-11: `V18-SYS-06`, `V18-SYS-07` and `V18-SYS-11` closed ([closure](../../verification/v18-audit/OPEN_GATE_CLOSURE.md)).
- **Evidence**: [Completeness Audit](../../verification/v18-audit/COMPLETENESS_AUDIT.md) · [Detailed Testpoint Matrix](../../verification/v18-audit/DETAILED_TESTPOINT_MATRIX.csv)

## History

Earlier execution states (V1.3 through the V1.8 coverage closure) are in
the [frontier archive](../completed/execution-frontier-archive-20261210.md).

## V2.1 architecture entry research (2026-12-20)

- Research worktree `dsm_ip_v2_research`, branch `dsm_v2.0_research`, HEAD `e470bad01000c4dbb4340f4fbad98820c42a692e`. The previous research and working-tree changes were independently copied and SHA256-protected under `runs/dsm_v21_entry/entry.n45iHYhX/backup`.
- A0, B1-G8 and K4 each passed all 16 fresh EF1 UVM cases and the D1 FIFO/word-tag/state audit. Common external traces are byte-identical. Each passed both real ASIC RF-boundary benches and 16 long communication traces. G4 and K8 passed the standalone short/long packet and backpressure challenges. The injected stall fault was detected. Abstract formal assertions 5/5 proven, covers 2/2 covered.
- The independent STEP audit reproduced all 128 pairs and 124 main-band matches using original captured D1; the weighted spectral audit confirms the full out-of-band increase. Keep STEP=7168 for all architecture comparisons.
- Current next action: complete fresh 28 nm single/four/ASIC-top synthesis, five-corner STA, and mapped activity power. Admission remains open pending those results. All candidates live in research-only filelist substitutions.
- 02:34 CST progress: all five single-scope designs completed fresh synthesis and five-corner STA. G8 and K4 four-branch netlists also completed synthesis, five-corner STA, five legal load windows and TT SDF high-PAPR activity. G8 four-branch mapped area is 68,168.996 um2 versus K4 137,242.531 um2; the matched full-load RF-input activity power is 31.3 mW versus 67.4 mW with 100% mapped-net annotation. These are pre-layout measurements for that boundary. A0 four-branch and all three full ASIC-top DC jobs remain active in the same run, followed by the scheduled STA and power jobs. Admission is still open.
- 04:40 CST final evidence checkpoint: 13 fresh mapped scope/variant combinations (11 original plus A0 four-branch reset-fanout ECO and K4 ASIC-top fanout ECO), all 65 independent PrimeTime corners, both slow-corner CDC bounds for each applicable top, eight RTL-to-own-netlist Formality LECs, and all 43 mapped activity-power reports completed. The A0 four-branch ECO adds two buffers and the K4 top ECO adds 43 buffers; each closed the observed max-fanout violations with renewed timing, LEC, and activity evidence. G8 four-branch area and full-load effective-position energy are 84.00% and 85.44% below repaired A0; its ASIC-top area and energy are 53.50% and 66.73% below A0. G8 is the admitted primary research architecture, with K4 a qualified alternate. STEP remains 7168; C2/DEM and non-default STEP remain on hold. All results are pre-DFT/pre-layout. No release integration, commit, or push was performed. The final handoff is in `runs/dsm_v21_entry/entry.n45iHYhX/handoff/DSM_V21_Entry_Feedback.zip`.
