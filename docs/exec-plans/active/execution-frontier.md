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

## V2.1 native EF1 integration (2026-12-20)

- Phase 0 source protection: native integration branch from `e470bad01000c4dbb4340f4fbad98820c42a692e`; all 675 research protected objects matched the entry manifest, all 75 dirty research files were independently copied and verified, and the historical entry and Round 2 archive manifests (2,786 files) were checked. The release checkout has an independent baseline. See `runs/v21_integration/phase0` for the source and preflight manifests.
- Phase 1: the unchanged archived A0 completed all 16 fresh native UVM cases, including the six priority smokes. The native prefix implementations have been added with A0 remaining the default. The initial four-way directed and serial-oracle miter passed; all eight seeded final builds passed the miter. Full native UVM and implementation evidence are in progress. ICC2 opened the matching RVT NDM; the initial report query needs correction. No physical closure is claimed.
- Phase 3/4 checkpoint: all eight native four-variant miter seeds completed, 8/8 mutation simulations compiled and reached the expected functional fatal (VCS exit code is zero for these `$fatal` runs; the original exit-only classification and corrected log-based classification are preserved). The native 64/64 UVM cases and all common traces match frozen A0. Per variant 2,488 accepted = 1,774 payload + 233 discarded + 481 inflight; 679 fill words. All four sets of 16 long TI-DUC frames plus high-PAPR and both ASIC RF cases passed independently. `make v15-infrastructure` initially rejected the new explicit selector in two static source-chain checks; their reviewed exact patterns were extended and all 50 tests passed. G8 real RTL SEC: ready, valid and stall proven, payload inconclusive at depth 34; reset-stall and stall-recovery witnesses reached. The remaining formal and fresh DC/PT stages continue. No release/default change.
- 11:45 CST: validated the isolated baseline + patch reconstruction. The first attempt found the unrelated ancestor workspace Git repository, and a following patch check exposed the archive's CRLF PowerShell context; both failures are preserved. With Git discovery bounded and CRLF context handled, tracked product hashes match, and isolated default A0 R01, explicit G8 R01/R15, two long frames, two RF cases, and explicit A0 R01 all passed. Eight enhanced miter runs also passed with valid source held at a full bridge across all 15 non-ready masks. Structural SpyGlass runs completed all four variants; raw RDC findings are compared against A0 and remain subject to parent reset-contract review. The new G8/K4 W415a warnings identify intentional ordered assignments inside one combinational recurrence, not additional drivers. DPD RTL observation reproduced pipe_ce active through the frozen idle capture with zero S6/S7 data toggles. No RTL changes were made to DPD. DC first single-scope A0 is still in compile/repair, with dependent stages queued.
- 12:56 CST: current A0/G8 single and G8 four native DC/PT measurements are available. G8 four Formality and zero/timed GLS passed, all five independent activity scenes plus three paired sensitivity vectors completed. Original-project SDC margins and the separate stricter DC guardband analysis are both recorded; the latter exposes hold/electrical violations. A0 four and G8 top DC remain active. The first G8 single physical diagnostic reached detailed route, extracted typical RC and ran 25 C PT; 3,154 M1 PG DRC and negative hold remain. The next common physical experiment activates all five local PVT views (no reported PVT mismatch), derives design library via regions, checks PG and retains the same constraints. Additional actual feedback assertions and full-run reproduction indexes are in progress. The original research/release trees remain protected.
- 13:22 CST: actual feedback properties A0 113/113 and G8/K4/P2 134/134 each proven. The isolated feedback ZIP checkpoint reconstructs all 180 listed source files byte-for-byte. The five-PVT G8 single route completed independent extracted-STA and a corrected gate-to-gate LEC (5,339 passing points). ICC2 external port latency interpretation was isolated with unchanged delays and actual propagated clocks; apply the common explicit-boundary timing budget for the next attempt. Full PG DRC is still open even after the M1 rail dimensions and M5 mesh restore connectivity at placement. DC A0 four and G8 top hold optimization remain active, with P2/K4 queued. No change to the product default or DPD.
- 14:01 CST: A0 four actual map/LEC complete (140,945 compare points); real same-library fanout ECO adds two buffers and re-reads to 425,928.183786 um2. G8 top map, five-corner project PT and native LEC complete (63,447 points). G8 top zero-delay GLS passes; slow-corner SDF directed functional checks pass but 204 actual timing-check events remain around fault/reset scenarios, so timed qualification is open. P2 single actual map 18,914.097957 um2 and five project timing corners complete, K4 single active. G8 top fresh activity and A0 top DC continue. The common physical trial reached full route and extraction but remains PG/hold-open. All stages remain uncommitted.
- 14:16 CST: G8 top five fresh power scenes complete with the exact historical active sample count and duration. The 1,862 reported out-of-range slew pins are all measured zero-toggle pins, with affected-cell power reported separately. Both slow/max and fast/min QAM timed GLS pass; directed timing checks remain 204/116 around actual reset/CDC events despite functional pass. The original failing logs and instrumented event timing are retained. All four single mappings and five-corner project timing are complete. P2 four and A0 top DC continue; A0 ECO PT and original GLS remain queued behind the common tool lock.
- 15:10 CST: the 20/20 four-plane primary activity scenes are complete and paired windows match across A0 ECO/G8/K4/P2. Same-scope repaired-area and full-energy comparisons meet the numerical G8 vs A0/K4/P2 thresholds; all four native LEC and typical timed GLS screens pass. G8/P2 three independently captured paired sensitivity windows show 5.90–6.31% G8 energy improvement. A0 top DC hold repair is active, P2/K4 top are queued, and the G8 top directed timed-reset and physical PG/hold gates remain explicitly open. Product A0 default and source worktrees remain protected.
- 15:52 CST: A0 top DC completed with 669,256.206855 um2 of mapped cell area, reproducing the historical area anchor. The first three project-SDC corners and three optimizer-guardband corners are running or completed with independent reports. Original, pre-ECO A0 four-plane zero-delay and typical SDF GLS also completed; its additional activity and K4 sensitivity remain active. P2 top is in the common hold-time repair step. The remaining top mapping, signoff checks, power and physical experiments are queued against current-run netlist hashes.
- 16:02 CST: A0 top project-SDC STA completed all five corners with no reported constraint violations, worst setup 0.094775 ns and hold 0.023261 ns. The strict profile also completed, and native top LEC is queued. All 12 four-plane paired sensitivity runs are complete (four implementations × three stimuli), with equal vector hashes, payload count and time windows. G8 energy improvement is 52.88–53.08% against K4 and 5.90–6.31% against P2. P2 top hold repair remains active, and K4 top is next.
- 16:54 CST: A0 top Formality passed 183,039 compare points, P2 original top passed 63,471. A0/P2 top zero-delay directed and QAM pass, and both timed QAM corners have zero reported events. Directed timed GLS retains A0 slow/fast 140/116 and P2 173/80 timing checks. G8 has the previously reported 204/116. P2 mapped area is 320,675.992917 um2, and five project-SDC corners each contain the same 35 DPD S6 fanout violations; all 35 drivers and 606 moved loads were resolved in the ECO draft. The original P2 and A0 full activity measured 70.3 and 208.0 mW, with the same 1,152 payload words, duration and input hashes as G8's 69.2 mW. A0 initial conversion used an incomplete non-login environment; the preserved failure was corrected by an actual login-shell retry. K4 top DC and remaining primary activity/ECO stages continue.
- 17:15 CST: A0 and original P2 top primary five-scene activity is complete, with the A0 login-shell retry returning zero. The P2 ECO re-read completed at 320,689.712916 um2, 35 buffers, 606 moved sinks and zero unresolved driver connections; its five strict PT corners completed and original project-SDC analysis is active. The first G8 four-plane independent TT SDF high-PAPR activity point completed at the same 31.5 mW reported zero-delay power, with matching netlist/input hashes, 1,096 checked payload words and duration. K4 top is in common hold repair; all remaining stages are queued. The P2 pre-tool lock-wait draft and original environment failure are retained. The original 75 research and six release dirty files were checked again with no changed content or status.
- 17:58 CST: all 12 original single/four/top DC maps are complete; K4 top area 380,367.890014 um2. Its strict and project-SDC analyses are active. P2 ECO's five project-SDC corners clear the 35 measured fanout violations, worst setup/hold 0.086989/0.023261 ns; native LEC 63,471 points and both timed QAM cases pass. Directed timing event counts 173/80 remain, and all five ECO activity powers and windows match the original at report precision. Four-plane delayed high-PAPR activity is complete for all four selected variants, unchanged at report precision. G8 top experiment U created a real 353,797-instance block, all five PVT readings match, initial core/chip 582,169/597,529 um2, and coarse placement is in progress. The independent physical run has scope-specific verified reuse support. No default/release change.
- 18:54 CST: all original and ECO pre-layout timing/LEC points are complete. K4's 43 actual S6 fanout nets are repaired with 43 buffers and 752 moved sinks, final area 380,384.746013 um2. Five project-SDC corners report zero violations, setup/hold worst 0.084038/0.023261 ns. Original and ECO native LEC each pass 87,159 points. Both timed QAM corners pass; original/ECO directed timing events 198/154 remain. Original/ECO full activity 96.6 mW, remaining low-duty and high-PAPR power active. G8 top U continues real place optimization and estimation/global-routing work, with the initial setup/hold cost reduced to zero in the optimizer. Host swap reached near exhaustion at 18:31; the optional A0 DFT invocation was interrupted with logs preserved and a memory-gated retry queued after the remaining mandatory activity work. No scan result is claimed.
- 19:06 CST: all 40 selected primary five-scene gate activity windows have completed and match the corresponding A0 vector digests, exact duration and payload count. The selected top points are A0/G8/K4 ECO/P2 ECO with area 669,256.206855/311,186.946884/380,384.746013/320,689.712916 um2 and full power 208.0/69.2/96.6/70.3 mW. Native LEC and project-SDC timing are complete across the selected points; four-plane GLS passes and top directed timing-check failures remain explicit. G8 U is in placement legalization and A0 fixed F completed its five-PVT floorplan, initial PG DRC zero, actual core/chip 1,240,639.526/1,263,376 um2. Top physical experiments are active; timed top activity sensitivity and optional DFT are memory-gated. Product A0 remains the default.
- 19:17 CST: simultaneous A0 F coarse placement and G8 U final placement exhausted local swap and produced measurable memory pressure. The A0 F tool was deliberately terminated at 19:13 and its actual saved floorplan, pin positions, NDM, logs and termination snapshot retained under failed_attempts/physical_A0F_resource_contention. G8 U remains active. The remaining top physical matrix is queued serially after G8 U and the active optional/auxiliary checks. The initial top delayed activity attempt found that the existing top PT flow exported SDF at slow/fast only; independent TT SDF generation now uses the same mapped netlist, SDC, library and derates, and requires the export run to reproduce the prior TT setup/hold summary. The 19:16 pre-layout feedback checkpoint passed archive integrity, all member hashes and 200 reconstructed source files; physical L2/L3 results remain open.
- 19:40 CST: G8 top U actual placement completed and saved, with check_legality passing, 276,977 standard cells, 281,230.80 um2 placed netlist area and zero floating PG wires/vias/standard cells. Placement overflow is 11,987 (0.45% overflowing GRCs). Full PG DRC reports 64,450 M1 violations (8,826 spacing and 55,624 minimum edge). CTS has started under the common unchanged settings. This is the same PG rule family observed in the single-plane diagnostic; qualified PG/signoff RC closure remains open. The A0 F/U inputs coincide under the common outline and pin-placement rule, so an eventual completed A0 F may be reused as the identical U baseline with a verified alias and separate independent-run count.
- 20:34 CST: all eight pre-layout TT SDF high-PAPR sensitivity points have completed with independent gate activity. All vector/netlist digests, payload counts and duration match the zero-delay windows, and each power agrees at displayed precision (four A0 ECO/G8/K4/P2 199.5/31.5/64.5/33.2 mW; top A0/G8/K4 ECO/P2 ECO 250.7/82.7/115.7/84.5 mW). All four top TT exports reproduced prior STA setup/hold exactly. Optional DFT second attempt was deferred after real scan insertion/chain routing and mapped-rule optimization (188,943 rule cost at last report), freeing memory for required timed activity. G8 top U remains in actual clock_opt; the saved legal placement is complete, but CTS's internal propagated-clock hold cost remains open. The serial physical queue will resume A0 F after G8 U and the separate original-project post-route profile are complete. No product change or release action.
- 21:00 CST: independent extended real-RTL FPV attempts with identical harnesses and 12-minute global limits completed A0 pipeline 77/515 proven, 438 inconclusive, and K4 pipeline 1,139/1,139 proven with 1,075 non-vacuous per tool report. Earlier short attempts remain retained. G8 SEC payload/64-word reachability retry is active with the same native RTL and extended depth/time cap. G8 U continues actual clock-opt final optimization. The 20:44 checkpoint included all eight delayed activity points and 203 verified reconstructed source files.
- 21:10 CST: extended G8 SEC completed the actual selected payload/cover query with no proven payload and inconclusive payload depth 34; the 64-accept cover is inconclusive at depth 64 in this run. The previously proved three control assertions and independent deterministic witness remain separate evidence. All extended proof jobs have exited, and G8 U continues clock-opt final optimization with the real hold violations still present. No additional pre-layout gate is claimed from the retry.
- 21:33 CST: G8 four-plane U independently completed legal placement at 57,143.60 um2 netlist area and 43,950 standard cells, with 887 total overflow (0.15% overflowing GRCs), zero floating wires/vias/cells and 13,550 post-placement M1 PG DRCs (1,570 spacing and 11,980 minimum edge). Initial PG DRC was zero. CTS is active. The physical summary now reports floorplan, placement and route PG DRC and floating-object counts separately, including interrupted attempts. The top G8 U clock optimization continues, and P2 four U remains queued; original A0 F interrupted evidence is preserved.
- 21:54 CST: physical stage PG/floating counts now cover floorplan, placement, CTS and route independently; interrupted-A0 reasons and full readiness audit are included in the checkpoint. The serial top queue is A0, G8, P2, K4, preserving the active G8 U and prioritizing the nearest P2 control. The 21:53 archive passed ZIP/member validation, and clean source reconstruction verified 204 modified/new files. The research and release recorded dirty bytes/status remain identical (75 and 6). Both G8 CTS optimizations remain active. No additional physical closure is inferred.
- 22:04 CST: independent G8 four U completed legal CTS and saved the block. CTS netlist area is 77,385.70 um2, 72,917 standard cells, 21,092 clock sinks and 435 clock repeaters. The five-corner clock report shows worst latency 0.39 ns and global skew 0.25 ns with reported clock transition/cap DRC counts zero; full PG DRC is 16,313 M1 errors (1,974 spacing, 14,339 minimum edge), zero floating PG wires/vias/cells. Actual data detailed routing is active. Top G8 U completed clock-opt incremental global routing and is still finishing clock-opt timing, pending its independent CTS completion marker.
- 22:24 CST: top G8 U completed legal CTS (319,212.26 um2, 342,323 standard cells, 63,140 clock sinks, 1,185 repeaters); max five-corner clock latency/skew 0.59/0.41 ns, clock transition/cap reports zero. Full PG DRC 70,827 M1 errors, PG floating objects zero. Signal detail routing active. Four G8 U completed legal detailed routing and five extracted typical-RC PVT SPEFs, 75,046.83 um2 netlist area, 734,213 um routed wire, zero signal DRC/opens and PG floating objects, full PG DRC 15,471 (1,851 spacing, 13,620 min-edge). Five independent strict post-route PT corners complete, worst setup/hold 1.003890/-0.009990 ns. TT PT annotates all 70,894 signal pin-to-pin nets. Gate-to-gate FM passed 21,353 compare points. First true routed SDF activity VCS fully checked 1,176 words and captured the exact matching 1,096 payload-word window; all 223,279 IOPATH and 137,320 interconnect supplied entries annotated. First routed PT power active. Original-project guard values are now also supported for four-plane independent postroute analysis, comparing the same extracted design with both profiles. Product remains A0.
- 22:30 CST: G8 four U completed all five actual routed SDF activity and TT extracted-RC power reports, each with matching pre-layout vector/window/checked-payload count and 100% mapped-net SAIF annotation. Full/50%/10%/idle/high-PAPR power is 45.6/25.1/8.215/3.888/44.5 mW, full energy 3.257143 pJ/position. Gate-to-gate FM and five extracted PVT reports remain present; physical driver's nonzero exit accurately records PG and strict five-corner constraint violations. P2 four U is memory-gated. Top G8 U remains in actual signal detail routing; original-project G8 four analysis is independently queued. Separate routed activity hashes, annotation counts and matched-window checks are now exported by the physical summary.
- 22:36 CST: P2 four U started after the actual memory gate, completed five matching PVT floorplan, and entered place_opt. Initial core/chip 148,872.486/156,816 um2; initial PG DRC zero. Top G8 U continues data detail route, with first partition pass complete and cleanup reducing the transient routing violations. Report includes actual physical stage table, per-stage PG counts and independent top/four completed-run counts.
- 22:49 CST: P2 four U completed legal placement, 67,490.54 um2 netlist area / 53,067 standard cells, overflow 1,183 (0.18% GRCs), zero floating PG objects. Full PG DRC 16,808 (2,125 insufficient spacing and 14,683 minimum-edge M1); initial floorplan PG DRC was zero. Actual P2 CTS is active, while G8 top U continues post-route optimization. The first paired placement comparison is diagnostic pending completion and common PG/physical signoff dependencies.
- 2026-12-21 22:31 CST: the local host rebooted at 22:28:27 CST; the previous two active ICC2 processes and the 22:45 checkpoint archive creation were interrupted. Their original logs, NDM checkpoints and incomplete ZIP are preserved under failed_attempts/host_restart_20261221. The previously verified 125,121,804-byte ZIP was restored by matching SHA-256. Top G8 U resumes from its byte-verified saved `cts` block, P2 four U from its byte-verified `placed` block, retaining input manifests, full prior transcript and separate actual resume logs. The stale master lock was moved out of the copied NDM after confirming no old process survived. Physical and packing recovery queues have restarted in the established login environment. New packaging validates the temporary ZIP before atomically replacing the canonical output. The previous successful G8 four route, LEC and five power scenes remained intact.
- 22:40 CST: independent recovered G8 four original-project STA began against the same five routed SPEFs, in parallel with actual top G8 route and P2 CTS. The first resumed archive passed its byte checks but included unexpected root-level native tool-help diagnostic files. This diagnostic archive and reconstruction were quarantined in the restricted local Phase 0 evidence directory, and the previous verified canonical ZIP restored. The generated root artifacts were moved out of the source tree and excluded from future source packing. Clean pack verification will be repeated. No design or source worktree protection change.
- 22:41 CST: G8 four U original-project post-route independent five-corner PT completed, setup/hold worst 1.303890/0.020010 ns. Each corner still has 599 max-fanout and 10 min-capacitance violations (the latter are abbreviated by PT as `VIOLATED: increase significant digits`), 3,045 total across five corners; strict independent count 7,178. Example real routed driver fanout 280 vs fixed 32, with CTS/HFS/generated driver names present. The reader now counts abbreviated violation markers and records min-capacitance separately; future post-route PT exports six-digit constraint reporting. G8 four remains L3 measurement / NOT_CLOSED. Top G8 resume route and P2 resume CTS remain active.
- 22:47 CST: clean recovery archive published atomically, 125,980,481 bytes SHA-256 ab9ea5958bc069bb713ee95d32093bcd4db0b0d4a9df3434b7d47e1ebf8421d2. ZIP member integrity and 205 reconstructed source files passed; no root tool diagnostic files in source entries. Both original worktree dirty bytes/status match again (75 research, 6 release). Four G8 L3 five activity and five original-project post-route reports are included. Recovered top G8 route and four P2 CTS remain active; the contaminated intermediate checkpoint is kept in the restricted local evidence directory and is excluded from delivery.
- 22:55 CST: recovered top G8 route_auto completed and the new route-opt initial QoR summary exactly matches the pre-restart string for setup/hold, TNS, violation counts, leakage, area and instance count (0.1410 setup cost worst, 0.0193 hold cost worst, area 319,212.25, 342,323 cells). Evidence `physical/top/G8/U/route_resume_comparison.json`. P2 four CTS internal hold cost reduced from 1,254.45 to 0.02, setup cost zero; final legality, PG and CTS reports still pending.
- 23:05 CST: P2 four U recovered CTS completed legal save, 84,760.30 um2 cell area / 79,383 standard cells, 21,116 clock sinks, 410 repeaters, max five-corner latency/skew 0.43/0.24 ns, zero reported clock transition/cap DRC count. Full PG DRC 19,315 M1 (2,441 spacing, 16,874 minimum edge), zero floating PG objects. P2 detail route active, G8 top route-opt ongoing. Report reads completed markers from separate continuation log before the combined transcript is finalized.
- 23:20 CST: P2 four U actual completed routed NDM and five extracted typical-RC views, cell area 83,028.05 um2, total routed wire 1,104,159 um, zero open nets, one less-than-minimum-area signal DRC. Full PG DRC 18,641 M1 (2,378 spacing, 16,263 minimum edge), zero floating objects. Actual independent PT is running with six-digit constraint reports, followed by gate-to-gate FM and five activity scenes. A separate incremental signal repair is queued after the original full evidence with a verified copy of routed NDM and actual ICC2 `route_detail -incremental true` (locally confirmed in native help), then re-extraction and independent verification. The G8 top signal repair is conditional on its final measured signal DRC count. The untouched initial physical experiments and corrected result remain separate, with same business and physical constraints.
- 23:23 CST: P2 four U strict independent five-corner worst setup/hold 1.251066/-0.017246 ns; original-project five corners worst 1.551066/0.012754 ns with 550 max-fanout and 10 min-capacitance violations per corner. Actual gate-to-gate FM passed 21,377 points despite the interrupted original SVF being invalid and ignored by Formality (FM-339); the valid continuation guide was read. Clean separate retry using only the valid continuation guide is active, keeping first result. Static routed netlist audits on G8/P2 each verify 652 empty wrapper instances with disconnected outputs, 12 functional clock-gate outputs connected, and 110,883/124,316 filler instances with zero signal connections. This accounts for the tool-reported unmatched empty wrapper inputs and filler black boxes, with zero unmatched primary inputs/black-box outputs. Top G8 U saved the routed block, final routing/PG checks and exported SPEFs are progressing; P2 four genuine routed SDF power active.
- 23:25 CST: P2 four clean continuation-only FM retry returned zero and verified 21,377 compare points without error markers. First routed full-load actual power measured 50.5 mW / 3.607143 pJ/position, all 329,710 IOPATH/159,310 interconnect entries annotated and 100% SAIF mapped nets/leaves. Input digest, duration and count match G8 four's 45.6 mW / 3.257143 pJ/position. The remaining P2 four activity scenes and top G8 final route checks are active. Signal repair remains queued.
- 23:30 CST: original four P2 U all five physical activity windows complete and each matches pre-layout vector/count/duration, all true SAIF annotation 100%. Full/50%/10%/idle/high-PAPR 50.5/27.5/8.718/3.915/48.6 mW, full 3.607143 pJ/position; both four G8/P2 L3 diagnostic points remain NOT_CLOSED. Top G8 U final check_routes reports zero open nets and signal DRC, route area 316,372.71 um2, 4,024,900 um routed wire, zero floating PG objects and legal placement; full PG report still active. P2 U_signal_repair1 is running on the independent verified routed copy. The report includes measured paired physical observations with an explicit unqualified diagnostic designation and keeps the original matrix unchanged.
- 23:33 CST: G8 top U saved legal routed block and exported all five PVT SPEFs (658–673 MiB each); actual independent strict PT started. Signal DRC/open nets zero, area 316,372.71 um2, routed wire 4,024,900 um, full PG DRC 69,177 M1 (9,705 spacing, 59,472 min-edge), zero PG floating objects. Routed netlist audit finds 1,763 empty wrapper outputs disconnected, 97 real clock-gate outputs connected, 457,518 filler instances with no signal connection and zero missing gate definitions. P2 four separate repair1 completed independent incremental detailed routing, signal DRC 1 -> 0, opens 0, same netlist cell area 83,028.05 um2 and PG DRC unchanged 18,641. Re-extraction, independent STA/LEC and all five actual activity scenes are underway. Original failure and repair results remain separate.
- 23:37 CST: P2 repaired point independently reproduced all 10 original strict/project timing summaries byte-for-byte and gate-to-gate Formality passed 21,377 compare points with valid continuation/repair guide, empty-wrapper audit again passes. Five repaired activity scenes are starting. G8 top U strict five-corner PT complete, worst setup -0.012234 ns and hold -0.014446 ns. Worst slow-corner setup endpoint observed in unchanged DPD term_q_s8 register, as actual report. Original-project post-route five-corner analysis has started on the same extracted design; no strict profile closure implied.
- 23:42 CST: top G8 U original-project post-route PT completed all five same-SPEF corners, worst setup/hold 0.287766/0.015554 ns. Original-project report shows 2,363 fanout + 9 min-capacitance per corner, with 22 transition violations in ssg0p81v125c (11,882 total). TT extracted parasitic audit covers all 381,882 signal pin-to-pin nets. Strict profile separate actual setup/hold -0.012234/-0.014446 ns remains. Valid continuation-guide gate FM is active. P2 repaired four activity 4/5 complete, first full power matches original at 50.5 mW; final scene running.
- 23:44 CST: P2 four repair1 completed all five re-extracted actual activity points with 100% SAIF annotation and exact matched business windows; full/50%/10%/idle/high-PAPR reports identical to the original 50.5/27.5/8.718/3.915/48.6 mW. `repair_power_timing_delta.json` binds signal 1->0, area/PG unchanged, both five-profile timing summaries and matched power windows. P2 original and repair1 are L3 measurements / NOT_CLOSED. G8 top physical gate FM running; A0 fixed-floorplan retry and downstream P2/K4 remain serially queued.
- 23:45 CST: G8 top U real gate-to-gate Formality passed 63,447 compare points with valid continuation-only guide, no Error marker and zero unmatched primary inputs/black-box outputs (531 matched primary inputs). True routed TT SDF activity build now running on the actual routed netlist and 425 MiB SDF, followed by extracted-RC power for five original business scenes. The next clean checkpoint with P2 repaired evidence and G8 top extracted results is building atomically.
- 23:50 CST: G8 top first actual routed TT SDF activity VCS completed, all 1,232 words checked and 1,152 captured payload words with start 742,857,142 fs / stop 6,009,142,856 fs, matching original pre-layout workload. All 2,202,008 IOPATH and 816,356 supplied interconnect SDF entries annotated. Extracted power analysis active. Clean checkpoint ZIP 128,432,406 bytes SHA-256 b82dd4005b63ace54a8216571d3c7c8990432980b709fabb82985cdb2961b6bd; ZIP/member validation and 207 reconstructed sources passed, no root tool artifacts. Archive contains paired four routed/repair evidence and top G8 extracted timing/LEC. Remaining top scenes, A0 fixed retry and subsequent top modes continue.
- 23:53 CST: first top G8 U routed full-load power completed at 103.1 mW / 7.364286 pJ per position with matched 1,152-word vector/window and 100% annotation of 385,889 nets/329,265 leaf cells. Clock/register/combinational totals 45.6/13.2/44.3 mW. Actual DPD hierarchy total 50.2 mW. The 109 resolved out-of-range ramp pins include one nonzero-toggle input (`u_cfg/ctosc_gls_inst_40276/I`); 109 affected-cell total 1.343189 mW is reported, not an error bound. The physical summary now exports these real per-scene power group and ramp details. Remaining top activity scenes continue.
- 2026-12-22 00:01 CST: host now has 14–16 GiB available memory and 7.7 GiB free swap, no other ICC2 process. The resource-interrupted A0 top F actual floorplan was copied from preserved 19:13 attempt and byte-verified, matching source, SDC, tool script, floorplan/pin constraints and checkpoint hashes. `physical_resume.py` supports actual `floorplan` continuation with the unchanged `place_opt` tail. A0 F started as the sole ICC2 physical process while G8 top remaining activity uses relatively small VCS/PT tasks, with ≥12 GiB memory and ≥18 GiB combined memory/swap gate. The original failed floorplan remains archived. The A0 parent-copy first invocation failed before any tool launch (missing destination parent), corrected by copying the whole variant directory and verifying the checkpoint. The later serial queue retains per-variant scope lock and will reuse any completed verified A0 F before the matching U alias. G8 top 10% activity simulation completed and conversion/actual power running.
- 2026-12-22 00:12 CST: G8 top U all five genuine routed SDF activity/TT extracted power reports completed, with exact matched original business vectors/counts/durations and 100% mapped-net SAIF annotation for each. Full/50%/10%/idle/high-PAPR 103.1/64.8/34.5/26.2/136.5 mW; full energy 7.364286 pJ/position. Gate FM pass, five strict and five original-project extracted timing points present, actual signal DRC/open nets zero, PG 69,177 and electrical violations persist. G8 top U now L3 actual diagnostic / NOT_CLOSED. Conditional signal repair skipped for zero signal DRC. A0 F resumes coarse placement as sole ICC2 process; normal top matrix waits on its scope lock. Remaining top matrix continues to require actual measured evidence, no default change.
- 00:15 CST: A0 F placement actual coarse stage advanced to 4%, 167,258 sequential cells selected for slack balancing; single ICC2 process and sufficient memory. While the large physical solver is active, a separate actual VC Formal proof strategy retry uses the same G8 SEC and A0 pipeline harnesses, 12-minute global/300-second property/2 GiB memory limits, with the tool's documented automatic abstraction setting enabled and no additional user assumptions. G8 SEC targeted payload/64-accept cover first, A0 pipeline next subject to memory gate. Prior proof results remain independent.
- 00:15 CST: first auto-abstraction invocation exposed tool FML_VAR_PRECOMPILE_ONLY and did not enable the intended option. Its actual log/state is preserved; only that formal attempt tree was stopped. The corrected retry sets the option before read_file and now runs actual native elaboration. A0 placement remains active, with memory headroom monitored.
- 00:21 CST: native precompile auto-abstraction G8 reported payload falsified depth 4 and accepted>=64 cover depth 4, which is an overabstract trace requiring concrete replay. Actual native `fvtrace` saved payload/cover FSDBs; unabstracted VC Formal native replay rejected both with unsatisfiable recorded internal assignments (`accepted==0` and `ref_dut.bank_enable==8'hff` at time 3). A separate unabstracted depth-5 run reports both inconclusive/no falsified or covered goal. Independent real VCS input-only replay of both exported VCD traces passes all 5 sampled post-reset cycles, data `6666666666666666` when valid, accepted=3, zero mismatch; concrete RTL counterexample not reproduced. `formal_auto_trace/trace_disposition.json` binds actual trace/log hashes. Full SEC remains INCONCLUSIVE. A0 auto-abstraction reports 3 proven/512 falsified internal local properties; the abstract report is preserved separately and warrants concrete replay, not promotion to real functional failures. A0 physical coarse placement at 21%.
- 00:23 CST: 00:19 checkpoint verified 128,810,189 bytes SHA-256 e7759390d1461b6d1cbcd93e83179c6e8ce137a4afdda91b1f7c277eb21f7765, all members and 207 reconstructed sources. Actual top G8 L3 and four G8/P2/P2-repair L3 diagnostics included, A0 recovered floorplan and original protection checks verified (75/6). A0 physical coarse placement 29%. G8 concrete counterexample replay complete and preserved, additional native A0 abstract trace export/replay underway for all 512 reported local abstract failures; no new assumption or model substitution.
- 00:27 CST: A0 auto-abstraction local-property trace export reproduced 3 proved/512 falsified. Native save_trace compressed all abstract failures into two counterexample traces with 512 property mappings. Native unabstracted concrete replay of every 512 selected property finished, zero falsified, 512 inconclusive, all selected non-vacuous. Separate concrete depth-5 check 515 inconclusive, zero falsified. Initial replay command rejected missing required property argument, and a preparatory retry parser rejected whitespace before actual tool launch; preserved both failure logs and corrected using the full explicit property list. `a0_trace_disposition.json` binds actual reports. Abstract failure patterns did not reproduce in actual real RTL, no new unbounded proof claim. A0 physical coarse placement 42%.
- 2026-12-22 09:31 CST: host again rebooted at 09:23:29 CST, interrupting recovered A0 F coarse placement at last actual 46%; no new legal placement checkpoint existed. Entire interrupted A0 attempt preserved under failed_attempts/host_restart_20261222/A0. The original saved floorplan was again copied/hash-verified and native ICC2 documentation confirms `place_opt -from/-to` five stages and `clock_opt -from/-to` three stages. A0 now actually runs `place_opt -from initial_place -to initial_place`, followed by all original stages in sequence with intermediate saved blocks and markers, plus saved signal route before route_opt. Same boundary, PVT, PG/routing rules and constraints; explicit command-boundary change recorded as a diagnostic recovery configuration. The serial top queue was restarted. The helper supports subsequent recovery from intermediate checkpoints and records exact prior transcripts including interrupted attempts. All completed G8/P2 physical and G8/A0 concrete formal replay evidence remains intact.
- 09:38 CST: clean checkpoint includes actual G8 and A0 abstract trace investigations, 13 saved formal trace members and the full concrete replay disposition. ZIP 130,293,741 bytes SHA-256 e981486a5dd85ca7d1f667fdcb69fa95e50677b32f61fdd402ac2779a1d9ae8d, all members and 209 reconstructed sources verified, no root tool artifacts. Original research/release 75/6 dirty file checks match. The A0 staged initial-placement run remains active. Later new top configurations inherit the same native staged invocation profile as the A0 F when present; the existing measured G8 U remains separately tagged verified restart continuation. Physical comparison output records invocation profile explicitly.
- 10:07 CST: A0 top F completed the first actual native checkpointed initial_place command (34m16s), coarse placement 100% and saved `place_initial` NDM with anchored `V21_APR_CHECKPOINT_PLACE_INITIAL`. The snapshot inventory hashes saved block files. Subsequent native `initial_drc` stage is running. This is an intermediate saved physical point and does not assert final legal placement. A new host interruption can recover from this actual saved block instead of restarting coarse placement.
- 10:12 CST: A0 top F native initial_drc stage completed in 5m06s and saved actual `place_drc` NDM with anchored checkpoint marker and 19-file block SHA-256 inventory. Native initial_opto has begun under the same stage and constraint configuration. No final placement claim.
- 11:04 CST: the A0 F staged `initial_opto` completed at 10:51:09 (39m29s) and saved `place_opto`; `final_place` completed at 11:02:59 (11m22s) and saved `place_final`. Both anchored checkpoint markers and saved-block SHA-256 inventories verified. Last place optimizer now executing `final_opto`. The earlier coarse placement update was in the final_place stage, as the anchored tool timestamps confirm. No final legal placement evidence claimed yet.
- 11:11 CST: clean feedback checkpoint 130,302,460 bytes SHA-256 94b189ddf891e2c9798d455fc6b0a8f0c16bed8ba0a32bff8da0dea0b91a6733; all members and 209 reconstructed sources verified. Actual A0 four intermediate saved checkpoint inventories and execution profile included. Original 75/6 dirty protection manifests match. Native final_opto is active, initial QoR setup/hold 0 and actual electrical optimization ongoing.
- 11:39 CST: A0 top F complete staged final_opto (32m24s) and saved legal placement, anchored V21_APR_PLACE_COMPLETE. Actual standard-cell netlist area 504,335.54 um2, 402,167 cells, core/chip 1,240,639.526/1,263,376 um2. Congestion estimate 12,999 overflow (0.23% GRCs). PG floating wires/vias/cells zero; full placement PG DRC 119,240 M1 (13,664 spacing, 105,576 min-edge). Saved `placed` block hash inventory verified. Actual native clock_opt build_clock stage active. This establishes A0 L2 placement evidence, still no physical closure. A0/G8 shared PG blocker is measured across top scales and four controlled points. Source trees/default remain unchanged.
- 12:15 CST: clean feedback checkpoint (130,310,317 bytes, SHA-256 `bfbf1c446f22a942955c93e698fcef7c141683f2a7c30bf22e406657f4d47fe8`) includes A0 F legal placement and saved checkpoint inventory; all members and 209 reconstructed source files passed, original research/release protection unchanged. Phase 7 readiness now records actual diagnostic capability and missing approved PG/signoff RC inputs. A0 CTS build_clock remains active.
- 12:38 CST: A0 F native build_clock done (58m28s, peak 13,194 MB), saved and hash-verified the `cts_build` checkpoint. Actual route_clock is active. Final CTS qualification and all post-route checks still pending.
- 12:47 CST: actual A0 `route_clock` completed (8m17s, 3,570 detailed-routed clock nets); verified saved `cts_route` NDM inventory. CTS final_opto active.
- 16:25 CST: A0 F final native clock_opt completed (3h32m28s, peak 16,711 MB). Actual CTS area 718,362.25 um2, 710,324 instances, local worst setup/hold -0.0013/-0.0944 ns, 3/2,110 violating paths; independent legality passes. PG zero floating, 147,326 M1 DRC. Saved and verified 22-file `cts` NDM inventory. Original filler and route sequence active. Physical closure remains open.
- 16:53 CST: A0 F actual native route_auto complete (26m22s) with router DRC summary zero. Saved and hash-verified signal_route checkpoint. Subsequent native route_opt and final physical verification continue.
- 17:38 CST user-directed stop boundary: complete only the currently active A0 top F native physical experiment and its necessary verification/reporting, then stop. Cancelled the waiting A0/G8/P2/K4 follow-up queue before any additional mode starts; A0 active ICC2 kept running from verified signal_route checkpoint. Host F: free ~31 GiB vs guest free ~524 GiB; V2.1 run ~89 GiB including ~31 GiB repeated handoff snapshots, ~23 GiB physical, ~18 GiB STA. Awaiting explicit cleanup preference for redundant generated copies. Preserve original research and all raw failure evidence.
- 18:20 CST: A0 route_opt complete (1h21m18s), routed NDM saved and hash-inventoried; actual legal placement passes and routed area 698,997.74 um2, 625,202 leaf cells. Internal postroute setup/hold -0.0154/-0.0925 ns; final signal/PG checks and exports active. Other physical variants cancelled by user request; continue only this current experiment within remaining host F: storage.
- 18:34 CST: A0 F full route/export actual `V21_APR_ROUTE_COMPLETE`, 2 final signal DRC/0 opens, 137,468 full PG DRC/0 floating, all five typical RC SPEFs exported. Actual current native independent post-route PT active; only A0 current verification/reporting continues with host F: ~24 GiB free. No further physical candidate launches.
- 19:05 CST: authorized cleanup removed 43 historical handoff copies/verified temporary reconstruction trees, 28.76 GiB guest allocated bytes. Original research and actual/failure data retained; latest archive verified. Windows F: remained ~15 GiB free. Current A0 postroute FM passed 183,039 points; final current timed SDF activity/power running. No other backend jobs active.
- 19:12 CST: revised user stop boundary reached after actual active_256qam SDF GLS/SAIF and PT power (268.7 mW, 1,232 words pass, independent PT exit 0). Power driver deliberately stopped before any later activity scene launched (exit -15, recorded). All ten routed PT reports and gate LEC 183,039 points pass verification scope; physical constraints remain unclosed. All new back-end experiments are stopped. Complete final report and storage reclaim only; remaining top modes and four active A0 load scenes explicitly USER_STOP/NA.
- 19:20 CST: user-stop ZIP verified overall (131,995,378 bytes, SHA-256 `b5c19e3eaaf835b9034ad05b21dfea401d199eecfd7ac00753a77053b885ecfb`, 9,597 members, 209 source hashes). All EDA processes stopped, combined authorized cleanup ~32.22 GiB, online TRIM complete. Host F: remains 14.67 GiB free because VHDX is non-sparse; actual file length 496,162,045,952 bytes. Windows-side offline compaction script prepared, checked, awaits user permission to terminate Rocky and admin UAC. No further candidate or scene to run without user direction.

### 2026-12-31 17:37 CST — V2.1 front-end-only scope

- At the user’s request, removed six generated physical implementation run directories and recovery copies. Linux available space increased by 40.80 GiB. Preserved RTL, simulation, formal, pre-layout synthesis and analysis, and the verified historical feedback archive. See `runs/v21_integration/frontend_only_cleanup.json`.
- V2.1 work is scoped to front-end deliverables. Physical implementation is outside the current scope. Paths to removed raw physical artifacts in earlier entries or the historical feedback package describe the original runs.

### 2026-12-31 CST — V2.2 front-end DPD idle hold

- V2.2 branch `dsm_v2.2_dpd_idle_hold` is isolated below the release checkout's ignored runs directory. 209 V2.1 changed/new source files were copied and hash-verified over `e470bad0`. No prior worktree modifications were made.
- Implemented zero-default DPD S0-S7 idle-hold option and G8 front-end comparison. Two native VCS block cases, directed/QAM RF bit-true output, seven-test UVM target, 50 static checks, and Windows-local XSim 56-word smoke passed. Native 16-case UVM trace alignment and fresh paired DC/PT/LEC/activity are running. Details and reproduction are in `docs/v22/DPD_IDLE_HOLD.md`.
- Native G8 idle-hold matrix passed all 16 cases, with 128 byte-identical common traces and matching vectors. Windows-local XSim retry passed after an UNC working-directory failure. Fresh G8 hold-mode DC is in mapping; paired power and timing conclusions remain pending.
- 18:58 CST: the hold-mode ASIC-top DC map, five project-SDC STA corners, Formality LEC and five activity windows completed. The hold mode shows +0.095116 ns setup and +0.023261 ns hold minimum slack. Baseline mode has started with the same source and tool inputs. Both models are pre-layout. See `runs/v22_frontend/comparison_native/status.csv`.
- 20:06 CST: both modes finished DC, five-corner project STA, native Formality LEC, and five matched VCS/SAIF activity-power windows. Area differs by 0.016%. Hold mode reduces top power by 16.6% at 50% duty, 47.8% at 10% duty, and 62.3% at idle. Full 256-QAM and high PAPR agree at displayed precision. Product defaults are A0 and idle hold disabled. Optional G8 evaluation and all raw pre-layout evidence are described in `docs/v22/DPD_IDLE_HOLD.md`.
- 20:27 CST: the front-end experiment is complete. The auxiliary default FPGA AXI-Lite synthesis-only check passed after the Windows launcher captured the native tool exit independently of stderr. Both attempts and the verified checkpoint are retained. V2.2 changes are uncommitted in the isolated worktree.

## V2.4 DPD active power (2027-01-01 CST)

- Isolated branch `dsm_v2.4_dpd_active_power` starts at V2.2 `f1960da1`.
  Independent zero-default identity, zero-coefficient and history-tap
  options preserve the product ASIC defaults. XSim and Icarus passed all
  masks with one and four taps, directed near-identity cases, stalls,
  reset and history reactivation. XSim passed the G8 top oracle for all
  independent settings and five active-region business/control profiles.
  Combined mask 7 also passed those five cases with identical window and
  commit markers. Vivado synthesis-only AXI-Lite OOC produced a verified
  checkpoint and its clock and utilization reports.
- At the DPD boundary the 256-word burst sweep matches the independent
  oracle, with 11-cycle first and tail latency. Identity bypass reduces
  sampled arithmetic-path transitions by 85.2% on identity. Sparse
  isolation reduces this metric by 0.96% in the sparse case and gives
  no measured reduction in the archived dense workload. History tap
  hold has no effect in the single-tap ASIC elaboration.
- The initial native license check failures are preserved. The fresh
  VCS rerun passed seven default UVM cases, the one-/four-tap eight-mask
  standalone differential, and 80 G8 cases across masks 0/1/2/4/7 with
  640 byte-identical trace pairs against V2.2 G8. Fresh XSim passed 25 G8
  active-region cases, a 56-word default smoke and standalone differential.
  All 150 activity comparisons reproduced the original summary.
- The matched G8 ASIC run completed all three DC maps, 15 positive
  project-SDC setup/hold STA reports, three Formality checks and 15 activity-power
  windows under `runs/v24_frontend/native_mapped_recheck_eRS1EaIr/`.
  Identity bypass passes the tested pre-layout gates as an opt-in option.
  Mask 1 area increases 0.27674%, project-SDC electrical reports show
  zero violations, and identity/live-update energy falls 17.40%/7.15%.
  All three modes share 30 minimum-delay/hold rows under the separate
  DC synthesis profile's hold uncertainty. Mask 2 fails the project-SDC
  electrical gate despite 12.29% sparse-workload energy reduction.
  Its 3,582 report entries across corners comprise 96 fanout violations
  per corner and 3,102 transition violations at `ssg0p81vm40c`.
  Physical and combined-option power evidence remain outside this mapped
  comparison. [V2.4 evidence and commands](../../v24/DPD_ACTIVE_POWER.md).
- Follow-up repaired the original mask 2's 96 fanout nets and 94
  separate transition nets with 190 matched-library buffers. The
  mapped structural audit verified unchanged SDC commands and 1,844
  unchanged ICG instances. The repaired map passed RTL-to-map Formality,
  all five project-SDC electrical and timing checks, and five matched
  activity windows. Area is 3.71546% below mask 0 and sparse energy is
  12.29% lower. Four sparse burst schedules reduce top energy by
  5.99–11.00%. The repaired mask 2 qualifies as an opt-in pre-layout G8
  map. Physical implementation and combined-option power remain open.
  [Repair and burst evidence](../../v24/DPD_ACTIVE_POWER.md#zero-coefficient-isolation-electrical-repair).
