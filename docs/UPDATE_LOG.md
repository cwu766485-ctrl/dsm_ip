## 2026-12-19 23:50 CST - DSM V2.0 Round 2 feasibility review

- Added independent `research/v2/round2/` models, bind probes, standalone
  RTL, regressions and Chinese feasibility report. No product sources or
  deployed/signed inputs changed. The existing branch HEAD is preserved.
- Actual 16-case EF1 UVM/cycle/serial oracle PASS, repeat pre-FIFO and
  trace hash checks, independent K/B and C2 VCS runs, 28 nm standalone
  synthetic mapping, six communication buckets and paired DEM sensitivity.
  See the local feedback archive manifest for exact commands and hashes.
- Candidate full-system activity power, hold/multicorner/DFT/physical
  implementation and board/PA measurement remain open. No V2.1 work or
  release integration.

## 2026-12-19 20:10 CST - DSM V2.0 Research Phase 0 (independent branch)

- Created `dsm_v2.0_research` from frozen V1.11 `7c787bbc` in an independent
  worktree. Added `research/baseline/`, `research/analysis/`,
  `research/models/` and the [feasibility report](../research/V2_RESEARCH_FEASIBILITY_REPORT.md).
- Reconciled both 28 nm mapped areas and matrix register inventory; reproduced
  matching full-load PrimePower totals; extracted 400 global/DSM-internal PT
  paths. Six VCS stimulus captures passed the product bit-true and serial
  oracles, and 147,240 independent mathematical checks passed. All source,
  command and output hashes are recorded in the research manifest.
- Product RTL, ASIC and FPGA deployment/signoff packages preserved. Candidate
  RTL PPA and measurements are outside Phase 0. Explicit reference-script
  cross-check awaits the owner's `dsm_v2_feasibility.py`.

## 2026-12-19 19:20 CST - V1.11 final deployment and repository audit

- Added [project index](PROJECT_INDEX.md), [release matrix](RELEASE_MATRIX.md),
  [cleanup audit](REPOSITORY_CLEANUP_AUDIT.md) and [readiness report](RELEASE_READINESS_REPORT.md);
  refreshed README, AGENTS and ZU15EG entry. Frozen implementation unchanged.
- Revalidated external/internal archive hashes, XSA binding, board configuration,
  Gate 1B 114 and Gate 2 55 local evidence artifacts, six dry plans, complete
  dual-SKU offline checker and byte-preserving/line-ending tests.
- Deleted only 22 ignored Python bytecode caches, verified independent archive
  backup, retained review-only candidates. Linux static checks reproduced a
  pre-existing stale DV inventory; board tests remain BLOCKED / NOT_RUN.

## 2026-12-18 19:06 CST - V1.11 Gate 3 pre-board readiness

- Added the independent Gate 3 A53 test firmware, hash-checked deployment,
  JTAG/UART/ILA scripts, Golden oracle, package sealing and Gate 3A–3D matrix
  in `fpga/zu15eg/gate3/`. Gate 2 images and product sources stay frozen.
- Checked schematic/preset/XSA, clock and I/O mapping and both firmware
  identities. Compiled both probe ELFs using Vitis 2026.1 and passed the
  modified temporary BFM ordering/underflow test on both frozen RTL SKUs,
  as well as offline deployment and checker positive/negative tests.
- Frozen the local deployment package and added the
  [readiness evidence](verification/v111-gate3-ready/REPORT.md). Actual JTAG,
  UART, DDR training, performance and other board tests remain BLOCKED /
  NOT_RUN.

## 2026-12-18 16:26 CST - V1.11 Gate 2 SoC integration

- Added the shared half-rate PS/DDR/DMA wrapper, board register contract,
  firmware, Vivado builds, AXI BFM, PS VIP and C-driver verification under
  `fpga/zu15eg/gate2/`.
- Dual-SKU BFM and host C DPI comparisons passed, and the frozen V1.9
  dual-SKU regression completed 160 scenarios. The independent PL DDR4
  example completed 100 writes and 100 reads. A53 firmware linked from
  preimplementation XSA.
- Fixed a 128-bit control transaction widening issue and a Gray counter
  timing constraint binding issue. Both PS VIP tests passed 168 PA words
  per SKU and recovered from an actual DMA slave error. Both XSim C-driver
  tests passed 224 words per SKU; a fresh VCS license probe was unavailable.
- Both half-rate complete SoC implementations passed routed signoff. EF1
  WNS/WHS are +0.341/+0.010 ns, MASH11 +0.354/+0.010 ns. Both have zero DRC
  Errors, CDC Critical and unconstrained endpoints, and meet bus-skew bounds.
- Both SKU BIT/LTX/XSA images and matching final A53 ELFs are generated and
  verified against the artifact hashes. The initial EF1 failed route remains
  archived. The frozen directed XSim smoke and negative checkers passed.
  The additional frozen OOC smoke completed with PASS (WNS 0.139 ns, WHS 0.027 ns). See the
  [Gate 2 report](verification/v111-gate2/REPORT.md).
- Board access remains blocked.

## 2026-12-16 23:49 CST - V1.11 FPGA prototyping Gate 1B

- Added the Gate 1B wrapper, separate Vivado flows, proof-scoped Generic
  FIFO payload delay, reset epoch, and image qualification under
  `fpga/zu15eg/gate1b/`.
- Verified 60 hashed Gate 1A implementation artifacts. Gate 1A baseline
  XSim and replay, three Generic Gate 1B profiles, both FIFO stress builds,
  the XPM directed gearbox test, the negative checker and frozen VCS
  regression ran. XPM startup on a drained restart remains open.
- All three diagnostic profiles passed route qualification and generated bitstreams.
  Both full-rate source syntheses completed. See the
  [Gate 1B report](verification/v111-gate1b/REPORT.md).
- Board access remains blocked. See the [evidence manifest](verification/v111-gate1b/evidence.json).

## 2026-12-16 13:50 CST - V1.11 FPGA prototyping Gate 1A

- Added the dual-SKU harness, PL-only top, build and resume Tcl, independent
  Python comparison, AXI-Lite simulation fixture, and operation guide under
  `fpga/zu15eg/gate1a/`.
- Audited the SKU parameters, FPGA and ASIC filelists, and Python model
  against the V1.10 release at `2c81f4b`. The Git comparison covers product
  RTL, ASIC files, constraints, filelists, and prior signoff evidence.
- Passed four Gate 1A XSim runs with 336 matching PA words each. The frozen
  directed XSim and VCS regression also passed, including both SKU AXI-Lite
  configuration targets. A deliberately changed PA word was rejected.
- Both diagnostic and both full-rate implementations routed with zero DRC
  errors and zero unconstrained internal endpoints. Full-rate setup WNS was
  -3.156 ns (EF1) and -2.834 ns (MASH11), with positive hold slack in both.
  The initial paths to address are the AXI-Lite mailbox, FIFO CDC, reset
  release, and centered-cubic stages. The supplemental OOC rerun was stopped
  to release host memory for the active FPGA implementation.
- JTAG target count is zero. Programming, hardware capture, and board
  validation are pending. The [acceptance report](verification/v111-gate1a/REPORT.md)
  and [manifest](verification/v111-gate1a/evidence.json) record the results.

## 2026-12-15 23:36 CST - V1.11 FPGA prototyping Gate 0

- Added `fpga/zu15eg/ZU15EG_BOARD_RESOURCE_MAP.md`,
  `fpga/zu15eg/ZU15EG_CLOCK_TREE_SPEC.md`,
  `fpga/zu15eg/ZU15EG_PIN_MAPPING.xdc` and
  `docs/architecture/DSM_V111_FPGA_ARCHITECTURE.md`.
- Added board and execution-frontier links. The branch starts from
  `2c81f4b` and preserves all V1.10 product and ASIC sources.
- Vivado 2026.1 checked the target package pins and the PL-only, 125 MHz
  QSFP and 156.25 MHz QSFP constraint profiles on elaborated fixtures.
  Sourcing the XDC rejected an incomplete QSFP port group.
  The hardware probe reported zero JTAG targets.
- Confirmed the Si5341B I2C route from board documentation. The physical
  part marking, power, JTAG, live I2C access and reference frequencies
  remain open. No restricted board collateral is included.

## 2026-12-14 21:48 CST — UVM stimulus integrity

- Added the stimulus checker and fixture under `verification/uvm/`.
  The active source and AXI-Lite agents compare sequencer value snapshots
  against pin offers, handshakes, and driver retirement. The register
  protocol probe publishes intent for both overlapping reads.
- AXIS retains its in-flight beat across source reset. AXI-Lite cancels
  an interrupted request, clears the master pins, and reports
  `reset_aborted` through the access sequence. No product RTL was edited.
- Added `make dv-stimulus` to the checker gate, with an independent
  pin fixture and injected driver faults. Updated the UVM README,
  DV inventories and AI-native command index.
- VCS checks passed: 16/16 stimulus qualifications, 78/78 product base
  cases, 8/8 supplementary cases, 50/50 random cases, and 160/160 DPI
  driver cases. Both source-reset release cases and all 12 zero-delay
  GLS cases passed. `make dv-checker`, `make dv-check` and
  `git diff --check` passed.
- Evidence is under `runs/stimulus_integrity_20261214/`.
- Scope: Thermo5 active AXIS and AXI-Lite agents. The direct counter soak
  and PA-ready policies retain their own verification paths.

## 2026-12-14 21:26 CST — Synopsys FIFO depth evidence

- Added the Synopsys reproduction and mapped comparisons to
  `docs/architecture/thermo5-datapath.md` and updated the execution
  frontier. Only the isolated experiment overlays changed depth.
- VCS reproduced 91,136 RTL case records byte for byte and passed
  336/336 dual-SKU ASIC RTL cases plus 303/303 selected zero-delay
  netlist replays. DC completed all three ICG mappings. PrimeTime
  completed 15/15 corner analyses and PrimePower completed six
  matched active/idle runs with 100% leaf-cell activity annotation.
- The five-corner setup and bounded CDC results were positive.
  Fast-corner hold and hot-slow max-transition violations remain
  in the standalone pre-hold-repair mappings. The power results
  use the matched block test workloads and ideal clocks.
- Reproduction, compact results and input fingerprints are under
  `runs/fifo_depth_synopsys_20261214/`. Checks: `make dv-check`;
  `git diff --check`.

## 2026-12-14 21:05 CST — Ingress FIFO depth study

- Updated `docs/architecture/thermo5-datapath.md` and the execution
  frontier with the depth 8/16/32 comparison. Corrected the entry-width
  calculation to include TLAST. The product depth stays at 16.
- Icarus Verilog 12.0 recorded 91,136 scored RTL cases, including 87,360
  downstream-stall cases out to 64 core cycles. All stall cases preserved
  stream order and metadata, with zero underflows and zero output bubbles
  when ready. Yosys 0.71 structural checks and sequential Liberty mapping
  completed for all three depths. Results, replay sources and area
  summary are under the ignored `runs/fifo_depth_study_20261214/` directory.
- Limits: block-level simulation at the nominal clock ratio and
  sequential-area subtotal. VCS could not connect to its license server
  and DC reported that Design Compiler was not enabled. Full ASIC-top
  timing and power for the depth variants remain unmeasured.
- Checks: `make dv-check`; `git diff --check`.

## 2026-12-12 — README naming note

- Added a Naming section to README: `thermo5` is the platform namespace
  from the first (five-level thermometer, EF1) SKU; MASH11 is a weighted
  four-level SKU (y = q1 + q2 - q2[n-1], levels {-3, -1, +1, +3}). Table of
  misleading names with their meaning and names a future revision could
  use. Owner decision: document only, no RTL or DV rename (frozen
  netlists, LEC, SDF paths, waivers and coverage exclusions depend on the
  names).
- Checks: levels and offsets verified against
  `rtl/datapath/ti_duc/tid32_thermo5_fs4_multipa_tx.sv` and
  `rtl/datapath/dsm/mash11/thermo5_mash_fourplane_encoder.sv`;
  `make dv-check`; `git diff --check`.

## 2026-12-12 — V1.10 close: F6 to F10 dispositions, FPGA refresh out of scope

- Owner decisions: FPGA refresh is out of scope (the release targets the
  ASIC IP); the project closes as a pre-layout digital IP release.
- STATUS_RECONCILIATION: GLS-02 closed (ASIC scope), F3 resolved with the
  stated coverage-rerun limit, F6 to F10 accepted and documented, PPA-01
  and PHY-01 outside the repository, release position section. Register:
  7 closed, 2 partial, 4 out of scope, 2 open outside the repository.
- README: coverage scope (frontend, not the ASIC top) and the V1.10 ASIC
  pre-layout row; CHANGELOG; frontier closed.
- No RTL, `configs/`, `filelists/` or tool-flow change; no new tool run.
- Checks: manifest `--check`; `make dv-check`; `git diff --check`.
- Remaining: F11 (design level, needs an RTL change), coverage rerun at
  the current TB, physical implementation outside this repository.

## 2026-12-12 — V1.10: RTL-to-netlist LEC (R4-LEC-01)

- Owner direction: run LEC without the DFT netlist. Formality
  V-2023.12-SP3 via `asic/lec/run_fm_dual_sku.py` (unchanged), frozen RTL
  from `filelists/{sku}_asic.f` against the clock-gated functional
  netlists the V1.7 scan netlists were built from, with their SVF.
- Result: EF1 183,039 and MASH11 116,128 passing points, 0 failing,
  0 aborted, 0 black boxes; unmatched are ICG latches and the four MASH11
  `core_pending_q_reg[3:0]` removed by DC. With the V1.7 clock-gated to
  scan proofs (both PASS) the STA/GLS netlists chain to the frozen RTL.
- Files: STATUS_RECONCILIATION (R4-LEC-01 closed, F12 resolved), README,
  CHANGELOG, frontier, manifest group `v110_lec`.
- Checks: `python3 asic/lec/run_fm_dual_sku.py --skus {ef1,mash11}
  --out-dir runs/v110_lec/{sku}_run` PASS; manifest `--check`;
  `make dv-check`; `git diff --check`.
- Remaining: phase 3 (F6 to F10, coverage rerun); PPA-01 and PHY-01
  outside this repository.

## 2026-12-12 — V1.10 review remediation, phase 2: corners, CDC bounds, GLS classifier

- Branch `dsm_vfinal_release`; RTL, `configs/` and `filelists/` unchanged.
  Netlists, SDF and libraries are the frozen V1.7/V1.8 ones (hashes in the
  V1.10 manifest).
- New `asic/sta/run_v110_corner_sta.py`: five corners × functional/shift/
  capture × EF1/MASH11 from the frozen `mode.sdc` files; calibration
  against the two frozen corners matches to 5e-7 ns. 30/30 positive; worst
  setup ssg0p81vm40c (EF1 +0.001548, MASH11 +0.009308 ns), worst hold
  +0.030 ns; recovery/removal 0 violated (R2-COV-01).
- New `asic/constraints/thermo5_asic_tx_top_cdc_bounds.pt.tcl`,
  `thermo5_cdc_crossing_classes.txt` and `asic/sta/run_v110_cdc_sta.py`:
  every crossing bounded by the faster clock period and classified; 780 per
  SKU at ssg -40 °C and 125 °C, 0 unclassified, worst slack +3.870 ns
  (F4, CDC-01, CDC-FIFO-01).
- New `asic/constraints/thermo5_asic_tx_top_ports.sgdc`, read by
  `run_thermo5_signoff_spyglass.tcl` for the IP top. SpyGlass rerun on
  both SKUs: message counts unchanged, 0 not fully constrained ports.
- `asic/gls/scripts/run_gls.py`: classifier inside the run (reset_flop,
  rdc_destination, icg_gating, scan_shift, sync_first_stage, other);
  `asic/gls/config/rdc_destinations.txt` from
  `asic/gls/scripts/extract_rdc_destinations.py` (44 signatures).
  TB/test: `backpressure` and `gated_wakeup` scenarios (F5, GLS-01,
  R5-MATRIX-01).
- Owner decision 2026-12-12: DFT closure is out of scope (DFT-02, DFT-04,
  DFT-05, R1-ICG-01). LEC stays (R4-LEC-01, next).
- Checks: zero-delay GLS 12/12 (`runs/v110_gls/zero`), timed SDF GLS Max
  12/12 and Min 12/12 (`runs/v110_gls/timed`), all bit-true, `other` = 0;
  corner STA 30/30; CDC STA 4/4; SpyGlass IP 2/2; manifest `--check`;
  `make dv-check`; `git diff --check`.
- Remaining: R4-LEC-01, phase 3 (F6 to F10, coverage rerun), PPA-01 and
  PHY-01 outside this repository.

## 2026-12-11 — V1.10 review remediation, phase 1: one status, evidence binding

- Trigger: an external read-only review (findings F1 to F13) found two
  versions of the signoff status, a conflicting MASH11 slack and manifest
  drift. Branch `dsm_vfinal_release`; RTL, `configs/` and `filelists/`
  unchanged.
- F1: PrimeTime rerun of the frozen MASH11 sized netlist at ssg0p81vm40c
  (frozen `mode.sdc`, same library hash, derate 0.95/1.05) reproduces
  setup +0.009308 ns and hold +0.107915 ns. The -0.010 ns in the
  2026-12-11 documents was the pre-ECO Round 1 value; corrected in
  README, CHANGELOG, VPLAN, PRODUCT_METRICS, COMPLETENESS_AUDIT, the
  detailed testpoint matrix, OPEN_GATE_CLOSURE and the frontier.
- F2: new `docs/verification/v110-review/STATUS_RECONCILIATION.md` is the
  current status: authority table, all 15 V1.8 register items (1 closed,
  4 partial, 10 open) and F1 to F13 with phase. Banners on the six frozen
  V1.8 summaries/register; `asic/release/README.md` points to it;
  superseded PRODUCT_METRICS sections marked; "0 OPEN" scoped to VPLAN
  exit gates.
- F3: new `tools/hw/build_v110_evidence_manifest.py` writes
  `docs/evidence/V110_EVIDENCE_MANIFEST.json`: 64 frozen inputs (checked
  by `make dv-check`), 63 snapshot sources, drift of the two older
  manifests (12 and 28 entries) with the commits that changed them, and
  SHA-256 of 129 private tool outputs (SpyGlass, SDF, timed GLS logs and
  VCDs, frozen and rerun PT reports, V1.8 release package). Raw reports
  stay private (foundry library content).
- F13: removed the tracked `vivado.pid`.
- Checks: manifest `--check` PASS (129/129 private files verified),
  `make dv-check`, `git diff --check`.
- Remaining: phases 2 and 3 in the reconciliation page; full coverage
  rerun at the current TB (V1.9 predictor change after the closure).

## 2026-12-11 — Delete two redundant GitHub branches

- Deleted `dsm_v1.9_dv_refactor` (identical to `dsm_v1.8_dv_consolidation`
  and tag `thermo5-v1.9-dv-refactor`) and `dsm_v1.9_slim` (an ancestor of
  `dsm_vfinal_release`). No commit was lost. Frontier note added.
- Checks: commit identity and ancestry verified before deletion;
  `git diff --check`.

## 2026-12-11 — Parent RDC waiver groups accepted; project closed

- The project owner reviewed and accepted the five parent RDC waiver groups
  RDC-01 to RDC-05 (`asic/integration/thermo5_soc_reset_ref_rdc*.awl`,
  V18-SYS-07): por_n-reset flops driving non-reset datapath, coefficient,
  gain, FIFO memory and MASH11 PA word state, each qualified by a reset
  valid, pointer or epoch flag before use. Recorded in
  `OPEN_GATE_CLOSURE.md`, the detailed testpoint matrix and the frontier.
- Project closed by owner decision; final tag `thermo5-vfinal`.
- Remaining limitations (outside this repository's flows): MASH11 ssg setup
  slack -0.010 ns, Post-P&R SDF GLS, SoC implementation of the reset
  contract.
- Checks: `make dv-check`, `git diff --check`.

## 2026-12-11 — SpyGlass waiver ledger accepted

- The project owner reviewed and accepted
  `docs/verification/v18-audit/SPYGLASS_DISPOSITION_LEDGER.csv` (117
  lint/CDC line waivers, V18-SYS-06). Recorded in `OPEN_GATE_CLOSURE.md`,
  the detailed testpoint matrix and the frontier. The five parent RDC
  groups (V18-SYS-07) are reviewed separately.
- Checks: `audit_v18_vplan_traceability.py --check`, `git diff --check`.

## 2026-12-11 — V18-SYS-11 closed: MASH11 timed SDF GLS

- Branch: `dsm_vfinal_release`. RTL unchanged.
- Changed: `OPEN_GATE_CLOSURE.md` (MASH11 results, residuals), V1.8 matrices
  (SYS-11 PASS, FEAT-34 PASS, TP-DSM-108 PASS), COMPLETENESS_AUDIT, VPLAN,
  README, PRODUCT_METRICS, RESUME_VERIFICATION, CHANGELOG, frontier.
- Checks: `run_gls.py --sdf --delay` on MASH11 (netlist `9b7f6142`), R0
  Pre-layout SDF, `runs/v18_sys11_gls2/mash11_{max,min}`: Max and Min 4/4
  each, bit-true, 0 UVM errors, `other` violations 0 (Max: 672
  reset_assertion, 11 scan_shift, 2 sync_first_stage; Min: 11 scan_shift).
  SDF annotation 0 errors, 329,440 conditional `$removal` checks unmatched.
  With the EF1 runs: 16/16. `audit_v18_vplan_traceability.py --check`: 0
  errors; 13 PROVEN, 30 PASS, 3 APPROVED_WAIVER, 0 OPEN.
- Limitations: Pre-layout SDF only; removal checks rest on PrimeTime;
  MASH11 ssg setup slack -0.010 ns (DPD lane 11) is not cleared by the GLS
  and stays a backend item; waiver ledgers await owner review.

## 2026-12-11 — V1.8 open gates: SYS-06 and SYS-07 closed, SYS-11 EF1 timed GLS; V1.9 closed

- Branch: `dsm_vfinal_release`; tag `thermo5-v1.9-final`. RTL unchanged
  (`git diff --stat rtl/` empty). On 2026-12-10 `dsm_v1.8_dv_consolidation`
  was fast-forwarded to `dsm_v1.9_dv_refactor` at the owner's request (old
  tip kept as `archive/dsm_v1.8_dv_consolidation-pre-v19-refactor`).
- Changed:
  - `asic/integration/`: reference parent reset `thermo5_soc_reset_ref.sv`
    and SGDC; SpyGlass signoff script; per-SKU lint/CDC waivers
    `thermo5_asic_tx_top_signoff_{ef1,mash11}.awl`; parent RDC waivers.
  - `asic/gls/scripts/run_gls.py`: `--sdf/--delay` timed mode with
    violation classification; `asic/gls/config/cdc_sync_first_stage.txt`.
  - `integration/tests/tb_thermo5_asic_tx_top.sv` and
    `run_thermo5_asic_smoke.sh`: optional `parent` mode
    (`THERMO5_SOC_RESET_REF`, random release phase, release-order report).
  - Makefile: `v18-gls-sdf`, `v18-signoff-spyglass`, `v18-soc-reset-ref`.
  - Docs: `OPEN_GATE_CLOSURE.md`, `SPYGLASS_DISPOSITION_LEDGER.csv`, V1.8
    matrices (SYS-06/07 PASS, SYS-11 OPEN), COMPLETENESS_AUDIT, VPLAN,
    README, PRODUCT_METRICS, RESUME_VERIFICATION, CHANGELOG, frontier; V1.9
    refactor plan moved to `docs/exec-plans/inactive/`.
- Reason: owner request to close the three OPEN V1.8 gates and to close
  V1.9 as-is.
- Checks:
  - SpyGlass V-2023.12-SP1 (`runs/v18_sys06_sg2`, `runs/v18_sys07_sg_parent`):
    IP lint/CDC 0 unwaived (waived 105/17 EF1, 115/17 MASH11); parent
    lint/CDC/RDC 0 unwaived (RDC waived 11,330 EF1, 11,490 MASH11).
  - Reference-parent ASIC smoke, 16 seeds per SKU: 32/32 PASS, 128 epochs.
    Original `make v15-asic-smoke`: PASS on both SKUs.
  - Timed GLS, EF1, R0 Pre-layout SDF: Max and Min 8/8 bit-true, 0 UVM
    errors, `other` violations 0 (Max: 623 reset_assertion, 15 scan_shift,
    2 sync_first_stage; Min: 15 scan_shift). SDF annotation 0 errors;
    597,084 conditional `$removal` checks unmatched.
  - `audit_v18_vplan_traceability.py --check`: 0 errors; 13 PROVEN, 29 PASS,
    3 APPROVED_WAIVER, 1 OPEN. `make dv-check` PASS (inventory, testpoints, infrastructure 50/50).
- Limitations: MASH11 timed GLS not run (tool license unavailable at run
  time); MASH11 ssg setup slack is -0.010 ns. Waiver ledgers were prepared
  in this closure and await owner review. SYS-07 is closed on a reference
  parent; the SoC must implement the same contract. No Post-P&R SDF.

## 2026-12-10 23:20 — Software mid-call reset: E_LOST, thermo5_verify, reset injection

- Branch: `dsm_vfinal_release`; tag `thermo5-v1.9-sw-reset-midcall`. RTL
  unchanged (`git diff --stat rtl/` empty).
- Changed:
  - Driver: `THERMO5_E_LOST`; read-only `thermo5_verify()`; `RUN_ACTIVE`
    checks in `commit_request`, `commit_wait` and `stop_request`;
    `commit_wait` reports a vanished pending commit; `thermo5_resync`
    accepts a difference only when the failed write (`fail_write`,
    `fail_offset`, `fail_value`) or the last `CONTROL` attempt (`ctl_run`)
    explains it, and reads `STATUS` last.
  - Example: `thermo5_verify` after every idle `COMMIT` and every drain
    (not after the runtime commit: it would delay the stop past `TLAST`).
  - Mock: reset before or during a chosen access, applied-commit log.
  - Host test: `test_verify`, `test_reset_midcall`, rewritten
    `test_resync`; mutation 9 new mutants (40/40).
  - DPI: one common reset between two driver accesses
    (`T5_EX_RESET_MIDCALL`), in the configuration window or after the last
    source beat of the epoch; `EXAMPLE_RECOVER` arg -1 restores the
    driver's last committed C1; bus-fault cooldown 32 and a forced fault
    on the parked `COMMIT`.
  - `thermo5_sw_dpi.svh`: `t5_sv_midcall_reset`, `t5_sv_source_done`,
    `t5_sv_reset_result`, covergroup `t5_sw_reset_coverage`.
  - `thermo5_sku_axil_sw_driver_test`: `+SW_RESET_MIDCALL`.
  - Runner: `reset_midcall` family (8 seeds per SKU); `bus_fault` 12 seeds.
  - Docs: programming guide §6, §10, §11 and the new §12; REPORT (finding
    10, limitations); TESTPOINTS `V19-SW-20`; RESULTS_SUMMARY; README;
    VPLAN §6; regression README; interview notes; frontier; root `dv-help`.
- Reason: the CSR block has no reset indicator. A reset during `wait_idle`
  or between a shadow write and an idle `COMMIT` went unreported, and the
  reset image was applied (8 of 140 host resets).
- Checks:
  - `make v19-sw-quality`: 39,359 checks; example, portability, strict
    warnings PASS; gcov 100% driver lines (393), 93.14% branches taken;
    valgrind clean; mutation 40/40.
  - Host mid-call reset: 260 resets, 48 harmless, 199 reported before any
    wrong commit (195 `E_LOST`, 4 `E_TIMEOUT`), 13 by the next call, 0
    unreported. Bus-error sweep 260/260 bit-exact.
  - `make v19-sw-regression V19_SW_OUT=runs/v19_sw_reset_final`: 160/160
    (`reset_midcall` 16/16: configuration window 2 harmless, 6 `E_LOST`;
    end of epoch 6 `E_LOST`, 2 next call; `bus_fault` 24/24: 114 lost and
    106 landed faults, 1,844 gaps). Performance identical to the previous
    run.
  - URG merge of 160 runs: `t5_sw_fw_coverage`, `sw_misuse_cg`,
    `sw_restart_fifo_cg`, `t5_sw_bus_fault_coverage`,
    `t5_sw_reset_coverage` 100%.
  - `tools/hw/check_v19_testpoints.py`: 20 testpoints, 0 errors.
  - V1.8 `run_v18_stateful_lifecycle.py --count 2`: 4/4; `make dv-check` PASS.
- Limitations: RTL resets only between driver accesses, with no source
  beat in flight; a reset during a transaction or while data runs is
  host-only. No readback is possible between the runtime commit and the
  stop. Detection while idle needs readbacks; a sticky reset bit in the
  RTL would make it one read.

## 2026-12-10 — Software bus-error robustness: resync, retry policy, HAL fault injection

- Branch: `dsm_vfinal_release`; tag `thermo5-v1.9-sw-bus-robustness`. RTL
  unchanged (`git diff --stat rtl/` empty).
- Changed:
  - Driver: `thermo5_resync()` rebuilds state, `commit_pending` and the
    shadow copy from `STATUS`, `CONTROL`, `TAPS` and the coefficient words
    after `E_BUS`; `commit_request` records the requested bundle and marks a
    failed `COMMIT` write as unsure; new `dev` fields `requested`,
    `commit_unsure`, `resyncs`.
  - Example: each driver step retries `E_BUS` up to `TX_BUS_RETRIES` (4)
    times, after `thermo5_resync`, and only if the step did not take
    effect; `tx_recover` repeats `thermo5_recover` on `E_BUS`;
    `tx_report.bus_errors`.
  - Mock: landed faults (`fault_landed`) and random faults (`fault_rate`,
    `fault_seed`).
  - Host test: `test_resync`, `test_bus_error_policy` (single-fault sweep,
    lost and landed; naive-retry baseline; 2,000 random multi-fault runs;
    `tx_recover` retry). The unit test now links the example.
  - Mutation: 8 new mutants (resync, unsure commit).
  - `sw/thermo5_driver/Makefile`: the unit test links `examples/tx_basic.c`;
    coverage counts shared objects from the unit test and the example.
  - DPI: HAL fault (lost/landed), gap and slow-handshake injection under
    `T5_EX_BUS_FAULTS`, quiet from the `RUN=1` write to the stop write.
  - `thermo5_sw_dpi.svh`: `t5_sv_bus_slow`, `t5_sv_bus_fault` (covergroup
    `t5_sw_bus_fault_coverage`), `t5_sv_bus_result`.
  - `thermo5_sku_axil_sw_driver_test`: `+SW_BUS_FAULT`.
  - Runner: `bus_fault` family (8 seeds per SKU).
  - Docs: programming guide §6, §10 and the new §11; REPORT (finding 9,
    limitations); TESTPOINTS `V19-SW-18/19`; RESULTS_SUMMARY; README; VPLAN
    §6; regression README; interview notes; frontier; root `dv-help` text.
- Reason: a firmware engineer's view of interconnect errors. An error
  response does not say whether the access landed, and repeating the failed
  call broke 16 of 140 single-fault runs.
- Checks:
  - `make v19-sw-quality`: 36,953 checks; example, portability, strict
    warnings PASS; gcov 100% driver lines (313); valgrind clean; mutation
    31/31.
  - `make v19-sw-regression V19_SW_OUT=runs/v19_sw_bus_full`: 136/136
    (`bus_fault` 16/16: 45 lost and 50 landed faults, 569 gaps, all
    absorbed; real-bus SLVERR/DECERR 0). Legal-family performance identical
    to the previous run.
  - URG merge of 136 runs: `t5_sw_fw_coverage`, `sw_misuse_cg`,
    `sw_restart_fifo_cg`, `t5_sw_bus_fault_coverage` 100%.
  - `tools/hw/check_v19_testpoints.py`: 19 testpoints, 0 errors.
  - V1.8 `run_v18_stateful_lifecycle.py --count 2`: 4/4; `make dv-check`
    (inventory, AI-native docs, V1.8 traceability, V1.9 testpoints,
    `make v15-infrastructure`) PASS.
- Limitations: faults are injected in the HAL, not by the RTL or an
  interconnect model; on the RTL the injection pauses between `RUN` and
  stop (oracle-fixed runtime-commit frame), covered by the host sweep only;
  retry exhaustion is tested on the host only.

## 2026-12-10 — Software usability: example application, fault read-out, recovery, portability

- Branch: `dsm_vfinal_release`; tag `thermo5-v1.9-sw-usability`. RTL
  unchanged (`git diff --stat rtl/` empty).
- Added:
  - `sw/thermo5_driver/examples/tx_basic.{h,c}`: application written from
    the programming guide and the public API only.
  - `sw/thermo5_driver/examples/tx_basic_host.c`: host build on the mock.
  - `sw/thermo5_driver/tests/thermo5_mock.{h,c}`: the mock moved out of the
    unit test, plus fault pins and a common reset.
  - `sw/thermo5_driver/tests/cxx_api_check.cpp`.
- Changed:
  - Driver: optional HAL hooks `read_faults` and `common_reset`;
    `thermo5_get_faults` and `thermo5_recover`; new return code
    `THERMO5_E_NOTSUP`; a driver copy of the shadow bank and of the last
    committed bundle; init now always reads the shadow bank; `extern "C"`
    guards.
  - Host test: recovery tests, including a restore bus-fault sweep.
  - Mutation script: 7 new mutants.
  - `sw/thermo5_driver/Makefile`: `example` and `portability` targets;
    `quality` now runs them.
  - DPI scenarios `T5_SC_EXAMPLE` and `T5_SC_EXAMPLE_RECOVER`, the HAL hooks
    and the testbench platform callbacks.
  - `thermo5_sw_dpi.svh`: fault-pin and common-reset exports.
  - `thermo5_sku_axil_sw_driver_test`: `+SW_EXAMPLE` and `+SW_RECOVER`.
  - Runner: `example` and `recover` families.
  - `verification/uvm/sim/Makefile`: compiles the example.
  - Docs: programming guide §1, §2, §6, §7, §8 and the new §10; REPORT;
    TESTPOINTS `V19-SW-15..17`; RESULTS_SUMMARY; README; VPLAN §6;
    regression README; interview notes; frontier.
- Reason: verify the IP from a firmware engineer's point of view. Writing
  the example from the guide alone exposed these gaps:
  - no way to read `core_underflow`;
  - no recovery call;
  - no C++ linkage;
  - unspecified coefficient word order.
- Checks:
  - `make v19-sw-quality`: 32,390 checks; example PASS; portability PASS
    (C99 and C++11 headers, C++ link, `-m32`); strict warnings clean; gcov
    100% driver lines; valgrind clean; mutation 23/23.
  - `make v19-sw-regression V19_SW_OUT=runs/v19_sw_usability_full`:
    120/120.
  - URG merge of 120 runs: V1.9 covergroups 100%.
  - `python3 tools/hw/check_v19_testpoints.py`: 17 testpoints, 0 errors.
  - `run_v18_stateful_lifecycle.py --count 2`: 4/4.
  - `make v15-infrastructure`: 50/50.
  - `make dv-check` and `git diff --check`: see the commit.
- Remaining limitations:
  - The fault pins and the common reset are modeled by the testbench.
  - Portability is checked only for x86-64 and 32-bit x86 with gcc 8.5;
    there is no embedded cross compiler.
  - The `dv-equivalence` software baseline must be regenerated, because the
    families and the pass line changed.

## 2026-12-10 — Make dsm_vfinal_release the default `main`; CI and README entry

- Branch: `dsm_vfinal_release`. RTL, `configs/` and `filelists/` unchanged.
- The old multi-SKU `main` (8d260da) is preserved as branch
  `dsm_multi_sku_main` and tag `archive/main-multi-sku-20261015`; `main`
  is then fast-forwarded to this branch. AGENTS.md, README.md, the
  commit-bug case study, the formal README, the models/DPD READMEs and the
  frontier now name `dsm_multi_sku_main` instead of `main`.
- CI: `thermo5-dv.yml` also runs on pushes to `main` and
  `dsm_vfinal_release`, and the hosted job now runs `make dv-check` with a
  full-history checkout (the infrastructure test reads the migration
  checkpoint commit; the first push failed on the default shallow clone).
  Two repo-hygiene false positives reworded: a status label in
  `tools/rocky-bridge.tasks.json` (renamed to `LICENSE_STATUS`, no
  consumer) and a hyphenated "private key" in the 2026-11-06 branch audit.
- README: new "At a glance" section with the headline evidence, the three
  OPEN gates and entry links.
- Checks: local emulation of the four repo-hygiene checks clean; refmodel
  unit tests 75/75 OK; `make dv-check` PASS in a clean clone;
  `git diff --check` clean.

## 2026-12-10 — Regenerate docs/ai-native maps from the git index

- Branch: `dsm_vfinal_release`. RTL, `configs/` and `filelists/` unchanged.
- Problem: `repository-map.md`, `design-verification-index.md`,
  `commands.md` and `inventory.json` came from an external scan of a
  43,926-file workspace (Vitis BSPs, IP caches, `main`-only trees). On this
  branch 189/237, 108/125, 865/874 and 547/609 of their paths did not
  exist, yet AGENTS.md tells every agent to read them first.
- Added `tools/dv/build_ai_native_docs.py`: reads tracked files only and
  rewrites the blocks between `BEGIN/END GENERATED` markers (layout, HDL
  modules, heuristic tops, SKU table, regression entry points, Make
  targets, CI commands, constraints, role index) plus `inventory.json`.
  Hand-written sections are kept verbatim. `make dv-check` now runs it
  with `--check`.
- Result: 0 missing paths in all four files (118, 55, 19 and 315 paths).
- Checks: `make dv-check` PASS (DV inventory, ai-native maps, traceability
  0 errors, V1.9 testpoints, 50 unit tests).
- Also removed local leftovers (not tracked): the `verification/legacy/`
  bytecode cache, every `__pycache__`, and `sw/thermo5_driver/build`.

## 2026-12-10 — Remove stale top-level ip/, scripts/ and ads/

- Branch: `dsm_vfinal_release`. RTL, `configs/` and `filelists/` unchanged.
- Removed: `ip/README.md` (describes `dsm_ip_axi_top`, which is only on
  `main`), `scripts/README.md` (describes `.cmd` wrappers that exist on no
  branch) and `ads/` (three DPA notes whose MATLAB flow and `ads/scripts/`
  are only on `main`); their `.gitignore`/`.gitattributes` lines and
  `docs/ai-native/repository-map.md` entries. No script, Make target or CI
  step used them.
- Checks: `build_dv_inventory.py --check` up to date;
  `audit_v18_vplan_traceability.py --check` 0 errors;
  `check_v19_testpoints.py` PASS; `make v15-infrastructure` 50/50 OK.
- Limitations: `docs/ai-native/repository-map.md` and `inventory.json`
  still list many `main`-only paths (189 of 237 and 547 of 609 missing on
  this branch); no generator exists for them.

## 2026-12-10 — V1.9 slim: generated outputs, dead hooks, frontier archive

- Branch: `dsm_v1.9_slim` from tag `thermo5-v1.9-dv-refactor` (`5dd1d6f`).
  RTL, `configs/` and `filelists/` unchanged. Tracked files 1,586 to 1,481.
- Removed: 38 `syn/out/` Vivado run directories (105 files) that no
  document, script or manifest names; `.gitignore` has excluded `/syn/out/`
  all along and they were force-added in the 2026-09-24 migration. The
  three directories cited by reports stay.
- Retired: `verification/uvm/sim/run_commit_bug_repro.py` and its job in
  `run_thermo5_dv_package.py` (the job failed on every run: the
  `dsm_ip_axi_top` RTL, filelist and TB are only on `main`); the
  `formal-check-tools` target (probe script only on `main`); two help lines
  naming missing IP coverage scripts. The formal README's wrapper-FPV
  section and the commit-bug case study now point to `main`.
- Moved: frontier history (65 sections, V1.3 to the V1.8 coverage closure)
  verbatim to `docs/exec-plans/completed/execution-frontier-archive-20261210.md`;
  the frontier is 44 lines plus this note. One same-directory link was
  repointed; no other link changed resolution.
- Not changed, by policy: historical evidence documents and data
  (`docs/asic/archive/README.md` keeps reports at their tracked paths, and
  the V1.8 release manifest records its hash); active plans listed by path
  in `docs/evidence/EVIDENCE_MANIFEST.json`.
- Checks: `build_dv_inventory.py --check` up to date;
  `audit_v18_vplan_traceability.py --check` 0 errors;
  `check_v19_testpoints.py` 0 errors; `make v15-infrastructure` 50/50 OK;
  `run_thermo5_dv_package.py --dry-run` DRY_RUN with jobs coverage and
  formal; scan of live scripts for repository paths that do not exist:
  only test fixtures and a historical-revision export remain.
- Limitations: no simulation reran, because no DV source, filelist or RTL
  changed; `run_frozen_sku_coverage_triage_linux.sh` still names a missing
  VDB rebuild script on its fallback path (works when a VDB is given).

## 2026-12-10 — V1.9 DV refactor: Phases C, D, E and Phase 5 signoff

- Branch: `dsm_v1.9_dv_refactor`, commits `eae8001` (C), `8d391d8` (D1),
  `9447794` (D3), `23ea526` (E). RTL, `configs/` and `filelists/` unchanged.
- Phase C: `verification/uvm/formal` moved to `verification/formal`; the old
  path is a link to `../formal`. Python runners use `parents[2]`; the 19 Tcl
  runners search upward for the checkout root, because VC Formal's Tcl does
  not resolve links. Live callers use the new path; `tools/hw` keeps the
  `dv/uvm/formal/...` hash keys. All 66 harness `.sv` files are byte-identical
  renames; the runner edits change paths only.
- Phase D: the 742-line AXI-Lite config test file is split into a base test
  and one file per test class (package include order unchanged); shared
  runner code moved verbatim into `verification/regression/thermo5_regression_lib.py`.
  D2 (merging per-test tasks) not done: the differences are intentional.
  D4 (agent renames) is on hold for an owner decision.
- Phase E: root `dv-*` Make targets; `tools/dv/check_adjusted_coverage.py`
  (Gate 6, strict URG with the approved V1.8 exclusions); the
  fault-detection runner's mutant paths now name `rtl/datapath/...` and an
  unmatched substitution raises `MUTANT_NOT_APPLIED`. Before the fix both
  mutants ran unmutated RTL and SURVIVED at the `13df631` baseline too.
- Checks on `23ea526` against baseline `13df631`:
  - `tools/dv/run_refactor_equivalence.sh runs/v19_refactor_baseline
    runs/v19_refactor_final_23ea526 23ea526`: PASS. Gate 11 RTL freeze;
    Gate 1 inventory, traceability and testpoints; Gate 4/5 78/78 cases with
    native URG text equal in four scopes; Gate 3b 8/8; Gate 6 strict URG
    rc=0, 0 errors, 0 warnings, adjusted text equal in four scopes; Gate 9
    108/108 equal.
  - Gate 8: unified scoreboard mutation PASS; PA sample qualification rc=0;
    fault detection baseline PASS, `late_gain` and `plane_swap` DETECTED.
  - Gate 10: `make v18-gls` (VCS V-2023.12-SP1, zero-delay, local TSMC28
    RVT cell model, frozen V1.7 handoff) on both revisions: EF1 and MASH11
    config/starvation/reset_stream/scan_switch 8/8 PASS; netlist, cell model,
    TB, test and vector hashes equal; VCDs equal apart from `$date`.
  - Gate 7: every harness module cited by the cov100 formal waivers resolves
    under `verification/formal`. VC Formal V-2023.12-SP2 reruns on both
    revisions: frontend tail metadata `properties.txt` byte-identical
    (4 proven, 4 covered, 4 uncoverable); AXI-Lite config coverage
    verdicts equal (5 proven, 2 covered, 4 uncoverable). One cover's witness
    depth varies 2 or 4 between repeated baseline runs (engine race).
    Mailbox-reset and outstanding jobs were compared in Phase C.
- Limitations: the cov100 waiver formal jobs were ad hoc runs without a
  replay entry point, so Gate 7 reruns representative jobs, not all of
  them. Pre-existing, unchanged: refmodel unit test
  `test_centered_mash11_product_oracle_uses_weighted_pa_planes` fails
  (1/74); `make formal-check-tools` and `run_commit_bug_repro.py` name
  files that do not exist; the outstanding FPV is INCONCLUSIVE.

## 2026-12-10 — V1.9 DV refactor: Phase B retire historical runners, run evidence-only tests

- Branch: `dsm_v1.9_dv_refactor`. RTL, `configs/` and `filelists/` unchanged.
- Removed: `verification/legacy/` (29 V1.3/V1.4 launchers, two notes,
  README) and the `dsm-v13` round2/3/4 campaign, audit and evidence Make
  targets with their variables; the Round 15 refactor-equivalence runner
  and TB (V1.8 `TP-DSM-071` is out of scope); the XSim twin of the VCS
  fault-detection runner; `vcs_login_wrapper.sh`; `run_thermo5_phase_probe.sh`.
  Tracked DV paths: 427 to 391.
- Added: `verification/regression/run_supplementary_cases.py` runs the four
  UVM tests that had no runner on both SKUs. Three must pass bit-true; the
  early-restart reproducer must raise exactly one PA scoreboard `[BITTRUE]`
  fatal (raw RUN while DRAINING, partial FIFO). The equivalence gate runs it
  as Gate 3b.
- Changed: focused runners documented in the sim and DPD READMEs; the
  multi-PA backpressure runner name fixed in the directed docs; the
  inventory treats README/RUN_REGRESSION commands and `*.tasks.json` as
  entry points; reference-model role stated (not moved, owner decision).
- Reason: owner decisions of 2026-12-10 in
  `docs/exec-plans/active/v19-dv-refactor-plan.md`.
- Checks: `tools/dv/run_refactor_equivalence.sh runs/v19_refactor_baseline
  runs/v19_refactor_phaseB e04c9d7`: Gate 11 PASS; Gate 4/5 native URG text
  equal in four scopes; Gate 3b 8/8 PASS; Gate 9 108/108 equal. Gate 1
  failed because the inventory was regenerated before the gate script
  gained its new caller; fixed in the next commit and Gate 1 rerun PASS.
- Limitations: the reproducer's `full` FIFO target times out in stimulus
  setup with the current vectors (covered by V1.9 `raw_restart_full`).
  Gates 6, 7, 8 and 10 remain for Phase 5.

## 2026-12-10 — V1.9 DV refactor: Phase 0 inventory/gates and Phase A de-duplication

- Branch: `dsm_v1.9_dv_refactor` from `13df631` (tag `thermo5-v1.9-sw-driver`).
  RTL, `configs/` and `filelists/` unchanged.
- Added: `tools/dv/build_dv_inventory.py`, `tools/dv/compare_sw_runs.py`,
  `tools/dv/run_refactor_equivalence.sh`,
  `verification/inventory/DV_FILE_INVENTORY.csv`,
  `verification/inventory/DV_TEST_INVENTORY.csv`,
  `docs/exec-plans/active/v19-dv-refactor-plan.md`.
- Changed: `compare_product_runs.py` takes `--map-key`; the migration map
  gains a `v19_dv_refactor` section.
- Removed (Phase A): eight `verification/uvm/sim/{run,merge}_v18_*`
  compatibility links and the eleven `verification/directed/scripts/*.ps1`
  forwarding shims plus README. `AGENTS.md`, `CONTRIBUTING.md`, the V1.8
  test-case inventory and the regression README now name the canonical
  runners. Tracked DV paths: 447 to 427.
- Reason: improve DV readability without losing tests, checkers or coverage.
- Checks:
  - Baseline at `13df631`: `run_v18_product_refresh.py` 78/78 PASS, URG rc=0
    in four scopes; `run_v19_sw_driver.py` 108/108 PASS; traceability audit
    0 errors; `check_v19_testpoints.py` 0 errors; `make v15-infrastructure` 50/50.
  - `tools/dv/run_refactor_equivalence.sh runs/v19_refactor_baseline
    runs/v19_refactor_phaseA 2f8150f`: Gate 11 RTL freeze PASS, Gate 1
    structure PASS, Gate 4/5 native URG text equal in all four scopes,
    Gate 9 software 108/108 equal per case (after the comparator fix below).
  - The first software comparison flagged all 108 cases because `command`
    and `log_sha256` embed the output directory. The comparator now removes
    the output root and compares UVM severity counts and SKU_* lines. A
    single tampered SKU_PASS timestamp is detected as exactly one mismatch.
- Limitations: the pre-existing refmodel unit-test failure
  `test_centered_mash11_product_oracle_uses_weighted_pa_planes` (1/74) is
  present at the baseline and untouched. Windows XSim directed checks were
  not run (Linux host). Gates 6, 7, 8 and 10 are deferred to Phase 5.

## 2026-12-09 — V1.9 follow-up: restart FIFO, root cause, random firmware, quality, timing

- Branch: `dsm_v1.9_sw_driver_dv`; tag `thermo5-v1.9-sw-driver`. RTL
  unchanged (`git diff --stat rtl/` empty).
- Added: `sw/thermo5_driver/thermo5_fw_random.{h,c}` (constrained-random
  firmware and reference model); `sw/thermo5_driver/tests/mutate.py`;
  `tools/hw/check_v19_testpoints.py`;
  `docs/verification/v19-sw/INTERVIEW_NOTES.md`.
- Changed:
  - Driver: `last_polls` counter.
  - Host test: ERROR/DONE independence, bus-fault sweep, defensive paths,
    random firmware.
  - `sw/thermo5_driver/Makefile`: `strict`, `coverage`, `memcheck`,
    `mutation` and `quality` targets.
  - DPI scenarios: random firmware, perf probes, raw restart at a target
    FIFO level.
  - `thermo5_sw_dpi.svh`: firmware covergroup, time/perf exports, FIFO
    preparation hooks.
  - `thermo5_source_sequence.svh`: `first_beat` and gap-window start. The
    defaults keep V1.8 behavior.
  - SW tests: gap plusargs, `+SW_RANDOM_FW`, `+SW_RECORD_UNDERFLOW`,
    `raw_restart_{empty,partial,full}`, `sw_restart_fifo_cg`.
  - Runner: `random_fw` and `restart_gap` families, performance summary.
  - Root `Makefile`: `v19-sw-quality`.
  - Docs: programming guide §7–§9, REPORT, TESTPOINTS (`V19-SW-01..14`),
    RESULTS_SUMMARY, README, VPLAN §6, regression README, release README,
    frontier.
- Reason: complete the six V1.9 follow-up steps:
  1. restart with a non-empty FIFO;
  2. underflow root cause;
  3. randomized firmware;
  4. software quality metrics;
  5. performance;
  6. testpoint check and wrap-up.
- Root cause corrected: the sticky `core_underflow` previously attributed to
  STOP before `RUN_ACTIVE` comes from source gaps right after a drained
  restart (2-beat prefill, source rate equals core rate). It also occurs
  with legal software. This is now an integration rule (guide §8).
- Checks:
  - `make v19-sw-quality`: 32,254 checks; gcov 100% driver lines; valgrind
    0 errors; strict warnings clean; mutation 16/16.
  - `make v19-sw-regression V19_SW_OUT=runs/v19_sw_driver_s6`: 108/108.
  - URG merge: `t5_sw_fw_coverage`, `sw_misuse_cg` and `sw_restart_fifo_cg`
    100%.
  - `python3 tools/hw/check_v19_testpoints.py`: 14 testpoints, 0 errors.
    A negative run with injected failures reports 6 errors.
  - `run_v18_stateful_lifecycle.py --count 2`: 4/4.
  - `make v15-infrastructure`: 50/50.
  - `git diff --check`: clean.
- Remaining limitations:
  - `gcc -fanalyzer`, sanitizers, cppcheck and clang-tidy are unavailable on
    this host.
  - gcov covers the host test only.
  - Performance numbers hold only for the stated traffic.
  - The minimum gap-free window after a restart is not bounded.
  - DPI-C only, with no CPU model or board.

## 2026-12-09 — V1.9 C reference driver and software-misuse verification

- Branch: `dsm_v1.9_sw_driver_dv`. RTL unchanged (`git diff --stat rtl/` empty).
- Added: `sw/thermo5_driver/` (driver, HAL, host unit test, DPI-C
  scenarios); `verification/uvm/env/thermo5/sw/thermo5_sw_dpi.svh`;
  `verification/uvm/tests/thermo5/sw/` (`thermo5_sku_axil_sw_driver_test`,
  `thermo5_sku_axil_sw_misuse_test`); `verification/regression/run_v19_sw_driver.py`;
  `docs/sw/THERMO5_PROGRAMMING_GUIDE.md`; `docs/verification/v19-sw/`.
- Changed: `thermo5_sku_uvm_pkg.sv` (V1.9 includes under
  `+define+THERMO5_SW_DRIVER`); `verification/uvm/sim/Makefile`
  (`THERMO5_SW_DRIVER=1` adds the define and C sources); the register
  predictor (explicit, default-off out-of-contract window that excludes only
  `STATUS[4:3]` and counts the excluded reads); root `Makefile`
  (`v19-sw-unit`, `v19-sw-regression`); README, VPLAN, regression README,
  release README and execution frontier.
- Reason: verify the IP from the software side, and characterize contract
  violations that the RTL does not prevent.
- Checks: `make v19-sw-unit` (78/78; a guard mutation is caught);
  `make v19-sw-regression V19_SW_OUT=runs/v19_sw_driver_final` (70/70: legal
  20 seeds × 2 SKUs, misuse 5 kinds × 3 seeds × 2 SKUs; `sw_misuse_cg`
  all bins hit); negative control (a wrong C1 is caught by the unified
  scoreboard); `run_v18_stateful_lifecycle.py --count 2` (4/4);
  `make v15-infrastructure` (50/50); `git diff --check` clean.
- Findings: the RTL accepts RUN while DRAINING. After STOP before RUN_ACTIVE,
  STATUS returns to idle within 2 polls, but without a reset the next RUN
  sets sticky `core_underflow` (6/6). After RUN during DRAINING with an open
  packet and PA held, the device stays active and `core_underflow` sets
  (6/6). A common reset recovers both cases bit-true. (Corrected by the
  follow-up entry above: the no-reset underflow came from testbench source
  gaps after the restart, not from the RUN toggle.)
- Remaining limitations: DPI-C simulation only (no CPU model or board);
  testbench hooks synchronize firmware with stimulus; no root cause is
  claimed for the sticky underflow; the V1.8 traceability audit is not
  extended to V1.9.

## 2026-12-09 — Consolidate V1.8 branches

- Changed files: `README.md`, `asic/release/README.md`,
  `docs/exec-plans/active/execution-frontier.md`, `docs/UPDATE_LOG.md`.
- Reason: V1.8 now has a single signoff branch, `dsm_v1.8_dv_consolidation`.
  `refactor/thermo5-v1.8_dv_consolidation` descended linearly from
  `dsm_v1.8_asic_gls_final_release`, so the consolidation is a fast-forward
  with no content change. Both old branch tips stay reachable through the
  tags `thermo5-v1.8-dv-final` (7e8f538) and
  `thermo5-v1.8-dv-consolidation` (fe691f3). Evidence manifests that name
  the old branches are unchanged, because they are provenance records.
- Checks: `git diff --stat rtl/` empty; `git diff --check` clean.
- Remaining limitations: external links to the removed branch names now
  need the tags or the new branch instead.

## 2026-12-09 — Branch management and documentation refresh

- Changed files: `README.md`, `asic/release/README.md`,
  `docs/exec-plans/active/execution-frontier.md`, `docs/UPDATE_LOG.md`.
- Reason: committed the pending V1.8 VPLAN traceability audit, added the
  latest V1.8 DV status to the README, and corrected the GitHub branch
  table. The table listed six branches; GitHub now holds ten.
- Branch state: `refactor/thermo5-v1.8_dv_consolidation` is the latest
  branch and descends linearly from `dsm_v1.8_asic_gls_final_release`.
  `main` stays at the original multi-SKU tree. The new tag
  `thermo5-v1.8-dv-consolidation` marks the latest branch head. No
  published branches were removed. Local backup and round branches were
  saved to a Git bundle outside the repository and then pruned locally.
- Checks: `python3 tools/hw/audit_v18_vplan_traceability.py --check`
  (0 errors); `make v15-infrastructure` (2 + 48 = 50 tests OK);
  `git diff --check` clean; `git diff --stat rtl/` empty.
- Remaining limitations: no RTL, simulation or EDA flow was rerun for this
  documentation change. SpyGlass Lint/CDC disposition, SoC common-reset
  and RDC, and Timed SDF GLS remain open.

## 2026-12-08 10:15 SGT — Thermo5 V1.8 Verification Plan & Requirement Traceability Audit

- Rebuilt V1.8 product and verification specs (`docs/SPEC.md`, `docs/verification/thermo5-tx-system-verification-spec.md`, `docs/VPLAN.md`) for official SKUs **EF1** (`DSM_ARCH=1`) and **Pipelined MASH11** (`DSM_ARCH=3`), excluding experimental EF2, legacy BP-EFDSM2/x4, 4-tap DPD, and FPGA-only flows.
- Created machine-auditable V1.8 traceability package under `docs/verification/v18-audit/` (`DETAILED_TESTPOINT_MATRIX.csv` with 46 deduplicated Block/Subsystem/IP-System testpoints, `REQUIREMENT_TRACEABILITY_MATRIX.csv` with 12 REQs & 36 FEATs, `THREE_WAY_PLAN_MAPPING.csv` reconciling all 108 historical Excel points ↔ 46 detailed ↔ 41 product VPs, `TEST_CASE_INVENTORY.csv`, `COMPLETENESS_AUDIT.md`, and `COMPLETENESS_AUDIT.json`).
- Added programmatic validator `tools/hw/audit_v18_vplan_traceability.py` (`0` errors, `46/46` 100.0% checker-linked, `13 PROVEN`, `27 PASS`, `3 APPROVED_WAIVER`, `3 OPEN`; `14/108` historical items `N/A`).
- Refreshed `docs/evidence/PRODUCT_METRICS.{md,json}`, `docs/evidence/RESUME_VERIFICATION.md`, `verification/regression/README.md`, and `docs/exec-plans/active/execution-frontier.md` with Raw (`400/420` 95.24% func, `192/210` 91.43% cross) and Approved Adjusted (`100.00%` across all 4 configs) coverage and retained obligations (`F012/F038`, `F005–F010/F024–F029`).
- Verified `tools/hw/audit_v18_vplan_traceability.py --check`, `make v15-infrastructure`, and `git diff --stat rtl/` empty.

## 2026-12-08 09:17 SGT — Thermo5 V1.8 100% Approved Coverage Signoff

- Approved Plan A scoped waivers per Project Owner signoff (`2026-12-08 09:12 SGT`): promoted all `10,829` code bins (`10,780` formal/static + `49` O1–O6, `0` `OPEN`) in `CODE_BIN_CLOSURE.csv.gz` and all `38` functional/cross bins (`F001–F038`) in `FUNCTIONAL_BIN_CLOSURE_LEDGER.csv`.
- Extended `tools/hw/generate_v18_candidate_el.py` (`--approved`) to emit 4 officially approved `.el` files (`docs/evidence/v18-cov100-closure/approved_el/*_approved.el`, code + covergroup) and verified all 4 configurations with `urg -full64 -excl_strict` (`rc=0`, `0` warnings, `0` errors, **100.00%** Line/Cond/Branch/Toggle/FSM/Group).
- Retained obligations explicitly recorded: SoC parent `common-reset` integration check (`F012`/`F038`) and SW `RUN_ACTIVE`-before-`STOP` / `idle`-before-`RUN` contract (`F005–F010`, `F024–F029`, BMC depth-555 zero-CEX formal boundary).
- Verified `make v15-infrastructure` (`50/50` tests PASS) and `git diff --stat rtl/` empty.
- [V1.8 Closure Report](evidence/v18-cov100-closure/REPORT.md)

## 2026-12-08 09:15 SGT — Thermo5 V1.8 Approved 100% Code & Functional Coverage Closure

- Applied Project Owner signoff (Plan A) across `docs/evidence/v18-cov100-closure/CODE_BIN_CLOSURE.csv.gz` (`10,829 APPROVED`, `11 HIT`, `0 OPEN`) and `FUNCTIONAL_BIN_CLOSURE_LEDGER.csv` (`38 APPROVED_SCOPED_WAIVER`, `F001–F038`), with Golden RTL (`rtl/`) untouched.
- Extended `tools/hw/generate_v18_candidate_el.py` (`--approved`) to emit 4 officially approved `.el` files (`docs/evidence/v18-cov100-closure/approved_el/{ef1,mash11}_{parallel,axi_lite}_approved.el`) covering both code and covergroup/cross exclusions.
- Verified all 4 approved `.el` files with `urg -full64 -excl_strict` (`rc=0`, `0` warnings, `0` errors, `0` dropped covered bins): **100.00% Line, Cond, Branch, Toggle, FSM, and Group** across all 4 configurations.
- Recorded retained obligations: SoC parent common-reset integration signoff (`F012`/`F038`) and SW `RUN_ACTIVE`-before-`STOP` / `idle`-before-`RUN` driver contract (`F005–F010`, `F024–F029`).
- Updated `CODE_COVERAGE.json`, `EVIDENCE.json`, `REPORT.md`, `execution-frontier.md`; ran `make v15-infrastructure` (50/50 PASS) and verified `git diff --stat rtl/` is empty.
- [V1.8 Closure Report](evidence/v18-cov100-closure/REPORT.md)

## 2026-12-08 00:31 SGT — Thermo5 V1.8 Code & Functional Coverage Closure

- Closed 451 of 500 `OPEN` code bins (leaving **49 `OPEN`**: 2 `ef1/axi_lite`, 2 `mash11/axi_lite`, 22 `ef1/parallel`, 23 `mash11/parallel`; `10,780` `READY_FOR_REVIEW`, `11` newly `HIT`) via targeted VCS/UVM scenarios (`verification/regression/run_v18_cov100_targets.py`, `vcs6_par_b27_28`, merged into `merged_v4`) and VC Formal proofs (`parallel_lp_{1,3}_v2`, `mash11_internal3`, `one_tap_v2`, `axil_cfg_r17_v2`, `cdc_default`, `tail_meta_{1,3}`, `lifecycle_{1,3}_v5` 14/14 proven, `cubic_miter_v3` 20/20 proven).
- Generated 4 unapproved candidate `.el` files (`tools/hw/generate_v18_candidate_el.py`) and validated all 4 with `urg -full64 -excl_strict` (`rc=0`, `0` warnings, `0` dropped covered bins). Official `approved = 0` / `approved_adjusted = null` pending user review.
- Updated `FUNCTIONAL_BIN_CLOSURE_LEDGER.csv`: `26/38` `READY_FOR_INDEPENDENT_REVIEW` (including `F012`/`F038` scoped under the product `common-reset` contract with parent integration signoff obligation); `12/38` Live Restart (`F005–F010`, `F024–F029`) remain `RESTART_OCCUPANCY_PROOF_OPEN` (`restart_fifo_sync` 3/3 and `a_h_axil_fsm_inv` proven; `a_idle_has_stopped_ingress` inconclusive at depth 555).
- Ran `make v15-infrastructure` (50/50 tests PASS) and verified `git diff --stat rtl/` is empty.
- [V1.8 Closure Report](evidence/v18-cov100-closure/REPORT.md)

## 2026-12-07 22:56 SGT — Thermo5 V1.8 Restart STATUS freshness

- Added the STOP-to-STATUS epoch observer and interval assertions.
  Both SKUs obtained an unbounded proof of current-STOP STATUS
  freshness, RUN-request hold and a conditional quiescent-storage
  induction step.
- Replayed tagged drain, idle hold and actual RUN acceptance in eight
  fresh VCS cases. All matched the four-plane oracle with zero UVM
  errors or fatals.
- Actual FIFO/gearbox emptiness at idle and the unconditional
  idle-to-RUN storage guarantee remain open.
- Ran 50 infrastructure unit tests and checked the Python runner
  syntax and the frozen RTL, model, configuration and ASIC paths.
- [Restart proof evidence](evidence/v18-restart-epoch/REPORT.md)

## 2026-12-07 18:35 SGT — Thermo5 V1.8 100% coverage attempt

- Added signed frame-gain scenarios, source-bound code qualifications
  and the Restart clock-domain bridge proofs.
- Passed 48 signed-gain cases, added 144 native Toggle hits and
  qualified 1,132 additional code bins for independent review.
- Restart covers reached in both SKUs. The unbounded endpoint and
  parent common reset remain open with zero approved exclusions.
- [Closure attempt and evidence](evidence/v18-last-mile/REPORT.md)

## 2026-12-07 17:46 SGT — Thermo5 V1.8 targeted coverage closure

- Ran rail-biased DPD, interpolator scheduling, directed inter-packet
  gap and MASH11 FIFO reset scenarios. Native URG identified 2,508
  new code hits and full instrumented FSM coverage in all four scopes.
- Proved the AXI-Lite decoder and Mailbox guard properties and mapped
  fixed Parallel DPD pins to their exact Toggle bins. Exclusions
  remain pending review and raw denominators retain their scope.
- Recompiled and replayed the 78-case compatibility regression.
  Retained the deliberate source starvation diagnostics separately.
  Functional/Cross hits and the Restart/parent proof gates remain open.
- [Targeted coverage report](evidence/v18-targeted-closure/REPORT.md)

## 2026-12-07 11:43 SGT — Thermo5 V1.8 Restart and parent reset review

- Added Restart and FIFO FPV binds, the conservative feedback cut
  generator, the independent ASIC reset boundary checks and a UVM
  option that requires real FIFO nonempty state at STOP.
- Replayed both concrete depth-108 witnesses, rechecked 12 existing
  targeted cases and ran dual-SKU ASIC smoke, infrastructure tests
  and final GLS input integrity checks.
- Indexed proof logs, bin dispositions and waiver recommendations.
  The dual-SKU endpoint, parent replay and signed approval remain
  open. Raw coverage and its denominators retain their audited values.
- [Formal coverage evidence](evidence/v18-final-formal/FINAL_DUAL_SKU_COVERAGE_REPORT.md)

## 2026-12-07 10:13 SGT — Thermo5 V1.8 functional-bin review

- Added native URG merge and exact bin disposition tooling under
  verification/regression. Refreshed product coverage across the four
  elaborations and kept raw denominators.
- Added accepted MASH11 codebook FPV, Mailbox reset-edge FPV/VCS replay
  and the focused Restart occupancy property. Product RTL and UVM
  coverage sampling remain on their original source identities.
- Rechecked 540 waiver records against native evidence. Actual approvals
  remain zero. Restart and the SoC parent reset contract remain open.
- Audited 1,412 legal RTL logs with zero unexpected diagnostics and
  independently checked 76 accepted negative cases. Infrastructure,
  GLS input integrity and run manifests are indexed in the review.
- [Functional coverage review](evidence/V18_FUNCTIONAL_COVERAGE_CLOSURE.md)

## 2026-12-07 09:38 SGT — Thermo5 V1.8 DV consolidation

- Grouped UVM components, sequences, assertions and tests by role. Archived
  V1.3/V1.4 runners, indexed the active product flow and kept all 53 factory
  test classes. Shared lifecycle, DPD, FIFO and reset operations across
  their scenario families.
- Updated verification navigation, source migration map, test inventory,
  native coverage comparison and case manifests.
- Ran 78/78 original cases with equal raw URG reports across four
  elaborations. Ran 936/936 new legal cases and 64/64 expected underflow
  controls. Scoped simulation, checker, Formal and zero-delay GLS replays
  are indexed in the consolidation report.
- Preserved the published ASIC/DV tags and evidence. Remaining limitations
  include unapproved waivers, parent reset integration and the unbounded
  Drained Restart endpoint.
- [Consolidation report](verification/THERMO5_V18_DV_CONSOLIDATION.md)

## 2026-12-07 01:34 SGT — Thermo5 V1.8 final DV evidence closure

- Reviewed all 540 waiver candidates against exact bins, sources and scope.
  Recorded 536 ready for review, two needing additional evidence and two
  rejected after native FSM reset scoring. Approved exclusions are zero.
- Passed 60/60 new directed DPD cases per SKU. The arithmetic cross is
  60/60 and COMMIT × Boundary × Stall is 2/2. Added 3,425 exact raw
  AXI-Lite Toggle hits per SKU.
- Proved additional Restart pointer lemmas and covered real nonempty
  FIFO drain through public STATUS and accepted RUN in both models.
  The broader compositions remain inconclusive. Indexed the parent
  reset scope and inherited independent-reset counterexample.
- Passed the ASIC RTL smoke on both SKUs, infrastructure tests and
  frozen GLS input audit. Updated Product Metrics, Coverage Matrix,
  Traceability, Formal Properties, Waiver Review and résumé evidence.
  Product RTL and ASIC qualification artifacts retain the frozen baseline.
- [Final portfolio evidence and open items](evidence/V18_FINAL_DV_CLOSURE.md)

## 2026-12-07 01:12 SGT — Thermo5 V1.8 DV Portfolio Candidate

- Added a mixed software lifecycle virtual sequence, scoped legal and negative
  targets, parent-contract mailbox proof and replay, restart composition,
  MASH11 alignment proof and staged Parallel DPD reachability proof.
- Accepted 24/24 new stateful seeds, 5/5 targeted positives and 1/1 expected
  negative for each SKU. The combined raw URG population gained 600
  Toggle hits per AXI-Lite SKU.
- Reconciled current product metrics, résumé evidence and requirements
  traceability. Added the instance-level code ledger and independent
  waiver review records. Approved exclusions remain zero.
- Checked the infrastructure suite and the frozen GLS input selection.
  Product RTL, configurations, filelists and ASIC GLS artifacts retain
  their baseline identity. The unbounded restart and parent CDC/RDC
  proofs remain open.
- [DV Portfolio Candidate](evidence/V18_DV_PORTFOLIO_CANDIDATE.md)

## 2026-12-07 00:47 SGT — Thermo5 V1.8 completed Gate 3 campaign

- Validated 200 completed VCS seed records against the original case
  plan and simulator log SHA-256 values. Each SKU passed 10 smoke,
  50 standard random, 10 stress random and 30 software lifecycle cases.
- Each SKU accepted 1,546,240 input beats and compared 692,715,520
  output bits in the packet tiers. Both SKUs had zero bit-true
  mismatches, unexpected assertions and pending expected transactions
  in those tiers.
- Updated the evidence manifest, product metrics and release report.
  Formal restart, the shared-reset mailbox invariant and unapproved
  raw coverage gaps remain open.
- [Completed seed campaign](evidence/V18_FINAL_DV.md#gate-3-randomized-campaign)

## 2026-12-06 22:32 SGT — Thermo5 V1.8 final DV checkpoint

- Added independent-reset mailbox Formal analysis and a VCS replay,
  drained-STATUS restart Formal and simulation checks, both parallel
  full-FIFO reset phases, the AXI-Lite UVM register model, and the PA
  sample-boundary bit-flip qualification.
- Accepted all 39 current regression cases per SKU and all 14 directed
  arithmetic replays. Parallel Reset × FIFO occupancy × phase closed
  at 6/6 raw for both SKUs. The 64 MASH11 encoder assertions proved again.
- Captured the Gate 3 restartable seed checkpoint and the four raw URG
  populations. Code bins, the common-reset mailbox invariant, and the
  unbounded drained-restart proof remain open. Approved waivers are zero.
- Ran 48 infrastructure tests and the selected Post-DFT GLS input audit.
  Published metrics and release navigation link to the scoped DV results.
- [Final DV checkpoint and reproduction](evidence/V18_FINAL_DV.md)

## 2026-12-06 20:18 SGT — Thermo5 V1.8 lifecycle coverage publication

- Expanded the legal product suite to 37/37 accepted executions and 32
  checked testpoints per SKU. Added request/ACK reset cases, full/partial/
  empty FIFO under PA stall, STOP before traffic and STOP+COMMIT drain.
- Closed three complete lifecycle crosses in the native URG reports.
  Preserved raw denominators and classified residual restart, mailbox
  and legacy MASH encoder bins. Applied no coverage waivers.
- Reran 50 infrastructure checks and the selected Post-DFT GLS input
  audit. Product RTL, SKU configuration and filelist bytes match
  `c4033e0`. The academic freeze and DFT status remain in effect.
- [Coverage results and bin dispositions](evidence/V18_COVERAGE_FOLLOWUP.md)

## 2026-12-06 19:56 SGT — Thermo5 verification closure follow-up

- Isolated the parallel malformed-frame stimulus and preserved the combined
  diagnostic. Recompiled all four SKU/mode populations and passed 30/30
  executions and 25/25 mapped scenarios per SKU.
- Added five lifecycle crosses, reset-pending and PA-stall variants, and
  real RUN+COMMIT and restarted config epoch coverage. Raw bins remain
  open and zero new waivers are applied.
- Qualified five requested checker fault classes in both SV scoreboard
  builds. Replayed four fixed/mutant controls for two historical Commit
  defects with VCD exports. Proved the MASH11 adapter capacity using
  two previously proven same-source lemmas. Infrastructure passed 50/50.
- [Closure audit and reproduction](evidence/V18_VERIFICATION_CLOSURE.md)

## 2026-12-06 15:00 SGT — Thermo5 V1.8 benchmark and completeness audit

- Added a matched current-SKU QAM benchmark and raw per-seed results,
  covering EVM, SNDR, BER, ideal adjacent leakage and EF1 STEP sensitivity.
  Rechecked the Round 7 stimulus profile with the current receiver and
  preserved the archived results at their original scope.
- Added timestamp and gap checks to the ASIC RTL smoke testbench.
  The two 1,232-word QAM cases passed with 246.286 ns and 264.571 ns
  first-word latency. Both sustained one payload word per core clock.
- Added a requirements/testpoint/checker matrix and cross-checked
  independent URG bins, case/seed records, explicit scoreboard totals,
  scoped formal and historical ECO examples. The malformed-frame
  coverage and product signoff gaps remain open.
- Ran the receiver unit tests (8/8), infrastructure (50/50) and the
  full dual-SKU ASIC smoke. Product RTL and filelists match the baseline.
  [Benchmark and completeness report](evidence/V18_SPECIAL_A_B.md)

## 2026-12-06 13:20 SGT — Thermo5 V1.8 Product Evidence Refresh

- Bound EF1 and Pipelined MASH11 to the unchanged `c4033e0` RTL, SKU
  configurations and exact pre-layout candidates. Reconciled the
  README, SPEC, Digital/RF interface, inherited ASIC summaries and coverage
  references through `docs/evidence/PRODUCT_METRICS.md`. Corrected the
  valid Pipelined MASH11 code domain and its legacy accumulator attribution.
- Added the independent VCS/URG runner, portable SpyGlass entry, open-bin
  export, MASH11 protocol and encoder proofs, and independent case and
  coverage manifests. Restored and verified the EF2 Round 23 approval
  and artifact lineage without promoting EF2 to a product SKU.
- Ran four independent current RTL compilations. Each SKU accepted 22
  of 23 VCS/UVM cases. The parallel malformed-frame case has an extra
  interpolator assertion. Both AXI-Lite negative cases met the acceptance
  checks. The raw coverage and mandatory cross matrices remain open.
- Ran dual-SKU ASIC RTL smoke, 50 infrastructure tests, three SpyGlass
  goals per SKU, scoped VC Formal and selected-netlist input checks.
  RDC, the MASH credit-capacity proof, full product formal, timing GLS,
  direct final LEC, final power and physical results remain open.
- [Audit and reproduction](evidence/PRODUCT_EVIDENCE_AUDIT.md)
  [Claim ledger](evidence/METRIC_RECONCILIATION.csv)

## 2026-12-06 11:37 SGT — Thermo5 GitHub branch consolidation

- Backed up the 19 remote branch tips and remote tags alongside local
  refs in a Git bundle. Verified the bundle checksum and restored all
  19 branch tips into an empty test repository.
- Fast-forwarded V1.2 to the Round 12b review. Published four archive
  tags and seven version milestone tags. Removed the confirmed review,
  duplicate, six UVM work, and four archived remote branch refs.
- Verified that the six retained branches and archive tags preserve
  reachability of every original remote branch tip. Updated the ASIC
  release index and execution frontier. The V1.8 academic freeze remains
  618b763. This was a ref and documentation change.

## 2026-12-06 11:12 SGT — Thermo5 V1.8 publication preparation

- Recorded the directory migration and the R0 audit as separate commits.
  Updated the release index with the V1.8 branch and academic freeze tag
  and removed historical host-specific checkout and license details from
  the publication documentation.
- Ran make v15-infrastructure (49/49) and verified both selected
  Post-DFT inputs with make v18-gls-inputs. Rechecked the frozen archive
  checksum. R0 timing and signoff limitations are unchanged.

## 2026-12-06 11:01 SGT — Thermo5 GitHub publication review

- Updated the README and ASIC release index with R0 scope, live GitHub
  branch tips and the local release and working-tree status.
- Checked 18 GitHub branch tips, local ancestry, and selected divergent
  RTL and verification paths. The published V1.5 aliases resolve to
  a457be10 and the default main resolves to 8d260dac.
- The local V1.8 freeze, directory migration and R0 are awaiting
  publication. CDC/RDC branch differences remain R1 review inputs.

## 2026-12-05 23:20 SGT — Thermo5 R0 baseline and signoff audit

- Added FRONTEND_SIGNOFF_MATRIX.md, OPEN_ISSUES_REGISTER.csv and
  BASELINE_ARTIFACT_MANIFEST.json under `asic/release/`. Annotated the
  release and timing report indexes. Product RTL, SDC and frozen release
  artifacts retain their original content.
- Rechecked 604 inherited references, 23 handoff files, both final
  netlist hashes and the licensed model. Reviewed twelve archived STA
  mode/corner reports and the scope of LEC, ATPG, VCS and PrimePower.
  Ran PrimeTime export on both final candidates at representative slow
  and fast corners. All four exports completed with populated cell
  delays, interconnect and setup/hold records.
- Recorded 15 open issues. Direct final LEC, final Lint/CDC/RDC,
  functional FIFO electrical closure, timing annotation/GLS and final
  power remain open. The generated SDF files describe pre-layout timing.
  Local audit evidence is under `runs/v18_r0_baseline.1TnnZu/`.

## 2026-12-05 22:54 SGT — Thermo5 ASIC directory migration

- Moved DC, PrimeTime and Formality sources to `asic/synthesis/`,
  `asic/sta/` and `asic/lec/`. Moved the GLS scripts, testbench and UVM
  scenarios into `asic/gls/` and added SKU and report indexes.
- Moved the V1.8 manifest, summaries and issue register into `asic/release/`.
  Retained legacy path aliases for existing commands and evidence references.
  The frozen tag and release archive identify commit `618b763`.
- Checked 21 path mappings, ran both VCS zero-delay GLS regressions
  (4/4 each, zero mismatches, frozen result counters matched),
  `make v18-baseline-audit` (604 inherited references and 23 handoff
  files matched), and `make v15-infrastructure` (49/49).
  Rebuilt the frozen package with the relocated entry and verified
  1,360 internal checksums. Evidence is local under `runs/v18_layout.LzaxEv/`.
- P&R, STA and LEC were not rerun during the path migration. Max/Min
  timing GLS remains open pending matched SDF.

## 2026-12-05 22:28 SGT — Thermo5 V1.8 ASIC Academic/Portfolio freeze

- Added `asic/gls/`, `verification/uvm/gls/` and the root V1.8 Make
  targets to audit and exercise both selected Post-DFT netlists. The
  starvation check now verifies the emitted prefix and immediate mute
  instead of waiting for the rest of the queued RF payload.
- Updated README, architecture and verification navigation, ASIC reports,
  release manifest and execution frontier. Indexed historical evidence
  in `docs/asic/archive/` and removed four empty tool command/log files
  and two stale PID records from the tracked tree. The infrastructure
  target now creates its run directory when invoked from a fresh extract.
- Ran the baseline hash audit (604 reference records and 23 package
  payload files, zero missing/mismatched), VCS zero-delay GLS (4/4 per
  SKU, zero mismatches), `make v18-gls-inputs`, Python compile checks,
  `make v15-infrastructure` (49/49), and Git and package verification.
- Froze Round 1 EF1 and sized MASH11 under `thermo5-v1.8-academic`.
  Matched SDF is unavailable. Post-DFT power and measured Fmax remain
  open, along with DFT DRC, FIFO electrical violations, the ATPG target,
  parent CDC/RDC, pipelined MASH11 verification and physical closure.

## 2026-12-05 19:03 SGT — Thermo5 V1.7 DFT Lite final review

- Updated the DFT scripts, ASIC input resolver, root Make target and README
  entries to reproduce the sizing and frozen-pattern checks and select the
  hash-verified Post-DFT input set for V1.8.
- Added the DFT Lite final report, V1.8 candidate handoff, and Round 2
  release manifest. Refreshed the execution frontier and packaged both
  netlists, mode SDCs and serial patterns with SHA-256 checks.
- Verified the baseline manifests and checked eight VCS zero-delay patterns
  per selected SKU with zero mismatches. Refreshed MASH11 Formality, six
  PrimeTime runs, DFT DRC and area. Compared frozen-pattern TestMAX results
  on the original and sized MASH11 implementations. Passed both
  infrastructure test suites. Windows Vivado OOC could not start on this
  host because PowerShell was unavailable.
- Selected the sized MASH11 netlist for candidate investigation. Native
  clock-as-data warnings, functional electrical constraints, the original 99%
  coverage target, and inherited CDC/RDC and
  physical checks keep the formal DFT Lite release open.

## 2026-12-05 17:20 SGT — Thermo5 V1.7 lightweight DFT qualification

- Added the dual-SKU insertion and verification drivers under `asic/dft/`.
  Promoted V1.6.1 products were hash-verified before scan insertion.
- Added the dual-SKU DFT/ATPG report and release manifest, a README
  entry, and updated the execution frontier. The manifest binds the
  delivered netlists, SDCs, protocols, and patterns to the measured runs.
- Checked pre/post DFT DRC, ICG bypass routing and all 80 chains.
  Functional Formality passed for both SKUs and 12 PrimeTime reports
  were generated. TestMAX measured 96.47% and 97.25% stuck-at coverage.
- Open findings include raw DRC clock-as-data rules, sub-target coverage,
  independent serial VCS mismatches, MASH11 functional setup, and
  functional/shift electrical constraints. Inherited reset and CDC/RDC
  findings and the MASH11 verification refresh remain open.

## 2026-12-05 14:00 SGT — Thermo5 V1.6.1 ASIC promotion

- Merged the audited clock-gated implementation into the V1.6 ASIC
  mainline and tagged both the original mapping and the V1.6.1 audit.
- Added the V1.6.1 release manifest and resolver. Updated the root and
  ASIC READMEs, Formality, PrimeTime and PrimePower defaults, and the
  execution frontier. Archived reports and original PPA remain available.
- Rechecked 82 original input hashes, 227 final-audit hashes, 29 closure
  hashes, and eight promoted input hashes. Reused the four Formality
  passes, ten PrimeTime corner reports and corrected PrimePower evidence.
- Approved the pre-layout DFT handoff. Parent Mailbox timing, reset/RDC,
  untested check entries and the MASH11 verification refresh remain open.

## 2026-12-05 13:13 SGT — Thermo5 V1.6.1 Clock Gating Final Audit

- **Changed files** are the activity and PrimePower scripts in
  `asic/power/`, the mixed-workload calculator, the ASIC README, the
  V1.6.1 audit and original report, the ASIC manifest, and the execution frontier.
- **Reason** was to bind the final DC, STA, Formality and power evidence, and
  to calculate energy against the effective RF output inside the power window.
- **Checks run** include 82 frozen input hashes, mapped-cell area and ICG
  coverage for both SKUs, four archived Formality finals, all ten archived
  CG STA corners, and targeted typical-corner PrimeTime coverage details.
  The repeat FSDB conversion matched all six duty/idle SAIF bodies. Eight
  full-load PrimePower replays used the corrected SAIF, and two idle CG
  replays reproduced the power totals and captured ICG output toggle rates.
  The audit records all 24 comparison measurements. Infrastructure tests
  (49), shell and Python checks, calculator output and invalid-input checks
  passed.
- **Remaining limitations** include the 99 mailbox capture endpoints per
  SKU excluded by the inherited clock grouping and the parent reset
  pulse-width checks. Parent CDC/RDC, scan mode and post-CTS timing/power
  remain product signoff gates. The final audit applies to the existing
  functional netlists and pre-CTS power model.

## 2026-12-05 12:21 SGT — EF1 Vivado OOC Status CDC Timing Closure

- **Changed files** are `syn/run_ooc_thermo5_axil_control.tcl`,
  `syn/thermo5_axil_status_cdc.tcl`, the V1.6.1 report and manifest, and
  the execution frontier.
- **Reason** was to constrain the two registered core-to-AXI-Lite status
  crossings that the prior OOC flow timed as synchronous. Both terminate
  at a first-stage `ASYNC_REG` and are recognized as `CDC-3` by Vivado.
- **Checks run** include the default full Windows Vivado 2026.1 OOC run
  (`FAIL_SETUP`, WNS `-0.247 ns`, WHS `+0.007 ns`) and a routed-checkpoint
  timing and CDC replay with the corrected constraints (exit 0, WNS
  `+0.171 ns`, WHS `+0.025 ns`, zero setup or hold failures).
  The replay kept both inter-stage paths timed and the mailbox datapath
  bound at `10 ns`. Tcl endpoint checks, `make v15-infrastructure`
  (49 tests), the 82 frozen input hashes, and `git diff --check` passed.
- **Remaining limitations** are the block-level OOC timing model, the
  independent pipelined-MASH11 FPGA refresh, and the ASIC parent CDC/RDC,
  scan and physical signoff gates.

## 2026-12-04 19:27 SGT — Thermo5 V1.6.1 Baseline Audit and Conditional Clock-Gating Handoff

- **Changed files** include `asic/README.md`, the CG DC and PT flows, the
  Formality and PrimePower runners, the VCS activity capture, the new
  block SGDC and `verification/uvm/sim/run_thermo5_asic_structural.tcl`,
  both V1.6/V1.6.1 ASIC reports and manifests, and the execution frontier.
- **Reason** was to close the archived V1.6 LEC and power evidence and
  qualify the independent CG experiment with explicit ICG timing and
  mapped CDC/RDC results. The V1.5 freeze and V1.6 Baseline branch retain
  their source and run inputs.
- **Checks run**
  - Verified all 82 frozen handoff hash entries and the four final
    Formality reports. Corrected the MASH11 four-bit optimized-out
    reference count in Baseline and CG evidence.
  - Re-ran five-corner PrimeTime for each CG SKU. All ten combinations
    passed functional ICG setup and hold and aggregate STA. Replayed the
    new runner against those tool reports and checked failed coverage input.
  - Audited 30 completed PrimePower reports. Fresh EF1 typical-corner
    samples reproduced Baseline 50% and CG full, 50%, and 10% results.
    Confirmed the corrected PrimePower clock-network group report.
  - Ran SpyGlass CDC and RDC on both mappings for both SKUs using the
    same block SGDC. CDC reported 13 warnings per mapping. RDC remained
    open, including four mailbox bits reported only on the CG mappings.
  - `make v15-infrastructure` passed all 49 tests. Python compile, Bash
    syntax, and `git diff --check` passed.
- **Remaining limitations** include mapped CDC/RDC disposition with the
  parent reset contract, physical-power and timing checks after CTS,
  scan-enable integration, and the independent pipelined-MASH11 DV backlog.

## 2026-12-04 18:27 SGT — Thermo5 V1.6.1: Automatic Fine-Grained Clock Gating Experiment (`dsm_v1.6.1_asic_clock_gating`)

- **Changed files:** Added `asic/dc/run_dc_v16p1_clock_gating.tcl`,
  `docs/asic/THERMO5_V16_1_CLOCK_GATING_REPORT.md`, and
  `docs/asic/data/thermo5-v16p1-cg-manifest.json`; updated
  `asic/fm/run_fm_thermo5_asic.tcl`, `asic/fm/run_fm_dual_sku.py`,
  `asic/pt/run_pt_thermo5_asic.tcl`, `asic/power/tb_thermo5_asic_power.sv`,
  `asic/power/run_vcs_activity.sh`, `asic/power/run_power_dual_sku.py`,
  `asic/README.md`, `docs/exec-plans/active/execution-frontier.md`, and
  `docs/UPDATE_LOG.md`.
- **Reason:** Evaluate Round 1 automatic fine-grained clock gating (`-gate_clock`,
  DFT-ready `scan_enable` ICG, reset/CDC sync exclusions, Round 8 margins)
  without modifying product RTL, filelists, or SDC, and quantify PPA across
  `100% / 50% / 10% / 0%` duty cycles against the frozen V1.6 baseline.
- **Checks run:**
  - DC CG Synthesis: `ef1` (`5,596` ICG, `97.53%` gated, `669,256.21 µm²`),
    `mash11` (`3,635` ICG, `99.64%` gated, `467,352.79 µm²`), `0` unmapped /
    `0` non-ICG latches.
  - Formality LEC (`--mode cg`): `ef1` PASS (`183,039` pts), `mash11` PASS
    (`116,128` pts), `0` fail/abort/bbox.
  - 5-Corner PrimeTime STA (`0.9V ±5% OCV`): BOTH `ef1` CG and `mash11` CG
    PASS all 5 corners with `0` violations.
  - VCS FSDB (`+mda`) -> `fsdb2saif` (`duty_50`, `duty_10`) + PrimePower:
    `4/4` baseline duty runs + `12/12` CG runs PASS (`100.0%` PI, `99.98%` /
    `99.97%` Seq SAIF annotation).
  - See the follow-up audit above for the infrastructure and mapped structural checks.
- **Remaining limitations:** Pre-CTS zero-wireload PPA; DFT/ATPG/BIST/GLS out
  of scope; invalidated historical MASH11 DV/FPV/CDC/RDC/XSim/Vivado OOC items
  remain mandatory pre-tapeout TODOs.

## 2026-12-03 23:59 SGT — Thermo5 V1.6: Dual-SKU Formality LEC & Activity-Based Power Analysis (`dsm_v1.6_asic_lec_power`)

- **Changed files:** Added `asic/fm/run_fm_thermo5_asic.tcl`,
  `asic/fm/run_fm_dual_sku.py`, `asic/power/tb_thermo5_asic_power.sv`,
  `asic/power/run_vcs_activity.sh`, `asic/power/run_pwr_thermo5_asic.tcl`,
  `asic/power/run_power_dual_sku.py`,
  `docs/asic/THERMO5_V16_LEC_AND_POWER_REPORT.md`, and
  `docs/asic/data/thermo5-v16-lec-power-manifest.json`; updated `asic/README.md`,
  `docs/exec-plans/active/execution-frontier.md`, and `docs/UPDATE_LOG.md`.
- **Reason:** Execute V1.6 Formality RTL-to-Netlist LEC and VCS-SAIF
  activity-based PrimePower analysis on the frozen V1.5 Round 8 dual-SKU
  baseline (`ef1` and pipelined `mash11`) without modifying RTL, filelists, or
  SDC, and preserve the invalidated historical MASH11 DV/FPV/CDC/RDC backlog.
- **Checks run:**
  - Frozen V1.5 SHA-256 verification: `82/82` match.
  - Formality LEC (`fm_shell` V-2023.12-SP3, ordered SVF `r7 -> r8_incr`):
    `ef1` PASS (`186,695` compare pts, `0` fail/abort/bbox); `mash11` PASS
    (`119,784` compare pts, `0` fail/abort/bbox).
  - VCS FSDB (`+mda`) -> `fsdb2saif` (`active_256qam` + `idle_muted`): both SKUs
    passed bit-true parallel/serial oracle (`THERMO5_ASIC_PAYLOAD_PASS`).
  - PrimePower (`pt_shell` V-2023.12-SP2 + Formality `set_rtl_to_gate_name`
    map): `14/14` runs PASS (`100.0%` PI, `99.98%`/`99.97%` sequential SAIF
    annotation; `active_256qam @ tt0p9v25c`: `200.8 mW` EF1 vs `132.5 mW`
    MASH11).
  - `make v15-infrastructure`: `2/2` (`tests/infrastructure`) + `47/47` (`tools/hw/tests`) PASS.
- **Remaining limitations:** Pre-CTS zero-wireload power (no SPEF/CTS buffers);
  DFT/ATPG/BIST/GLS out of scope; pipelined MASH11 URG coverage, new FPV
  reachability harness, SpyGlass CDC/RDC, and Windows XSim/Vivado OOC remain
  mandatory pre-tapeout TODOs.

## 2026-12-03 21:08 SGT — Thermo5 V1.5 Round 8.1: Final Handoff Audit & Baseline Freeze (`CONDITIONAL_RELEASE`)

- **Changed files:** Added `asic/dc/run_dc_r8p1_ef1_reset_eco.tcl`,
  `docs/asic/THERMO5_V15_ROUND8_1_FINAL_HANDOFF_AUDIT.md`, and
  `docs/asic/data/thermo5-v15-final-handoff-manifest.json`; updated
  `docs/asic/THERMO5_V15_ROUND8_FINAL_CLOSURE_REPORT.md`, `asic/README.md`,
  `docs/exec-plans/active/execution-frontier.md`, and `docs/UPDATE_LOG.md`.
- **Reason:** Freeze Round 8 dual-SKU netlists/DDCs/SDC/SVF chains, evaluate a
  single-buffer ECO for EF1's `-8.8 ps` FFG internal reset removal, document
  the Physical Design Handoff List, verify all 10 deliverables and ordered
  V1.6 SVF chains, document Round 8 area growth root causes (`>99%` Buf/Inv),
  and record historical MASH11 DV/formal artifacts invalidated by Round 7.
- **Checks run:** `dc_shell` 1-buffer ECO evaluation on EF1 (`BUFFD4BWP7T40P140`
  not adopted because `CP->Q` unloading cancelled buffer delay), full SHA-256
  and deliverable consistency audit across both SKUs, and `make v15-infrastructure`
  (`49/49 PASS`).
- **Remaining limitations:** Pre-CTS reset-tree `0.26–0.32 ns` slew (`ssg0p81v*`),
  EF1 `49` `max_fanout` (`33` vs `32`), and EF1 `-8.8 ps` FFG internal reset
  removal remain in the ICC2 P&R Handoff List (`CONDITIONAL_RELEASE`, approved
  for V1.6); pipelined MASH11 URG coverage, new FPV formal harness, SpyGlass
  CDC/RDC, and Windows XSim/Vivado OOC remain standalone pre-tapeout TODOs.

## 2026-12-03 17:52 SGT — Thermo5 V1.5 Round 8: Final Dual-SKU DC & 5-Corner PrimeTime STA Closure

- Completed Round 7 EF1 baseline 5-corner 0.9 V PT audit and Round 8
  margin-aware incremental DC closure (`asic/dc/run_dc_r8_closure.tcl`,
  `+0.30 ns` setup, `+0.03 ns` hold, `0.20 ns` max_trans,
  `enable_recovery_removal_arcs true`) on pure 28nm RVT for both EF1 and
  pipelined MASH11.
- Both SKUs achieved `+0.30 ns` DC setup slack and passed all 5 0.9 V
  PrimeTime corners (`±5% OCV`) for Setup (`+0.094` to `+2.360 ns`),
  synchronous Hold (`0` viols), and async reset Recovery (`0` viols), with `0`
  max_cap viols and `0` unconstrained endpoints (`tt0p9v25c` and both FFG
  corners on MASH11 achieved `0` total viols).
- Issued V1.5 **Conditional Release** with explicit P&R HFNS/CTS handoff for
  pre-CTS reset-tree slew/fanout and EF1's `-8.8 ps` FFG internal reset
  removal. Added `docs/asic/THERMO5_V15_ROUND8_FINAL_CLOSURE_REPORT.md` and
  `docs/asic/data/thermo5-v15-round8-final-manifest.json`.

## 2026-12-03 00:22 SGT — Thermo5 V1.5 Round 7: Historical MASH11 recovery & unified 0.9V dual-SKU ASIC closure

- Recovered historical FPGA timing-closed Firmansyah L=32 pipelined MASH 1-1
  core (`thermo5_mash_cartesian_stage.sv`, `thermo5_mash11_core.sv` from
  `005a4bb`), added lossless 4-plane `[-3,-1,+1,+3]` encoder
  (`thermo5_mash_fourplane_encoder.sv`), updated `tid32_mash11_weighted_pa_tx.sv`
  (preserving legacy unrolled RTL as `tid32_mash11_weighted_pa_tx_unrolled.sv`),
  and updated `filelists/mash11_backend.f`, `thermo5_sku_filelist.f`, and Python
  oracle `thermo5_mash.py` / `thermo5.py`.
- Added `DSM_ASIC_MIN_STDCELL_DB` (`set_min_library`) support to
  `asic/dc/run_dc_thermo5_asic.tcl`.
- Verified: `v15-infrastructure` 49/49 PASS, `v15-asic-smoke` EF1 + MASH11
  PASS (incl. 1,232-word 256-QAM), `v15-core-regression` EF1 + MASH11 UVM PASS,
  SpyGlass `lint/lint_rtl` 0 Fatals / 0 Errors on both SKUs, 256-QAM RF SNDR
  39.78 dB (0/2336 sym errors) for recovered MASH11 vs 31.97 dB for EF1.
- Unified 0.9V DC synthesis (`ssg0p81vm40c` + `min ffg0p99vm40c`, `compile_ultra`):
  both EF1 (`647,977 µm²`, `110.32 mW` prelim) and MASH11 (`471,336 µm²`,
  `69.34 mW` prelim) achieved `0.00 ns` Setup and `0.00 ns` Hold (`0` unmapped,
  `0` latches). MASH11 5-corner 0.9V PT completed; EF1 Round 7 PT rerun blocked
  by `lmgrd` stop after host restart (Round 6 EF1 0.9V PT evidence retained).
- Added `docs/asic/THERMO5_V15_ROUND7_DUAL_SKU_CLOSURE_REPORT.md` and
  `docs/asic/data/thermo5-v15-round7-release-manifest.json`.

## 2026-12-02 20:25 SGT — Thermo5 V1.5 Round 6: MASH11 FPGA/ASIC reconciliation and EF1 0.9V cleanup

- Completed Tasks A–C forensic reconciliation proving historical FPGA
  218.75 MHz timing-closed MASH11 (`ZU15EG +1.315 ns`, `VCU118 +0.037 ns`
  in `005a4bb`) used the two-stage Firmansyah L=32 pipelined core
  (`thermo5_mash11_core.sv` + `thermo5_mash_cartesian_stage.sv`), whereas
  `tid32_mash11_weighted_pa_tx.sv` (`dbc531d`) was never FPGA timing-closed.
- Completed Task E (EF1 0.9V cleanup): updated
  `asic/constraints/thermo5_asic_tx_top.sdc` (`0.250 ns` min input delay on
  synchronized reset ports) and `asic/pt/run_pt_multicorner.py` (`--rail 0p9v`).
  EF1 0.9V ±5% OCV PrimeTime STA passed `ssg0p81vm40c` (`+0.318 ns` setup /
  `+0.017 ns` hold / 0 viols) and `ssg0p81v125c` (`+0.875 ns` setup /
  `+0.013 ns` hold / 0 viols) with 0 max_trans, 0 max_cap, and 0 external
  reset removal violations across all 5 corners.
- Added `docs/asic/THERMO5_V15_ROUND6_MASH11_RECONCILIATION_REPORT.md` and
  updated `execution-frontier.md`.

## 2026-12-02 19:32 SGT — Thermo5 V1.5 Rounds 2–5: SDC, DC Synthesis, and PrimeTime Multi-Corner STA

- Added pure-SDC 2.1 constraints (`asic/constraints/thermo5_asic_tx_top.sdc`),
  dual-SKU Design Compiler flow (`asic/dc/run_dc_thermo5_asic.tcl`), and
  PrimeTime multi-corner STA runner (`asic/pt/run_pt_thermo5_asic.tcl`,
  `asic/pt/run_pt_multicorner.py`).
- Completed DC synthesis (`ssg0p72v125c`, 0 unmapped, 0 latches) and PrimeTime
  multi-corner STA for both EF1 and MASH11 SKUs:
  - **EF1:** `649,638 µm²`, DC `0.00 ns` WNS (`ssg0p72v125c`), PT 0.9V nominal
    rail closes 218.75 MHz with ±5% OCV (`ssg0p81vm40c` `+0.318 ns`,
    `ssg0p81v125c` `+0.875 ns`), 0 `reg->reg` hold violations across all corners.
  - **MASH11:** `434,970 µm²`, 0 `reg->reg` hold violations, architectural setup
    blocker (`687` logic levels in 32-sample unrolled `tid32_mash11_weighted_pa_tx.sv`,
    `-19.09 ns` WNS medium / `-8.15 ns` observed `compile_ultra`).
- Added `docs/asic/THERMO5_V15_ROUND2_5_SDC_DC_PT_REPORT.md` and
  `docs/asic/data/thermo5-v15-round2-5-evidence.json`.

## 2026-12-02 15:15 SGT — Thermo5 V1.5 Round 1 InferLatch fix and dual-SKU lint closure

- Fixed `InferLatch` on `lp_source_frame_open_q` in
  `rtl/interface/axis/tid32_thermo5_axis_frontend_tx.sv` (lines 75–85) by
  gating the sequential block with `if (ENABLE_LOW_POWER_CTRL && INTERP_CENTERED_CUBIC)`
  and tying the disabled branch to `1'b0` (100% bit-true preserving).
- Extended `verification/uvm/sim/run_thermo5_spyglass.tcl` to support
  `THERMO5_LINT_SKU=ef1|mash11` on `thermo5_asic_tx_top` with SV09 enabled,
  and updated `tests/infrastructure/test_v15_filelists.py` to check migration
  byte-identity against checkpoint `118b452`.
- Checks: SpyGlass `lint/lint_rtl` 0 Fatals / 0 Errors / 0 InferLatch across
  legacy (`thermo5_frozen_asic`), EF1 ASIC Top, and MASH11 ASIC Top;
  `make v15-infrastructure` 49/49 PASS; `make v15-core-regression` PASS;
  `make v15-asic-smoke` PASS (EF1 + MASH11 directed & 256-QAM OFDM).
- Remaining: Windows XSim / Vivado FPGA GT (non-blocking for ASIC); Round 2
  SDC, Round 3 DC synthesis, and Round 4–5 PrimeTime multi-corner STA next.

## 2026-12-02 13:58 SGT — Thermo5 V1.5 Round 1 directory and ASIC interface

- Moved product RTL, UVM, directed tests, MATLAB models and inherited
  ASIC collateral. Added EF1/MASH11 manifests, canonical filelists and
  root validation targets. Existing production HDL hashes are unchanged.
- Added the Digital/RF specification, shared ASIC Top, ideal serializer,
  and dual-SKU bit-true integration smoke. Implementation `58a6fe6`.
- VCS passed both Generic-FIFO FPGA parallel elaborations, inherited core
  regression and ASIC directed/QAM checks. Infrastructure passed 49 tests.
  VC Formal scoped FIFO data-empty passed.
- SpyGlass source load now resolves, and its inherited lint run reports
  one InferLatch error. Vivado/XSim and physical timing remain NOT_RUN.
  See the Round 1 report for historical evidence boundaries and SDC inputs.

## 2026-12-02 10:34 SGT — Thermo5 EF2 Round 22 condition closure investigation

- Added scoped Stage 2, front-end and product Formal harnesses, a sequential
  comparison with an invalid-slot marker cleared, a public repeated
  RUN/STOP UVM case, and its phase sweep. Aligned EF2 corner vectors to the
  existing merged packet contract.
- Added the Round 22 verification report, disposition CSV and evidence
  manifest. Round 22 changes are confined to DV and documentation.
- Current VCS regression passed 6/6 suites (503 VDBs). The public phase
  campaign passed 96/96. Strict URG exact rebinding matched all 255 existing
  exclusions with no loss of covered bins. The two compared populations
  report 626/629 and 623/629 adjusted Condition. 47 Python tests passed.
- Remaining: three OPEN targets. C1/C2 exact proofs remain inconclusive.
  C3 reached in local and composed Formal scopes, with zero native product
  hits and an irrelevance review pending. Windows XSim and Vivado OOC are
  NOT_RUN. No new waiver was applied.

## 2026-12-02 10:04 SGT — Integrate Thermo5 Round 21 into DSM V1.4

- Merged the Round 21 RTL, DV, and evidence from `500dad4` into the
  existing V1.4 multi-SKU history. Retained the EF1 and MASH variants.
- Reconciled the frame-end formal harness and runner, product lifecycle
  hierarchy, DPD identity runner, illegal-frame checker, fixed-parameter
  audit, execution frontier, and Round 21 report.
- Checks: 47 Python unit tests passed. Slang elaborated the generic-FIFO
  AXI-Lite RTL for EF1, EF2, and MASH 1-1 and the two updated formal
  harnesses. The Round 21 checkpoint matched all 27 manifest hashes after
  restoring the two CSV files to their original CRLF representation.
- Remaining: VCS could not reach its license server, so the integrated
  coverage and regression results are pending. Windows XSim and Vivado
  OOC are unavailable on this host. The approved EF2 metrics remain bound
  to the Round 21 checkpoint and the V1.4 EF1 and MASH gates remain open.

## 2026-12-01 23:10 SGT — Round 19 waiver audit & Round 20 Linux P0 regressions on checkpoint `2adcce7`

- Files: `docs/verification/data/thermo5-r17/thermo5_r17_waiver_audit.json`,
  `docs/verification/thermo5-round19-20-audit-and-regression-20261201.md`,
  `docs/exec-plans/active/execution-frontier.md`.
- Checkpoint commit: `2adcce7` on `codex/thermo5-round13-closure`.
- Checks: 5-point waiver audit PASS (256/256 candidates, 503 VDBs, 10/10 RTL
  SHA-256, 0 covered-bin harm); VCS AXI-Lite Product & Generic EF2 bit-true
  PASS; Scoped VC Formal 9/9 PASS; Formality RTL-to-RTL LEC vs `c8fe429` 4/5
  PASS + `dsm_frame_gain_vector` 260/260 ports PASS; SpyGlass Lint 0 Errors;
  SpyGlass CDC 0 unsync / 5 pre-existing `Ac_glitch03` combinational-launch
  errors; SpyGlass RDC 10,364 `Ar_resetcross01` (needs parent reset SGDC).
- Remaining: fix/waive 5 SpyGlass CDC `Ac_glitch03` findings + RDC SGDC; user
  approval of 256 exclusion candidates; Windows XSim & Vivado OOC (NOT_RUN on
  Linux host).

## 2026-12-01 22:13 SGT — Round 17 coverage closure: directed witnesses and compositional product formal

- Files: `dv/uvm/sim/run_thermo5_code_coverage_closure.py` (3 deterministic legal
  witnesses added to `DIRECT_CASES`), `tools/hw/thermo5_r15_open_bin_disposition.py`
  (reclassified 28 newly proven bins to `EXCLUSION_CANDIDATE`), new formal
  harnesses/TCLs under `dv/uvm/formal/` (`thermo5_axil_cfg_r17_harness.sv`,
  `thermo5_product_lifecycle_fpv_harness.sv`,
  `thermo5_frontend_tail_metadata_fpv_harness.sv`, `thermo5_r17_last3_fpv_harness.sv`),
  `docs/verification/data/thermo5-r17/`, Round 15 report Section 11,
  `docs/exec-plans/active/execution-frontier.md`. No product RTL changed.
- Reason: close the 34 remaining non-candidate code-coverage bins from Round 16
  via legal directed stimulus and compositional VC Formal proofs.
- Checks: 503-VDB Raw URG merge (262 → 259 Raw open bins); 256-candidate and
  259-bin strict `-excl_strict` URG what-if runs (0 warnings; 3 and 0 open bins);
  VC Formal V-2023.12-SP2 (`axil_cfg_r17_fpv` 3/3 PROVEN, `frontend_tail_metadata_fpv_v3`
  8/8 lemmas + 3/3 targets PROVEN, `product_lifecycle_fpv_v7` 6/6 lemmas + 6/6
  targets PROVEN + `c_dut_218_0_1` UNCOVERABLE); `tools/hw/tests` 47/47 PASS.
- Remaining: 256 exclusion candidates await independent review/approval (waivers
  applied = 0); 3 bounded-depth `FORMAL_OPEN` condition bins (`u_cdc:231:0/1/1`,
  `dut:98:1/0/1/1/1`, `u_interp_2:66:0/1`, depth 59–75); Windows XSim, Vivado
  OOC, SpyGlass, LEC not run on the Round 15/16 RTL revision. Nothing committed.

## 2026-11-27 11:37 SGT — Round 16 exclusion what-if

- Replayed the 500 test VDBs through Raw URG and two isolated strict
  exclusion runs. Per-instance denominators reconciled to exactly 228
  and 262 excluded bins, with no covered numerator change. The two runs
  left 34 and 0 code gaps respectively. No official waiver was applied.
- Updated the URG denominator and audit parsers to accept verified
  zero-gap reports and strip native exclusion markers from instance names.
  Verified all three reports, the zero-gap CLI and 47 hardware tool tests.
- Added the results to the Round 15 report and execution frontier. The
  228 candidates await review and the other 34 bins still need evidence.

## 2026-11-27 SGT — Coverage closure follow-up: CDC frame-end simplification and cadence witness

- Files: `rtl/axis/dsm_axis14_to_core8_cdc.sv` (frame-end counter → pending
  flag; `core_data_empty` redundant term), `rtl/interp/dsm_interp_x2_centered_cubic_vector.sv`
  (`have_head` redundant term), `dv/uvm/tb/thermo5_sku_uvm_tb.sv` (CDC probes,
  report-only pop+push counters), `thermo5_sku_axil_config_test.svh` (removed
  optional checks for the deleted branch), `thermo5_cdc_end_remaining_harness.sv`
  and its runner (new frame-end contract proof), refactor miter (contract-legal
  CDC stimulus, shared idle-bracketed reset, handshake-edge counting),
  `run_thermo5_code_coverage_closure.py` (`cadence` suite),
  `thermo5_r15_open_bin_disposition.py` (current CDC lines, expression rules),
  Round 15 report Section 9, `docs/verification/data/thermo5-r16/`.
- Reason: close the 11 CDC frame-end bins structurally under the
  qualified-TLAST contract and find legal witnesses for interpolator cadence.
- Checks: closure regression 500/500 VDBs PASS, Raw open 298 → 262; refactor
  miter 11,524,835 compares, 0 mismatches; generic-FIFO EF2 SKU regression
  PASS; DC elaboration 14/14; Python 47/47; scoped CDC formal PASS; CDC
  frame-end contract FPV PASS_PROVEN (continuous source, core ready).
- Remaining: 228 exclusion candidates (unapproved), 20 FORMAL_OPEN, 14 OPEN.
  A contract-violating TLAST through the generic AXIS top now ends its frame
  with the next rem=8 word (undefined placement before and after). XSim,
  Vivado OOC, SpyGlass, LEC not run on this revision. Nothing committed.

## 2026-11-27 10:13 SGT — Qualify AXI-Lite TLAST before the gearbox

- Updated the Thermo5 AXI-Lite wrapper, UVM predictor/scoreboard/coverage,
  directed tests and VCS runner to retain early-TLAST payload and propagate
  only legal frame ends. Updated the XSim full-chain TB hierarchy probes and
  centered-cubic DPD tail count. Updated the URG inventory and disposition
  scripts to retain exact condition expressions.
- Checked five directed VCS cases, the generic VCS regression, two XSim
  modes, scoped Cubic Formal, and the 322-VDB URG merge. The Round 15 report
  records 298 open bins and the outstanding proof and review work. No waiver
  applied.
- The expanded CDC stall proof and full product outstanding-counter proof
  were inconclusive. Recorded the narrower CDC proof scope and saved the
  exploratory harness with its reports. Full Vivado OOC timing is pending.

## 2026-11-26 23:00 SGT — Round 15 code-coverage closure (structural RTL refactor + closure stimulus)

- Files: `rtl/dpd/dpd_memory_poly_core.v` (new), `rtl/dpd/dpd_memory_poly.v`,
  `rtl/dpd/dpd_vector16_memory_poly.sv`,
  `rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv`,
  `rtl/axis/dsm_axis14_to_core8_cdc.sv`,
  `rtl/interp/dsm_interp_x2_centered_cubic_vector.sv`,
  `rtl/frontend/dsm_frame_gain_vector.sv`, `rtl/gt/gt_tx_user_bridge.sv`,
  `rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv`,
  `rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv`; UVM/XSim TB
  tops (DPD lane counters), `thermo5_sku_axil_early_tlast_test` (new),
  `thermo5_sku_axil_config_test` register checks; all source lists that
  compile `dpd_memory_poly.v` (sim, formal, syn, FPGA, XSim); formal harness
  paths (`u_core`), CDC harness unused-slot properties, scoped-formal
  `cdc_residual` count; `run_thermo5_code_coverage_closure.py`,
  `thermo5_coverage_open_inventory.py`, `thermo5_r15_open_bin_disposition.py`,
  refactor-equivalence miter; illegal-frame checker line (310 → 278); audit
  unit tests pinned to the audited `c8fe429` source; DPD random-protocol
  script repo-root path; DPD README; Round 15 report and evidence.
- Reason: close Raw code coverage. Most open bins were parameter-dead logic
  under the frozen product (DPD `MAX_TAPS=1` pair-1/history, unconnected lane
  counters, EF2 `PAIR_LOOKAHEAD=0`, oversized CDC residual) and untoggled
  frame-gain values.
- Checks: refactor miter vs `c8fe429` (19 parameterizations, 11,524,835
  compares, 0 mismatches); product closure regression 248/248 PASS; generic
  FIFO EF2 SKU regression PASS; EF2 pair look-ahead PASS; 1-tap/4-tap
  nonlinear DPD bit-true PASS; DPD identity exhaustive and random protocol
  PASS; DC GTECH elaboration PASS (warnings 603 → 520); Python hardware
  utilities 47/47 and reference model PASS; scoped VC Formal PASS except DPD
  identity (unchanged INCONCLUSIVE). Raw coverage 13,984 → 296 open bins
  (Line 98.99%, Cond 91.34%, Toggle 99.79%, Branch 98.52%, FSM 100%).
- Remaining: Raw/Adjusted 100% not achieved; approved waivers 0. 226
  exclusion candidates need independent review; 11 bins need the early-TLAST
  frame-end decision (pre-existing late frame-end placement after an illegal
  TLAST at residual phase 0/6/4); 13 need completed proofs; 46 OPEN. XSim,
  Vivado OOC, SpyGlass, XPM formal, and LEC not run. Nothing committed.

## 2026-11-23 20:48 SGT — Round 6 product reset sweep and testbench hookup repair

- Files: `dv/uvm/tb/thermo5_sku_uvm_tb.sv`, the Round 6 XPM wrapper test,
  `docs/verification/thermo5-linux-cdc-rdc-round6-20261123.md`, reset-sweep
  manifest, and evidence/frontier updates.
- Reason: run the existing AXI-Lite product reset sweep against the elaborated
  EF2 hierarchy and check legal partial-frame/residual resets plus post-reset
  product replay.
- Checks: the first compile exposed 12 stale EF2 observation paths missing the
  `g_no_pre_metadata` generate scope. The testbench-only paths were corrected;
  the XPM/EF2/Centered-Cubic, one-tap Identity-DPD reset sweep then passed
  (seed 610802), including four partial-frame resets, five CDC-residual resets,
  and the 56-word bit-true replay/drain. The Unified Scoreboard saw zero data,
  metadata, epoch, index, predictor, or underflow failures; queues emptied.
  UVM warnings/errors/fatals were zero. Compile reports two non-fatal notices
  (eight optional wrapper outputs unconnected; VCD interface select warning).
  Both failed first compile and final successful compile/run evidence are
  preserved and SHA-256 bound.
- Remaining: CDC errors remain 8 per architecture and structural RDC errors
  4,417/5,125; no RTL, constraints, waivers, or suppressions changed. Product
  reset Formal remains OPEN due its reset setup violation, and routed Gray
  endpoint/skew review and full regression remain NOT RUN/OPEN. No merge or DE
  Freeze.

# 2026-11-26 21:09 SGT - Record the integrated EF1 Cubic pilot

- Retained the source-bound Product Top harness and normalized Formal
  outcome. RUN/prefill covered at depth 48. The stage-1 and stage-2
  replacement covers stayed inconclusive at depth 99.
- Current product code coverage and pending waiver status remain open.
  Native proof evidence is indexed in `iterative_evidence.json`.

# 2026-11-26 21:06 SGT - Defer high-bit simulation and retain control closure

- Stopped the incomplete EF1 bit-18 and MASH bit-19 runs after the
  product owner deferred further high-bit simulation. Their partial
  databases are outside all credited URG reports.
- Retained the reachable counter directions as OPEN and kept the
  final 100% adjusted gate OPEN. No scope change or waiver applied.
- Continued the integrated EF1 Cubic witness pilot using public
  source, AXI-Lite RUN and PA controls. The RUN/prefill cover hit;
  the exact Cubic goals were still running at this checkpoint.

# 2026-11-26 21:02 SGT - V1.4 bit 17/18 and Cubic chain evidence

- Closed both bit-17 counters in all 16 lanes of both SKU URG reports.
  An additional MASH saturation stream closed both bit-18 counters.
  The runner now validates both counters in each saturation soak.
- Added the real Cubic frontend-chain Formal harness, four passing
  VCS trace replays and compact witnesses. The 28 Product Top
  replays were bit-true and produced zero new code hits.
- Reconciled 244 legal assertion VDBs separately from the two
  expected-negative databases. Source-gap CDC proof remains
  inconclusive on L151. Published the updated evidence and frontier.
- EF1 bit 18 remains active. Both coverage gates and critical
  assertion/mandatory functional sign-off remain open. No new
  waiver applied.

# 2026-11-26 20:47 SGT - V1.4 directed closure and independent review packet

- Added late-COMMIT alignment, bounded counter pilots, a constant-storage
  counter soak and independent Python vectors under `dv/uvm/`. Broadened
  the CDC Formal harness to exercise stalls and source gaps.
- Verified the COMMIT witness, refreshed both SKU-local native URG
  databases and checked exact code-bin non-regression. Four counter soaks,
  four optimized benchmarks and 74 Python checks passed. The first
  67,200-word soaks established bit 15 in all lanes of both counter types.
- Added `docs/dsm_v14_directed_coverage_followup.md` and its machine
  evidence. Packaged the original 106 pending candidates under
  `docs/verification/data/dsm-v14-coverage/waiver-review/`, with independent
  review and owner approval still required. No new waiver applied.
- Code coverage sign-off remains OPEN. The refreshed baseline has 1,522
  EF1 and 1,560 MASH open bins. Cubic, COMMIT L333 `0,1,1`, and final
  FSM/functional/assertion evidence remain open. Bit-17 and source-gap
  Formal work continue on separately tracked runs.

# 2026-11-26 16:08 SGT - V1.4 coverage branch and foundational proofs

- Published the V1.2 CDC/RDC, V1.3 UVM and V1.4 coverage branch names
  from their existing committed histories.
- Added the frontend control formal harness and two-packet VCS runner.
  Twelve product cases passed and the two URG merges added no code hits.
  Ran three CDC formal checks and a new frontend control proof.
- Documented 24 additional instance-specific waiver candidates with
  scope and evidence. Official coverage and final sign-off remain OPEN.
  See `docs/dsm_v14_coverage_closure.md`.

# 2026-11-26 15:52 SGT - Round 6 product DPD witness, Cubic formal and gap inventory

- Upgraded the AXI-Lite bit-true test and read-only DPD probe to replay
  the legal in-packet STOP and PA backpressure witness.
- Rebuilt both products, replayed 62 accepted historical cases, ran 158
  additional passing candidates, and excluded 10 failing diagnostics
  from the two SKU-local URG merges. 80 additional COMMIT timing
  candidates passed in separate evaluation with zero new code hits.
- Added exact Condition non-regression and source-level Line/Branch gap
  audits, two Cubic formal scopes and COMMIT reachability checks. Both
  products reached 93.77% adjusted Condition with 19 new hits each.
- Coverage sign-off is OPEN. Ten Condition and 72 Line proposals await
  review. See `docs/dsm_v13_round6_execution_report.md` for complete gate
  results and relevant source, scripts and evidence.

# 2026-11-26 SGT - Round 6 strategy and first DPD witness

- Added a reproducible one-lane DPD and FIFO slice test and documented
  the per-SKU product closure strategy and counting targets.
- VCS/URG covered the exact L141 bubble/stall tuple in the slice.
  VC Formal proved the separate wrapper ready relation in its harness.
  Product replay and review of wrapper exclusion applicability are OPEN.

# 2026-11-26 SGT - EF1 and MASH AXI-Lite coverage focus

- Added complex coefficient, long-stream, runtime reset and boundary-phase
  coverage. Both targeted builds, 24 directed cases, two legacy smoke
  cases, two VC Formal scopes and two cumulative URG merges passed.
- Scoped DPD, interpolator, gain and AXI-Lite waivers are recorded by
  instance and predicate. Line, Branch and Toggle meet 95% adjusted.
  Condition remains OPEN at 91.08% on both configurations.
- See `docs/dsm_v13_round5_axil_closure_report.md` and the associated CSV
  and JSON evidence. Product RTL behavior was not changed.

# 2026-11-26 11:49 SGT - Round 5 code coverage follow-up

- Added a checked arithmetic/transport replay, configuration-local URG
  merge, instance denominator audit and scoped waiver ledger.
- Verified 21 VCS cases and six URG merges. EF2 lookahead and parameter
  guard assertions proved. 95% closure remains OPEN.
- Evidence and scope are in `docs/dsm_v13_round5_code_coverage_followup.md`
  and `docs/verification/data/dsm-v13-round5/`.

# 2026-11-26 10:54 SGT - DSM V1.3 Round 5 baseline audit and history replay

- Added module-aware audit, instance percentage export, preliminary parameter
  matrix, replay and same-configuration cumulative URG scripts, coverage
  progress and report under `dv/uvm/sim/` and `docs/verification/data/dsm-v13-round5/`.
- Checks: 50 Round 4 VCS replays, 15 Round 3 random and 31 directed replays, seven baseline
  URG reports, and six cumulative URG merges PASS. MASH core reused its prior
  VDB. Raw percentages did not decrease in the cumulative selection.
- Remaining: 100% code coverage, exact bin identity and non-regression, full
  history replay, reachability proofs, independent exclusion review, critical
  assertions and DV sign-off remain OPEN. No RTL changes or code exclusions.

# 2026-11-26 00:04 SGT - DSM V1.3 Round 4 adjusted functional closure

- Applied the user-confirmed software contracts: use the selected four-plane
  Thermo5 MASH interface; reassert RUN only after STATUS reports both
  RUN_ACTIVE and DRAINING clear and the ingress FIFO is empty. Updated UVM
  coverage sampling and the legal STOP/restart checker to require exactly one
  such observed restart.
- Added a current-source Round 4 replay utility and positive-only assertion
  URG reports. Rebuilt six Product/AXI-Lite configurations and replayed all 50
  saved directed positive/negative VCS cases. Regenerated seven independent
  URG merges and formal-assisted evidence from the current-source VDBs.
- Applied 22 exact exclusions only to the adjusted functional view: ten MASH
  bins backed by full-width W16/32-lane/ACC18 sequential Formal, and twelve
  restart/FIFO bins outside the user-confirmed software contract. Raw URG bins
  and coverage denominators remain unchanged and visible. All six adjusted
  functional scores are 100%; adjusted mandatory-cross misses are zero.
- Current Round 4 disposition retains all 2,621 baseline rows: 110 HIT,
  3 NOT_APPLICABLE, 14 APPROVED_EXCLUSION disposition records, 2,493 OPEN,
  and 1 OPEN_UNMAPPED. Raw group misses remain 22 and raw cross misses remain
  eight. Selected raw code coverage still has 2,463 OPEN bins; final DV
  sign-off remains OPEN. No Product RTL changed.
- Checks: 50/50 current-source VCS replays PASS; all seven URG merges PASS;
  MASH Formal proves 5/5 assertions, hits 4/4 required operational covers,
  and marks all five unreachable candidates `uncoverable`; formal source and
  output hashes verified; evidence generation and Python syntax compilation
  PASS. The Python reference suite previously passed 74/74 and its source was
  unchanged. PowerShell/XSim was unavailable and not run.
- Remaining: raw Line/Branch/Condition/Toggle targets, 2,493 baseline OPEN
  records, one OPEN_UNMAPPED row, serializer DV-L2, MATLAB latency alignment,
  CDC/RDC, STA/PPA, and board/RF sign-off remain OPEN or NOT RUN. The
  early-RUN-during-DRAINING mismatch reproducer remains excluded from passing
  VDBs as an out-of-contract software sequence.

# 2026-11-25 22:58 SGT - DSM V1.3 Round 4 functional denominator correction

- Restored the restart FIFO `partial` and `full` coverpoint bins; removed the
  unsupported ignore-bin reduction. Rebuilt all six Product/AXI-Lite UVM
  elaborations and replayed their enumerated test VDBs, then regenerated all
  seven separate URG merges and the Round 3-to-Round 4 evidence.
- Added a standalone early-restart diagnostic. It observes a real partial FIFO
  while AXI-Lite STATUS is RUN_ACTIVE+DRAINING, reasserts RUN, and reproduces an
  independent four-plane scoreboard mismatch at output word 45. The failing
  VDB is preserved for audit and excluded from the positive merge. The
  supported RUN/DRAINING operation remains an explicit contract question; no
  RTL was changed and no functional bin was waived.
- Updated `docs/dsm_v13_round4_report.md`, this frontier, and the machine
  evidence. Correct disposition of the original 2,621 records is 110 HIT,
  3 NOT_APPLICABLE, 8 APPROVAL_PENDING, 2,499 OPEN, and 1 OPEN_UNMAPPED.
  Functional group missing bins are 22; cross missing bins are 8, including
  six restart × FIFO-state cells. Raw and adjusted coverage remain equal.
- Checks: EF1 Product, EF2 Product, MASH Product, EF1 AXI-Lite, EF2 AXI-Lite,
  and MASH AXI-Lite selected regressions replayed successfully; all seven
  per-configuration URG merges PASS. The intentional early-restart diagnostic
  reproduced one scoreboard fatal with zero UVM warnings/errors. Eight
  independent DPD/interpolator block checker runs and previous MASH/frame-tail
  Formal evidence remain recorded. PowerShell/XSim is unavailable.
- Remaining: six restart cross cells need a resolved software contract and
  legal evidence or approved RTL ECO; eight MASH proof-backed records await
  independent waiver approval. Code-coverage final thresholds, serializer
  DV-L2, MATLAB alignment, CDC/RDC, STA/PPA, and board/RF sign-off remain OPEN.
  This corrected functional score supersedes the preliminary Round 4 totals in
  the 22:28 entry below.

# 2026-11-25 23:04 SGT - DSM V1.3 Round 4 publication

- Committed the Round 4 implementation and evidence as `cf06143` and pushed
  `work/dsm-v13-mash-uvm-round4` to `origin`; no merge was performed. The
  commit contains only Round 4 files. Seven pre-existing dirty Round 12 CSVs
  remain unstaged and untouched.
- Final Round 4 evidence/hash audit passed, Python reference tests passed
  74/74, and staged whitespace validation passed. PowerShell/XSim was
  unavailable and was not run.
- Remaining: the early-RUN-during-DRAINING contract question, six restart
  cross cells, eight MASH waiver candidates, raw code-coverage targets, and
  final DV sign-off remain OPEN. No waiver or RTL change was made.

# 2026-11-25 22:28 SGT - DSM V1.3 Round 4 coverage closure evidence

- Changed the Round 4 UVM environment, Product/AXI-Lite directed tests, and
  formal harness/scripts for legal reset/FIFO/configuration scenarios, MASH
  weighted-level and input-rail reachability, frame-tail metadata, and
  Product-only AXI-Lite coverage applicability. Added independent DPD polynomial
  order 3/5/7 vectors and checker, and block-level coverage collection for DPD,
  memory-polynomial, and focused interpolator tests. Product RTL and its
  bit-true behavior were not changed.
- Added per-test MASH AXI-Lite assertion isolation so an incomplete attempt in
  reset sweep remains visible and is classified from its scenario evidence.
  Added standalone block-level raw/adjusted coverage tables, source/VDB/report
  hashes, and an exact Round 3-to-Round 4 disposition without combining
  incompatible SKU or parameter elaborations.
- Added `docs/dsm_v13_round4_report.md`, refreshed the execution frontier and
  DPD block README, and generated machine evidence under
  `docs/verification/data/dsm-v13-round4/`.
- Reason: execute the Round 4 module-level and formal-assisted coverage plan,
  close reachable functional scenarios, preserve unreachability candidates as
  raw OPEN pending approval, and report exact remaining code/functional gaps.
- Checks: seven independent VCS/URG configuration merges PASS with zero UVM
  warning/error/fatal counts in positive runs; eight independent DPD and
  interpolator block checker runs PASS; MASH Formal proved 4/4 assertions and
  hit 4/4 required covers; frame-tail metadata Formal PASS; Python reference
  suite 74/74 PASS; evidence generation PASS; `git diff --check` PASS. The
  PowerShell/XSim flow was not available in this Linux environment.
- Remaining limitations: raw code inventory has 2,463 OPEN bins, with no
  Product/AXI-Lite configuration meeting final code targets. Functional total
  scores are EF1/EF2 100%, MASH Product 98.20%, and MASH AXI-Lite 99.10%, but
  eight MASH weighted-level raw bins and two minimum-rail × positive-Stage1
  cross records remain pending independent waiver approval. One extra
  matrix-only FSM row remains OPEN_UNMAPPED. MASH AXI-Lite has one
  reset-aborted incomplete assertion attempt, retained in the report. CDC/RDC,
  STA/PPA, MATLAB latency alignment, serializer DV-L2, and board/RF sign-off
  remain OPEN or NOT RUN. Final DV sign-off is OPEN.

# 2026-11-25 18:27 SGT - DSM V1.3 Round 3 UVM and coverage closure

- Changed `dv/uvm/tests/thermo5/thermo5_sku_product_random_test.svh`, the UVM
  package, and `dv/uvm/sim/Makefile` to add Product-only random runs with real
  FIFO-full/source-gap/PA-stall evidence, reset while a four-plane output is
  held, reset epoch checking, and a three-SKU AXI-Lite register-access run.
- Added the Round 2 OPEN-record audit, Round 3 Product random runner, same-SKU
  URG merger, evidence extractor, and MASH 1-1 RTL reachability harness/FPV
  runner. Added `docs/dsm_v13_round3_report.md` and updated the execution
  frontier. Generated configuration-local coverage, functional/cross/assertion
  matrices, exact R2-to-R3 dispositions, and hashes under
  `docs/verification/data/dsm-v13-round3/`.
- Reason: execute the Round 3 coverage plan on an isolated branch based on
  Round 2 without touching the CDC/RDC worktree; close the missing Product
  random runs, verify AXI-Lite access and reset/output behavior, prove the MASH
  raw-level reachability contract, and preserve fail-closed coverage evidence.
- Checks: seven-configuration VCS/URG regression PASS; 12/12 Product random and
  3/3 AXI-Lite random campaigns PASS; AXI-Lite register-access runs PASS for
  EF1/EF2/MASH with zero predictor mismatches; Python reference suite 74/74;
  VC Formal 3/3 assertions proven and 4/4 covers hit; Round 2 baseline audit
  2,887/2,887 OPEN rows PASS; 47 UVM report summaries with zero warnings,
  errors, or fatals. Evidence generator reports 266 closed records and 2,621
  still OPEN without any waiver or denominator adjustment.
- Remaining limitations: raw code, functional, and cross targets are not all
  met; no 100,000-beat stress campaign was run; four formally unreachable
  MASH raw bins remain visible and unwaived; assertion inventories still have
  unattempted properties. XSim, MATLAB bit-true latency comparison, CDC/RDC,
  synthesis/PPA, physical serializer (DV-L2), and board/RF checks were not run.
  Final DV sign-off remains OPEN.

# 2026-11-25 14:45 SGT - DSM V1.3 Round 2 coverage-applicability and URG flow fixes

- Changed `dv/uvm/env/thermo5/thermo5_sku_coverage.svh` so the MASH Product
  covergroup is constructed only when the pre-published SKU config selects
  `DSM_ARCH=3`. URG showed that changing the instance weight in `build_phase`
  still left the unused MASH group at weight 1 in EF1/EF2 reports. A fresh EF1
  directed run and URG merge now show 11 applicable groups and no MASH-only
  group; the MASH Product run retains its codebook group.
- Changed `dv/uvm/sim/Makefile` so the scalar MASH wrapper/core regression
  produces its VDB before the seven-way per-SKU URG target runs. The first
  final batch reported `NO_MATCHING_VDBS` for this ordering issue; the core
  seed 130011 was rerun and the subsequent seven-way URG merge passed.
- Checks: `make dsm-v13-ef1-regression` on the conditional group change;
  standalone URG on EF1 confirming 11 groups and no `mash11_product_cg`;
  `make dsm-v13-mash11-core-regression` (3551/3551 checked); corrected URG
  merge (7/7 configurations PASS). The full suite is being rerun after the
  group-construction change.
- Remaining limitations: this is candidate digital behavior only. Physical
  MASH PA weights/polarity, MATLAB latency matching, Formal, CDC/RDC, PPA,
  serializer and board evidence remain OPEN.

# 2026-11-25 13:05 +08 - DSM V1.3 Round 2 baseline preflight

- Created the independent `work/dsm-v13-mash-uvm-round2` worktree from Round 1
  HEAD `522eb372436e68b17cdfa87bc38aaecdcc4831eb`; the Round 1 and CDC/RDC
  worktrees remain unchanged.
- Revalidated the original Round 1 package: 327/327 source-manifest entries,
  229/229 raw-log hashes, and 151/151 captured-artifact hashes match. The
  original source manifest digest remains
  `8860bee616e4c605b9c061982f132074807d4e5f0ce8785bbee9ac074edcc8b7`.
- Attempted a fresh Round 2 multi-SKU VCS baseline. Compilation did not start:
  VCS reported that it could not connect to the Synopsys license server. This
  is recorded as unavailable infrastructure, not a design/test failure or
  PASS. URG is not installed in the checked executable paths.
- Read the existing Product/AXI-Lite and imported MASH source boundaries. No
  MASH Product RTL, PA/lane/serializer mapping, or product latency contract is
  present in Round 1. The user selected development of a candidate MASH output
  encoding on the existing four-plane interface; physical PA acceptance
  remains OPEN.
- Checks: Round 1 manifest/log/artifact hashes; `make -C dv/uvm/sim
  check-tools PYTHON=python3.12` (VCS executable and Python found, Verdi absent);
  fresh multi-SKU attempt stopped before compile on license-server connection.
- Remaining limitations: current Round 2 VCS/URG runs and coverage closure are
  not yet available; MASH PA weights/polarity and MATLAB latency alignment need
  explicit evidence; Formal, CDC/RDC, PPA, and physical RF evidence are not
  claimed.

# 2026-11-25 12:13 +08 - DSM V1.3 hardware and functional coverage accounting

- Reclassified Round 1 URG coverage into full-compile dashboards, selected DUT
  instance-subtree code coverage, and UVM functional coverage. Full compile
  numbers include verification objects and are no longer labeled as
  hardware-only metrics.
- Added the DUT-only EF1/EF2 Product and AXI-Lite hierarchy percentages and
  MASH wrapper/core metrics with source report hashes. Added separate
  machine-readable UVM covergroup counts and MASH histogram/cover results.
- Updated the coverage closure report, active execution frontier, and
  compile-scope labels in the coverage-hole matrix. No RTL or testbench source
  changed and no simulation was run in this reporting follow-up.
- Checks: URG hierarchy values cross-checked against the exact DUT instance
  rows; source report and raw-log hashes indexed in `evidence.json`; tracked
  coverage CSVs regenerated from those source reports. Coverage closure remains
  OPEN; no bin was waived or declared unreachable.

# 2026-11-07 00:00 SGT - Thermo5 Final Coverage Closure Round 13 audit

- Audited PR #42 (`644458deaf7481673c80177f1621efbff9252419`) against the
  integrated `thermo5` base and bound the Round 12 product source/config to
  97/97 current input hashes and all 233 manifested VDBs. No new Round 13 VDB
  or URG report was produced; Round 12 results are explicitly carry-forward.
- Added a deterministic source/VDB/waiver audit utility and row-level review
  package for 369 candidates. Reconciled the two official-only waiver IDs to
  already-covered Raw bins. No Reviewer approval, official waiver, or Exclusion
  was fabricated or activated.
- Classified the 13,594 What-if-open exact bins. Enumerated 8,192 DPD pair-1
  and 120 active-tap toggle candidates with per-bin records; they remain
  unapproved static-configuration candidates. Grouped the other 5,282 bins by
  root cause and added exact Branch IDs, Condition/Line/Toggle closure counts,
  and required next actions in the Round 13 report.
- Attempted AXI-Lite config Formal at the current product source. VC Formal's
  VCS reader rejected the WSL2 kernel before design elaboration; no properties
  or setup report was generated. Formal remains OPEN, not proven.
- Changed files: Round 13 report, Round 13 audit utility/data, execution
  frontier, this log, and a Makefile comment clarifying the seven expected
  reports from six mutation cases. No product RTL, test behavior, product
  parameters, official waiver CSV, official `.el`, or VDB was changed.
  Existing seven line-ending checkout differences in Round 12 CSV evidence
  were preserved.
- Checks: source/compile input hashes 97/97; VDB content manifest 233/233
  (3,040 files); waiver IDs 371/369 reconciled; exact inventory 13,594
  reconciled; Python reference 64/64; coverage-tool tests 41/41; audit utility
  compiled and ran. VCS/URG full regression and Round 13 coverage rerun were
  unavailable because Synopsys VCS rejects kernel
  `6.6.87.2-microsoft-standard-WSL2`.
- Remaining limitations: PR #42 is Draft/Open without CI/review; all official
  waivers remain pending, official Adjusted equals Raw, 13,955 Raw bins remain
  open; counter/commit/full-chain DPD Formal and two `q1_tail` attempts remain
  open; FPGA/GT/physical RF signoff not performed.

# 2026-11-06 20:59 SGT - Thermo5 Round 12 waiver What-if coverage audit

- Compared the current GitHub `thermo5` waiver CSV (371 rows, Git blob SHA
  `d3e7eebefb61fef68089101779db70ee647f68fa`) with the local 369-row candidate
  list. The only remote-only IDs, `W-75530ed17d5b396a4e9b` and
  `W-d7cb262894a5aae016b6`, are already Raw URG HITs and remain archived as
  no-waiver-required; there are no local-only IDs.
- Audited all 369 candidates against current source file hashes, product SHA,
  product parameters, exact bin IDs and native URG mapping. Classification:
  361 ELIGIBLE for What-if only, 4 NEEDS_REPROOF, 4 UNRESOLVED, 0 MAPPING_ERROR,
  0 classified REACHABLE. No official row was approved or changed.
- Generated an analysis-only `.el` with 361 exact bins (245 native URG objects)
  and reran Raw and strict What-if URG over the identical Round 12 VDB set (one
  design + 232 tests). Both final jobs exited 0, generated dashboards, had no
  warning lines, and used the same VDB path-list SHA. After normalizing the copied
  analysis `.el` to remove three generated trailing blank lines, strict Adjusted
  URG was rerun with SHA-256
  `9a4c29b2ec8ac8392057621a0d65f43fdd9a40abdda9140623e9a94702ee7fbb`; Raw and
  Adjusted inventories still match the reported counts. The final local execution
  record is `runs/thermo5_tx_round12_waiver_whatif_20261106/final_pair_execution_manifest.json`
  and a portable command/log hash summary is tracked with the evidence.
- What-if results: Branch 524/536 (97.7612%), Condition 657/741 (88.6640%),
  Line 3338/3644 (91.6026%), Toggle 91288/104480 (87.3737%), FSM states 13/13
  and transitions 22/22. Exact remaining OPEN bins: 13,594 (12 Branch, 84
  Condition, 306 Line, 13,192 Toggle). The 13,192 Toggle bins were audited by
  root cause; no URG range/counting artifact was confirmed. Fixed pair-1 and
  active-tap groups remain only review candidates and were not excluded.
- Added the comprehensive What-if report and row-level candidate, exact-bin,
  toggle, reconciliation, and SHA evidence under
  `docs/verification/thermo5-tx-round12-waiver-what-if-20261106.md` and
  `docs/verification/data/thermo5-r12-whatif-20261106/`. Updated the active
  execution frontier. Product RTL, test set, compile settings, official waiver
  CSV and official `.el` are unchanged.
- Checks: current source SHA matched all 369 candidate source hashes; exact
  URG denominator deltas matched 101 Branch + 108 Condition + 152 Line bins;
  the post-What-if ledger reconciled to 13,594 bins. Final URG Raw and Adjusted
  each exited 0 with dashboards and zero warnings. No VCS regression rerun was
  needed; existing Round 12 VDBs were reused unchanged. Full Linux DV remains
  OPEN and this What-if is NOT OFFICIAL SIGNOFF.

# 2026-11-06 18:49 SGT - Thermo5 TX Linux DV closure Round 12

- Rechecked the integrated `thermo5` base `73577475230a9c4e51273ac7071437f0a7373d48`.
  The closure branch source `a03c2ddf2b997a3aff7ea54acdd2f6e2f6cdcce0` is three
  verification-only commits ahead; all 21 product RTL hashes match the base.
- Closed Gate 1 functional criteria at the tested source: 230 legal and two
  expected-negative product tests pass; System Random 110/110, DPD/Gain/Profile
  60/60, randomized Reset/COMMIT 24/24 each, Python 64/64, all 436 legal
  functional bins across 16 groups, seven system crosses, empty Expected
  Queues, and six direct SV scoreboard mutations detected.
- Rebound the Waiver Pipeline after refreshing its audit and regenerated Raw
  and Adjusted URG from the same 232 test VDBs plus the product DUT VDB. Results
  remain identical with no active Exclusions: Branch 524/637, Condition
  657/849, Line 3338/3796, Toggle 91288/104480; FSM states 13/13 and
  transitions 22/22. The gate remains `RAW_100_OPEN`.
- Reclassified two historical waiver rows as covered by current Raw URG and
  archived them. Of the 369 remaining candidates, 0 are approved, 0 rejected,
  and 0 Exclusions are active. Independent Reviewer approval has not occurred.
- Refreshed the current-source gap ledger: 13,955 open exact records in 415
  root-cause tasks. The plan's inherited task count is 416; this discrepancy
  remains open. Legal-only assertion regression has zero failures; two
  `q1_tail` properties remain without attempts.
- Ran VC Formal at the current source: DPD counter budget is PASS in its scoped
  harness; AXI-Lite outstanding saturation/underflow remains INCONCLUSIVE;
  clean-worktree DPD Identity output-under-stall composition passes at local
  one-tap scope (41 lemmas, four assertions, four Covers), not full-chain.
- Changed files: Waiver audit utility/test and current ledger; Round 12 source,
  compile, VDB, URG, gate, assertion, Formal and candidate evidence; final
  closure report; execution frontier. No product RTL or frozen algorithm was
  changed. VDBs and full simulator logs remain under ignored `runs/`.
- The candidate audit now binds fixed-configuration source context to the
  product Compile Manifest and writes the waiver ledger with LF endings. The
  compile manifest, candidate audit, waiver pipeline and same-input dual URG
  were regenerated after this correction; the 232 test VDBs and design VDB are
  unchanged.
- Checks: `python3.12 -m unittest tools.hw.tests.test_thermo5_tx_waiver_candidate_audit tools.hw.tests.test_thermo5_tx_coverage_gate` — 10 tests PASS; fail-closed Coverage Gate rerun — `RAW_100_OPEN` as expected (exit 0); all Round 12 evidence JSON parses; all indexed artifact hashes match; `git -c core.whitespace=-blank-at-eof diff HEAD --check` PASS. `blank-at-eof` is excluded only because the source-bound Formal snapshots are byte-for-byte copies of the archived proof text. The Gate was not invoked with `--require-closed`, because open code/assertion bins and unapproved waiver candidates remain.
- Signoff: Functional Gate 1 PASS; Full Linux DV remains OPEN. Real XPM/GT
  Wizard, integrated CDC/RDC, Vivado PPA/timing/power and physical RF/QAM256
  are NOT_RUN.
- Report: `docs/verification/thermo5-tx-linux-final-closure-round12-20261106.md`.

# 2026-11-06 15:18 SGT - Complete Thermo5 branch consolidation

- Merged PR #40 (`f8b14df743eeb6facfd0378b402f1670a6cf9b0f`) and PR #41
  (`8fddad5ba59814d9a0b95a9d94b88e7036efc16f`) into `thermo5`; final tree is
  `76b082af1c94a1082f3c68cc64fa42c1b63c6838`.
- Revalidated the final merged source against all 96 Round 11 compile-input
  hashes and 21 product RTL hashes: all match. Frozen TX RTL/algorithm was not
  changed.
- Ran the post-merge Linux matrix: Generic FIFO VCS, AXI-Lite product VCS,
  System Random 110/110, DPD/Gain/Profile 60/60, randomized Reset 24/24,
  randomized COMMIT 24/24, and Python reference tests 64/64 all PASS.
- Preserved the validated same-manifest Raw/Adjusted URG result: Branch
  524/637, Condition 657/849, Line 3338/3796, Toggle 91112/104480, FSM
  states 13/13 and transitions 18/22. Legal applicable Functional Coverage
  is 436/436; all seven named system crosses remain closed. No waivers or
  exclusions were applied; gate remains `RAW_100_OPEN`.
- Commented and closed PRs #27–#39 as superseded by #40/#41. Original remote
  branch refs remain recoverable. Kept long-lived branches, dirty Formal
  worktree, and stash. The available GitHub connector has no branch deletion
  action; no force push or ref deletion was attempted.
- Added the post-merge report and machine-readable source/run manifest. Logs,
  VDBs, traces, and URG outputs remain under ignored `runs/`; they were not
  added to Git.
- Checks: six post-merge regression suites PASS; 96 source file hashes and 21
  product RTL hashes match; JSON evidence parses; `git diff --check` PASS.
  Outstanding-counter Formal is INCONCLUSIVE; 371 waiver candidates remain
  pending; direct SV scoreboard mutation, real XPM/GT Wizard, Vivado PPA, and
  physical RF/QAM256 remain open or not run.
- Report: `docs/verification/thermo5-branch-consolidation-postmerge-20261106.md`.

# 2026-11-06 - Thermo5 Branch Consolidation Audit

- Fetched and inventoried all remote/local branches, PR refs, seven worktrees,
  and the existing stash. Preserved the one dirty full-chain Formal/coverage
  worktree and the Round 11 stash.
- Audited PR #27–#39 against PR #41 using exact blob comparisons and per-file
  reverse-patch checks. All 404 changed paths are present in the candidate
  tree; evolved files are recorded as context differences, not treated as
  integrated solely because their paths match. Reviewed parallel PR #36/#37
  Formal evidence and recorded their INCONCLUSIVE/scoped limits.
- Reviewed PR #40/#41 source roots, history, GitHub checks and review state.
  No product RTL, MATLAB, synthesis, or FPGA sources changed. Both heads have
  passing `hygiene`/`syntax` checks; licensed DV is skipped. PRs remain
  unmerged pending final post-merge regression.
- Replaced machine-specific workspace paths in evidence/documentation with
  repository-relative or generic tool-root references. VDB identities and
  recorded content hashes were not changed. Cleaned report-header trailing
  whitespace.
- Added the branch audit report and machine-readable manifest. Remote branch
  refs are preserved; this environment lacks an authenticated deletion path.
- Checks: branch/PR inventory and ancestry audit; exact file/blob and
  reverse-patch comparison; static credential-marker scan; changed JSON files
  parse; `git diff --cached --check` passes. No force push or branch deletion
  was performed.

# 2026-11-06 - Thermo5 TX Final Verification Convergence Round 11

- Published Round 11 code commit `cd9532a7d805f2f60250f2ef687a15711a9c485e` on
  `codex/thermo5-final-verification-round11`; its source tree `244b49c4daf1561806d7f02d6dfb560227757571` exactly
  matches the local simulation commit `d823654cba715e9093bb8cc08e6d819e8ae1365f`. Opened Draft PR
  [#41](https://github.com/cwu766485-ctrl/dsm_ip/pull/41), stacked on PR #40; GitHub reports it mergeable and it remains unmerged. The report/evidence use PR #40 HEAD
  `330815a5db5a26af50de81aff0c304dea714ead3`. Confirmed PR #40 includes all
  255 unique paths touched by PRs #27–#39 within its 266-path diff; it remains
  Draft/Open and was not merged.
- Reconciled the previous 195-path / 193-test URG discrepancy: all 193 test
  entries are present and the other two inputs are design VDBs. The refreshed
  Raw/Adjusted package uses 449 test VDBs plus one fresh design VDB. The 231
  retained VDBs match the current 96-file compile-input content fingerprint;
  218 VDBs came from fresh Round 11 runs.
- Updated event-based Functional Coverage semantics to use Reset Epoch and
  Packet ID for Source Gap/FIFO Full/PA Stall and RUN/Prefill/Source Gap, and
  strict STOP < TLAST < Drain ordering. The cross-packet and TLAST-before-STOP
  negative checks passed. All seven named scenario crosses are fully hit.
- Fresh Linux runs passed: Generic FIFO core VCS, AXI-Lite product VCS, 110
  System Random cases, 60 DPD/Gain/Profile cases, 24 Reset and 24 COMMIT
  trials, and Python tests 64/64. Frozen product RTL and algorithm were not
  modified.
- Refreshed DUT-only Raw and Adjusted URG from the same VDB manifest. Results
  are Branch 524/637, Condition 657/849, Line 3338/3796, Toggle 91112/104480,
  FSM states 13/13 and transitions 18/22. Raw equals Adjusted because there
  are zero approved waivers and zero active exclusions. Legal Functional
  Coverage is 436/436; 371 waiver rows remain pending. The gate remains
  `RAW_100_OPEN` with 14,135 open code records in 416 tasks.
- Assertion audit separates legal tests (13 success, zero failures, two
  uncovered and two without attempts) from two expected-negative VDBs, which
  have three checker-confirmed assertion failures. The two legal `q1_tail`
  instances remain unattempted. AXI-Lite config Formal is a focused PASS;
  counter-guard Formal remains INCONCLUSIVE. Scoped q1_tail and DPD Identity
  results remain OPEN for Raw/full-chain signoff. Direct SV Unified Scoreboard
  mutation injection remains OPEN; Python trace mutation checks passed.
- Added the report, clean-source manifest, itemized VDB merge inventory,
  functional bin audit/detail, open-bin ledger and grouped tasks under
  `docs/verification/thermo5-r11/`. Full logs/VDBs/URG reports remain ignored
  under `runs/`; their hashes are indexed in the Round 11 JSON evidence.
- Checks: six listed regression suites PASS; current 96 compile-input hashes
  match; all 21 product RTL hashes match; seven exact cross bin totals verified;
  Round 10 VDB reconciliation validated; evidence JSON parses; `git diff
  --check` PASS. No RX, AI-DPD, XPM, GT Wizard, Vivado or physical RF/QAM256
  run was performed.
- Report: `docs/verification/thermo5-tx-final-verification-round11-20261106.md`.

# 2026-11-05 17:30 SGT - Refresh TX Raw coverage and audit waiver candidates

- Re-ran URG on the current retained product inventory (195 unique test-VDB
  paths plus one design VDB; dashboard reports 193 test records). Raw project
  RTL coverage is Line 3317/3796 (87.38%), Condition 631/849 (74.32%), Branch
  503/637 (78.96%), Toggle 82308/104480 (78.78%), FSM states 13/13 and
  transitions 15/22 (68.18%); DUT assertions are 13 successes, 2 uncovered,
  2 without attempts and zero failures.
- Audited all 371 waiver rows against current Raw bins and native URG entries.
  Generated a non-approved Adjusted report from the same VDB input set with
  84 exact Condition and 14 exact Branch exclusions; Adjusted is Condition
  631/765 (82.48%), Branch 503/623 (80.74%), with Line/Toggle/FSM/Assertions
  unchanged. URG dashboard score is 77.76% Raw / 79.42% Adjusted.
- The official waiver ledger remains unchanged: 371 PENDING, zero approved,
  zero official active exclusions; gate remains `RAW_100_OPEN`. Kept 88 EF2
  Branch candidates OPEN after URG checksum warnings, 37 Line candidates OPEN
  after a 37-directive probe reduced the denominator by 153, 141 candidates
  OPEN due no unique native mapping, 4 stale Formal candidates OPEN and 3 CDC
  Formal candidates OPEN pending parent mapping review. These are not counted
  in the Adjusted report.
- Added `docs/verification/thermo5-tx-coverage-waiver-review-round10-20261105.md`,
  its JSON evidence and the row-by-row CSV review ledger. Updated the execution
  frontier. Product RTL and frozen algorithm were not changed; RX and AI-DPD
  were not touched.
- Checks: Raw and Adjusted URG V-2023.12-SP1 completed with exit 0. Final
  Adjusted URG log has no `UCAPI-EL-MCM`/Warning entries. The isolated Line
  scope probe completed with exit 0 and no warnings. VCS simulations were not
  rerun; existing VDBs were reused. The 195-input/193-URG-test accounting
  difference and mixed-campaign provenance remain open.
- Run evidence and hashes are recorded in
  `docs/verification/data/thermo5-tx-coverage-waiver-review-round10-20261105.json`;
  VDBs and URG reports remain in ignored `runs/thermo5_tx_closure_current/`.

# 2026-11-05 16:30 SGT - Isolate outstanding underflow Formal goal

- Re-ran the product-bound underflow guard as a single fully qualified Formal property. VC Formal returned `INCONCLUSIVE(depth=56)` after 304 seconds; the targeted Cover was not requested and no reachability conclusion was made. The guard remains OPEN. The full combined counter harness remains `INCONCLUSIVE` with both target Covers unresolved.
- Reconciled the two available full-product Raw snapshots in the Round 2 report: the accepted integrated report baseline is 524/637 Branch, 657/849 Condition, 3338/3796 Line, 91112/104480 Toggle; a distinct retained Round 9 mixed-provenance VDB package reports 525/637, 658/849, 3351/3796, 84340/104480. Neither is silently merged into the new scenario VDBs.
- Evidence and hashes are recorded in `docs/verification/data/thermo5-tx-open-closure-round2-20261105.json`. No RTL or algorithm changes.

# 2026-11-05 16:18 SGT - Close named TX scenario crosses and refresh Formal root cause

- Added three event-sampled system cross covergroups for source-gap/PA-stall/FIFO-full, RUN/prefill/source-gap, and STOP/TLAST/Drain. VCS/URG system-random campaign passed 110/110 and reported each exact new cross as 1 expected, 0 uncovered, 1 covered. Combined with Round 1 exact DPD/gain/profile, COMMIT/boundary/stall, Reset/pending-COMMIT, and STATUS/COMMIT/STOP bins, all seven named scenario families are closed for the exercised matrix; this is not every Cartesian combination.
- Live independent Python EF2 checking passed 178 legal UVM cases with zero lane mismatches; expected-negative EF2 mutation was detected. Python tests passed 62/62.
- Fresh legal Centered-Cubic frame-marker Formal proved both `q1_tail` assertion antecedents unreachable for both product interpolation stages, with non-vacuous legal-context proofs and positive legal frame/tail witnesses. No URG Exclusion or Waiver was approved; simulation assertion attempts remain absent.
- Re-ran product-bound outstanding-counter Formal. Runner returned INCONCLUSIVE: assertions and two target guard Covers did not resolve at depths 34-50, though source/core/output activity and arbitrary source-bubble Covers were witnessed. Counter guard bins remain OPEN. Full-chain DPD Identity proof also remains INCONCLUSIVE/OPEN.
- Canonical full-product Raw/Adjusted inventory was not merged with these scenario VDBs. Coverage remains Branch 524/637, Condition 657/849, Line 3338/3796, Toggle 91112/104480; 371 waiver candidates pending, zero approved, zero active exclusions; `RAW_100_OPEN`.
- Real XPM, GT Wizard, Vivado PPA/timing, and physical RF/QAM256 checks remain NOT_RUN. Product RTL, frozen algorithm, RX and AI-DPD were unchanged.
- Evidence: `docs/verification/thermo5-tx-open-closure-round2-20261105.md` and `docs/verification/data/thermo5-tx-open-closure-round2-20261105.json`; run details under ignored `runs/thermo5_open_closure_round2_20261105/`, `runs/thermo5_q1_tail_formal_20261105/`, and `runs/thermo5_axil_outstanding_round2_20261105/`.

# 2026-11-05 15:42 SGT - Close live EF2 checks and refresh TX scenarios

- Added independent Python-generated EF2 lane sidecars to the UVM Unified
  Scoreboard. Online comparison passed across 110 system-random packets, 60
  DPD/gain/profile cases and 8 COMMIT-boundary cases; a mutated expected EF2
  lane was detected by the checker in a separate expected-negative run.
- Updated COMMIT runners to generate the EF2 sidecars their online checker
  requires. Repaired the long STOP test to send one 64-beat packet and apply
  PA partial-ready stall only after accepted TLAST while Drain remains active.
- VCS system-random campaign passed 110/110 with URG merge PASS; DPD matrix
  closed 60/60 exact cross bins; randomized control passed 8 Reset and 8
  COMMIT cases with exact URG crosses 4/4, 2/2 and STATUS/COMMIT/STOP 1/1.
  Long STOP passed 64 source beats and drained 112 PA words; independent Python
  trace replay matched CDC, EF2 and PA 112/112 with no underflow.
- Python tests passed 62/62. No product RTL, frozen algorithm, RX or AI-DPD was
  changed. Canonical Raw/Adjusted coverage was not refreshed because this
  round's VDBs were not merged with the full canonical inventory; it remains
  Branch 524/637, Condition 657/849, Line 3338/3796, Toggle 91112/104480.
  Waivers remain 371 pending / 0 approved; `RAW_100_OPEN` remains active.
- P2 is still partial: source-gap/PA-stall/FIFO-full and RUN/prefill/source-gap
  are trace-observed but not exact URG cross bins; STOP/TLAST/Drain has directed
  checking but no dedicated three-way URG bin. P3 remains open: two DUT
  `q1_tail` assertions have no attempts, DPD Identity and outstanding-counter
  Formal remain inconclusive, and vendor/physical RFSoC validation is not run.
- Evidence: `docs/verification/thermo5-tx-open-closure-round1-20261105.md` and
  `docs/verification/data/thermo5-tx-open-closure-round1-20261105.json`. Raw
  logs, traces, VDBs and URG reports are SHA-indexed under ignored
  `runs/thermo5_open_closure_round1_20261105/`.

# 2026-11-05 00:06 SGT - Integrate staged TX Oracle and refresh final status

- Added an independent trace-stage Oracle for source-to-CDC samples and
  reconstructed Centered-Cubic/DPD data at the EF2 input, retaining the
  independent four-plane PA model. Added corruption checks for CDC and EF2
  stages; no RTL or product algorithm changed.
- At implementation SHA `7e1ab1930921be1b293d8c59323611ef0b3f9359`,
  Python reference tests passed 61/61 and 228 retained traces passed stage
  replay: 13,328 CDC, 13,328 EF2, and 13,328 PA words; zero unexpected
  underflows. Fresh Generic-FIFO core and AXI-Lite product VCS regressions
  passed under VCS V-2023.12-SP1.
- Refreshed current integration report, evidence JSON, execution frontier, and
  pointer from the older Linux-system signoff. The local integration branch
  is not pushed or merged to `thermo5`.
- Current coverage remains Raw=Adjusted: Branch 524/637, Condition 657/849,
  Line 3338/3796, Toggle 91112/104480; 371 waiver candidates remain pending,
  zero approved. P1 online EF2 checking, complete system crosses, outstanding
  Formal, and legal assertion attempts remain open. Real XPM, GT Wizard,
  Vivado timing/PPA and physical RF/QAM256 signoff remain not run.
- Checks: Python suite 61/61 PASS; stage trace replay 228/228 PASS;
  `py_compile` and `git diff --check` PASS; Generic-FIFO VCS regression PASS;
  AXI-Lite product VCS regression and URG merge marker PASS. Reparsed current
  Raw URG Functional Coverage detail: 412/412 legal rows PASS across 206
  distinct bins; 4 illegal-test-only and 24 URG-excluded rows remain separately
  classified. An older detail log was stale relative to the current URG and is
  superseded by the fresh parse.
- Evidence: `docs/verification/thermo5-tx-final-integration-20261104.md` and
  adjacent `data/thermo5-tx-final-integration-20261104.json`; full logs remain
  under ignored `runs/thermo5_final_integration_7e1ab19/` and trace replay
  evidence under ignored `runs/thermo5_final_integration_d2b5a12/final_recheck/`.

## 2026-11-04 11:20 SGT - Clean Thermo5 generated simulation databases

- Ran `make -C dv/uvm/sim clean` after preserving the Round 9 coverage reports,
  gate result, logs, vectors and manifests. The target removed 1,856 generated
  `.vdb` directories across the repository, including all 18 VDBs shown in the
  cleanup request, plus simulator/Formal scratch directories and waveforms.
- Verified zero `.vdb` directories remain and confirmed the Round 9 gate JSON
  and reset-sweep log remain available. VDB hashes and inventory remain in the
  manifests; regenerate the VDBs before running URG again.
- Checks: `make -C dv/uvm/sim clean` exit 0; requested VDB absence check PASS;
  retained signoff artifacts check PASS. No tracked RTL changed.

## 2026-11-04 10:45 SGT - Thermo5 TX Round 9 current-source Linux signoff refresh

- Recompiled the frozen TX product profile with VCS V-2023.12-SP1 and reran the
  targeted AXI-Lite reset sweep from the current verification worktree. Four
  partial-DSP-frame resets and five CDC residual resets passed full four-plane
  bit-true replay; underflow, predictor mismatch and UVM warning/error/fatal
  counts were zero. The product RTL remained at SHA
  `1236d49c72360aa62e316aea147528d93a1b3705`.
- Rebound all 371 waiver candidates to the Round 9 Raw gap ledger, product
  compile manifest, VDB/report manifest and current Formal review. The
  fail-closed audit passed: 361 configuration and 10 Formal candidates remain
  PENDING; zero approved/rejected, zero active URG exclusions. Re-ran Raw and
  Adjusted URG from the same one design VDB plus 248 ordered test VDBs and
  reran the coverage gate. Raw equals Adjusted and the gate correctly reports
  `RAW_100_OPEN`.
- Current code coverage: Branch 525/637, Condition 658/849, Line 3351/3796,
  Toggle 84340/104480; FSM states 13/13 and transitions 22/22. Legal
  applicable Functional Coverage is 392/392 across 12 groups. The exact Raw
  ledger contains 20,888 OPEN records in 456 groups; no hit, waiver, or
  exclusion was fabricated.
- Legal-only Assertions: 13 success, zero failures, two uncovered and two
  without attempts (`q1_tail` on each interpolator stage). Two expected-negative
  assertion failures are retained only in the union inventory and are not
  mixed into legal assertion failures.
- Checks: exact product VCS compile PASS; product AXI-Lite config test PASS;
  reset sweep PASS; Generic-core seven-case targeted regression PASS (retained
  evidence); hardware utilities 43/43 PASS; Python integer reference 59/59
  PASS; waiver candidate audit/pipeline PASS; same-list Raw/Adjusted URG PASS;
  fail-closed gate PASS with `RAW_100_OPEN`. Formal counter guards and full-chain
  DPD Identity remain INCONCLUSIVE.
- Added the Round 9 machine-readable signoff index and human-readable report;
  updated the long-lived signoff, execution frontier and tracked waiver CSV.
  Exact paths and SHA-256 hashes are in
  `docs/verification/data/thermo5-tx-linux-signoff-round9-20261104.json`.
- Remaining Linux OPEN: 20,888 code records, two counter guard branches, two
  legal `q1_tail` no-attempt assertions, full-chain DPD Identity Formal, and
  source-gap/underflow contract. Real XPM, GT Wizard, FPGA PPA/routed timing
  and physical RF/QAM256 remain outside Linux signoff.

## 2026-11-04 06:22 SGT - Add Thermo5 TX passive observers and event bus

- Based on PR #38 head `184c68b6d704998f5126a75a8f86d7577bb69a1a`, added CDC,
  DSP-boundary, and EF2-input passive monitors plus a typed analysis-port
  event bus for accepted AXIS, AXI-Lite, PA, and internal observations. Routed
  the stream to event-kind Functional Coverage and JSONL Trace; internal DUT
  values remain diagnostic and are not used as oracle expected values.
- Added source/PA/AXI-Lite epoch metadata, exposed CDC and EF2 input payloads to
  the verification interface, and connected Control Agent into the Virtual
  Sequencer. Broadened the Make test-marker check to accept test-specific
  `THERMO5_*_PASS` markers.
- VCS V-2023.12-SP1 product configuration compile and AXI-Lite random packet
  seed 491802 passed: source/CDC/EF2/PA events 32/56/56/56, 10 event kinds
  sampled, UVM errors/fatals 0, predictor mismatches 0. Python JSONL Oracle
  replay passed 56/56 words with zero underflow; Python tests passed 60/60.
- The non-AXI bit-true full-stream test also passed at seed 491803 with UVM
  errors/fatals 0 and 56/56 PA words checked against the static bit-true
  scoreboard.
- No product RTL or algorithm changed. This is not final system signoff:
  dynamic expected-queue checking, stage-level independent comparisons,
  complete system-random cross coverage, merged Raw/Adjusted URG, Formal and
  Mutation closure remain open. Logs and Trace are ignored under `runs/`; the
  committed evidence manifest records their hashes.
- Report: `docs/verification/thermo5-tx-observation-bus-round1-20261104.md`.

## 2026-11-03 - Formal disposition of Generic-FIFO core_data_empty Condition

- Added a source-bound Formal harness for Raw Condition `TXB-3b8b5df27b5b204fbb04` / Raw record `43024ee4b07d2164b0a2` at `dsm_axis14_to_core8_cdc.sv:113`. With Generic FIFO, `rd_valid` is exactly the inverse of `rd_empty`; the condition tuple `0/1/1/1/1` is unreachable.
- VC Formal V-2023.12-SP2 on clean code SHA `dffcd94f95ed6dd455dd892b49391e102594cb4b` passed 3/3 assertions (2 non-vacuous) and 3/4 Covers; the exact target Cover is uncoverable. Zero selected setup violations and zero black boxes.
- Raw/Adjusted URG was not rerun. The Raw bin remains unhit and retained; no waiver was approved and no `.el` exclusion was generated. The `RAW_100_OPEN` baseline is unchanged.
- Added the formal report/evidence and scoped runner job; updated the active frontier, signoff and Formal README. `py_compile`, JSON validation and `git diff --check` pass.
- Evidence: `docs/verification/thermo5-tx-cdc-data-empty-formal-20261103.md` and adjacent JSON.

## 2026-11-03 20:27 SGT - Extend outstanding-counter capacity Formal investigation

- Added a legal AXIS source-valid input with arbitrary source bubbles and the
  required hold-VALID-until-handshake assumption. PA stalls remain arbitrary;
  no maximum source-gap or PA-stall bound is imposed.
- Added candidate source-bound pipeline-capacity assertions and a bubble Cover.
  A prior generated-array EF2 hierarchical reference was diagnosed by VC Formal
  as UNDRIVEN and removed; it was a harness resolution defect, not evidence of
  a product counterexample.
- VC Formal V-2023.12-SP2 completed in 311.08 seconds with zero selected setup
  issues, zero black boxes, and a non-vacuous source-hold assumption. Source,
  core, output, and arbitrary-bubble Covers reached. All five assertions and
  both exact saturation/underflow Covers remain INCONCLUSIVE (depths 34-46).
  The two Raw Branch roots remain OPEN; no waiver is supported.
- Raw URG was not rerun because this Formal-only harness change does not create
  URG hits. Coverage is unchanged at Branch 525/637, Condition 658/849, Line
  3351/3796, Toggle 84340/104480, FSM 13/13 states and 17/22 transitions,
  Functional 392/392; zero approved waivers, zero exclusions, `RAW_100_OPEN`.
- Added exact run/source hashes and disposition in the outstanding capacity
  report/evidence JSON; updated the Linux signoff and execution frontier. No
  product RTL or algorithm changed.
- Checks: VC Formal ran to completion but closure result is INCONCLUSIVE;
  Python `py_compile`, evidence JSON parse, and `git diff --check` PASS. Full
  VCS/URG regression was not rerun. Remaining: prove component conservation
  contracts and compose them, otherwise keep both target bins OPEN.

## 2026-11-03 18:48 SGT - Prove one-tap Identity DPD output under backpressure

- Added a dedicated VC Formal harness and source-bound runner for the frozen
  one-tap Q14 Identity DPD profile. The flow proves 41 internal pipeline
  lemmas in the base model, checks their exact inventory, then promotes only
  those base-proven facts; the four final I/Q latency and saturation goals
  remain active in the composed proof.
- Fresh VC Formal V-2023.12-SP2 run on clean commit
  `e21c1ece205b633809e1dfd84d275936294b6378`: base 41/41 internal lemmas
  proven; composed 4/4 final assertions proven; 4/4 endpoint/stall/recovery
  Covers reached. The source-hold assumption is non-vacuous; setup violations
  and black boxes are zero. A fail-closed auditor binds reports, harness,
  runner, Tcl, RTL hashes, and run commit.
- Added the scoped Formal report and machine-readable evidence, and updated the
  Formal README, Linux signoff, and active execution frontier. No product RTL,
  simulation input, VDB, Raw URG, waiver, or exclusion changed. Raw remains
  Branch 525/637, Condition 658/849, Line 3351/3796, Toggle 84340/104480,
  FSM 13/13 states and 17/22 transitions, Functional 392/392;
  `RAW_100_OPEN` remains.
- Checks: VC Formal scoped flow PASS; Python syntax/JSON audit PASS;
  `git diff --check` PASS. Full VCS/URG and complete TX product regression were
  not rerun because no simulation sources or coverage inputs changed.
- Remaining: AXI Shadow/COMMIT, mailbox, CDC and active-epoch composition;
  outstanding-counter saturation/underflow remain INCONCLUSIVE/OPEN; the
  current open-bin snapshot has 20,891 code records OPEN, all 371 waiver
  candidates are pending, and there are no approved waivers. Vendor XPM/GT
  Wizard, FPGA PPA and physical RF/QAM256 remain outside Linux signoff.

## 2026-11-03 17:32 SGT - Prove Thermo5 DPD vector output hold under stall

- Added a reproducible VC Formal harness, Tcl flow, runner, and fail-closed
  auditor for the 16-lane `dpd_vector16_memory_poly` output stall-hold contract.
  The 512-bit I/Q payload is split into 16 lane assertions; metadata hold and
  all-lane valid lockstep are checked separately. MAX_TAPS=1 matches the
  product vector shape. Runtime taps, coefficients, payload, metadata, valid
  and ready are unconstrained; no environment assumptions were added.
- Re-ran the exact committed harness with VC Formal V-2023.12-SP2. Result:
  33/33 assertions proven, all 17 lane-payload/metadata properties
  non-vacuous, 3/3 Covers reached, zero black boxes, zero environment
  assumptions, one reset initialization constraint, and zero selected setup
  violations. The audited run took 102.63 seconds.
- The monolithic full-vector property previously remained INCONCLUSIVE at depth
  15 and a later aggregate run at depth 294. The lane decomposition now proves
  the vector leaf's stall-hold protocol; it does not prove Identity arithmetic
  or full-chain COMMIT/CDC/epoch behavior. Full-chain DPD Identity remains
  OPEN/INCONCLUSIVE. No RTL or algorithm changed.
- Raw/Adjusted URG was not rerun because simulation/VDB inputs did not change.
  Raw remains Branch 525/637, Condition 658/849, Line 3351/3796, Toggle
  84340/104480, FSM states 13/13 and transitions 17/22, Functional 392/392;
  zero approved waivers, zero exclusions, and `RAW_100_OPEN`. Formal creates no
  URG hits or denominator changes.
- Added the scoped report and JSON evidence, and updated the Linux signoff and
  execution frontier. Python `py_compile`, JSON parsing and `git diff --check`
  pass; VCS and URG were not rerun. Remaining Raw code bins, counter guards,
  full-chain DPD Identity, pending waiver approvals and vendor/physical signoff
  remain open.

## 2026-11-03 17:05 SGT - Prove two retained TX Raw Condition tuples unreachable

- Ran focused VC Formal V-2023.12-SP2 on the product one-tap DPD ready/valid
  relation and the AXI-Lite `write_fire` response relation. Both exact tuple
  Covers were reported uncoverable; the corresponding implications were
  proven non-vacuously with zero environment assumptions, zero black boxes,
  and zero selected setup violations.
- Bound each result to its exact Not Covered tuple in the same 247-test Raw
  URG report and recorded source, harness, Tcl, Formal log, report, and VDB
  hashes in separate fail-closed audit JSON and closure reports.
- Raw Condition remains 658/849; Raw equals Adjusted, with zero approved
  waivers and zero active `.el` exclusions. The gate remains `RAW_100_OPEN`.
  Two of the 20,893 records in the latest open-bin snapshot now have exact
  `PROVEN_UNREACHABLE` root-cause dispositions; the other 20,891 remain OPEN.
- Updated the active execution frontier and Linux signoff. No DUT RTL,
  algorithm, coverage denominator, or VDB was changed. The separate 512-bit
  DPD payload-hold property remains INCONCLUSIVE at depth 15.
- Checks: focused DPD and AXI-Lite Formal audits PASS; Python audit scripts
  compile and their JSON outputs parse; `git diff --check` PASS. The full UVM
  regression and Raw URG were not rerun because neither simulation inputs nor
  VDBs changed.
- Published as Draft PR #33 on `codex/thermo5-tx-focused-condition-formal-closure`,
  stacked on Draft PR #32 at its exact head; no PR was merged.

## 2026-11-03 16:30 SGT - Rebind TX waiver audit to the latest Formal review

- The current waiver CSV and Round 6 candidate audit were bound to an earlier
  focused Formal Review JSON. After adding the extended counter Formal result,
  reran the source-bound candidate audit against the latest review, product
  compile manifest, same-list 247-test Raw/Adjusted report and Raw open-bin
  ledger.
- Created waiver review Round 7. It rebinds all 371 exact candidate rows:
  361 `CONFIG_UNREACHABLE`, 10 `FORMAL_UNREACHABLE`; every row remains PENDING.
  The fail-closed pipeline reports zero approved, zero rejected, and zero
  active Exclusions. Its generated `.el` contains no directives. Raw remains
  unchanged.
- Added the Round 7 report and machine-readable pipeline audit; updated the
  waiver CSV pointers, Linux signoff, evidence JSON, and execution frontier.
  The latest 247-test Raw metrics remain Branch 525/637, Condition 658/849,
  Line 3351/3796, Toggle 84340/104480, FSM 13/13 states and 17/22
  transitions; functional 392/392. No new VDB was merged.
- Checks: Round 7 candidate audit PASS (371/371); waiver pipeline PASS (371
  pending; no exclusions); hardware utility tests 42/42 PASS; Python compile,
  JSON/hash validation and `git diff --check` PASS. Full UVM regression and Raw
  URG were not rerun because their inputs did not change.
- Remaining: no waiver has independent reviewer approval; 20,893 Raw code
  records remain OPEN in 457 groups; outstanding-counter Formal remains
  INCONCLUSIVE; legal frame-tail no-attempt properties and full-chain DPD
  Identity remain OPEN. Physical/vendor validation remains out of scope.

## 2026-11-03 16:24 SGT - Extend counter Formal and enforce expected-negative assertion checks

- Extended the product-bound outstanding-counter VC Formal effort limit to
  22 minutes (20 minutes per property). V-2023.12-SP2 completed in 1,364.76 s.
  Both guard assertions remain non-vacuous INCONCLUSIVE at depths 231/122;
  both exact guard Covers remain INCONCLUSIVE at depths 196/126. Source/core/
  output activity Covers were reached. There are zero environment assumptions,
  zero black boxes, and zero setup violations. The two Raw Branches remain
  OPEN; no waiver or Exclusion was created.
- Added the extended Formal report and machine-readable evidence index with
  exact property results, source hashes, tool version, run-manifest hash and
  console/property/setup/engine hashes.
- Connected a fail-closed checker to `thermo5-axil-vcs-negative`. The
  integrated target now requires exactly one CDC frame-alignment assertion
  and one frame-tail assertion in each Centered-Cubic stage, zero unexpected
  RTL assertion errors, zero UVM warning/error/fatal, and verified reset
  recovery. The target passed on a fresh compile with seed 420102.
- Updated the Linux system signoff, machine-readable signoff index, and active
  execution frontier. Raw/Adjusted URG inputs and metrics are unchanged;
  Functional Coverage remains 392/392, Branch 525/637, Condition 658/849,
  Line 3351/3796, Toggle 84340/104480, FSM 13/13 states and 17/22
  transitions. There are zero approved waivers and zero active Exclusions.
- Checks: hardware utility suite 42/42 PASS; exact negative VCS Make target
  PASS; Python compile checks PASS; signoff JSON validation PASS; final
  `git diff --check` PASS. No full regression,
  new random seed sweep, RX, AI-DPD, or Vivado run was made.
- Remaining: both outstanding-counter Raw Branches / Formal goals OPEN or
  INCONCLUSIVE; 20,893 code records remain OPEN in 457 groups; 371 waivers
  still PENDING with zero approvals. Full-chain DPD Identity, the two legal
  no-attempt frame-tail assertions, real XPM/GT Wizard, FPGA PPA, and physical
  RF/QAM256 remain outside completed Linux signoff.

## 2026-11-03 15:58 SGT - Separate Thermo5 TX assertion evidence and prove the DPD Identity leaf

- Re-audited the latest 247-test Raw/Adjusted URG inventory. All 247 VDB
  trees are unique: 243 legal-positive, two expected-negative, and two
  additional legal directed cases. The 16-point STATUS-mismatched sweep is
  absent. Raw and Adjusted remain equal with zero approvals/exclusions and
  `RAW_100_OPEN`; code coverage is unchanged from the 246-test checkpoint.
- Replayed the AXI-Lite illegal-frame case with the correct seed-specific
  vectors. It observed exactly one CDC frame-alignment assertion and one
  Centered-Cubic frame-tail assertion in each stage, then verified sticky
  protocol-error clearing by public reset. UVM warning/error/fatal counts
  were zero. Kept its expected assertion failures in a separate URG report
  from the 243-VDB legal-positive assertion report.
- Added a fail-closed expected-negative log checker, connected it to the
  AXI-Lite negative Make target, and added mutation-focused tests for a
  missing stage event, unexpected RTL assertion, and nonzero UVM error.
- Added a local DPD one-tap Identity/no-stall Formal harness. VC Formal proved
  5/5 properties and reached 3/3 Covers with zero black boxes and no
  environment assumptions. This is a datapath leaf result only; arbitrary
  stalls, AXI commit/epoch behavior, and full-chain Identity remain OPEN.
- Added the detailed assertion/DPD evidence report, machine-readable hash
  index, Formal README invocation, updated Linux signoff, and execution
  frontier. No product RTL or algorithm was changed.
- Checks: expected-negative checker PASS; checker unit tests 4/4 PASS;
  hardware utility tests 42/42 PASS; DPD Identity leaf Formal 5/5 assertions
  and 3/3 Covers PASS; 243-positive and one-test negative URG reports PASS.
  The integrated `thermo5-axil-vcs-negative` Make target also PASSed using the
  fresh compile and seed-specific vectors.
  The old misconfigured negative attempt is retained as
  `INVALID_NOT_COUNTED`. Full VCS regression was not rerun.
- Remaining: 20,893 Raw code records in 457 groups, five FSM transitions,
  371 pending waiver candidates, outstanding-counter Formal INCONCLUSIVE,
  and full-chain DPD Identity Formal INCONCLUSIVE. Real XPM/GT Wizard, FPGA
  PPA/routed timing, and physical RF/QAM256 are outside Linux signoff.

## 2026-11-03 14:56 SGT - Thermo5 TX interframe coverage and waiver audit refresh

- Recompiled the frozen Thermo5 AXI-Lite product with the explicit DUT-only
  coverage hierarchy and ran the directed 11-cycle interframe-gap test
  (VCS seed 930833). Both centered-cubic stage pop/push Branches were hit;
  all 112 four-plane output words matched the independent checker, with zero
  Underflow, STATUS mismatch, protocol error, or UVM error.
- Rebuilt Raw and Adjusted URG on the exact same 245-test VDB set. Coverage is
  Branch 525/637, Condition 658/849, Line 3351/3796, Toggle 84180/104480,
  FSM states 13/13 and transitions 17/22; legal applicable functional bins
  are 392/392. Raw and Adjusted match with zero active Exclusions. The ledger
  has 21,053 OPEN records in 457 groups; gate remains `RAW_100_OPEN`.
- Rebound the 371 waiver-candidate audit and zero-approval pipeline to the
  refreshed product configuration. All remain PENDING; zero approved and
  zero `.el` directives. Fixed the coverage-gate schema mismatch and removed
  the candidate-audit tool's hardcoded 244-VDB assumption.
- Rechecked the outstanding-counter Formal result: zero assumptions, zero
  black boxes, two non-vacuous assertions, but both assertions and both target
  Covers remain INCONCLUSIVE. No waiver was approved.
- Updated the Linux signoff report, waiver review round 2, machine-readable
  interframe evidence, and active execution frontier. Product RTL and frozen
  algorithm were not modified.
- Checks: VCS product-hierarchy compile and targeted UVM PASS; same-list
  Raw/Adjusted URG and fail-closed gate PASS; candidate audit PASS (371/371);
  waiver pipeline PASS (0 exclusions); hardware utility tests 38/38 PASS;
  Python reference tests 59/59 PASS; `py_compile` and `git diff --check` PASS.
  Full UVM regression was not run.
- Remaining: two counter-guard Branches and Formal goals OPEN/INCONCLUSIVE;
  21,053 OPEN code records; two frame-tail assertions without attempts; DPD
  Identity Formal inconclusive; no real XPM/GT Wizard, FPGA PPA, or physical
  RF/QAM256 signoff.

# 2026-11-03 12:53 SGT - Rebind and audit the 371 Thermo5 TX waiver candidates

- Started an independent waiver-review round on
  `codex/thermo5-tx-waiver-audit-round1`, based on Draft PR #30's exact head
  `08061386900e5ae2c9f692dcf7e85d849623f818`. No historical PR was merged.
- Rebound all 371 CSV candidates to unique current Raw Bin IDs, instances,
  source locations, source hashes, the exact product compile manifest, and the
  same-list Raw/Adjusted URG and VDB manifests. The audit classified 361 as
  fixed-configuration candidates and 10 against exact archived Formal proofs.
  No candidate was marked reachable or unresolved; this does not close any
  Raw bin or authorize exclusion.
- Re-derived each fixed-configuration proof from the present parameter chain
  (including instance parameter blocks) and required every chain file to be
  present in the compiled-source manifest. Formal activity witnesses are
  checked against the archived console. The fail-closed pipeline accepted all
  371 as pending: 0 approved, 0 rejected, 0 active `.el` exclusions. Raw and
  Adjusted remain identical.
- Added the structured candidate audit, compile/VDB/URG manifests, archived
  Formal snapshots, review report, source-bound candidate columns, and a
  parameter-tamper negative test. Product RTL, testbench behavior, and
  denominators were unchanged.
- Checks: compile-manifest generation PASS; candidate audit 371/371 PASS;
  waiver pipeline PASS; hardware utility tests 34/34 PASS; Python compileall
  and `git diff --check` PASS. VCS/URG/VC Formal were not rerun because their
  RTL, testbench, VDB, and report inputs did not change; existing Formal proofs
  were revalidated from archived logs and current source hashes.
- Current Raw remains `RAW_100_OPEN`: Branch 523/637, Condition 656/849,
  Line 3337/3796, Toggle 84180/104480, FSM states 13/13 and transitions
  17/22; 21,071 code records remain open in 475 root-cause groups. All 371
  candidates still require independent review. Outstanding counter and DPD
  Identity proofs remain INCONCLUSIVE.
- Detailed report and machine-readable evidence:
  `docs/verification/thermo5-tx-waiver-review-round1.md` and
  `docs/verification/data/thermo5-tx-waiver-review-round1/`.

## 2026-11-03 12:27 SGT - Close legal AXI-Lite STATUS DONE W1C coverage path

- Added a directed STATUS read / DONE W1C / STATUS readback sequence to the
  legal one-tap DPD UVM test. The independent register predictor checks the
  sampled register response; the four-plane Python oracle still checks all 56
  output words. Fixed same-cycle `commit_done`/STATUS-read ordering in the
  monitor-trace oracle and added a corrupted-STATUS mutation test.
- A fresh VCS V-2023.12-SP1 compile and seed 930000 test passed with zero UVM
  errors/fatals, zero predictor mismatches, 17 write-response checks, four
  reads, 56/56 oracle words, and zero underflows. The added VDB hit seven
  exact current-product Raw bins: one Branch, one Line, two Conditions and
  three Toggles in `thermo5_dpd_axi_lite_cfg.sv:264-265` and `cfg_done`.
- Re-ran same-list Raw/Adjusted URG on 244 test VDBs and the positive-only
  assertion/functional report on 242 VDBs. Raw equals Adjusted with zero
  exclusions. Coverage delta from the retained 243-VDB report is +1 Branch,
  +2 Conditions, +1 Line, +3 Toggles; FSM is unchanged. Legal applicable
  functional coverage remains 392/392. Remaining 21,071 code records are all
  OPEN in 475 root-cause groups; 371 waivers remain pending, none approved.
  Gate remains `RAW_100_OPEN`.
- Refreshed the Linux signoff report, machine-readable evidence, and execution
  frontier. Evidence includes VCS/URG commands and versions, exact target bin
  IDs, source/VDB/report/log hashes, and VDB provenance. Historical VDBs were
  reused; the full regression was not rerun.
- Published the reviewable update as Draft PR #30, branch
  `codex/thermo5-tx-w1c-coverage-round2`, stacked on PR #29. The GitHub
  integration publication tree matches the locally reviewed Git tree; no PR
  was merged.
- Checks: Python reference tests 59/59 PASS; hardware utility tests 34/34
  PASS; trace oracle 56/56 PASS with zero underflow; VCS compile and targeted
  UVM PASS; Raw/Adjusted URG and fail-closed coverage gate PASS; no new Formal
  run. No product RTL/default algorithm, RX, AI-DPD, XPM/GT Wizard, or Vivado
  implementation changed.

## 2026-11-02 09:07 SGT - Merge Thermo5 TX closure branches

- Merged PR #24 (`codex/thermo5-coverage-closure-round1`) into `thermo5` at
  `b42986ee31a8af5dc76cf6263454838ec23ba1b6` after both GitHub workflows
  completed successfully.
- Merged PR #25 (`codex/thermo5-system-uvm-phase0-2`) after fixing the
  trace-oracle indentation caught by Actions. Its Python suite passed 51/51;
  the digital-verification and repository-hygiene workflows passed. Merge
  commit: `50d4455a98c18f230ffe83f4263e9b92e652e440`.
- PR #25 remains Phase 0–2 PARTIAL; no DUT code coverage, Formal or Mutation
  signoff is claimed. Its remaining work is recorded in the execution
  frontier and PR description.

## 2026-11-02 09:07 SGT - Add generated EDA artifact cleanup target

- Expanded `make -C dv/uvm/sim clean` to remove VCS/URG coverage databases,
  VC Formal learn/runtime directories, simulator build caches, root-level
  Verdi/VC Formal scratch files, and waveform dumps across the workspace.
- Added `.gitignore` coverage for Verdi configuration, VC Formal logs, VCS
  temporary directories, generic Formal learn directories, and waveform files.
- The cleanup retains `runs/` logs, vectors, manifests, and reports for audit
  and replay.
- Checks previously run: `make -n -C dv/uvm/sim clean`, actual
  `make -C dv/uvm/sim clean`, post-clean scan, and `git diff --check` PASS.
  The cleanup removed 1,323 generated database/cache directories (about
  4.72 GiB), waveforms, simulator executables, and root scratch files.
  VDBs must be regenerated by VCS before another URG merge. No RTL or
  verification behavior changed.

## 2026-11-02 09:03 SGT - Fix PR #25 trace-oracle syntax check

- GitHub Actions reported an `IndentationError` in
  `dsm_refmodel/monitor_trace.py` at the frame-start alignment guard. Restored
  the nested guard indentation without changing oracle behavior.
- Re-ran the full Python reference-model suite: 51/51 PASS; `compileall` and
  `git diff --check` PASS. Refreshed the test-log SHA-256 in the Phase 0–2
  evidence index.
- PR #25 remains stacked on PR #24 until the failing CI check completes on the
  correction commit. No RTL, algorithm, RX, AI-DPD, or Vivado files changed.

## 2026-11-02 00:40 SGT - Refresh final Draft PR #25 status

- Updated the execution frontier after adding reset-ended epoch support. The
  implementation/evidence commit is `f5b4d4c06fe026842ec8624375467dc87460633f`;
  the final frontier/update-log refresh is a documentation-only follow-up on
  Draft PR #25.
- PR #25 remains open and unmerged, targets PR #24's exact head, and has 17
  changed files. The GitHub review snapshot after this refresh reports four
  commits, zero behind, and mergeable. PR #24 also remains open and unmerged.
- No code or verification result changed in this documentation refresh.

## 2026-11-02 00:38 SGT - Validate reset-ended trace epochs against real VCS

- Extended the monitor-trace oracle to accept reset-terminated incomplete
  packets, pad only the offline model's incomplete frame, compare the PA prefix
  actually accepted before reset, and report the remaining model suffix as
  reset-discarded work. Normal epochs still require complete packet/frame
  boundaries and exact output count.
- Ran the existing product AXI-Lite residual reset sweep: five legal residual
  resets followed by a complete replay, zero underflow, zero UVM errors/fatals,
  and zero predictor mismatches. The real JSONL trace compared six epochs with
  9/7/5/8/6/56 PA words (91 total); reset suffix counts were 33/35/37/34/36.
- Added positive and corrupted-prefix Python tests. The full Python suite now
  passes 51/51; `compileall` passes. The reset VCS log, trace, and replay log
  hashes are indexed in `docs/verification/data/thermo5-system-uvm-phase0-2-evidence.json`.
- Remaining: resets that interrupt a partially assembled DSP frame, timed
  source-gap behavior, Python STOP/Drain state assertions, independent core
  STATUS prediction, Formal/Mutation of the new checker, and DUT code coverage.
  No DUT RTL or algorithm changed.

## 2026-11-02 00:32 SGT - Publish Thermo5 TX System UVM Phase 0–2 Draft PR

- Published `codex/thermo5-system-uvm-phase0-2` as Draft PR #25 targeting the
  exact PR #24 head `98d4fda026628b1f818c34937b3afd5c93fefa95`. The initial
  publication commit is `a143b5ca00b14e9109b6080f002715ef20064d94`; GitHub
  reports one commit ahead, zero behind, 17 files, mergeable, and unmerged.
- GitHub tree SHA `95655221387a3f7a52ab34f8b6a07be2ccae2b72` was compared with
  the local reviewed tree and matched exactly. The local Git credential helper
  could not push from WSL, so the connected GitHub integration published the
  exact tree. A transfer-size truncation was detected by the tree comparison,
  corrected before opening the PR, and the final tree matches the reviewed
  local commit byte-for-byte.
- PR #24 remains open, draft, mergeable, and unmerged. No PR was merged or
  branch deleted. The current next action is to close the documented Phase 2
  gaps before Phase 3.

## 2026-11-02 00:27 SGT - Thermo5 TX System UVM Phase 0–2 initial implementation

- Added the TX transaction/frame/packet/reset contract, monitor-driven AXI-Lite
  register predictor, JSONL transaction recorder, Python monitor-trace oracle,
  trace contract tests, and a machine-readable evidence index. Kept changes on
  a separate branch stacked on PR #24; no PR was merged.
- Audited STATUS prediction and replaced the stale masked-status description:
  the predictor compares BUSY, DONE, ERROR, RUN_ACTIVE, and DRAINING at the AR
  sampling edge. It models the synchronized view from observed core signals;
  directed STOP/Drain checks remain the independent core-state check.
- The register-only VCS regression initially reported read functional coverage
  95.2%. Added CONTROL (0x00) readback and reran the focused VCS compile/test:
  write/read/reset coverage is 100%/100%/100%, 52 writes and 48 reads checked,
  zero predictor mismatches, zero pending transactions, and zero UVM errors or
  fatals. Log SHA-256 values are in
  `docs/verification/data/thermo5-system-uvm-phase0-2-evidence.json`.
- Replayed the clean two-packet product STOP/Drain/Restart trace: 64 accepted
  source beats, two TLASTs, 112 PA words, 112/112 Python bit-true matches,
  STOP/Restart cover 100%, and no underflow. Kept the four-tap candidate trace
  and one-tap saturation/finite-source diagnostic separate: each matches
  56/56 output words but reports an underflow.
- Checks: Python reference suite 49/49 PASS; `compileall` PASS; normal trace
  oracle PASS; candidate and stress traces pass data comparison with explicit
  underflow classification; `git diff --check` PASS. No DUT code coverage,
  Formal, Mutation, Verdi GUI, RX, AI-DPD, or Vivado run was made.
- Status: Phase 0 complete; Phase 1 focused protocol/predictor test PASS; Phase
  2 initial oracle plus directed-trace consistency PASS, but overall P0–P2 is
  PARTIAL. Dynamic random transaction generation, timed source-gap behavior,
  mid-frame reset recovery, Python STOP/Drain assertions, and an independent
  core STATUS model remain OPEN. The next action is a separate stacked PR, then
  targeted closure of these Phase 2 gaps before Phase 3.

## 2026-11-01 19:22 SGT - Thermo5 TX Coverage Closure Round 1 audit

- Added an exact Raw URG audit for the 71 OPEN Condition tasks / 131 bins.
  All 131 IDs map to current Not Covered instance/line/class/operand tuples;
  Condition stayed at 610/849. Added branch-by-branch dispositions for the
  mailbox stability and outstanding saturation/underflow guards.
- Added the Round 1 closure report and machine-readable evidence, and updated
  the execution frontier. Raw and Adjusted remain identical: Branch 525/637,
  Condition 610/849, Line 3351/3796, Toggle 84343/104480, FSM 13/13 states and
  22/22 transitions. Legal Functional Coverage remains 210/210.
- Formal status for outstanding saturation/underflow remains INCONCLUSIVE;
  the legal test observed a maximum outstanding count of 28 and did not take
  either guard. The mailbox fault bin is hit only in the separate expected
  negative test. No waiver was approved: 371 pending, zero active Exclusions.
- VCS V-2023.12-SP1 compile/test and 27-test-VDB dual Raw/Adjusted URG evidence
  are indexed with SHA-256. The exact VDB/report manifests, Raw/Adjusted and
  assertion summaries, waiver audit, and fail-closed gate JSON are committed as
  evidence snapshots; VCS logs and VDB payloads remain local and hash-indexed.
  Python hardware utility tests passed 31/31,
  compileall passed, and the exact condition audit passed. A further VCS compile
  attempt could not obtain a license and is not counted as PASS.
- Remaining: two outstanding guard Branch roots and 131 Condition bins stay
  OPEN. No product RTL, DSM algorithm, RX, AI-DPD or Vivado implementation was
  changed. See `docs/verification/thermo5_tx_coverage_closure_round1.md`.

## 2026-10-31 16:27 SGT - Close Centered-Cubic pop/push Raw Branches

- Replayed the legal frame-replacement UVM test with public source-valid gaps
  of 1 through 11 cycles using the exact product VCS binary and seed 610901.
  Gap 11 reached the single-entry pop/push Branch in both centered stages.
  All 11 runs passed the independent four-plane bit-true checker for 112
  output words; UVM errors/fatals and protocol errors were zero.
- Merged only these directed VDBs with the retained exact-source 13-test Raw
  product VDB set. Coverage delta: +2 Branch, +2 Condition, +14 Line, +0
  Toggle. Raw is now 522/637 Branch, 603/849 Condition, 3348/3796 Line, and
  83575/104480 Toggle. No denominator or source was edited.
- Refreshed the current source-linked ledger and reapplied the existing
  Formal/static review: 21,714 rows, 372 `PROVEN_UNREACHABLE`, and 21,342
  `OPEN` across 452 tasks. Legal Functional Coverage remains 210/210;
  waivers/exclusions remain zero; gate remains `RAW_100_OPEN`.
- Added a separate machine-readable Raw refresh summary while preserving the
  SHA-bound 13-test Formal witness unchanged.
- The target run recorded 50 total underflow cycles and zero before the final
  source beat. Since the monitor does not phase-classify those 50 cycles, the
  source-gap/service-rate contract remains OPEN. The existing 16-cycle case
  remains a checker failure. See
  `docs/verification/thermo5-tx-centered-pop-push-coverage.md` and the current
  evidence paths in the coverage closure index.
- Checks: VCS directed gap sweep 11/11 PASS; fresh URG merge PASS; Raw
  denominator inventory and fail-closed gate PASS (`RAW_100_OPEN`); source
  ledger exact Branch/Condition/Line mapping PASS; current Formal/static
  disposition updater PASS with 372 reviewed records and zero exclusions.
  Product RTL and algorithm were unchanged.

## 2026-10-31 15:25 SGT - Publish EF2 product-path audit as draft PR #19

- Published the verified audit tree as draft PR #19, stacked on the still-open
  PR #18 branch `codex/thermo5-frame-tail-closure-r2`. PR #19 is open,
  unmerged, and GitHub reports it mergeable.
- Remote publication commit: `140f99ac9ec653291ec6304613bd713d92525688`; tree
  `7082a4032cb51fd9b3a9f6433de8b0d3a7d44433`, identical to the local verified
  tree. The local branch is synchronized with the published branch.
- No PR was merged. The exact evidence and current review state are in the
  [PR #19](https://github.com/cwu766485-ctrl/dsm_ip/pull/19).

## 2026-10-31 15:20 SGT - Audit EF2 PAIR_LOOKAHEAD product elaboration closure

- Rebuilt the tracked 77-entry product compile manifest from the exact 13-test
  VCS compile transcript and captured parent manifest; all source/control
  hashes match the saved VCS replay. This repairs stale source hashes in the
  previously tracked manifest without rerunning the complete regression.
- Added a fail-closed static product parameter-chain audit for the EF2
  PAIR_LOOKAHEAD helper. It verifies the exact top/configuration, seven source
  hashes, the order-2 hierarchy, default-disabled parameter and guarded call
  sites, and exactly 344 ledger Bin IDs (84 Branch, 108 Condition, 152 Line).
  The tautological Formal goals remain rejected and are not used as proof.
- Updated 344 audit rows to `PROVEN_UNREACHABLE` while retaining them in Raw.
  The complete 21,732-row ledger now has 353 proven-unreachable and 21,379
  OPEN records across 470 tasks (95 dispositioned, 375 OPEN). Raw coverage,
  denominators, waivers and exclusions are unchanged (0/0); gate remains
  `RAW_100_OPEN`.
- Updated the focused closure report, final-signoff snapshot, integration
  review, execution frontier, and evidence index.
- Checks: compile-manifest generator PASS (75 parsed files, 77 entries); exact
  elaboration/source validator PASS; 15 hardware-audit unit tests PASS; Python
  byte-compile PASS; disposition updater PASS. Re-ran the zero-waiver coverage
  gate against the refreshed tracked manifest: `RAW_100_OPEN`, with Raw equal
  to Adjusted and all prior code metrics unchanged. Full URG and 13-test VCS
  regression reused from the already recorded exact-source evidence.
- Remaining: 21,379 OPEN bins, DPD identity Formal, source-gap contract, true
  XPM/GT Wizard, FPGA PPA, and physical QAM256 BER.

## 2026-10-31 15:01 SGT - Close exact Centered-Cubic tail Branch reachability bins

- Matched the Formal harness to the frozen product interpolator geometry:
  stage 1 W=16/LANES=8/APPEND_TAIL_VECTOR=1 with `in_tail=0`, stage 2
  W=16/LANES=16/APPEND_TAIL_VECTOR=0. Tightened the stage-2 append-arm Cover
  to include the full `pop_head && !q0_tail` branch prefix and removed the
  tautological parameter assertion in favor of a state invariant.
- VC Formal V-2023.12-SP2 passed 6/6 assertions and reached 5/9 Covers; the
  four exact tail-only Covers were uncoverable. The legal source-stability
  assumption was non-vacuous, setup violations=0, black boxes=0, and no
  tautological target goals were reported. Four source-bound frame-tail Raw
  Branch records are now `PROVEN_UNREACHABLE`; all 21,732 Raw misses remain in
  the audit ledger, with 21,723 OPEN. Raw URG metrics and denominators are
  unchanged; approved waivers/exclusions remain zero.
- Rechecked the legal frame-replacement test result (seed 610900): its
  four-plane scoreboard passed for 112 outputs/two frames, but the test added
  no code-coverage hits. Its VDB remains outside the product Raw union.
- Updated the source-bound Formal review, root-cause ledger/task statuses,
  closure index, signoff snapshot, integration review, and execution frontier.
  Formal run evidence is under ignored
  `runs/thermo5_tx_branch_closure_frame_tail_20261031_r5/`; exact report and
  source hashes are recorded in the tracked evidence index.
- Checks: focused Formal command recorded in the closure report; disposition
  updater revalidated the existing 13-test Raw refresh and returned 9 proven,
  21,723 OPEN, 0 exclusions. Coverage utility tests pass 13/13; Python
  byte-compile and `git diff --check` pass; all 43 closure-index artifact
  hashes/sizes match. Full product Raw metrics remain Branch 520/637,
  Condition 601/849, Line 3334/3796, Toggle 83575/104480. DPD identity Formal,
  the line-255 product pop/push bins, source-gap contract, remaining reachable
  code bins, real XPM/GT Wizard, FPGA PPA, and physical QAM256 BER remain OPEN.

## 2026-10-31 14:38 SGT - Audit Thermo5 TX integration branch and replay Linux evidence

- Created `codex/thermo5-integration-review` from exact PR #16 head
  `eddddd650a2853a05deab0bdb7a2272fdb647d18`; confirmed it is 44 commits ahead
  and zero behind `thermo5`. GitHub PRs #2–#16 are open, unmerged, and form a
  continuous base/head chain. No PR was merged and no branch was deleted.
- Audited the cumulative 125-file diff: only
  `rtl/axis/dsm_axis14_to_core8_cdc.sv` is synthesizable RTL; no RX/AI-DPD,
  TX algorithm/default, generated logs/VDBs, or restricted collateral changed.
- Verified 39/39 PR #16 evidence artifact hashes/sizes and 77/77 current
  compile-input hashes. Reused the exact-source 13-test product VCS replay and
  Raw URG rather than repeating that full run.
- Python reference tests: 44/44 PASS. Coverage/formal-disposition audit tests:
  13/13 PASS. Fresh VCS V-2023.12-SP1 compile PASS; reset-release source test
  seed 610713 PASS with 56 four-plane words and zero UVM warning/error/fatal.
  The current-source expected-negative frame test seed 420102 observed both
  expected assertions and passed sticky-error/reset recovery; its VDB remains
  separate from legal product Raw. An initial reset-release invocation used a
  multi-frame vector set and failed its frame-event checker; the test's
  one-frame vector contract was then applied and the rerun passed.
- Raw coverage and ledger remain unchanged: legal Functional Coverage 210/210;
  Raw Branch 520/637, Condition 601/849, Line 3334/3796, Toggle 83575/104480;
  5 exact Formal-proven-unreachable records remain in Raw, 21727 records stay
  OPEN, zero approved waivers, zero active `.el` exclusions, gate
  `RAW_100_OPEN`.
- Added the branch audit and machine-readable evidence report. Checks:
  `git diff --check`, 44 Python reference tests, 13 coverage-audit tests,
  fresh VCS compile/reset-release/negative-frame runs, and evidence hash checks.
  Formal identity-DPD, remaining code coverage, 16-cycle source-gap contract,
  real XPM/GT Wizard, FPGA PPA, and physical QAM256 BER remain OPEN.

## 2026-10-31 12:23 SGT - Rebuild current-source focused TX coverage closure

- Recompiled the fixed AXI-Lite TX product at source SHA
  `19d295360aa6438f4af20e7a6ab44bfebf2fc1ea` with VCS V-2023.12-SP1 and the
  product coverage hierarchy. Twelve focused legal UVM tests passed; the
  expected-negative early-TLAST test and the failing 16-cycle source-gap test
  were kept out of product Raw.
- Generated a focused 12-test Raw URG report and source-linked Functional
  Coverage bin export. Raw code metrics: line 3190/3796, condition 585/849,
  branch 440/637, toggle 82921/104480, FSM states 13/13 and transitions
  22/22. Functional Coverage is 210/214 scoreable rows; all 210 legal-positive
  bins hit. The four zero-hit records are the two illegal-only bins duplicated
  in type/instance views. Waivers=0; `.el` exclusions=0; status
  `RAW_100_OPEN`.
- Refreshed the 22,626-bin current-source focused gap ledger and 493 exact
  source-position closure tasks. Every current bin remains OPEN; older-source
  Formal dispositions were not transferred. The fail-closed coverage gate
  checked the exact source manifest, current Raw and Group Report, empty waiver
  CSV and comment-only `.el`; it returned `RAW_100_OPEN`, zero waivers and
  zero exclusions. Raw data and denominator were not changed by analysis.
- Clean SHA-bound CDC Formal proves 5/5 assertions; 5/7 Covers hit, with the
  two exact false-arm Covers uncoverable, no assumptions and zero black boxes.
  The five-minute DPD identity Formal attempt proved 1/5 assertions and left
  four inconclusive; a same-harness extended effort run is in progress.
- Updated the functional-bin exporter to require the actual 40-character
  product SHA instead of silently stamping a historical SHA. Updated the
  root-cause audit to reconcile metric gaps against the input Raw report rather
  than a hard-coded prior-source denominator.
- Checks: Python 3.12 `py_compile`; focused VCS positive tests and separate
  negative checker; URG generation; raw denominator extraction; root-cause
  analysis; gzip integrity and 22,626-row ledger parse. Full accepted product
  regression, current-source full-suite Raw, DPD identity proof, mutation,
  16-cycle service-rate contract, real XPM/GT Wizard, FPGA PPA, and physical
  QAM256 BER remain open.

## 2026-10-31 12:03 SGT - Gate CDC source ready through local reset release

- Legal-startup Formal stimulus reached the previously uncovered 14:8 end-
  residual branch together with a protocol error: FIFO ready was exposed
  while the CDC source reset synchronizer remained active.
- Gated public `s_axis_tready` with the synchronized source reset release for
  both Generic and XPM generate branches. Added a legal AXI-Stream startup
  option to the UVM driver and a directed AXI-Lite test with an independent
  56-word/four-plane bit-true checker. Updated the Formal harness and runner
  to cover TVALID during local reset and assert READY low.
- VCS V-2023.12-SP1 directed run PASS at seed 610713: 32 accepted beats,
  56 checked words, one frame end, zero underflow/protocol error, and zero
  UVM warnings/errors/fatals. VC Formal V-2023.12-SP2 diagnostic run PASS:
  5/5 assertions proven, 5/7 Covers hit, both target false-arm Covers
  uncoverable, local-reset/valid Cover hit, no SVA assumptions, zero black
  boxes, and no tautology warning. Repeat Formal at the clean commit SHA.
- Existing Raw URG and the 18,593-row source ledger remain unchanged and tied
  to pre-fix RTL SHA `c1fa9f3e7ca5ac4756f7da3245b71727ac71bb4b`; no old-source
  bin is reclassified using modified RTL. Current-source Raw/Adjusted coverage
  must be regenerated from matching-source VDBs. No waivers/exclusions or
  denominator changes.
- Checks: targeted AXI-Lite UVM reset-release test PASS; targeted product-bound
  VC Formal PASS; `git diff --check` PASS. Full product regression and fresh
  current-source URG were not run in this step.
- Remaining: clean-SHA Formal rerun, current-source Raw URG/root-cause ledger,
  DPD identity Formal, 16-cycle source-gap contract, XPM/GT Wizard, FPGA PPA,
  and physical QAM256 BER remain open. No RX, AI-DPD, or TX algorithm changes.

## 2026-10-31 11:18 SGT - Prove the 14:8 CDC outer default-path bin unreachable

- Added an isolated product-bound VC Formal harness and runner for Raw Branch
  `TXB-f787ff8f614d2d391c4c`: production 14:8 gearbox, Generic FIFO, explicit
  16-bit/depth-16 configuration, legal aligned 32-beat packets, and 14:8 clocks.
- The clean-source VC Formal V-2023.12-SP2 run at
  `eff0c4169d40320ad8bb08e0fb78bc8ce72b2ed7` passed 2/2 assertions. The exact
  `advance && outer-case-default` Cover is uncoverable; normal advance and a
  complete legal frame are covered. No assumptions, setup violations, black
  boxes, or tautological goals were reported.
- The source-bound updater moved exactly one ledger row to
  `PROVEN_UNREACHABLE`; 8 rows are now proven unreachable and 18,585/18,593
  remain OPEN. Raw URG, all code denominators/counters, and VDBs are unchanged;
  waivers and `.el` exclusions remain zero.
- The initial isolated Tcl run failed the fail-closed setup gate because it
  omitted the established reset-check configuration. That setup was aligned
  with the existing flow and a new clean-source run passed; the failed run is
  not counted as evidence.
- Checks: `py_compile` for the Formal runner; source-bound disposition
  reconciliation; Python Formal-disposition unit tests; `git diff --check`;
  Raw ledger/denominator/hash audit. VCS full regression was not repeated
  because no DUT RTL or VCS compile input changed. VCS license is available.
- Publication: draft [PR #15](https://github.com/cwu766485-ctrl/dsm_ip/pull/15)
  is open, stacked on PR #14; neither PR was merged.
- Remaining: 18,585 code-gap rows OPEN; Raw 100% is not claimed; legal
  Functional Coverage is 210/210 applicable positive bins; source-manifest
  mismatch, outstanding-word/DPD Formal gaps, and vendor/physical signoff stay
  open.

## 2026-10-31 11:06 SGT - Prove the fixed 14:8 CDC frame-end arm unreachable

- Added a product-bound VC Formal harness using the production 14:8 CDC
  gearbox and Generic FIFO, a deterministic legal 32-beat AXIS source, and no
  environment assumptions. The true arm of the immediate frame-end branch at
  `dsm_axis14_to_core8_cdc.sv:210` is proven unreachable; the enclosing frame
  context and a completed legal frame are both covered.
- Kept the new proof in a dedicated Tcl flow so previously accepted Formal
  dispositions that hash the shared Tcl source remain source-valid.
- The source-bound disposition utility classified exactly
  `TXB-222f90478aca6253d9a5` as `PROVEN_UNREACHABLE`. The Raw URG bin,
  denominator, VDBs, and coverage counters were not modified. The ledger now
  records seven proven-unreachable rows and 18,586 OPEN rows out of 18,593;
  waivers and `.el` exclusions remain zero.
- Checks: clean-source VC Formal V-2023.12-SP2 PASS at commit
  `bcf1f9a10b7a203e13cefb6fa64efcff0e588815` (1/1 assertion proven
  non-vacuously, 2/3 Covers reached, exact target Cover uncoverable, zero
  assumptions/setup violations/black boxes); disposition reconciliation and
  raw-preservation check PASS. No DUT RTL or VCS compile input changed, so the
  existing VCS PASS results were retained without repeating the full UVM run.
- Publication: independent draft [PR #14](https://github.com/cwu766485-ctrl/dsm_ip/pull/14),
  stacked on PR #13, remote head `060b1531ebdb746bbb53732265be80911d3d066d`
  and tree `a9cbb49688c12d4be66fbe3634b22eb279df5dd5`; not merged.
- Remaining: 18,586 code-gap rows OPEN, including reachable Branch/Condition
  work; product-bound outstanding-word and DPD identity Formal remain
  inconclusive; source-gap underflow contract, exact-current-worktree Raw
  compile identity, and vendor/physical signoff remain open.

## 2026-10-31 00:31 SGT - Classify and reproduce TX product cadence review

- Added read-only centered-cubic queue event probes and a two-packet AXI-Lite
  product UVM test. The same fixed waveform seed was exercised at nine legal
  source-start phases and seventeen RUN-start phases; all 112 four-plane
  outputs and DPD counters matched in every run.
- Each interpolation instance reached and popped `q_count==1 && q0_end`, but
  no same-edge `push_input` occurred. The two exact line-255 Branch bins remain
  OPEN; no Formal disposition, waiver, exclusion, or denominator change was
  made.
- Merged one passing phase VDB into a diagnostic URG report and ran the
  fail-closed gate. Raw code metrics were unchanged (line 3190/3796, condition
  583/846, branch 440/637, toggle 86951/104478); zero waivers/exclusions and
  `RAW_100_OPEN` remain.
- Classified the two exact bins as product-cadence alignment tasks (not
  structurally unreachable), bound diagnostic-only testbench changes to
  source hashes, and added all 26 run-log hashes plus exact VCS/URG commands to
  `docs/verification/data/thermo5-tx-frame-replacement-coverage-review.json`.
- Checks: current VCS compile PASS; 26/26 phase UVM runs PASS with 0 errors
  and 0 fatals; diagnostic URG PASS; coverage gate PASS (`RAW_100_OPEN`); raw
  coverage delta 0; no full regression or TX RTL change.
- Remaining: product-bound Formal/causality review for the missing two
  pop/push Branch events; 18,588 code-gap rows remain OPEN.

## 2026-10-31 00:10 SGT - Re-audit TX Formal dispositions and reject tautologies

- Reran the AXI-Lite configuration proof on current harness/DUT hashes with
  VC Formal V-2023.12-SP2. Clean run: 4/4 assertions proven, one legal read
  transaction Cover hit, three exact paths uncoverable, zero assumptions,
  zero black boxes, zero setup violations, three non-vacuous assertions, and
  no tautological goals. The write-address `default` Raw bin at line 246 now has
  exact current-source assertion/Cover evidence.
- Re-audited prior exact-bin dispositions. Removed two candidates whose exact
  assertions had VC Formal tautology warnings: the constant `MAX_TAPS=1` guard
  and an interpolator append-arm property. Both are restored to OPEN and remain
  in Raw; no waiver or exclusion was applied. Five valid exact dispositions
  remain and 18,588 of 18,593 code-gap rows are OPEN.
- Hardened the Formal runner/disposition utility to reject exact tautological
  goals, track reviewed OPEN candidates, and refresh counts without mutating
  Raw URG. Updated the formal ledger, root-cause report, signoff snapshot, and
  execution frontier.
- Checks: focused VC Formal run PASS; Formal disposition reconciliation PASS
  (5 `PROVEN_UNREACHABLE`, 18,588 OPEN, zero exclusions); root-cause and
  Formal utility tests PASS; Python compilation and `git diff --check` PASS.
- Limits unchanged: Raw DUT code coverage remains 84.0358% line, 68.9125%
  condition, 69.0738% branch, 83.2242% toggle; legal positive Functional
  Coverage is 210/210. DPD Identity remains inconclusive; source-gap underflow
  remains unresolved; actual XPM, GT Wizard, FPGA PPA/timing, and physical
  QAM256 BER remain outside Linux signoff.

## 2026-10-31 00:01 SGT - Refresh licensed TX Raw URG and source-bound closure

- Resumed the fixed Centered-Cubic / EF2 / identity-DPD product compile after
  VCS license recovery. Two focused AXI-Lite UVM tests passed (reset sweep and
  register access); merged their VDBs with 27 retained exact-source test VDBs
  and the compile VDB. The complete regression was not rerun.
- Refreshed Raw URG and the fail-closed gate. Raw and Adjusted remain identical
  with zero waivers/exclusions; all code metrics are unchanged. Functional
  coverage remains 210/214 scoreable records and 210/210 legal positive bins.
- Bound nested URG Branch predicates to exact RTL source lines, correcting the
  DPD saturation location mapping. The source-linked ledger remains 18,593
  records / 492 tasks, with six exact Formal-proven unreachable rows retained
  in Raw and 18,587 OPEN.
- Added a VCS refresh evidence JSON with exact commands, versions, log/report
  hashes, VDB reuse counts, coverage denominators and gate state. Updated the
  final signoff, root-cause closure, execution frontier and checked-in audit
  artifacts. No TX RTL, algorithm, RX, or AI-DPD source changed.
- Checks: VCS compile PASS; reset-sweep UVM PASS; register-access UVM PASS;
  URG merge PASS; Raw coverage gate PASS (`RAW_100_OPEN`); Python compile PASS;
  7 focused audit-tool unit tests PASS; exact report, summary, gate and
  root-cause inputs SHA-validated.
- Remaining: no code-coverage increase from the two new tests; 18,587 rows
  remain OPEN, DPD Identity Formal remains inconclusive, and the 16-cycle
  source-gap underflow contract remains unresolved. Real XPM, GT Wizard,
  FPGA PPA/timing and physical QAM256 BER remain outside Linux signoff.

## 2026-10-30 22:34 SGT - Reconcile TX product source scope and Raw gate

- Added a deterministic product compile-source manifest derived from the saved
  VCS transcript. It covers 73 local parsed sources plus the filelist and
  coverage hierarchy; all 75 hashes match the captured source manifest and
  current checkout. Fourteen unrelated broad-manifest entries are disclosed
  as not parsed by this product compile.
- Re-ran the zero-waiver coverage gate against the fixed Raw product URG data.
  Gate audit passed and reported `RAW_100_OPEN`; Raw and Adjusted remain
  identical with zero waivers/exclusions. The full functional audit remains
  210/210 legally applicable bins, with four negative-only Raw zero-hit rows.
- Checks: source-manifest derivation PASS; coverage gate audit PASS; the
  `--require-closed`, nonempty-waiver, active-`.el`, and stale-source probes
  all failed closed as expected. Replayed the Formal disposition updater on
  temporary copies: 18,593 rows reconciled, six exact proofs retained, 18,587
  OPEN. Python compilation, JSON/gzip integrity, bin/hash reconciliation, and
  `git diff --check` PASS.
- Limits: fresh VCS/URG remains blocked by WSL kernel support. Nonempty
  approved CSV → `.el` → adjusted URG is not exercised. 18,587 code gaps remain
  OPEN; Identity DPD is Formal-inconclusive; targeted product pop/push coverage
  remains unhit; source-gap underflow and real XPM/GT/PPA/physical QAM256 BER
  remain unresolved.

## 2026-10-30 22:21 SGT - Complete TX functional-bin audit and signoff correction

- Added a deterministic URG HTML exporter that inventories every current
  product Functional Coverage coverpoint and generated cross bin in both
  covergroup-type and monitor-instance views, with count, applicability,
  existing URG status, and source-page SHA.
- Full report audit: 226 rows total, 214 denominator-eligible records, 210
  hits, four negative-only misses, and 12 bins already marked Illegal/Excluded
  by the original URG model. The previous 170/174 tally omitted 40 generated
  EF2 cross-bin records. Corrected current reports to 210/214 and 210/210 legal
  positive records; no URG database, denominator, or exclusion was changed.
- Refreshed the deterministic root-cause audit summary and manifest, then
  reapplied the six exact source-bound `PROVEN_UNREACHABLE` dispositions.
  Raw code coverage remains unchanged: 18,593 gaps, 18,587 OPEN, six proven
  unreachable but retained in Raw; zero approved waivers/exclusions.
- Updated the final signoff, current coverage closure, baseline, checklist,
  command index, and execution frontier. No TX RTL or algorithm changed.
- Checks: Python 3.12 compilation PASS; full functional report parser PASS
  (all eight groups reconcile to 214 scoreable rows and the four exact misses);
  root-cause extractor PASS; Formal disposition validator PASS; JSON/gzip
  integrity and `git diff --check` PASS. No new VCS/URG regression was run:
  the installed VCS location check rejects the WSL kernel, so existing Raw URG
  is explicitly reused.
- Remaining: two targeted legal UVM packetizations still miss interpolator
  single-entry pop/push, and their test source is absent from the tracked tree;
  DPD Identity remains Formal-inconclusive; 18,587 code
  gaps remain OPEN; adjusted URG/wavier validation, source-gap contract, real
  XPM/GT, FPGA PPA, and physical link signoff remain OPEN.

## 2026-10-30 21:18 SGT - Audit TX functional bins and code-gap root causes

- Added a deterministic Linux/Python audit for the latest product-only
  VCS/URG evidence. It reports the four exact 170/174 Functional Coverage
  records, resolves them to two illegal-frame-only semantic bins, and confirms
  all 170 legal positive semantic bins are hit. Raw remains 170/174; no bin,
  group, or denominator was changed.
- Preserved and enriched all 18,593 Raw code-gap rows (197 Branch, 263
  Condition, 606 Line, 17,527 Toggle) into 492 location-rooted closure tasks.
  All rows remain OPEN; zero waivers/exclusions are applied. Raw and Adjusted
  coverage remain identical.
- Audited 17 duplicate historical Condition bin IDs. Each collision joins
  full-expression and subexpression bins on the same source line. Recovered
  expression identity from raw URG module pages and emitted unique semantic
  IDs without dropping rows or changing denominator.
- Recorded one source-manifest mismatch in the later AXI-Lite Formal harness.
  Product RTL/UVM simulation compile inputs match the recorded Raw evidence;
  Formal results from the changed harness are not represented as current and
  must be rerun in the final fixed-SHA package.
- Added the root-cause report, row/task CSVs, functional-bin audit, summary,
  input/output SHA manifest, execution command, and reproducibility section in
  docs/ai-native/commands.md. Updated the active execution frontier.
- Checks: Python 3.12 py_compile PASS; audit script PASS; consistency checks
  confirm 18,593 unique row IDs and expression-aware semantic IDs, 492 unique
  task IDs with 18,593 assigned bins, exactly four functional audit rows, and
  only OPEN code-gap dispositions. No VCS or Formal regression was rerun;
  existing fixed-source URG evidence was reused.
- Remaining: targeted legal Branch/Condition closure (Step 3 onward), Formal
  reachability and Identity-DPD resolution, source-gap contract disposition,
  waiver/exclusion gate validation, and fixed-SHA final signoff remain OPEN.

## 2026-10-30 17:02 SGT - Publish Phase 0/1 TX closure PR #8

- Opened draft PR #8, `Thermo5 TX: Phase 0/1 Linux design and verification
  closure`, stacked on PR #7; it remains open and unmerged.
- The locally tested implementation commit is
  `99c852dc46cbb9091c6099267535465acfac2d47`; the initial GitHub PR head was
  `3da1ab21142218ce795252bd62d8865176a9ffe5`. Their complete tree SHA matched
  at publication (`20a10962b1979349b15fcbf9a9b4807f78f26786`).
- Updated the active execution frontier to reflect the published PR and its
  review as the next action. No RTL, verification behavior, product coverage,
  or benchmark result changed in this publication bookkeeping. A docs-only
  follow-up commit synchronized the frontier on the PR branch.
- Checks: clean source state before this note; PR metadata confirms open,
  draft, unmerged, with PR #7 as base; updated documentation passed
  `git diff --check`.

## 2026-10-30 16:54 SGT - Complete TX Phase 0/1 Linux closure studies

- Reconciled PR #2–#7 ancestry and the current PR #7 base; recorded the frozen
  GT-parent product configuration, exact product-source identities, historical
  PR #5 manifest discrepancy, and reusable current coverage evidence.
- Added the four-cell QAM256 architecture A/B benchmark with shared stimulus,
  receiver, nominal/stress behavioral output assumptions, per-seed CSV/JSON,
  held-out spectrum and constellation figures. Kept first-order STEP=7168 as a
  separate sensitivity point.
- Added nominal behavioral-DPA ILA fitting for two-/four-tap signed Q2.14 DPD,
  held-out evaluation with BER confidence intervals, and PA/output-chain
  PAPR, compression count, modeled power, and adjacent-band proxy metrics.
  Both fitted DPD images passed standalone 93,184-sample VCS bit-true miters;
  neither was promoted over identity.
- Extended the PAIR_LOOKAHEAD equivalence test with an exact final-pair
  quantizer tie, both clamp polarities, output stalls, input bubbles, and a
  drained midstream reset. The 4,096-cycle VCS comparison passed for handshake,
  output data, and all four EF2 state registers.
- Added compact review artifacts and a SHA-256 evidence packager under
  `docs/verification/data/` and updated the architecture report, baseline,
  signoff checklist, command index, and execution frontier. Product RTL,
  defaults, coverage denominator, and product VDB merge are unchanged.
- Checks: Python 3.12 compile plus 44/44 unit tests PASS; fitted 2-tap and
  4-tap VCS bit-true miters PASS (93,184 I/Q samples each); PAIR_LOOKAHEAD VCS
  miter PASS (4,096 cycles; 103 negative ties, 408 positive clamps, 409
  negative clamps, 817 stall cycles, 616 input bubbles, one reset epoch);
  architecture and DPD held-out benchmarks PASS; evidence packager PASS with
  all referenced local run artifacts present. Product coverage is reused,
  not rerun: Raw 81.99%, functional 170/174 raw and 170/170 applicable
  positive, `RAW_100_OPEN`.
- Remaining: no approved BER/BLER/EVM/ACLR/power limits; model profiles are not
  calibrated; no measured pair-lookahead timing/PPA; raw DUT code coverage and
  DPD identity Formal remain open. XPM/GT Wizard, Vivado routed PPA, and
  physical QAM256 BER are NOT_RUN. Independent PR is pending; it is not merged.

## 2026-10-30 14:18 SGT - Prove AXI-Lite product tap guard reachability

- Extended the focused AXI-Lite Formal harness for the exact product
  `MAX_TAPS=1` setting. VC Formal V-2023.12-SP2 reported 5/5 assertions
  proven and 1/2 covers hit; the invalid-parameter guard cover is
  `uncoverable`. The new parameter assertion/cover are static tautologies,
  explicitly recorded as elaboration evidence rather than temporal proof.
- Setup reported zero clock, glitch, combinational-loop, oscillation, and
  multidriver violations; zero black boxes. The guard Raw bin at
  `thermo5_dpd_axi_lite_cfg.sv:348` remains in the denominator and has no
  waiver/exclusion.
- Added the exact command, console, property/setup report, source manifest,
  run tree hash, and source SHA/tree to the Linux closure evidence.
- Checks: VC Formal PASS; source SHA `36d88f41de20202bd42d98fa9b510cb8dc1bf0f7`
  was clean; evidence artifacts parsed and hashes validated; `git diff
  --check` PASS. No VCS Raw merge or full regression was repeated.
- Raw remains unchanged at 81.99%, with 170/174 raw functional bins and
  170/170 applicable positive bins. `RAW_100_OPEN` remains.
- Remaining: Task 4/5/6 are partial; identity-DPD Formal remains
  inconclusive; actual XPM/GT Wizard, routed FPGA PPA, product BER/BLER target,
  and physical QAM256 BER remain open.

## 2026-10-30 14:12 SGT - Prove EF2 product parameter reachability

- Added a focused VC Formal harness for the exact product EF2 parameters
  (`W=16`, `CHANNELS=32`, default `PAIR_LOOKAHEAD=0`) and invalid-parameter
  guard. The clean-source run at `f6956b9` proves 2/2 static assertions and
  confirms both corresponding covers are `uncoverable`; no black boxes or
  setup violations. These results are parameter reachability evidence, not
  URG hits or waivers.
- Ran the exact-product mailbox corruption fault test at seed 420103. VCS
  observed the expected `$error`, the test released the injection and checked
  public-reset recovery, and UVM warnings/errors/fatals were zero. Its VDB is
  reported only in the expected-negative URG report.
- Confirmed the legal AXI-Lite register-access test passes; its same-seed
  stimulus was already present in the positive product VDB set, so the
  diagnostic rerun is not added to the merge.
- Product Raw coverage did not change: 3,190/3,796 lines, 583/846 conditions,
  440/637 branches, 86,951/104,478 toggles, 13/13 FSM states, 22/22 FSM
  transitions, and 170/174 raw functional bins (170/170 applicable positive).
  Raw equals adjusted; zero waivers/exclusions; gate remains `RAW_100_OPEN`.
- Evidence commands, logs, VDB/report/formal hashes and the exact Formal source
  commit are indexed in `thermo5-tx-linux-coverage-closure-evidence.json`.
- Checks: focused VC Formal PASS; mailbox expected-negative check PASS;
  `python3.12 -m py_compile`, Formal runner `--help`, `git diff --check`, and
  evidence JSON/hash validation PASS. No VCS product Raw merge or full
  Gate 0–3 regression was repeated.
- Remaining: Task 4–6 remain partial; DPD identity Formal is inconclusive;
  Raw 100%, actual XPM/GT Wizard, routed FPGA PPA, product BER/BLER target and
  physical QAM256 BER remain open.

## 2026-10-30 13:44 SGT - Resume product coverage closure with restored licenses

- Recompiled the exact TX product VCS configuration at source commit
  `c1fa9f3e7ca5ac4756f7da3245b71727ac71bb4b`; VCS completed all 20 modules.
  Simulation inputs remain the product filelist at `913be930`; the changed
  AXI-Lite Formal harness is not included in that simulation filelist.
- Ran a targeted two-frame source-gap sweep at 2/4/8/16 cycles (seeds
  610834–610837). Gaps 2/4/8 passed the independent four-plane checker with
  112/112 outputs and no early underflow or UVM errors/fatals. Gap 16 failed
  the stream-contract check with 54 underflow events despite 112/112 outputs,
  2/2 TLASTs, and zero protocol errors. The UVM_FATAL is the failure oracle
  (VCS exits 0 after `$finish`); its VDB was excluded from the positive merge.
  The four sample points do not define an exact starvation threshold.
- Refreshed product URG from 29 product-scoped simulation VDBs plus the compile
  VDB. Coverage numerators/denominators did not change: aggregate 81.99%, line
  3,190/3,796, condition 583/846, branch 440/637, toggle 86,951/104,478, FSM
  13/13 states and 22/22 transitions. Functional coverage is 170/174 raw bins,
  all 170 legal positive bins hit. Raw equals adjusted; zero waivers/exclusions;
  gate `RAW_100_OPEN`. The 18,593-row source-linked ledger remains open/review.
- Updated the Formal harness instance to `MAX_TAPS=1` and added a targeted
  coefficient-read default reachability assertion plus a legal-read cover.
  VC Formal PASS: 4/4 assertions, 1/1 cover, target non-vacuous, zero setup
  violations, and two vacuous reset assumptions. The raw branch bin remains
  included and no waiver is applied.
- A bounded identity-DPD helper-constraint Formal attempt completed in 131.33
  seconds with 1/13 assertions proven, 12/13 inconclusive, 4/4 covers hit, zero
  black boxes, and no counterexample. Identity payload and no-saturation remain
  OPEN; the harness and RTL were unchanged for this attempt.
- Refreshed the closure report, machine-readable evidence (including artifact
  hashes), Gate 3 coverage landing note, final signoff landing note, execution frontier, and this update log.
- Checks: product VCS compile PASS; three source-gap tests PASS and one FAIL as
  reported; exact-product AXI-Lite read-default Formal PASS; product URG/gate/
  ledger refresh PASS with `RAW_100_OPEN`; evidence JSON and tracked artifact
  hashes revalidated; `git diff --check` PASS; JSON parsing and selected current artifact hashes PASS; coverage gate re-evaluation matches the stored `RAW_100_OPEN` result.
- Remaining: Task 4–5 remain partial, Raw 100% remains open, identity DPD
  Formal and frame-tail reachability remain open. Real XPM, GT Wizard, FPGA
  PPA/routed timing, and physical QAM256 BER remain outside Linux signoff.

## 2026-10-30 13:32 SGT - Verify zero-gap continuous product frames

- Ran the two-frame one-tap identity product test with no source-clock bubble
  between frames, using the product-filtered simulator at seed 610823. The
  independent checker matched 112 words on all four planes, two TLASTs and
  114 DPD samples per lane; UVM warnings/errors/fatals were zero. The direct
  Generic wrapper's 71 post-source finite-tail diagnostic cycles and
  `early_underflow=0` are both recorded.
- Merged the scoped zero-gap VDB with the prior product VDB set and regenerated
  URG, Raw summary, gate, and source-linked ledger. Raw totals did not change:
  81.99% aggregate, 583/846 conditions, 440/637 branches, and 26 simulation
  VDBs plus the compile VDB. The ledger remains 18,593 open/review records;
  no waiver or exclusion was added.
- The exact command, logs, VDB/URG trees, and SHA-256 values are indexed in the
  closure evidence JSON. `git diff --check`, JSON validation, source manifest
  checks, coverage gate and artifact-hash checks pass. No full regression was
  rerun and no RTL/algorithm was changed.
- Remaining coverage, formal, vendor-XPM/GT, FPGA PPA, and physical QAM256
  limits are unchanged from the current closure report.

## 2026-10-30 13:26 SGT - Continue licensed TX Linux coverage closure

- Added a product-configured legal two-frame identity test with one source
  clock bubble at the frame boundary, plus a targeted 64-cycle all-plane PA
  backpressure run. RTL, RX, AI-DPD, and frozen TX algorithms are unchanged.
  Local source SHA `913be930bfcbbad0f78dbc90e06299db3d1bb337` was uploaded to
  PR #7 as equivalent tree/commit `09c2e082876801d79946787d71f78082c4983f62`
  (`7bbee88ea7d6fbd3e0db1a61c1106cde1753c9d5`).
- The two-frame VCS run passed at seed 610824: 64 source beats, two TLASTs,
  112 output words on all four planes, 114 identity-DPD samples per lane,
  zero DPD saturation and zero UVM warning/error/fatal. `early_underflow=0`;
  the direct Generic wrapper's post-source finite-tail diagnostic (71 cycles)
  remains reported. The scoped PA-stall run passed seed 610825 with 56
  four-plane words, 65 observed PA stall cycles, zero UVM warning/error/fatal,
  and no Raw code-coverage delta.
- Rebuilt URG from 25 product-hierarchy-scoped simulation VDBs plus the
  product compile VDB. Raw/Adjusted is 81.99% aggregate; line 3190/3796,
  condition 583/846, branch 440/637, toggle 86951/104478, FSM 13/13 states
  and 22/22 transitions. The gap ledger has 18,593 open/review records.
  Waivers and exclusions remain zero; gate remains `RAW_100_OPEN`.
- Re-ran the fail-closed coverage gate against the updated source manifest.
  Regenerated the source-linked gap ledger. VC Formal on the actual AXI-Lite
  configuration block proved 3/3 assertions, including non-vacuous proof that
  the legal write response cannot reach the `case default` at line 282; zero
  clock/glitch/loop/multidriver setup violations. The corresponding Raw bin
  remains included pending independent waiver review.
- Exact logs, commands, VDB/URG/formal tree hashes, source manifest, test counts,
  and remaining limits are recorded in `thermo5-tx-linux-coverage-closure.md`
  and its evidence JSON. `git diff --check`, JSON parse and coverage gate pass.
  Full Gate 0–3 regression was not rerun.
- Remaining: 606 lines, 263 condition vectors, 197 branches, 17,527 directional
  toggles and 2 uncovered/2 unattempted DUT assertions; 37 branch arms remain
  in general review. DPD identity arithmetic Formal remains inconclusive.
  Actual XPM/GT Wizard, Vivado FPGA PPA, physical QAM256 BER and product
  BER/BLER acceptance target remain open. No claim of Raw 100% is made.

## 2026-10-29 - Complete Linux TX Gate 2 model campaign

- Added reproducible held-out EF2/STEP/input-level/backoff/PAPR/state-width,
  fixed-image DPD A/B, and four-plane gain/skew/fault sensitivity campaigns.
  The campaigns use deterministic Python models and leave the product RTL and
  default configuration unchanged.
- Gate 2 selected the finite-set RMS 0.10 / STEP 5120 / 20-bit / no-clip
  point: 21/224,256 digital errors (BER 9.3643e-5), mean EVM 2.4640%, and
  SNDR 32.1675 dB. The modeled nominal/stress BERs are 1.4269e-4 / 7.7144e-4.
  No product communication target or calibrated RF model is available, so
  this is not a stable-link or physical BER signoff.
- The tested fixed 2/4-tap DPD images regress versus identity; the result
  rejects those images only. Pair-look-ahead remains an equivalence-proven
  experiment with no FPGA PPA and is not enabled in the product hierarchy.
- Exact commands, seeds, JSON/log SHA-256 values, assumptions, and limits are
  in `docs/verification/thermo5-tx-worst-case.md` and
  `docs/verification/thermo5-tx-gate2-evidence.json`. Python unit tests passed
  39/39. Full logs and JSON outputs remain under ignored `runs/`.
- Gate 2 model work is complete for the Linux scope; acceptance against a
  product BER/BLER/EVM/ACLR target and hardware PPA remain open. No RX or
  AI-DPD source changed.

## 2026-10-29 - Complete Linux TX Gate 3 coverage audit checkpoint

- Strengthened EF2 positive/negative saturation and stall checks on every
  thermometric branch; added an AXI-Lite EF2 qualification target, signed input
  endpoint checking, and a legal digital corner-vector generator. Corrected
  TLAST/backpressure coverage to correlate accepted packet output targets,
  rather than using cumulative TLAST counts.
- Re-ran the current Linux Generic and AXI-Lite VCS/UVM regressions, EF2
  saturation/rail/stall/reset qualifications, STOP/drain/restart, digital
  corner tests, scoped EF2 and pair-look-ahead VC Formal, and a negative
  one-LSB oracle mutation. Then reran current-source non-identity 2-tap and
  4-tap DPD bit-true cases for one and two packets; all four cases matched
  every output plane with zero UVM errors/fatals. Python tests passed 39/39.
- Applicable functional covergroups are 4/4 Generic and 8/8 AXI-Lite at
  100%. Raw project RTL URG remains 80.81% Generic and 84.59% AXI-Lite; AXI-Lite
  toggle coverage rose to 96.63% after the DPD VDB merge. The refreshed
  22,720-row source-mapped ledger preserves every miss as OPEN.
  No exclusions or denominator edits were made, and no adjusted score is
  claimed. Gate 3 code coverage is therefore not signed off at 100%.
- The coverage report records exact test commands, raw metric counts,
  assertions, limitations, and hashes. The complete CSV is tracked as a
  reproducible gzip artifact with its uncompressed SHA-256 in
  `docs/verification/thermo5-tx-gate3-evidence.json`.
- Linux environment audit found VCS and VC Formal installed but no Vivado,
  XSim, Yosys, Verilator, or real XPM source. Current GT Wizard/XPM
  simulation, VCU118/ZCU111 Vivado PPA, and physical QAM256 BER remain open.
  A tracked-RTL cross-reference inventory found no module with zero textual
  references; no source was removed or archived without a safe candidate.
  No RX or AI-DPD source changed.
- Published as Gate 3 PR #5 at code commit
  `459c69094f3353558321075305808d9712e6f335`, stacked on Gate 2 PR #4 at
  `d65ac3762d344c1001552890ae81cd9d243a4910`. The consolidated Gate 0–4
  status is in `docs/verification/thermo5-tx-final-signoff.md`.

## 2026-10-29 20:38 SGT - Complete Linux TX Gate 1 functional A/B evidence

- Added a four-tap non-identity DPD fixed-point coefficient image, Python vector profile, and AXI-Lite UVM bit-true case. Re-ran two-tap and four-tap centered-cubic + EF2 streams at `STEP=5120`: each passed one-frame (56-word) and two-frame (112-word) comparisons on all four output planes with zero UVM errors/fatals.
- Re-ran the EF2 pair-lookahead miter (4,096 cycles, 2,662 accepts, both clamp signs, stalls and bubbles); VC Formal passed 7/7 assertions and 4/4 covers with zero black boxes. Python reference suite passed 37/37.
- Merged the four exploratory DPD VCS VDBs with URG. Raw AXI-Lite hierarchy: line 3320/4241 (78.28%), condition 596/1183 (50.38%), toggle 96408/125344 (76.91%), FSM 15/22 (68.18%), branch 410/841 (48.75%), assertion 11/17 (64.71%), group 59.7958%. No exclusions or denominator changes. This exploratory run does not replace Gate 0 baseline URG.
- Report and evidence manifest: `docs/verification/thermo5-tx-algorithm-ab.md` and `thermo5-tx-gate1-evidence.json`. Source commit `dfb15a278657e4417b545fc138df0f0dd0399ac4`; logs/VDB/formal artifacts and SHA-256 values are under ignored `runs/thermo5_tx_gate1_dfb15a2/`.
- Gate 1 Linux functional/equivalence evidence passes. DPD QAM256 benefit from calibrated coefficients and FPGA LUT/FF/DSP/Fmax remain open; no candidate was promoted into the product GT parent. No RX or AI-DPD source changed. Next: Gate 2 worst-case TX model, then Gate 3 coverage closure.

## 2026-10-29 20:22 SGT - Complete Linux TX-only Gate 0 verification

- Re-ran the Gate 0 suite at clean verification source SHA `04550289e1ecb5fa0e38168869d4f2539929cb80`. The first VCS checkout was blocked before compile; after license access recovered, Generic VCS, full AXI-Lite VCS, STOP/drain/restart, 2,072-word EF2 qualification, and Generic/AXI-Lite URG merges all passed. Python unit tests passed 36/36; EF2 scoped VC Formal proved 6 assertions and covered 3 properties with zero black boxes.
- Fresh Generic raw URG is 76.12% (line 2969/3593, condition 594/949, toggle 81740/102612, FSM 22/22, branch 336/540, assertion 13/17, group 69.2592%). The 784-row ledger now links to this exact run. No denominator changes or exclusions were applied. One expected illegal-frame assertion failure and three unattempted assertions remain explicitly open.
- Updated the Gate 0 baseline, feature/testpoint matrix, execution frontier, closure plan, coverage entry points, and evidence manifest. Full outputs remain under ignored `runs/thermo5_tx_gate0_0455028_recheck/`; generated logs, VDBs, and tool caches are not committed.
- Gate 0 is accepted for Linux Generic/behavioral scope. Real XPM, XSim/Vivado, current GT Wizard simulation, routed FPGA PPA, and physical QAM256 BER remain unavailable or out of scope. No RX/AI-DPD/RTL behavior or main-chain configuration changed.
- Next: run Gates 1/2/3 as separate reviewable stages; keep the verified baseline frozen until independent candidate evidence supports promotion.

## 2026-10-29 20:22 SGT - Complete Linux TX-only Gate 0 verification

- Re-ran the Gate 0 suite at clean verification source SHA `04550289e1ecb5fa0e38168869d4f2539929cb80`. The first VCS checkout was blocked before compile; after license access recovered, Generic VCS, full AXI-Lite VCS, STOP/drain/restart, 2,072-word EF2 qualification, and Generic/AXI-Lite URG merges all passed. Python unit tests passed 36/36; EF2 scoped VC Formal proved 6 assertions and covered 3 properties with zero black boxes.
- Fresh Generic raw URG is 76.12% (line 2969/3593, condition 594/949, toggle 81740/102612, FSM 22/22, branch 336/540, assertion 13/17, group 69.2592%). The 784-row ledger now links to this exact run. No denominator changes or exclusions were applied. One expected illegal-frame assertion failure and three unattempted assertions remain explicitly open.
- Updated the Gate 0 baseline, feature/testpoint matrix, execution frontier, closure plan, coverage entry points, and evidence manifest. Full outputs remain under ignored `runs/thermo5_tx_gate0_0455028_recheck/`; generated logs, VDBs, and tool caches are not committed.
- Gate 0 is accepted for Linux Generic/behavioral scope. Real XPM, XSim/Vivado, current GT Wizard simulation, routed FPGA PPA, and physical QAM256 BER remain unavailable or out of scope. No RX/AI-DPD/RTL behavior or main-chain configuration changed.
- Next: run Gates 1/2/3 as separate reviewable stages; keep the verified baseline frozen until independent candidate evidence supports promotion.

## 2026-10-29 18:17 SGT - Thermo5 TX-only Gate 0 baseline audit

- Audited exact `thermo5` source HEAD `eb1081bc7607ba2e9825d9e9fb32bcfa1c6a270e`, active ZU15EG TX parent parameters, UVM top/filelist, reference model, and Linux tool availability. Compared with plan checkpoint `759fc8e77446046cb942e7939c53ca49d3bde882`; the intervening source change is documentation-only and does not alter RTL, DV, constraints, or build inputs.
- Added a TX baseline report, feature/testpoint/coverage matrix, evidence metadata, and the full 784-record source-linked raw URG inventory. Corrected unsupported 79.86% “current” statements: the latest traceable Generic raw URG is 76.12% (line 2969/3593, condition 594/949, toggle 81740/102612, FSM 22/22, branch 336/540, assertion 13/17, functional group 69.26%). The inventory contains 100 uncovered source lines, 214 condition vectors, 108 branch vectors, 292 signal-direction toggle records, three unattempted assertions, and one assertion failure requiring review. No DUT-only denominator adjustment was made.
- Current checks: Python reference suite PASS (36/36); 56-word centered-cubic/EF2 identity oracle-vector generation PASS. Generic VCS full regression and scoped EF2 VC Formal were attempted at current HEAD but blocked before compile/proof by Synopsys license-server connectivity. AXI-Lite STOP/restart and 2,072-word qualification were not rerun for the same reason. Vivado/XSim/MATLAB/real XPM remain unavailable on this Linux host.
- No RTL, RX, AI-DPD, architecture, or coverage denominator changes. Gate 0 remains PARTIAL / ACCEPTANCE OPEN until exact-HEAD licensed VCS/URG and VC Formal runs are completed. The one raw assertion failure from the intentionally malformed-frame negative test remains visible and requires explicit review.
- Files: `docs/exec-plans/active/thermo5-tx-only-closure-codex.md`, `docs/verification/thermo5-tx-baseline.md`, `docs/verification/thermo5-tx-feature-matrix.md`, `docs/verification/thermo5-tx-gate0-evidence.json`, `docs/verification/thermo5-tx-coverage-ledger.csv`, `docs/verification/thermo5-dv-portfolio.md`, `docs/verification/thermo5-uvm-coverage.md`, `docs/exec-plans/active/execution-frontier.md`, and this log.
- Remaining limitations: exact-HEAD licensed reruns, real XPM/vendor GT model, routed FPGA timing/resources, and physical RF/QAM256 BER. No Gate 1/2/3 work started.

## 2026-10-28 23:40 SGT - Publish and verify EF2 Linux signoff

- Published the EF2 look-ahead experiment, current-source signoff packager,
  workflow updates, and report changes to GitHub branch `thermo5` as three
  commits. The resulting source tree is identical to the locally reviewed
  signoff tree; the current authoritative revision is always recorded in the
  run manifest.
- Re-ran the clean Linux digital package on the uploaded source revision:
  Python reference tests 36/36; Generic EF2 UVM/URG; 112-word STOP/restart;
  three 2,072-word qualification scenarios with all four target crosses;
  4,096-cycle pair-look-ahead VCS miter; four-PA serializer loopback;
  GT-parent link-loss/reset recovery; EF2 safety and pair-equivalence VC
  Formal. The signoff packager passed with 79 SHA-256-indexed evidence files.
- The workflow's hosted syntax/whitespace and Python unit-test job passed for
  the uploaded revision. Its licensed EDA job is queued for the configured
  self-hosted Synopsys runner; the GitHub Actions artifact is not available
  until that job starts and uploads its evidence.
- Limits remain: raw code coverage is open (76.12% aggregate URG); no Linux
  Vivado/XSim, real XPM, or current GT Wizard model is installed. Routed FPGA
  timing/resources, calibrated RF behavior, and physical QAM256 BER remain
  open. The GT-parent test uses a controllable simulation replacement.

## 2026-10-28 23:05 SGT - Add exact EF2 pair look-ahead and Linux signoff packaging

- Added an opt-in two-sample EF2 look-ahead implementation behind
  `PAIR_LOOKAHEAD`; the product wrappers keep the parameter disabled. Added a
  32-sample VCS equivalence miter and a two-sample VC Formal relational proof.
- Extended the licensed GitHub Actions job to run current EF2 Generic,
  qualification, STOP/restart, pairwise look-ahead, serializer-loopback, and
  GT-parent fault/recovery checks, then upload SHA-named signoff evidence.
- Added a Linux signoff manifest that checks source/configuration consistency,
  required functional coverage crosses, test markers, vector hashes, logs,
  and formal properties. Added a job-ready baseline ledger and run commands.
- Python reference tests passed 36/36; workflow YAML parse, Python compile,
  and whitespace checks passed. The clean-tree run at source revision
  `b48512241e3df26f1d58123d67e1f90da4bcbf83` produced
  `runs/thermo5_linux_ef2_signoff_b485122/signoff_manifest.json` with
  `PASS_LINUX_DIGITAL_SCOPE` and 79 SHA256-indexed evidence files.
- Current-source VCS passed the six-case Generic suite and expected illegal
  frame control with zero UVM errors/fatals, plus URG merge. Raw aggregate URG
  is 76.12% (line 82.63%, condition 62.59%, toggle 79.66%, FSM 100%, branch
  62.22%, assertion 76.47%, group 69.26%); code coverage remains OPEN. The
  2,072-word EF2 qualification passed all three seeded scenarios and all four
  required saturation/stall/rail crosses. AXI-Lite STOP/restart passed with
  112 ordered four-plane outputs.
- VC Formal passed EF2 safety (6 assertions/3 covers) and pairwise transfer
  equivalence (7 assertions/4 covers), with zero black boxes. The 4,096-cycle
  32-sample VCS miter passed (2,662 accepts, 1,638 back-to-back accepts, 307
  positive clamps, 408 negative clamps, 818 output stalls, 616 input bubbles).
  Four-PA serializer loopback passed for 56 words / 3,584 bits per path; the
  GT-parent fault test passed immediate PA blanking, sticky fault, and reset
  recovery using its controllable simulation replacement.
- Limitations: Linux has no Vivado/XSim, real XPM sources, or current GT Wizard
  simulation model. Routed FPGA timing/resources and physical QAM256 BER remain
  open. The GT-parent VCS test uses a controllable simulation replacement.
- During closure, the first generic vectors had one frame start while UVM
  expected three. Correcting them to `1,15,36` with gains `16384,14336,12288`
  passed. The first packager attempt also found its parser expected markers at
  column zero while VCS prefixes them with `UVM_INFO`; exact substring marker
  checks and negative-control/URG gates were corrected before the clean pass.

## 2026-10-28 10:32 SGT - Linux EF2 formal safety closure

- Added `thermo5_ef2_stability_harness.sv` and a production-RTL monitor that
  recomputes every I/Q lane's EF2 quantizer input and raw error with one extra
  signed bit. Added formal checks for 32-lane no-wrap/bounds, accepted state
  updates, state hold without acceptance, output capture, and output stability
  during stalls. The monitor is not on the datapath and is optimized away when
  unused.
- Enabled the EF2 job in the Linux VC Formal runner and documented the command
  and proof scope. Fixed a pre-existing Tcl source-list syntax error in the
  convergence runner, allowing the centered-interpolator bounds job to execute.
- Corrected the VCS regression vector frame boundaries for the FIFO-empty
  test: it sends one 7-output-word frame, so the first generated frame must end
  after seven words. With starts at words 1, 8, and 29, the full current-source
  centered-cubic + EF2 UVM regression and the 112-word AXI-Lite STOP/restart
  test pass.
- Re-ran the longer held-out QAM256 software benchmark: six independent seeds,
  24 symbols/seed, 672,768 uncoded bits, 117 errors, BER 1.739e-4 with 95%
  Wilson interval [1.451e-4, 2.084e-4], mean EVM 2.517%, and no input/state
  saturation. This remains model-only evidence, not physical BER signoff.
- Checks: EF2 VC Formal PASS (6/6 assertions, 3/3 covers, zero black boxes);
  reset/counter/unbounded-counter/generic-CDC formal suite PASS; interpolator
  bounds PASS (16 assertions, five covers); EF2 long-frame/saturation VCS
  qualification PASS; full centered-cubic + EF2 VCS suite and STOP/restart
  PASS; AXI-Lite VCS integration suite PASS; four-path serializer loopback and
  GT-parent link-fault/reset recovery PASS; Python reference-model tests 36/36
  PASS.
- Exploratory DPD identity arithmetic formal run: the direct attempt proved six
  assertions and covered four bins; the staged-lemma attempt promoted five
  intermediate properties but still left twelve multiplier/saturation
  properties inconclusive at the configured depth/time limit. This is not a
  failure of the EF2 proof.
- Not available on Linux: XSim/Vivado, real XPM/GT Wizard simulation models,
  physical receiver/board BER. The Python held-out QAM256 BER remains model-only
  and nonzero. FPGA resource/timing/power remains deferred per user direction.
- Files: `rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv`,
  `dv/uvm/formal/thermo5_ef2_stability_harness.sv`,
  `dv/uvm/formal/run_thermo5_gap_fpv.tcl`,
  `dv/uvm/formal/run_thermo5_convergence.tcl`,
  `dv/uvm/formal/run_thermo5_scoped_formal.py`,
  `dv/uvm/formal/README.md`, `docs/verification/thermo5-ef2-stability.md`,
  `docs/verification/thermo5-centered-cubic-ef2-status.md`,
  `docs/verification/thermo5-dv-portfolio.md`,
  `docs/ai-native/commands.md`, `docs/exec-plans/active/execution-frontier.md`,
  and `docs/UPDATE_LOG.md`.

## 2026-10-28 01:26 SGT - GT-parent active-packet loss response

- Added a sticky GT-health fault latch in the ZU15EG parent. Raw health still
  blanks PA immediately; an active-packet link loss now remains visible as
  `stream_fault` across the health-triggered application reset and keeps PA
  disabled through link recovery until external reset clears the fault.
- Added `FPGA_USE_XPM_FIFO` as a parent parameter with the existing FPGA default
  of `1`, so the Linux parent-level VCS test can select the generic FIFO while
  the hardware configuration remains on XPM.
- Added the VCS target `thermo5-gt-parent-link-fault-vcs` and a controllable GT
  Wizard substitute testbench. It injects loss while an AXI packet is open and
  checks immediate PA blanking, sticky fault, no early re-enable, and clean
  external-reset recovery. The model is not a GT Wizard/XPM or board test.
- Checks: parent link-fault VCS target PASS (`pa_immediate_blank=1`,
  `fault_sticky=1`, `reset_recovery=1`); current-source generic thermo5 VCS/UVM
  regression PASS; centered-cubic EF2 regression including the two-packet
  STOP/drain/restart test PASS (112 ordered four-plane outputs); Python
  reference-model unittest suite 36/36 PASS; `git diff --check` PASS.
- Not run: XSim/PowerShell remains unavailable. Real-XPM parent coverage,
  GT Wizard/TXP simulation, RX/CDR/deskew, EF2 formal proof, and physical link
  signoff remain open. FPGA resource/timing/power work remains deferred per
  user direction.
- Files: `fpga/zu15eg/rtl/thermo5_qsfp_gt14_parent.sv`,
  `dv/uvm/sim/Makefile`,
  `dv/verif/integration/gt_parent_fault/tb_thermo5_gt_parent_link_fault.sv`,
  `docs/ai-native/commands.md`,
  `docs/exec-plans/active/execution-frontier.md`,
  `docs/verification/thermo5-centered-cubic-ef2-status.md`,
  `docs/verification/thermo5-dv-portfolio.md`,
  `docs/verification/thermo5-test-level-matrix.md`,
  `docs/verification/thermo5-integration-cdc-contract.md`,
  `docs/verification/thermo5-ef2-stability.md`, and
  `docs/UPDATE_LOG.md`.

## 2026-10-28 01:01 SGT - EF2 main-chain stop/restart closure and report sync

- Completed the current-source centered-cubic + EF2 verification follow-up.
  The AXI-Lite wrapper now preserves source prefill before the first RUN and,
  after a completed STOP/drain, waits for two fresh FIFO beats before enabling
  the gearbox. The two-packet STOP/restart test now issues STOP while packet 2
  is open and checks all 112 ordered outputs across four planes.
- Updated current execution state and qualification/coverage reports to mark
  EF2 as the thermo5 main-chain default, record the new STOP/restart PASS,
  correct the generic raw URG score to 79.86%, and identify XSim/formal/XPM/GT
  vendor-model/physical limits. The EF2 report links to the current manifest
  at `runs/thermo5_ef2_qualification/vcs_current_final/`.
- Updated the EF2 qualification packager to locate the required coverage group
  in any `grp*.html` report instead of assuming that URG always names it
  `grp0.html`.
- Checks: current-source generic VCS/UVM regression and coverage merge PASS;
  AXI-Lite VCS/UVM regression PASS; focused two-packet STOP/drain/restart PASS
  (112 outputs, six event bins, zero underflow/protocol errors); EF2 long-frame,
  clamp/recovery qualification PASS; four-path behavioral serializer loopback
  PASS; Python reference-model unittest suite 36/36 PASS; packager
  `py_compile` PASS; `git diff --check` PASS.
- Not run: XSim/PowerShell is unavailable on this Linux host. EF2 formal proof,
  real-XPM coverage, EF2 GT Wizard/TXP rerun, and physical FPGA timing/resource
  work remain open or deferred. FPGA resource/timing/power were explicitly
  deferred by the user; no PPA or physical QAM256 claim is made.
- Files: `rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv`,
  `dv/uvm/tests/thermo5/axil/thermo5_sku_axil_stop_restart_test.svh`,
  `dv/uvm/sim/package_thermo5_ef2_qualification.py`,
  `docs/exec-plans/active/execution-frontier.md`,
  `docs/verification/thermo5-centered-cubic-ef2-status.md`,
  `docs/verification/thermo5-dv-portfolio.md`,
  `docs/verification/thermo5-ef2-stability.md`,
  `docs/verification/thermo5-uvm-coverage.md`,
  `docs/ai-native/commands.md`, and `docs/UPDATE_LOG.md`.

## 2026-10-27 - centered-cubic / EF2 roadmap checkpoint

- Re-ran the centered-cubic sustained-throughput XSim test: 1,024 ordered
  outputs with zero bubbles. Added a focused held-out EF2 benchmark runner and
  evaluated six new 24-symbol 256-QAM seeds at STEP=5120, 20-bit state, and
  RMS drive 0.08. Result: 117/672,768 uncoded errors, BER 1.739e-4 with 95%
  Wilson interval [1.451e-4, 2.084e-4], mean EVM 2.517%, and no input/state
  saturation. JSON is under the ignored `runs/` directory.
- Added six explicit event bins for AXI-Lite STOP/drain/restart and integrated
  the scenario into the optional centered-cubic + EF2 VCS candidate target.
  Correct 112-word EF2 vectors were generated, but VCS stopped before compile
  with `Cannot find license file`; do not count this scenario as PASS. The
  target dry-run confirms ORDER=2 / STEP=5120 is passed consistently.
- Checks: XSim sustained test PASS; Python reference-model tests 36/36 PASS;
  benchmark `py_compile` PASS and held-out run completed; candidate regression
  dry-run PASS; `git diff --check` PASS. The prior full generic/XPM candidate
  regression remains 2026-10-26 evidence, not a rerun in this checkpoint.
- Limits: EF2 is still a scalar 32-step nonlinear recurrence with no
  timing-qualified pipeline; candidate UVM STOP/restart remains blocked on
  VCS license; Windows host free memory was about 6.8 GiB, below the 12-14
  GiB route estimate, so no ZU15EG timing-driven route was launched. Keep
  causal/first-order as the frozen default and Centered-Cubic + EF2 as a
  research candidate. No commit or push was made.

## 2026-10-26 - centered-cubic + EF2 candidate throughput and DV

- Fixed centered-cubic FIR full-queue ready look-ahead so an accepted output
  pop can be paired with a replacement input push on the same clock edge.
- Added a sustained-throughput XSim test (1,024 contiguous output words,
  zero bubbles), full-chain XSim candidate options for centered cubic / EF2 /
  STEP, and a dedicated candidate VCS/UVM regression target. Added explicit
  partial four-plane-ready stress and atomicity cross coverage to the
  candidate bubble/backpressure test.
- Checks: standalone centered-cubic XSim PASS (`1024` outputs, `0` bubbles);
  centered-cubic + EF2 (`STEP=5120`) full-chain XSim PASS for generic and XPM
  FIFO; VCS/UVM candidate regression PASS for generic and XPM FIFO with zero
  UVM_ERROR/FATAL. Partial-ready stress hit 109 stalled cycles and reported
  100% plane-atomic cross coverage. `git diff --check` PASS (Git emitted only
  existing CRLF normalization warnings for two edited UVM files).
- OOC/timing: the ZU15EG candidate run generated `synthesized.dcp` (62,597,295
  bytes), utilization, and clock reports: 88,880 LUTs (26.04%), 58,909 FFs
  (8.63%), 2,108 DSP48E2 (59.75%), 6.5 BRAM tiles (0.87%), and modeled clocks
  of 4.571/10/8 ns for core/AXI-Lite/AXI-Stream. The Vivado launcher did not
  return a clean PASS marker; it reported failure to load `fpga_compiler`.
  No routed timing report exists. At recheck Windows host had 1.9 GiB free
  and WSL reported 11 GiB available, below the previous 12-14 GiB
  placement/routing requirement. Do not claim
  candidate timing closure.
- Additional checks: the AXI-Lite candidate regression passed for generic and
  XPM FIFO, including URG merge. Nonlinear DPD bit-true UVM passed for 56 and
  112 words on both FIFO builds. A new two-packet stop/drain/restart test and
  make target were added. VCS parsed/elaborated all 20 design modules for that
  test, then failed to obtain a license at final link. A later three-minute
  license-queue retry also expired without a token; runtime remains OPEN.
  The Python reference-model suite also passed all 36 tests.
- Limits: EF2 still has a 32-step serial combinational recurrence and is not
  timing-qualified. The 20-bit state clamp prevents arithmetic wrap but does
  not prove no clamp for arbitrary inputs. The held-out uncoded BER is a model
  metric; the project has no system BER/BLER target, and GT/board physical
  performance remains open. Details: `docs/verification/thermo5-centered-cubic-ef2-status.md`.

## 2026-10-25 23:16 SGT - add GT-parent pressure and error-frame scenarios

- Added selectable XSim scenarios for four AXIS payload patterns (signed ramp,
  zero I/Q, alternating signed extrema, and impulse) with a reproducible
  `0x5eed0000` source-gap seed. Each test exercises 32 accepted AXIS beats,
  56 output words per lane, and compares all 3,584 serial bits per lane against
  the GT user words at a modeled 14.0-Gb/s TX rate.
- Added negative-frame checks for early beat-15 `TLAST` (sticky
  `core_protocol_error`) and a 16-beat no-TLAST interruption (sticky
  serializer `stream_fault`, PA blanking, and GT idle word). A common reset
  clears each condition and legal replay frames pass the serial-bit checker.
- Added the runner/Tcl `-Scenario` and `-Pattern` options, bounded TX drain
  before pin comparison, and scenario-level logs. Full scope, commands, and
  limitations are documented in `docs/GT_PARENT_STRESS_AND_ERROR_TESTS.md`.
- Files: GT-parent testbench and runner/Tcl; integration README, GT verification
  note, execution frontier, and this log. No RTL datapath or algorithm changed.
- Checks: Vivado 2026.1 GT Wizard baseline XSim PASS; all four stress-pattern
  XSim runs PASS; bad-frame/reset/replay XSim PASS; generic-FIFO VCS
  `thermo5-vcs-regression` PASS (including expected alignment assertion);
  `git diff --check` and PowerShell syntax checks PASS. RX comparison remained
  skipped;
  physical GT and board signoff remain open.

## 2026-10-25 22:28 SGT - add four-lane GT serial TX full-chain simulation

- Added a self-contained XSim GT-parent flow that creates the ZU15EG four-GTH
  GT Wizard behavioral model at 14.0 Gb/s, 125-MHz refclk, RAW 64-bit TX width,
  then simulates AXI-Lite configuration and AXI-Stream frames through thermo5
  to the serial TX pins. The simulation no longer depends on a prior synthesis
  project; the runner defaults to the installed Vivado 2026.1 path.
- Extended the parent testbench to capture sampled TXP data at one configured
  line-rate UI, check 128 alternating idle bits and P/N polarity per lane, and
  bit-compare two 56-word frames per lane against words observed at the GT user
  interface. A frame candidate is accepted only after all 56 words match.
- Evidence: `runs/thermo5_gt14_e2e_clean_20261025_222945/`. PASS: 64 accepted
  AXI beats, 112 GT user words, two frames × 56 words × 64 bits on each of four
  lanes, modeled line rate 14.0 Gb/s / UI 71.428571 ps, zero serial payload
  mismatches. The test intentionally skips RX comparison; GT RX recovery,
  physical serial phase/deskew, eye/jitter/BER, GT-PMA routing, and board/RF
  output remain open.
- A full parent `synth_design` attempt did not finish after several minutes in
  Vivado constraint/timing initialization; it was stopped and is not counted
  as a synthesis pass. Standalone GT behavioral simulation does not require
  that synthesis step.
- Files: GT parent simulation runner/Tcl, GT parent testbench, integration and
  serializer-contract documentation, synthesis README, GT verification note,
  execution frontier, and this update log.
- Checks: clean-directory Vivado 2026.1 XSim GT Wizard regression PASS;
  runner PASS-marker check PASS; `git diff --check` PASS. No RTL datapath or
  fixed-point behavior changed.

## 2026-10-25 15:09 SGT - run EF2 long-frame QAM256 robustness sweep

- Added `benchmark_thermo5_ef2_robust.py` for a 12-symbol, multi-seed 256-QAM
  BER study covering EF2 STEP/input RMS, 18/19/20-bit model state rails, and
  joint 0/3/6-dB backoff with no/7/9-dB source-rate radial PAPR clipping. The
  development and held-out seed sets are disjoint. Output-chain thermal-noise
  power is adjusted from each seed's measured DPA/output RMS relative to its
  no-clipping, 0-dB reference.
- Generalized only the Python fixed-point model's EF2 state width knob; the
  Q1.15 input, bipolar quantizer, 2/-1 feedback, and chronological state order
  remain unchanged. Updated benchmark sorting to prioritize natural-binary
  uncoded QAM256 BER, added state-width/PAPR checks, and documented the run.
- Development winner: STEP=5120, RMS=0.10, 4/168,192 bit errors (BER
  2.378e-5), 2.459% mean EVM. Independent held-out confirmation: 23/168,192
  errors (BER 1.367e-4), 2.461% mean EVM, no saturation. A 19-bit state
  matched 20-bit results without clipping across six tested 12-symbol QAM
  waveforms; 18-bit clipped 54 times. Constant high-level input still clips
  at 19 bits, so RTL remains at 20 bits pending a formally defined operating
  envelope. No first-order default or RTL parameter was changed.
- No-PAPR-limit/0-dB-backoff was the best tested joint point in the current
  illustrative output-chain model. Its development nominal/stress BERs were
  1.249e-4/6.778e-4; the held-out baseline produced 33/129 analog-chain bit
  errors over 168,192 bits. These DPA/output-power/noise values are model
  sensitivities, not calibrated hardware results.
- Files: robust EF2 benchmark, fixed-point experiment model, DSM experiment
  tests, Python reference README, command index, EF2 boundedness/verification
  note, execution frontier, this log. Full JSON is under ignored
  `runs/thermo5_ef2_robust_20261025/summary.json`.
- Checks: `py_compile` PASS; 36 Python unit tests PASS; shortened 2-symbol
  end-to-end smoke PASS; full default 12-symbol sweep completed in 10m55s.
  Regenerated the 56-word centered-cubic EF2 oracle; VCS V-2023.12-SP1 focused
  UVM bit-true compile/runtime PASS (32 source / 56 output words, four planes
  matching, zero UVM_ERROR/FATAL). The held-out report deduplicates an
  identical no-CFR baseline rerun from the first script version. The full VCS
  regression, XSim, and FPGA resource/timing were not run. BER is uncoded
  natural-binary labeling; the output chain is not calibrated, and the
  selected candidate still has nonzero errors.

## 2026-10-24 23:40 SGT - add bounded fixed-point EF2 RTL candidate

- Added optional `TIDSM_ORDER=2` to the thermo5 four-branch transmitter and
  propagated it through parallel, AXIS, AXI-Lite, UVM, and source manifests.
  First-order behavior remains the default. The EF2 implementation uses the
  samplewise recurrence `u=x+2e1-e2`, signed Q1.15 input, signed Q4.15
  saturated state, and signed Q6.15 temporary arithmetic.
- Added the inductive no-wrap/state-bound proof at
  `docs/verification/thermo5-ef2-stability.md`, a fixed-point vector oracle,
  an independent integer-stream benchmark mode, EF2 vector generation, and
  qualitative FIR/drive/backoff/PAPR/STEP notes.
- Fixed-point 256-QAM A/B confirmation at STEP=5120 matches the prior floating
  EF2 result: 2.4724% mean / 2.4890% worst-seed digital EVM, 32.138-dB mean
  SNDR, 4 symbol errors / 5 natural-binary bit errors over 14,016 decisions.
  All three seeds had zero input/state saturation; nominal/stress sensitivity
  EVM is 2.6023%/3.0036% with 11/46 errors. These are Python model results,
  not a measured link or RTL simulation.
- Files: `rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv`, thermo5 RTL
  wrappers, UVM filelist/testbench/Makefile, Python reference/benchmark/tests,
  XSim/OOC/FPGA source manifests, `dv/uvm/refmodel/python/README.md`,
  `docs/ai-native/commands.md`, the EF2 proof, execution frontier, and this log.
- Checks: Python unit tests; fixed-point word-vs-stream bit-true comparison;
  three-seed 8-symbol 256-QAM benchmark; 56-word centered-cubic EF2 vector
  generation; `py_compile`; and `git diff --check` all PASS. VCS candidate
  execution was attempted, but V-2023.12-SP1 refuses the WSL2 6.6.87.2 kernel.
  `make formal-check-tools` could not run because its referenced probe script
  is missing, and direct lookup found no formal engine. The required XSim
  command cannot start because `powershell`/XSim are unavailable here. No
  VCS/formal/XSim PASS is claimed. FPGA resource/timing remains intentionally
  unrun.
- Remaining: run the EF2 VCS UVM bit-true test and regression on a supported
  EDA host; then qualify FPGA timing/resources before considering a default
  change. Keep default order 1 and STEP 7168.

## 2026-10-24 23:04 SGT - complete STEP and DSM order benchmark for 256-QAM

- Added `benchmark_thermo5_step_ntf.py` and the Python-only TIDSM experiment
  model. The tested first-order RTL recurrence remains bit-checked against its
  scalar reference; second-order error-feedback modes are explicitly labeled
  floating-point prototypes. Added hard-decision SER and natural-binary
  uncoded BER metrics to the receiver screen, along with state/headroom
  diagnostics and summary flags that report RTL audit as not applicable for
  the non-RTL candidates.
- Swept current RTL STEP values 0..8192 and NTF/order candidates 1..3. In the
  three-seed, eight-symbol confirmation, current first-order STEP=7168 gave
  3.273% mean / 3.310% worst EVM, 29.702-dB mean SNDR, and 198 symbol errors
  among 14,016 decisions. EF2 STEP=5120 gave 2.472% / 2.489% EVM,
  32.138-dB mean SNDR, 4 symbol errors and 5 natural-binary bit errors; its
  largest observed state/input magnitudes were 4.976/5.976. EF2 STEP=6144 was
  slightly worse; EF2 STEP=7168 exceeded the finite-frame headroom check; EF3
  diverged on this workload. The first-order grid's best setting remains the
  existing STEP=7168.
- Matched nominal/stress output-chain runs (behavioral DPA, output FIR, and
  kTB/NF; illustrative, uncalibrated) gave EF2 STEP=5120 EVM 2.602%/3.004%
  and symbol errors 11/46. The current first-order STEP=7168 gave
  3.370%/3.685% and 234/359 errors. Thus EF2 clears the 3.5% stress EVM screen
  in this model but is not error-free. Reports are under
  `runs/thermo5_step_ntf_sweep_20261024/`.
- Changed files: `dv/uvm/refmodel/python/benchmark_thermo5_tid_receiver.py`,
  `benchmark_thermo5_step_ntf.py`,
  `dsm_refmodel/thermo5_experiments.py`, two Python test files,
  `dv/uvm/refmodel/python/README.md`, `docs/ai-native/commands.md`,
  `docs/exec-plans/active/execution-frontier.md`, and this log.
- Checks: three-seed STEP/order and finalist benchmarks; matched nominal/stress
  output-chain benchmarks; Python unit tests and `py_compile`; 56-word oracle
  vector generation; generic-FIFO VCS thermo5 regression with six positive
  tests and the expected illegal-frame assertion (zero UVM_ERROR/FATAL);
  `git diff --check`.
- Limits: EF2 is not fixed-point or RTL equivalent and has no global loop
  stability proof. Finite-frame error counts do not establish production BER.
  XSim is unavailable on this Linux host. No FPGA resource/timing analysis or
  RTL change was made; retain the current frozen first-order RTL until EF2 is
  fixed-point bounded, bit-true validated, and implementation-qualified.

## 2026-10-24 22:16 SGT - close centered-cubic DPD, packet, and low-power checks

- Extended the Python fixed-point oracle with the RTL memory-polynomial
  arithmetic, including Q2.14 coefficients, temporal tap history, arithmetic
  shifts, and signed-16 saturation. Added a two-tap image with nonzero cubic
  terms strictly for directed verification; it is not a fitted DPD solution.
- Added an AXI-Lite centered-cubic UVM case that compares all four planes for
  one 32-beat/56-word packet and for two back-to-back 32-beat packets
  (64 beats/112 words) with one centered-FIR tail per frame. The same two-tap
  nonlinear DPD image is committed before the first DPD frame boundary.
- Added the repeated-TLAST source-sequence option and a centered-cubic
  low-power STOP case. The test revealed that RUN deassertion could close
  source ingress before the current packet's TLAST. The AXIS wrapper now keeps
  ingress open for that already-started centered packet, then blocks the next
  packet until RUN is requested again.
- Checks: 24 Python model tests PASS; the two nonlinear DPD UVM cases PASS
  with 0 UVM errors/fatals; centered-cubic low-power STOP/drain PASS with all
  56 words bit-true, no underflow/protocol error, zero outstanding work, and
  return to IDLE; generic-FIFO thermo5 VCS regression PASS across all seven
  tests with zero UVM errors/fatals and the expected negative frame assertion.
  Evidence is under `runs/thermo5_gap_closure_axil_vcs/`,
  `runs/thermo5_gap_closure_lowpower_vcs/`, and
  `runs/thermo5_gap_closure_baseline_vcs/`. XSim is not installed on this Linux
  host. FPGA resource/timing was not run per user direction.
- Benchmark status: the existing 450-case FIR/drive/PAPR sweep still ranks
  centered cubic first in corrected EVM for all 18 held-out configurations;
  the actual TID-plane receiver screen averages 3.273% digital EVM / 29.702 dB
  SNDR, 3.370% / 29.447 dB with the illustrative nominal output chain, and
  3.685% / 28.671 dB under its illustrative stress profile. Those output-chain
  parameters are sensitivity assumptions. Thermometric STEP and DSM NTF/order
  sweeps remain pending; no architecture setting was promoted to the default.
- `git diff --check` PASS. Remaining limits: nonlinear RTL arithmetic is
  bit-true checked for the directed two-tap coefficient image, not broadly
  swept across arbitrary coefficient banks; XSim and FPGA mapping/timing are
  pending on the FPGA host.

## 2026-10-24 21:37 SGT - implement optional centered-cubic streaming RTL

- Added `rtl/interp/dsm_interp_x2_centered_cubic_vector.sv`, a ready/valid x2
  interpolator using Q14 `[-1, 9, 9, -1]/16`, round-away-from-zero, and
  W-bit saturation. The frontend selects two instances with
  `INTERP_CENTERED_CUBIC=1`; the existing causal path remains the default.
- Added frame-end handling to the parallel AXI path. `TLAST` crosses the 14:8
  gearbox and stays aligned through the ingress metadata FIFO, frame-gain
  pipeline, and DPD sideband. Stage 1 adds a tagged lookahead vector at the
  frame tail; stage 2 uses and drops it so no extra PA words are emitted.
- The first centered run timed out because frame end was connected directly
  across a multi-cycle frame-gain path. Carrying end metadata with the data
  fixed the stall. A default-build compile also caught a duplicate tie-off on
  the causal second-stage frame-start output; removing that tie-off preserved
  the interpolator's actual marker.
- The first AXI-Lite centered run exposed an over-eager hold assertion that
  compared the first cycle of a stall to the preceding invalid cycle. The
  assertion now checks stability only after a prior stalled cycle; the
  correctly configured AXI-Lite integration run then completed bit-true.
- Added Python oracle/vector mode, centered-cubic UVM selection and count
  checks, the `thermo5-centered-cubic-vcs` target, and the new RTL in simulation,
  formal, synthesis, and FPGA source manifests. Exposed the selector through
  the ZU15EG GT parent while keeping its default disabled. Updated the execution
  frontier, UVM architecture, Python model, and command documentation.
- Checks: centered-cubic VCS bit-true run PASS with stress PA backpressure
  (32 AXI beats, 56 four-plane output words, 3 frame starts, 1 accepted
  `TLAST`, 28 PA stall cycles, zero UVM errors/fatals); default causal
  `thermo5-vcs-regression` PASS across all seven tests, including the expected
  negative frame assertion; centered AXI-Lite config integration PASS (56
  bit-true words, one accepted `TLAST`, no assertion/UVM errors); AXI-Lite
  centered top compile PASS; Python unit suite PASS (22 tests) before the final
  RTL-only edits. Logs are under
  `runs/thermo5_centered_cubic_final2_20261024/`,
  `runs/thermo5_centered_cubic_baseline_regression_fix1_20261024/`, and
  `runs/thermo5_centered_cubic_axil_final_20261024/`. `git diff --check`
  passes; no XSim or FPGA resource/timing run was made on Linux.
- At this point in the earlier implementation record, valid `TLAST` had to
  align to a complete 56-sample group and only a 32-beat packet had been checked.
  The 22:12 entry above adds the short, consecutive-packet, nonlinear DPD, and
  low-power drain closure. XSim and FPGA resource/timing remain open; the
  centered path remains optional and is not the default FPGA preset.

## 2026-10-24 20:43 SGT - rerun thermo5 generic-FIFO UVM regression with VCS

- Retried `thermo5-vcs-regression` after the user started the Synopsys license
  service, using Python-generated four-plane vectors and a fresh output
  directory: `runs/thermo5_tid_receiver_vcs_retry_20261024/`.
- VCS V-2023.12-SP1 compiled successfully. The bit-true, bubble/backpressure,
  FIFO-boundary, FIFO-empty, reset, reset-sweep, and negative-frame tests all
  completed. All seven UVM reports had zero UVM errors/fatals; the negative
  test observed the expected RTL assertion and verified reset recovery.
- Updated the execution frontier to replace the prior license-blocked status
  with the successful retry result. No RTL, MATLAB, or FPGA resource/timing
  implementation changed.
- Check: `make -C dv/uvm/sim thermo5-vcs-regression PYTHON=python3
  THERMO5_VECTORS="$PWD/runs/thermo5_tid_receiver_vcs_vectors"
  THERMO5_OUT="$PWD/runs/thermo5_tid_receiver_vcs_retry_20261024"
  VCS_HOME=/opt/Synopsys/vcs/V-2023.12-SP1` PASS (exit 0).
- Remaining limits: this verifies the frozen thermo5 RTL against the generic
  FIFO UVM configuration; it does not implement or verify centered-cubic
  interpolation RTL. XSim and FPGA resource/timing remain for the FPGA host.

## 2026-10-24 18:02 SGT - validate raw TID timing and receiver metrics

- Added `dsm_refmodel/thermo5_receiver.py` to decode the four serialized planes,
  audit TID branch timing against independent scalar EFM recurrences, separate
  interpolation from the TID boundary, and measure centered-FIR support,
  lookahead, and frame-tail flush.
- Added `benchmark_thermo5_tid_receiver.py`: actual plane sum, 3.5-GHz Fs/4
  DDC, 14-GHz reconstruction filtering, 7-GHz receive filtering, decimation,
  256-QAM OFDM EVM/SNDR, and illustrative nominal/stress DPA, output-network,
  and kTB/NF profiles. Fixed RMS drive to 0.10 so Python seeds 101/307/503 all
  remain below the 0.35 peak limit; seed 307 at RMS 0.11 exceeded the limit and
  was excluded from scoring.
- Audited RTL2 timing as exact `x[n]` on the even phase and the current/past
  average on the following odd phase. Three seeds each had zero scalar EFM
  mismatches across 1,335,296 branch/component samples per candidate. Mean
  centered-cubic digital EVM/SNDR was 3.273%/29.702 dB; nominal analog-model
  EVM/SNDR was 3.370%/29.447 dB; stress was 3.685%/28.671 dB. Frozen RTL2
  digital EVM/SNDR was 20.827%/13.628 dB. Reports are in
  `runs/thermo5_tid_receiver_20261024/`.
- Added centered-cascade support analysis: 2.25 source samples of maximum
  future dependency, three integer samples of stream lookahead, one additional
  8-lane transaction, and three zero samples to flush a known frame tail.
  No RTL, MATLAB reference, FPGA resource, or timing behavior was changed.
- Updated the Python model README, thermo5 verification architecture,
  execution frontier, command index, and this log.
- Checks: 19 Python unit tests PASS; Python bytecode compilation PASS; three
  8-symbol/three-seed end-to-end receiver runs PASS with zero EFM mismatches;
  Python oracle vector generation PASS; `git diff --check` PASS. The required
  Linux VCS regression was attempted but stopped at compile because the
  Synopsys license server was unreachable. XSim is unavailable on this Linux
  host. Neither unavailable result is marked PASS.
- Remaining limits: the DPA, output-network, thermal-noise power, and NF values
  are illustrative; three seeds and eight symbols are a screening set. The
  centered FIR is block-mode only; its RTL transaction timing and explicit
  frame-end handshake/flush remain unimplemented. FPGA PPA/timing were not run
  per user instruction.

## 2026-10-24 15:07 SGT - select Python FIR candidate and expand architecture A/B

- Selected the Q14 centered-cubic x2 interpolation candidate
  `[-1024, 9216, 9216, -1024]` (`[-1, 9, 9, -1]/16`) for the next Python
  architecture iteration. The frozen FPGA RTL configuration was not changed.
- Expanded `benchmark_thermo5_architecture.py` to use two development seeds and
  three held-out seeds. The completed 450-case sweep ranked centered cubic
  first in corrected EVM across all 18 held-out input-normalization/PAPR/
  backoff combinations and separately within each of the three held-out seeds.
- At fixed-average input power and no PAPR clipping, held-out mean corrected
  EVM at 0/6/12-dB backoff was 4.853/0.802/0.871%; assumed output power was
  -30.00/-35.66/-41.63 dBm. A 7-dB PAPR limit at 6-dB backoff increased mean
  corrected EVM to 2.233% and worsened the adjacent-band proxy from -49.00 to
  -37.41 dBc. The report and representative PSD are under
  `runs/thermo5_architecture_ab_20261024/`.
- The 36.8% corrected EVM measured for the delay-aligned RTL 2-tap baseline at
  6-dB backoff is unusually large. The even/odd sample-time convention must be
  checked against the intended waveform reference and an independent RTL /
  bit-true vector before treating the candidate gap as a hardware prediction.
- Updated the Python-model README, AI-native commands, execution frontier, and
  this log. Checks: 12 Python unit tests PASS; benchmark bytecode compilation
  PASS; complete 450-case architecture sweep PASS; `git diff --check` PASS.
  No RTL or fixed-point reference arithmetic changed, so RTL XSim/VCS and
  MATLAB oracle checks were not applicable.
- Remaining limits: the sweep uses a behavioral DPA/output FIR and assumed
  kTB/NF parameters, periodic symbol edges, one integer delay per candidate,
  and eight OFDM symbols per seed. It does not decode actual TID planes for
  EVM/SNDR, establish standard ACLR, or report FPGA PPA/timing. The selected
  FIR still needs streaming lookahead/frame-drain design and implementation
  checks before any RTL configuration change.

## 2026-10-23 22:21 SGT - separate GT bit errors from analog output noise

- Replaced the prior Q15-payload BER/jitter proxy with an independent BER
  injector for the Python thermo5 model's four 64-bit TID output planes.
  Digital bit flips are now reported as discrete errors, separate from noise.
- Refined the output-chain model into deterministic DPA AM/AM, AM/PM, and
  envelope memory, a separate complex FIR output network, and analog thermal
  noise calculated from `kTB + NF` at a declared observation-plane signal
  power. The example powers, bandwidths, noise figures, and DPA parameters
  remain sensitivity assumptions, not calibrated hardware data.
- Added `benchmark_thermo5_gt.py`; 56 output words at BER=1e-3 produced 14
  flips over 14,336 plane bits and 13 affected words. The 64-symbol link
  benchmark at seed 20261023 measured centered-cubic corrected EVM of 0.966%
  ideal, 1.699% nominal, and 3.404% stress, versus forward-linear 4.939%,
  5.039%, and 5.692%. Stress raw EVM was 6.337% cubic and 6.216% forward;
  the selected metric therefore affects the ranking. Stress noise-only EVM was
  about 1.3% at the assumed 37.95 dB SNR.
- Recorded centered cubic as the preferred FPGA algorithm candidate, while
  keeping the frozen 2-tap RTL unchanged. The centered kernel needs future
  samples and a frame-end/flush contract absent from the frontend interface;
  it cannot be enabled by changing a coefficient setting alone.
- Updated `dv/uvm/refmodel/python/README.md`,
  `docs/ai-native/commands.md`,
  `docs/verification/thermo5-uvm-architecture.md`, and the execution frontier.
- Checks: 12 Python unit tests PASS; 64-symbol analog-chain benchmark PASS;
  four-plane GT BER benchmark PASS; Python bytecode compilation and
  `git diff --check` PASS. No RTL or bit-true reference arithmetic changed,
  so the required RTL XSim/VCS and MATLAB-oracle checks were not applicable.
- Remaining limitations: no GT timing/CDR/electrical eye, phase-noise or
  measured analog noise model; DPA/output filter and physical observation
  values are uncalibrated. EVM remains sample-domain with a scalar per-symbol
  fit, and the adjacent-band result is not standard ACLR. Centered-cubic RTL
  framing, latency, throughput, PPA, and timing are open.

## 2026-10-23 19:44 SGT - add Python GT/DPA impairment benchmark

- Added `dv/uvm/refmodel/python/dsm_refmodel/link_models.py` and
  `benchmark_thermo5_link.py` to compare the five interpolation candidates
  through deterministic ideal, GT-only, DPA-only, nominal, and stress
  conditions. GT-like impairments are sample-payload BER, timing jitter and
  I/Q skew; DPA uses a complex-envelope compression/AM-PM model with memory;
  AWGN is selectable by scenario. The assumptions are intentionally explicit
  and replaceable.
- Reran the 64-symbol interpolation baseline after fixing the complex scalar
  least-squares equalizer coefficient conjugation in
  `benchmark_thermo5_interp.py`. The centered cubic result is 1.115% raw and
  0.970% corrected EVM, with 43.72 dB first-image rejection; its raw EVM and
  image/adjacent spectra were unchanged by the equalizer fix.
- Added three link-model tests. The 64-symbol link benchmark ranks centered
  cubic first in corrected EVM for the ideal, GT-only, DPA-only, and nominal
  combined scenarios. Under the arbitrary stress profile, cubic gives 8.75%
  corrected EVM and 28.7 dB image rejection versus forward-linear 9.94% and
  26.5 dB, although raw EVM is slightly worse (10.80% versus 10.57%). This
  promotes cubic as the leading research candidate, not as a frozen RTL change.
- Documented usage, assumptions, metric limits, results, and remaining work in
  `dv/uvm/refmodel/python/README.md`, `docs/ai-native/commands.md`, and the
  execution frontier. Reports are under ignored `runs/`.
- Checks: ten Python unit tests PASS; Python bytecode compilation PASS; 64-
  symbol interpolation and five-profile link benchmarks completed at seeds
  20261022/20261023; `git diff --check` PASS. No RTL, MATLAB fixed-point
  model, oracle vectors, or UVM contract changed, so no RTL/XSim/VCS regression
  was required for this behavior-only screening addition.
- Limitations: GT is Q15 I/Q payload error/jitter/skew, not the DUT's serialized
  four TID planes or electrical GT/CDR; the DPA parameters are not calibrated
  to ADS, transistor simulation, or measurements. The EVM and FFT-bin metrics
  use an oversampled waveform reference and scalar-per-symbol fit, without a
  receiver demodulator or subcarrier equalizer; they do not establish standard
  ACLR or physical RF performance. Cubic adds lookahead and estimated
  arithmetic cost, which have not been mapped or timed.

## 2026-10-22 00:54 SGT - align ASIC handoff, add Python thermo5 model and interpolation screen

- Rewrote the stale ASIC/PPA documentation to use the FPGA frozen thermo5
  settings as the primary configuration. Added a pre-run guard comparing the
  ASIC wrapper and FPGA OOC parameters plus the UVM identity-DPD tie-off. ASIC
  retains a generic async FIFO while FPGA uses XPM. The FPGA OOC still exposes
  runtime DPD pins, so its mapped PPA is not a controlled comparison with the
  constant-specialized ASIC map.
- Added the pure-standard-library Python model and generator for the frozen
  identity-DPD thermo5 chain. It writes the existing source, metadata, and four
  PA-plane `.mem` vectors. Fixed the Python package initializer so its absent
  legacy `bp_ef2.py` no longer blocks imports of available models.
- Added a deterministic 64-QAM OFDM interpolation benchmark comparing the RTL
  2/3/4-tap presets with forward-linear and centered-cubic candidates. Across
  64 symbols at seed 20261022, raw EVM was 72.01%, 86.25%, 97.02%, 6.23%,
  and 1.12%, respectively; after one common complex gain/phase fit per symbol,
  EVM was 70.29%, 79.75%, 84.47%, 4.96%, and 0.97%. The benchmark JSON is in
  the ignored `runs/` directory. Its adjacent-band value is a digital proxy,
  not standard ACLR.
- Corrected vector defaults to the 56-word UVM contract and aligned frame
  starts at words 1/15/36 after an initial 64-word attempt triggered the
  expected alignment assertion and UVM array truncation.
- Updated `syn/README.md`, `syn/asic/README.md`, `syn/asic/PPA_MATRIX.md`,
  `dv/uvm/README.md`, `dv/uvm/refmodel/python/README.md`, the thermo5 UVM architecture note,
  `docs/ai-native/commands.md`, and this frontier/log to match the current
  source of truth.
- Checks run: four Python unit tests PASS; Python bytecode compilation PASS;
  ASIC/FPGA parameter guard PASS; generic VCS thermo5 regression PASS using
  Python vectors (56-word bit-true, backpressure, FIFO boundary/empty, reset,
  reset sweep, expected illegal-frame assertion; zero UVM errors/fatals);
  `git diff --check` PASS.
- Not run: MATLAB comparison and required XSim smoke because MATLAB, Vivado/
  XSim, and PowerShell are unavailable. ASIC mapping was not run: no local
  standard-cell `.db` or Synopsys DC/Formality shell is visible. No RTL
  algorithm change was made. The interpolation screen suggests the current
  phase ordering should be reviewed before any candidate is promoted; the
  trial EVM excludes DPD/TID/PA/RF and does not establish system ACLR.
- The exact foundry/process flavor is not identified in this repository, and
  no AMS/RF model or IP views are visible. DAC/PLL/RF-front-end/PA support
  therefore remains unverified.

## 2026-10-21 - explicit AXI-Lite packet end and parent validation refresh

- Added `s_axis_tlast` to the optional AXI-Lite wrapper and ZU15EG four-GTH
  parent. The stop-safe packet contract is now explicit: packet lengths are
  positive multiples of 32 accepted 14-lane source beats; an early `TLAST`
  raises sticky protocol diagnostic without resetting gearbox alignment. The
  frozen parallel-config SKU is unchanged.
- Added a dedicated `thermo5-axil-long-frame-vcs-run` target and reproduction
  instructions. Generic VCS passed a 64-beat/two-quantum packet with 112
  four-plane output words; a real-XPM run of the same case passed. The parent
  reset-only XSim passed with the new signal connected; RX compare was skipped.
- Refreshed the parent XDC input group for `s_axis_tlast` and added synthesis
  timing, I/O, clock-interaction, exception and check-timing reports plus a
  routed WNS/WHS gate to the parent flow. AXIS/AXI-Lite/board min/max delays
  remain explicitly provisional because actual SoC and board timing contracts
  are not available.
- The current-source ZU15EG parent synthesis attempt under
  `runs/thermo5_parent_current_synth_20261021/` was interrupted when available
  system memory fell to about 0.7 GiB. Partial post-synth reports were written,
  but there is no checkpoint or clean exit, and the first report order placed
  clock-interaction analysis before asynchronous groups/RX output delay. The
  Tcl order was corrected; rerun before using timing reports. Route was not
  launched; the known requirement is 12-14 GiB free. No OOC timing PASS is
  claimed. CDC/RDC and physical GT/board signoff remain open.
- Checks already run: generic thermo5 and AXI-Lite regressions, generic and
  XPM 112-word graceful-stop tests, required frozen I2/D1 XSim, and parent
  reset-only XSim all PASS. `make -n` for the new long-frame target and
  `git diff --check` PASS.

## 2026-10-19 - AXI-Lite graceful RUN stop and drain

- Replaced the AXI-Lite wrapper's hardwired `core_drain=0` with a stop/drain
  controller. RUN low now closes AXI ingress at the configured 32-beat source
  frame boundary, keeps core and GT-user consumption active, and clears
  RUN_ACTIVE only after FIFO/gearbox/frontend/four-plane output drain. STATUS
  bits 3/4 expose RUN_ACTIVE and DRAINING. A true starvation while RUN remains
  asserted still sets the existing underflow diagnostic.
- Added a separate UVM scenario and ran generic and real-XPM AXI-Lite/URG
  regressions. Both pass the full 56-word four-plane MATLAB comparison with no
  underflow/protocol error and verify status clears after drain. The generic
  baseline and required directed I2/D1 XSim pass. Parent XSim passes graceful
  TX stop/drain, idle and common-reset recovery for 112 TX words; RX comparison
  was intentionally skipped.
- Updated the AXI-Lite architecture, GT-parent integration contract, test
  matrix, frozen-SKU STOP evidence, and execution frontier. The source AXI
  interface has no `TLAST`; the feature therefore assumes the documented fixed
  32-beat frame contract. Arbitrary-length frame stopping is not claimed.
- ZU15EG AXI-Lite OOC synthesis produced `synthesized.dcp`, clock and
  utilization reports (84,804 LUTs, 88,520 registers, 1,936 DSPs, 6 RAMB36,
  1 RAMB18). The repository checkpoint validator reopened the DCP and
  regenerated utilization successfully. The original PowerShell launcher
  returned nonzero with Vivado `[Common 17-217] Failed to load feature
  'vivado'`; report this as independently validated synthesis artifacts, not
  a clean launcher PASS. No routed timing run was performed. Parent routed
  CDC/RDC/STA, real I/O budgets, RX recovery and board output remain open. No
  commit or push made.

## 2026-10-19 - AXI-Lite in GT-parent global reset and regression repair

- Added the 100-MHz AXI-Lite bus/clock to the thermo5 four-GTH parent. Its
  reset is now released by the same qualified parent reset controller as the
  125-MHz AXI-Stream and GT-derived 218.75-MHz core resets, with an independent
  two-edge release synchronizer per domain. Preserved the frozen parent
  `DPD_MAX_TAPS=1` SKU and routed software RUN into the continuous GT-user
  boundary.
- Extended parent XSim for clock-stable qualification, reset defaults/ID,
  independent local release, AXIL RUN/COMMIT and frame-boundary application,
  GT-health commit cancellation, and multi-source reset/recovery. Reset-only
  XSim PASS with RX comparison skipped; full RX compare still fails because
  the behavioral RX user clock stays low and returns the known `0x55...`
  receive pattern. See `docs/verification/thermo5-reset-cdc-evidence.md`.
- `run_xsim_thermo5_i2_d1_axis.ps1` PASS. Generic VCS regression PASS across
  seven scenarios. Focused AXI-Lite VCS regression PASS, including register
  access/protocol, commit/mailbox integration, coefficients, negative/fault
  tests, parameter guard and URG merge. VCS compile found a missing UVM
  `(name,parent)` constructor in the extracted bit-true test class; added the
  forwarding constructor and reran successfully.
- ZU15EG parent synthesis generated a checkpoint, clock and utilization
  reports, but its launcher returned nonzero with `Failed to load feature
  'vivado'`; do not call this a clean synth PASS. No routed parent run was
  attempted because 8.9 GiB was free, below the known 12-14 GiB requirement.
  Parent routed CDC/RDC, actual SoC I/O budgets, RX recovery and board output
  remain open. No RTL arithmetic or fixed-point behavior changed.

## 2026-10-18 - separate frontend/backend flow-control subsystem tests

- Kept the existing MATLAB bit-true subsystem benches as simple always-ready
  baselines and added dedicated frontend bubble/PA-backpressure and backend
  four-plane common-backpressure tests. The new tests reuse the existing MATLAB
  vectors and compare every accepted output word against the same oracle.
- Frontend flow-control XSim PASS: frozen INTERP_TAPS=2 / DPD_MAX_TAPS=1,
  64 output words, 16 inserted source-bubble cycles and 28 observed PA stall
  cycles. Backend XSim PASS: 128 vectors, 32 inserted source-bubble cycles and
  86 observed partial-ready stall cycles; all four output words remained
  aligned/stable and matched the oracle.
- Existing baseline XSim reruns also PASSed: frontend parameterized runner
  (the inherited environment selected 4-tap interpolation / DPD_MAX_TAPS=4)
  and backend 128-vector oracle test. Baseline logs are under
  `runs/thermo5_frontend_tx_xsim/` and
  `runs/thermo5_fs4_multipa_tx_xsim/`.
- Updated subsystem READMEs, regression commands and test-level matrix. No RTL
  or UVM behavior changed; reset/replay and CDC remain covered at IP/system
  level rather than duplicated in these subsystem cases.

## 2026-10-16 - colocate directed verification runners

- Moved 11 focused XSim runners from the shared scripts directory into the
  corresponding AXIS/FIFO, interpolation, TID32, GT-user block, TX frontend,
  TX backend, or serializer-loopback integration directory.
- Retained the former dv/verif/scripts command paths as thin forwarding
  shims, preserving existing local workflows. Updated the regression guide,
  block/subsystem READMEs, migration map, and test-level explanations.
- Clarified that the raw64 GT-user test is a single-module block test, not a
  subsystem tier; the four-branch TID/Fs4 backend test and serializer
  behavioral loopback are separate scopes.
- Checks: PowerShell parser and root/source-path audit passed for 12 canonical
  runners and 11 compatibility shims. Isolated XSim passed for raw64 boundary,
  the 64-vector frontend subsystem at INTERP_TAPS=2/DPD_MAX_TAPS=1, and the
  128-vector four-plane backend. Evidence is in
  runs/dv_layout_verify_20261016/.
- Limitation: the full AXI-ingress IP test was not rerun because its default
  output directory already contains prior artifacts. Its canonical runner,
  testbench, and source paths resolved; no RTL or test behavior was changed.

## 2026-10-16 - classify AXI-Lite as a thermo5 block and document ingress sizing

- Added `dv/verif/block/axil/` as the control-block home for the standalone
  reset-overlap and illegal-parameter harnesses. Kept reusable UVM agents and
  AXI-Lite scenario classes under `dv/uvm/`; updated Makefile and documentation
  consumers to the new harness paths.
- Made the two signal-processing subsystem contracts explicit: frontend is
  AXIS/AFIFO/14:8 gearbox plus gain/interpolation/DPD; backend is four-plane
  TID/Fs4 plus the digital GT-user handoff. Test sources are indexed without
  duplicating the block-level raw-GT test or behavioral loopback.
- Added architecture notes documenting the current depth-16/465-bit FIFO,
  equal-rate throughput, optional low-power 4-beat prefill, finite stall capacity and the case
  where a whole-frame buffering requirement would need a deeper FIFO.
- Checks: relocated `thermo5-axil-cfg-unit-vcs` harness PASS (both reset-window
  tuples hit without active-payload change); `thermo5-axil-vcs-parameter-guard`
  PASS (expected MAX_TAPS=0/5 diagnostics); Makefile/source path audit, JSON
  validation, and `git diff --check` PASS. Logs are under
  `runs/thermo5_axil_block_reorg_20261016/`.
- Limits: the standalone harnesses are not the full generic/XPM AXI-Lite UVM
  regression, whole-design code-coverage closure, CDC/RDC signoff, or physical
  GT/board signoff.

## 2026-10-16 - clarify thermo5 block/subsystem/integration boundaries

- Kept the 14-lane AXI ingress, asynchronous FIFO implementation, and 14:8
  repacker documented as one public-interface block (`dsm_axis14_to_core8_cdc`);
  the internal FIFO choice is generic or AMD XPM, not a separate DUT interface.
- Reshaped the subsystem taxonomy to exactly two signal-processing groups:
  thermo5 frontend and four-plane TID/Fs4 backend. Moved the backend-focused
  four-plane bench to `subsystem/tx_backend/`; moved serializer behavioral
  loopback and GT-parent tests to `integration/`.
- Clarified that the DPD arithmetic datapath and its AXI-Lite config/mailbox are
  distinct blocks, while UVM wrapper tests verify their control-to-datapath
  integration. Updated runners and path records; ignored local XSim/VC Formal
  generated databases.
- Checks: source-path/reference audit, JSON validation and `git diff --check`
  PASS; moved four-plane backend XSim PASS (128 MATLAB vectors); moved
  behavioral serializer loopback XSim PASS (64 words / 4,096 bits per path).
  The generic AXI-Lite VCS regression was run earlier in this session before
  this path/documentation-only reorganization; XPM was not rerun after
  AXI-Lite test extraction.
- Limits: serializer loopback remains behavioral only; GT serial RX, deskew,
  parent I/O timing and board output remain open.

## 2026-10-16 - split thermo5 AXI-Lite scenarios into named UVM tests

- Separated AXI-Lite positive configurations (default, coefficient transport,
  nonlinear image transport, tap-4 identity) and boundary/fault/illegal-frame
  scenarios into dedicated test source files. Shared AXI access helpers and
  common commit/stream/reset checks remain in the default config base test.
- Removed mode-selection plusargs from the common config test; XSim and VCS now
  select the scenario with `UVM_TESTNAME`. Added focused Make targets and
  updated URG database naming for coefficient-transport runs.
- A first nonlinear-image run exposed that the identity MATLAB oracle cannot
  validate a non-identity DPD image. The test is now explicitly control-plane
  only for that image: it checks mailbox/pending/active payloads, all 56 output
  handshakes, source completion, and protocol health; it does not claim
  nonlinear arithmetic bit-true validation.
- Checks: AXI-Lite VCS compile PASS; generic AXI-Lite VCS regression PASS with
  URG merge; additional VCS runs PASS for nonlinear-image configuration,
  tap-4 identity (56-word oracle), and commit-boundary phase (56-word replay).
  The full regression and separate runs are under
  `runs/thermo5_axil_split_final_20261016/`.

## 2026-10-16 - isolate thermo5 AXI-Lite UVM tests

- Moved the optional thermo5 AXI-Lite test classes into
  `dv/uvm/tests/thermo5/axil/`; added the directory to the thermo5 UVM filelist
  include path and documented that the tests reuse the shared thermo5 env and
  bit-true scoreboard.
- No RTL, test behavior, or coverage criteria changed. Source closure and VCS
  compile passed with `THERMO5_USE_AXIL=1` in
  `runs/axil_test_move_compile_20261016/`. Existing VCS coverage reports are
  unchanged and were not regenerated by this source-only organization change.

## 2026-10-15 17:29 SGT - frozen thermo5 full AXI-Stream routed OOC PASS

- Ran the current no-AXI-Lite `tid32_thermo5_axis_frontend_tx` on
  `xczu15eg-ffvb1156-2-i` with XPM FIFO, 125 MHz AXIS, 218.75 MHz core,
  `INTERP_TAPS=2`, `DPD_MAX_TAPS=1`, and low-power control disabled. The run
  covers the ingress FIFO/14:8 gearbox through interpolation, identity DPD,
  thermo5 output logic, and all four PA-code planes.
- Routed all 98,546 routable nets with zero routing errors. Separately reopened
  `routed.dcp` and generated timing/check/utilization reports; Vivado exited 0.
  WNS/TNS/WHS/THS = +0.504/0.000/+0.027/0.000 ns, with zero failing endpoints
  among 149,172 modeled endpoints. Worst setup path is the memory-DPD DSP
  pipeline (3.765 ns data delay: 2.686 ns logic + 1.079 ns route). Resources:
  43,837 LUTs, 53,375 registers, 496 DSP48E2, 6.5 BRAM tiles. Vivado reported
  108 ordinary warnings, 0 critical warnings, and 0 errors.
- Evidence: `runs/thermo5_full_axis_ooc_20261015_retry2/`. No RTL changed.
  `check_timing.rpt` still reports 570 top-level inputs with no input delays
  and 264 outputs with no output delays. Therefore this is a routed internal
  OOC PASS only; parent I/O budgets, system CDC/RDC/reset, GT, and board output
  remain OPEN. Initial report generation was stopped for workstation memory
  headroom after the route; retry2 saved the routed checkpoint first and
  completed reports in a separate Vivado invocation.

## 2026-10-15 14:11 SGT - thermo5 focused branch source closure

- Scope: created `thermo5` from the pushed full-project `main`; removed 666
  tracked non-thermo5 source/build/verification files from this branch only.
  `main` remains the full-project source. Preserved shared CDC/FIFO, DPD,
  interpolation and TID dependencies required by the thermo5 tops, plus its
  XSim/VCS-UVM/formal, MATLAB reference, ZU15EG and OOC flows.
- Updated branch README, AGENTS navigation/check commands, execution frontier,
  repo-hygiene required file, and thermo5 CI branch trigger. No RTL behavior
  changed. The remaining `thermo5` source closure was checked against the UVM
  filelist and package includes.
- Verification: VCS/UVM frozen-SKU generic and real-XPM regressions PASSed;
  each includes six positive directed cases, an expected illegal-frame control,
  and three extra MATLAB payload seeds. Both URG merges exited 0; raw hierarchy
  code scores were 87.79% generic and 80.66% XPM (not a 100% coverage claim).
  Direct 56-word XSim full-chain bit-true test PASSed at seed 861015. Both staged
  and unstaged `git diff --check` returned 0.
- Reproducibility: local logs/VDBs are retained only under the ignored
  `runs/thermo5_branch_verify_20261015_e/`; no generated artifacts were added.
  Existing ZU15EG routed evidence remains applicable because RTL is unchanged;
  parent I/O, system CDC/RDC, and physical board output remain OPEN.

## 2026-10-15 12:04 SGT - Thermo5 AXI-Lite ZU15EG routed OOC PASS

- Scope: only the AXI-Lite thermo5 frontend SKU (`INTERP_TAPS=2`,
  `DPD_MAX_TAPS=4`, XPM FIFO) on `xczu15eg-ffvb1156-2-i`; resumed the current
  synthesis candidate through `opt_design`, placement, physical optimization,
  and default timing-driven `route_design`.
- Result: Vivado exited successfully. All 218,958 routable nets are fully
  routed and route verification passed with zero route errors. Final
  WNS/TNS/WHS/THS = +0.198/0.000/+0.018/0.000 ns; no setup or hold endpoints
  fail under the modeled constraints. AXI-Lite and AXIS clocks also have
  positive setup/hold slack. Vivado reported 103 ordinary warnings,
  0 critical warnings, and 0 errors; warnings concern OOC clock-source and
  part-pin metadata. Routed resources: 81,576 LUTs (71,041 LUT logic,
  10,535 LUTRAM), 88,407 CLB registers, 1,936 DSP48E2s, and 6.5 BRAM tiles.
- Worst path is now a memory-DPD DSP pipeline path from lane 8 `r4_full_s2`
  DSP register to a DSP A/B input register (4.067 ns data delay, including
  1.424 ns routed net delay); the former ready/CE fanout path is no longer the
  critical path.
- Evidence: `runs/thermo5_axil_readytree_route_20261015_20261015_114457/`;
  resumable implementation checkpoint: `runs/thermo5_axil_readytree_place_physopt_20261015_20261015_110018/`.
  The final timing summary reports zero unconstrained internal endpoints, but
  `check_timing.rpt` still lists 527 inputs without input delays and 308
  outputs without output delays, and OOC ports lack parent `HD.PARTPIN_LOCS`.
  This is an internal OOC timing PASS, not parent/board I/O signoff. Parent
  timing budgets and system-level CDC/RDC/reset review remain open.
- Functional regression evidence for this RTL iteration remains: generic and
  real-XPM 56-word four-plane bit-true PA-ready-stress tests pass (seeds
  420204/420205), P0 XSim 7/7, and IP smoke PASS. This entry changes status
  documentation only; no RTL changed in this route run.

## 2026-10-15 10:48 SGT - Thermo5 AXI-Lite ready-tree timing iteration

- Replaced the single-point ready cut with four two-entry word-atomic
  registered-ready queues at CDC/frame-gain, interp1/DPD, DPD/interp2, and
  interp2/TID boundaries. Frame-start and frame-gain metadata stay attached
  to their samples; the active AXI-Lite SKU configuration and arithmetic are
  unchanged. The extra ingress and final queues add two fixed core cycles.
- Current-source checks: generic and XPM thermo5 AXI-Lite 56-word bit-true
  regressions with PA-ready stress pass; required P0 XSim passes 7/7; IP smoke
  passes; `git diff --check` passes.
- Fresh ZU15EG synth checkpoint was separately reopened and report generation
  exited 0. Mapped resources are 84,771 LUT, 88,497 FF, 1,936 DSP48E2, and 6.5
  BRAM tiles. Unplaced diagnostic WNS/WHS are +1.143/+0.078 ns; the top path
  is now inside the memory-DPD DSP/ALU lane. This is not routed timing closure.
- The synth launcher returned nonzero after writing the DCP with
  `Failed to load feature 'vivado'`, matching the earlier launcher-exit issue.
  The separate checkpoint validation completed successfully. Timing-driven
  route remains pending: free physical memory was 11.68 GiB versus a prior
  10.7 GiB placement peak; waiting for safe workstation headroom. OOC ports
  still lack real parent I/O delay budgets.
- Evidence: `runs/thermo5_axil_readytree_synth_20261015/`; an earlier single
  ready-cut iteration with WNS=-0.339 ns is preserved in
  `runs/thermo5_axil_readycut_synth_20261015/` and is superseded.

## 2026-10-14 04:04 SGT - OOC route paused at workstation memory limit

- Relaunched Vivado with the required elevated Windows environment from the
  saved 55.0 MB `optimized.dcp`. It reopened the checkpoint, validated all
  three expected clocks, and progressed through placer initialization into
  `Phase 2 Global Placement` (`runs/thermo5_axil_route_resume_20261014_0405/`).
- At the Phase 2 boundary Vivado had peaked at 8.73 GB and Windows reported
  about 591 MB available physical memory. I interrupted the run before the
  workstation became unstable. It did not save `placed.dcp`; the original
  `optimized.dcp` remains intact. System memory recovered to about 8.8 GB.
- The prior unexplained placement exit still has no correlated Windows crash
  or resource-exhaustion event. The new run's stop was deliberate due to low
  available memory. PowerShell parsing and `git diff --check` pass; no routed
  STA result is available and no timing PASS is claimed.
- GitHub `main` contains commit `93faef8`. Route helper and current status
  updates are subsequent local changes and have not been pushed.

## 2026-10-14 03:49 SGT - Resume OOC placement from optimized checkpoint

- The first default-directive continuation successfully reopened the current
  synthesis DCP, completed `opt_design`, and saved
  `runs/thermo5_axil_route_resume_20261014_0110/optimized.dcp` (55.0 MB).
  Vivado exited during global placement/PBP before producing `placed.dcp`; the
  log contains no Tcl/Vivado error summary, and no correlated Windows
  Application Error or resource-exhaustion event was found. The exit cause is
  therefore unknown, not attributed to OOM.
- Extended the checkpoint-resume Tcl/PowerShell flow to accept
  `ResumeFrom=optimized`, so placement can restart directly from the saved
  optimized checkpoint. PowerShell parser validation and `git diff --check`
  pass. A placement retry from the saved checkpoint was attempted and stopped
  at low available workstation memory; see the 04:04 update above.
- The measured baseline remains FAIL_SETUP (WNS=-0.630 ns, TNS=-23.465 ns,
  WHS=+0.028 ns). No new routed result is claimed. Parent I/O constraints,
  CDC/RDC and bundled-data timing review remain open.
- GitHub `main` contains commit `93faef8`; the current route helper and status
  updates are subsequent local changes and have not been pushed.

## 2026-10-14 01:10 SGT - Resource-bounded OOC route continuation

- Timing-driven candidate3 was interrupted after extended placement/clock-region
  work when system commit headroom fell below 400 MB. It had no routed
  checkpoint, timing summary, or route status. Its current-source 56.9 MB
  `synthesized.dcp`, clocks, and synthesis utilization report remain intact in
  `runs/thermo5_axil_timing_candidate3_20261013/`.
- Added checkpoint-resumable OOC scripts under `syn/`. They save optimized,
  placed, and post-phys-opt checkpoints; use default implementation directives
  rather than the memory-intensive Explore/AggressiveExplore sequence; and save
  timing evidence before CDC. Scripts are added but the resume route has not yet
  been run.
- Baseline remains FAIL_SETUP (WNS=-0.630 ns, TNS=-23.465 ns, WHS=+0.028 ns).
  No new timing PASS is claimed; parent I/O budgets, CDC/RDC, and the detailed
  CDC report remain OPEN.
- GitHub `main` contains confirmed commit `93faef8`. The checkpoint-resume flow
  and this status update are later local changes and have not been pushed.

## 2026-10-13 22:15 SGT - AXI-Lite routed OOC timing diagnosis and rerun

- The full OOC implementation for `tid32_thermo5_axi_lite_axis_frontend_tx`
  reached routed timing analysis at 218.75-MHz core, 100-MHz AXI-Lite and
  125-MHz AXI-Stream. The result is FAIL_SETUP: WNS=-0.630 ns, TNS=-23.465 ns
  across116 endpoints; WHS=+0.028 ns with no failing hold endpoints. AXI-Lite
  and AXI-Stream intra-clock slack is positive.
- The worst path is a memory-DPD lane3 DSP cascade to a RAMB18 input, with
  4.888 ns data delay (2.634 ns logic, 2.254 ns routing). Other top failures
  include route-dominated TID recursive-state carry paths. This is not a
  CDC-path failure. Timing analysis also flags 527 inputs and308 outputs with
  no I/O-delay budget; no parent/board I/O signoff is implied.
- Vivado PID18420 was stopped after the routed FAIL_SETUP result was captured;
  it remained blocked in `report_cdc -details` and had not produced `routed.dcp`,
  `summary.csv`, or a completed CDC report. This is an incomplete OOC flow, not
  a timing PASS. The OOC Tcl saves timing/checkpoint artifacts before CDC.
- The first timing-driven candidate launch failed before Vivado emitted any
  log content (Windows process status `0xC0000022`, access denied); this is a
  tool-launch failure, not a DUT result. A fresh timing-driven OOC is now
  running in `runs/thermo5_axil_timing_candidate3_20261013/` after launching
  Vivado with the required Windows process environment. The previous synth
  checkpoint is not reused because `rtl/axis/dsm_reset_sync.sv` changed after
  it was generated.
- Checks: `git diff --check` PASS. Baseline remains FAIL_SETUP; candidate3 has
  no result yet. The 10-ns bundled-data max-delay is provisional and 527 input/
  308 output delays are absent, so no parent/board I/O signoff is implied.

## 2026-10-13 16:10 SGT - AXI-Lite generic/XPM VCS and URG closure update

- Reran the current AXI-Lite UVM/URG target in licensed Rocky for generic and
  real Vivado XPM FIFO builds. Both completed with
  `THERMO5_AXIL_COVERAGE_MERGE_PASS`; each covered positive configuration and
  coefficient-mailbox transfer with 56-word four-plane bit-true comparison,
  illegal-frame assertion/reset recovery, mailbox-corruption assertion/reset
  recovery, and `MAX_TAPS=0/5` guards. UVM reports had zero warnings/errors/
  fatals; negative tests checked their expected RTL assertion/`$error`.
- Added AXI-Lite monitor functional coverage for address/response/strobe,
  AW/W ordering, response backpressure, and reset assertion/release; added a
  read-only IP-ID write DECERR/readback-preservation check. Merged URG reports
  show 100% for `write_cg`, `read_cg`, and `reset_cg` in both FIFO builds.
- The RTL was not changed. The AXI-Lite RTL module's merged raw code score is
  93.74% (line99.38%, condition95.95%, toggle82.13%, branch97.50%). The line315
  `(0,1,1)` condition tuple, write-case default, and low16-bit coefficient
  slices in bundled-data images remain OPEN; only the reviewed line88 tuple is
  waived. No 100% raw code-coverage claim is made.
- Evidence: `runs/thermo5_axil_signoff2_generic_20261013/` and
  `runs/thermo5_axil_signoff2_xpm_20261013/`. Fresh Windows XSim still stopped
  before elaboration; no new synthesis/CDC/RDC/routed-STA result is claimed.

## 2026-10-13 15:43 SGT - AXI-Lite regression scope and status refreshed

- Extended `thermo5-axil-vcs-regression` to run the legal coefficient-payload
  mailbox test as a separate seed420104 VDB and include it in the URG merge.
  This reuses the already existing test; it does not alter RTL behavior.
- Corrected the AXI-Lite architecture/coverage records: functional covergroups
  are 100% in the saved four-scenario merge, while raw module code coverage is
  partial. The coefficient transport report is line98.12%, condition95.95%,
  branch95.00%, toggle78.49%; exact remaining AXIL items are still OPEN.
- Fresh Windows XSim seed610130 did not reach elaboration (`xvlog` exited
  nonzero; empty compile log). WSL launch returned `E_ACCESSDENIED`, so no fresh
  licensed VCS/URG run was possible. Prior 2026-10-12 generic/XPM evidence is
  preserved; this update does not claim a new PASS or synthesis/timing signoff.

## 2026-10-13 10:12 SGT - Bit24 URG blocked by missing coverage license

- Generic bit24 URG attempt exited1 with `URG-NLC No license key` and no report;
  its simulation VDB remains preserved for a later merge. XPM VCS retry seed610707
  exited255 before test start because the VCS license server could not be
  reached. Neither is a DUT failure or a coverage hit.
- Bit24 functionally PASSes generic only; its per-binary URG/lane audit is OPEN.
  XPM bit24 simulation is OPEN. Previously completed bit23 audits remain PASS.
- No raw 100% coverage claim or new waiver. Resume only after both VCS and URG
  license checks succeed in the execution shell.

## 2026-10-13 10:08 SGT - Generic bit24 URG active; XPM blocked by license connection

- Detached XPM seed610707 exited255 with `Cannot connect to the license
  server` before UVM test start. Its VDB is excluded; this is an EDA
  environment failure, not an RTL/UVM result. Earlier SIGHUP seed610706 and
  memory-terminated seed610705 partial VDBs also remain excluded.
- Started the generic-only same-binary URG merge for seed610704 and the exact
  bit24/16-lane toggle audit. XPM bit24 remains pending until licensed checkout
  works from the execution shell. No new bins are waived and code coverage is
  not100%.

## 2026-10-13 10:04 SGT - XPM bit24 foreground run interrupted; detached retry

- Serial XPM seed610706 received SIGHUP before any UVM completion marker. Its
  partial VDB is invalid for coverage and remains excluded. Generic seed610704
  PASS is unaffected.
- Confirmed an interactive Rocky login shell has VCS license environment
  available without exposing license values. Added ignored run helpers for a
  detached `nohup/setsid` seed610707 retry and an exit-status-gated URG
  finalizer. A fresh VDB avoids mixing with the interrupted attempt.
- XPM seed610707 and both matching URG audits are pending; raw code coverage
  remains OPEN and no bins were waived. See
  `docs/verification/thermo5-bit24-counter-closure-20261012.md`.

## 2026-10-12 22:55 SGT - Generic bit24 long-stream PASS; XPM retry active

- Generic seed610704 completed the16,777,222-word four-plane bit-true stream,
  checked signed endpoints, and verified all16 DPD lane counters clear after
  public reset. UVM_ERROR/FATAL=0; source coverage100%, core coverage87.5%; CPU
  time11512.180s. Generic URG and exact bit24 toggle audit are queued until the
  matching XPM run completes.
- Serial real-XPM seed610706 is active using the same oracle and an independent
  VDB. It must pass the same full-stream and reset checks before its separate
  URG. The incomplete concurrent seed610705 database remains excluded.
- Added `docs/verification/thermo5-bit24-counter-closure-20261012.md` and
  updated the execution frontier. Raw code coverage remains OPEN; bits25-31
  are reachable and no bins were waived.

## 2026-10-12 19:38 SGT - Bit24 oracle complete; generic/XPM long runs active

- Generated the 16,777,222-word independent integer oracle using the
  chunked writer. MATLAB fixture comparison, exact record-count checks, and
  re-computed SHA-256 checks for all eight vector files PASS; manifest is
  `runs/thermo5_bit24_oracle_20261012/oracle_manifest.json`.
- Started separate generic seed610704 and real-XPM seed610705
  `thermo5_sku_long_counter_test` runs using their existing same-binary builds.
  Each checks all four output planes, signed endpoints and post-stream reset.
  The two VCS simulations are still active; no bit24 functional or URG PASS is
  claimed yet. Their VDBs will be merged only with the matching FIFO build.
- Bit23 remains closed in 16/16 lanes for both directions on both binaries.
  Bits24-31 and the XPM `stage1_valid->invalid` FWFT transition remain OPEN;
  no waiver was added. Raw generic/XPM score is still 87.00%/80.17% until a
  completed, same-binary URG merge produces updated numbers.
- No RTL behavior changed. Checks completed: MATLAB fixture compare, eight-file
  length/hash validation, interactive licensed Rocky VCS launch.

## 2026-10-12 19:42 SGT - Serialize bit24 VCS runs after memory pressure

- Observed the concurrent generic/XPM VCS processes each grow to about5.0 GB
  RSS, leaving only about50 MB WSL MemAvailable and consuming about1.4 GB swap.
  Sent SIGTERM only to the verified XPM seed610705 process before any PASS
  marker; its partial log/VDB is not a valid test result and is excluded.
- Generic seed610704 remains active alone (about5.7 GB RSS); available WSL
  memory recovered to about5.7 GB. The XPM bit24 run will be retried after the
  generic run completes. This is resource scheduling only; no source/RTL change.

## 2026-10-12 19:11 SGT - Memory-bounded bit24 oracle generation

- The first 16,777,222-word whole-array oracle attempt was interrupted before
  creating an output directory when its working set reached8.99 GB. No partial
  vectors were used by simulation.
- Updated `tools/hw/thermo5_range_oracle.py` to preserve interpolation history
  and DSM recursive state across bounded 65,536-word chunks and stream each
  completed chunk to the ignored `runs/` vector files. The chunk implementation
  exactly matches the prior oracle for all eight files at 56 and 2,072 words
  across five chunk-size cases; Python compile and diff checks pass.
- The bit24 fixture was revalidated (`MATLAB_ALL_EIGHT_FILES_MATCH words=36`)
  and generation of 16,777,222 words is in progress under
  `runs/thermo5_bit24_oracle_20261012/`. Generic/XPM VCS has not started; only
  a completed manifest and output hashes will authorize the long runs.

## 2026-10-12 18:46 SGT - Reset-phase sweep audit

- Checks: same-binary generic seeds610501-610508 and XPM seeds610601-610608
  passed the full 56-word/four-plane reset-and-replay test for delays1-8;
  zero UVM errors/fatals. Their VDBs were explicitly merged with the accepted
  baseline/gain VDBs in `coverage_current_gain_reset_safe/` for each FIFO.
- Coverage result: no newly closed condition, branch, or toggle rows; raw DUT
  scores are unchanged at generic87.00% and XPM80.17%. Generic delay9 seed610509
  hit the early-FIFO-starvation guard and was excluded from the formal merge.
  The test currently accepts a requested delay up to11, although delay9 is not
  safe for the four-beat prefix; fix/clarify this test bound before a wider
  reset-phase sweep.
- Remaining code-coverage gaps stay open; no waiver was added and no RTL
  behavior changed. Evidence is under the two bit23 VCS run directories and
  `docs/verification/thermo5-bit23-counter-closure-20261012.md`.

## 2026-10-12 18:38 SGT - Gain-vector coverage follow-up

- Checks: replayed the existing 56-word `gain_saturation` and
  `gain_toggle_delivery` MATLAB vector sets on the already-built generic and
  real-XPM VCS/UVM binaries (seeds610300-610303). All four tests passed the
  four-plane bit-true oracle with signed-extreme and PA-ready stress enabled;
  UVM_ERROR/UVM_FATAL were zero.
- URG: rebuilt the same-binary merges from the explicit approved VDB list plus
  those four new runs, excluding exploratory XPM seed610192. Latest raw DUT
  scores are generic87.00% (line87.09, condition76.46, toggle85.46, FSM100,
  branch73.00, assertion100) and XPM80.17% (line76.99, condition67.89,
  toggle82.88, FSM90.91, branch62.37, assertion100). This does not close raw
  code coverage; denominator includes vendor XPM cells only in the XPM result.
- Remaining: bits24-31 are reachable/open (256 directions per FIFO); exact
  DPD saturation, parameter-inactive, interpolation/frame-marker, vendor and
  FWFT gaps need directed hits or item-specific proof/review. No waivers or RTL
  behavior changes were made.
- Evidence: `runs/thermo5_bit23_vcs_{generic,xpm}_20261012/` and
  `docs/verification/thermo5-bit23-counter-closure-20261012.md`.

## 2026-10-12 18:30 SGT - Bit23 closure and edge-observed XPM FWFT search

- Checks: generic seed610080 and real-XPM seed610081 each PASSed 8,388,611
  four-plane bit-true output words, signed endpoints, public reset of all16
  DPD counters, and zero UVM errors/fatals. Separate same-binary URG deltas
  confirm `sample_count[23]` both-direction toggle in all16 lanes for each
  FIFO. Current full test-set raw DUT scores: generic86.78%, XPM79.98%.
- Remaining: bits24-31 are 256 reachable toggle directions per FIFO. The
  current test-set URG is not 100%; no reachable counter bins were waived.
  Generic interpolation and XPM vendor code bins remain open.
- FWFT: added optional pre/post-edge observation to the reset-phase UVM test
  and a reusable 400-point phase/delay search runner. All400 tests passed,
  sampling5,464 `stage1_valid` edges but zero edges with `rd_rst_i=1` and zero
  `stage1_valid->invalid` transitions. This is not an unreachability proof;
  the exact vendor transition remains OPEN with no waiver.
- Evidence: `runs/thermo5_bit23_vcs_{generic,xpm}_20261012/`,
  `runs/thermo5_xpm_fwft_edge_observe_20261012/`, and the two verification
  records/frontier. No RTL or MATLAB behavior changed.

## 2026-10-12 16:49 SGT - Expanded XPM FWFT public-reset phase search

- Extended the same current-source XPM UVM binary's prefetch-only public-reset
  request grid from four phases to all 16 source phases and all 25 core-delay
  points (400 trials). Together with 16 post-stage1 trials and 48 full-prefix
  trials, all 464 reset trials plus the baseline completed their 56-word,
  four-plane oracle checks with zero UVM errors/fatals.
- Same-binary URG completed at
  `runs/thermo5_xpm_fwft_phase_sweep_20261012/coverage_all_16phase_reset_sweeps/`.
  `curr_fwft_state` remains 8/9 transitions: `both_stages_valid->invalid` is
  covered, while `stage1_valid->invalid` remains Not Covered and OPEN. No
  internal force/deposit or waiver was used.
- Generic bit23 seed610080 and real-XPM bit23 seed610081 remain active in
  separate VCS processes; neither has reached its PASS/URG closure gate yet.
- Checks: 464 public-reset phase trials and baseline PASS; expanded same-binary
  URG completed; no RTL or algorithm changes.

## 2026-10-12 16:40 SGT - Parallel generic/XPM bit23 long-stream launch

- Started the current-source generic long-counter UVM run with seed610080 and
  the XPM counterpart with seed610081 against the same MATLAB-fixture-validated
  8,388,611-word oracle set. Each FIFO implementation has a separate compiled
  VCS binary, output directory and coverage database. Both simulations are
  still running; no PASS, URG bit23 closure, or cross-binary merge is claimed.
- Current run outputs: `runs/thermo5_bit23_vcs_generic_20261012/` and
  `runs/thermo5_bit23_vcs_xpm_20261012/`. Expected wall time is about 100
  minutes per FIFO based on the prior measured 4.19M-word throughput.
- Generic source compiled and entered simulation; XPM source compiled and
  entered simulation. Current VCS process memory remains below the available
  Rocky WSL memory budget.

## 2026-10-12 16:30 SGT - Coefficient VCS/URG and XPM FWFT reset-phase follow-up

- Re-ran the AXI-Lite coefficient-transport UVM test in the interactive Rocky
  shell (the VCS license setup is sourced there; a non-interactive launch does
  not inherit it). Generic seed435509 and Vivado XPM seed435510 both PASS with
  zero UVM warnings/errors/fatals, exact mailbox/pending/active images, reset
  defaults, and 56 four-plane bit-true output words. Targeted module URG is
  line98.12%, condition95.95%, toggle78.49%, branch95.00% for both.
- Reviewed native coefficient toggle bins: the upper48-bit coefficient slices
  toggle in both directions, while the low16-bit tap0 slice is Not Covered in
  `cfg_mailbox_q`, `cfg_pending_core`, `cfg_active_core`, and `cfg_for_dpd`.
  Legal payload transfer is functionally verified, but full coefficient-toggle
  coverage stays OPEN; no waiver was added.
- Recompiled one current-source XPM VCS binary and ran 164 public-reset phase
  tests plus one bit-true baseline. All complete 56-word four-plane replay with
  zero UVM errors/fatals. Same-binary URG improved `curr_fwft_state` to8/9:
  `both_stages_valid->invalid` is Covered; `stage1_valid->invalid` remains
  Not Covered and OPEN. No internal force/deposit or waiver was used.
- Generated 8,388,611 bit23 oracle words from a 36-word MATLAB-validated
  fixture. The generator confirmed all eight fixture files match and wrote a
  source/output hash manifest. Current-source generic VCS long-counter UVM
  seed610080 is now running in
  `runs/thermo5_bit23_vcs_generic_20261012/`; no bit23 PASS or URG closure is
  claimed yet. The XPM long-stream run is pending the generic run.
- Documentation updated: execution frontier, AXI-Lite code-coverage record,
  XPM exact-followup record, and new bit23 closure status.
- Checks: generic/XPM coefficient VCS-UVM and URG completed PASS as above;
  164 XPM reset-phase tests and same-binary URG completed; oracle generation
  fixture validation PASS; generic bit23 compile PASS and simulation is still
  running. No synthesizable RTL changed.

## 2026-10-12 15:40 SGT - Legal AXI-Lite coverage closure and coefficient CDC exercise

- Closed the reachable AXI-Lite line315 tuple `(cfg_req_sync2,pending,boundary)=(1,0,1)` with legal public RUN/COMMIT stimulus: early BREADY, AW/W gap=1, and 20 AXI clock phases. The tuple was observed in 15/20 runs and the merged URG row is Covered. This brings the passing legal phase/bus matrix to 461 trials; all have zero UVM errors/fatals and 56 bit-true four-plane words. No DUT state was forced.
- Reviewed the matching-source VC Formal report: line88 tuple `(bvalid,aw_pending||aw_take,w_pending||w_take)=(0,1,1)` is proven unreachable and has one exact reviewed disposition in `docs/evidence/THERMO5_AXIL_COVERAGE_WAIVERS.csv`; raw URG remains unchanged. The distinct line315 `(0,1,1)` proof is inconclusive at depth10 and remains OPEN, with no waiver.
- Added `AXIL_COEFF_TRANSPORT` UVM mode. Legal AXI writes program nonzero coefficient values in inactive taps 1..3 while preserving the active one-tap identity transfer; the test checks exact mailbox, core-pending, core-active payloads, reset-default restoration, and the 56-word bit-true stream. Generic and XPM Vivado XSim runs passed (seeds 435505/435506), as did the normal AXI-Lite configuration runs (seeds 435507/435508). XSim functional PASS is not a VCS toggle-coverage result.
- Added the XSim-specific no-DPI `uvm_hdl_release` signature guard and `-CoefficientTransport` replay option. No synthesizable RTL changed.
- Coefficient transport VCS/URG toggle closure remains OPEN. The current Rocky WSL process has the VCS executable but no `LM_LICENSE_FILE` or `SNPSLMD_LICENSE_FILE`; a compile/run attempt stops at license discovery. Frozen-SKU `sample_count[31:23]` (288 reachable toggle directions/FIFO) and XPM FWFT `stage1_valid->invalid` (last report8/9) remain separate OPEN items, not waived.
- Evidence: AXI-Lite coverage record, waiver ledger, legal boundary sweep report, and four XSim run directories are listed in `docs/verification/thermo5-axil-code-coverage-closure-20261012.md`.
- Checks: generic/XPM AXI-Lite UVM in XSim PASS for normal and coefficient-transport modes; matching-source formal report rechecked; VCS run blocked by missing current-shell license environment; PowerShell and Bash script syntax checks PASS; `git diff --check` PASS (Git reports only existing line-ending normalization warnings).

## 2026-10-12 15:05 SGT - AXI-Lite boundary-bin external phase search

- Added a legal public-interface UVM test that phase-sweeps AXI-Lite RUN+COMMIT
  against accepted DPD frame boundaries. Extended the UVM testbench with
  optional AXI/source clock phase controls and added reproducible VCS/URG sweep
  scripts. No DUT state is forced and RTL arithmetic/latency is unchanged.
- Completed 441 named matrix trials: the initial 186 offset/AW-gap/phase runs,
  19 RUN-relative commit-delay runs, 16 source-clock phases, 20 early-commit
  AXI phases, and 200 fine AXI-phase points across offsets 9/10. All completed
  the 56-word four-plane bit-true check with zero UVM errors/fatals. Seven URG
  merges still report the line315 `(1,0,1)` target Not Covered.
- Added RUN-relative commit scheduling and a configurable legal source start
  point. A legal 16-cycle pause before beat 8 triggered the expected
  early-FIFO-starvation checker and is not counted as closure evidence.
- Result: target remains OPEN; no waiver. Finite simulation does not prove
  unreachability. VCF is available in Rocky WSL; a matching-source integrated
  proof has not yet been run. The line88 and line315 `(0,1,1)` candidates also
  remain unwaived pending proof. Coefficient toggle, bits31:23 counter bins,
  and XPM/FWFT gaps remain separate OPEN items.
- Evidence is under
  `runs/thermo5_axil_boundary_phase_generic_20261012/`; focused test and
  replay scripts are under `dv/uvm/tests/thermo5/` and `dv/uvm/sim/`.
- Checks: latest VCS compile PASS; phase matrices PASS bit-true; fine-phase
  URG merge completed but did not cover target; `git diff --check` pending.

## 2026-10-12 12:51 SGT - AXI-Lite exception coverage and checkpoint validation

- Added negative tests for invalid `MAX_TAPS=0/5`, VPI mailbox corruption,
  illegal frame, coefficient-read helper default, zero-strobe CONTROL/STATUS,
  and legal AR backpressure behind an outstanding R response. Generic and XPM
  AXI-Lite targeted VCS/URG runs passed; functional groups are 100%.
- Latest three-test merged code views are documented separately from the full
  frozen-SKU regression. `thermo5_dpd_axi_lite_cfg` is line99.38%,
  condition95.95%, toggle33.50%, branch97.50%; no waivers were applied.
  Two protocol-invariant candidate tuples remain unproven/unwaived, one
  request-boundary tuple remains OPEN as reachable, and coefficient toggles
  remain incomplete.
- Added a standalone parameter-guard TB and a read-only Vivado checkpoint
  validator. The 2026-10-12 synthesis emitted a 56,924,304-byte checkpoint and
  resource report (71,537 LUTs, 52,255 FFs, 1,936 DSP48E2, 334.5 BRAM tiles).
  Vivado reopened the checkpoint and regenerated utilization. The original
  wrapper command exited nonzero after checkpoint creation with a feature-load
  message; routed STA is still OPEN.
- Checks: generic/XPM AXI-Lite VCS regression targets PASS; parameter-guard
  negative test PASS; checkpoint open/report PASS; `git diff --check` pending.

## 2026-10-12 11:38 SGT - Licensed VCS and AXI-Lite wrapper status

- Restored Linux VCS V-2023.12-SP1 and ran the AXI-Lite configuration UVM test
  against generic FIFO (seed 420101) and Vivado XPM FIFO (seed 420102). Both
  runs PASS with zero UVM warnings/errors/fatals. The log confirms illegal tap
  rejection, configuration mailbox wait until a DPD frame boundary, legal
  identity-equivalent two-tap apply, and 56 four-plane bit-true output words.
  Logs/VDBs are under `runs/thermo5_axil_vcs_generic_20261012/` and
  `runs/thermo5_axil_vcs_xpm_20261012/`.
- The first VCS compile found a testbench multi-driver issue: `axil_rst_n` had
  both a declaration initializer and an `always_ff` reset synchronizer. Removed
  the initializer so the synchronizer is its sole procedural driver. This was
  a testbench compile issue, not a DUT functional failure. The first test-local
  report was `source_cg=100%`, `core_cg=75%`, and `reset_reassertions=0` (the
  latter is an event counter, not the reset coverpoint). This targeted pass was
  not complete SKU coverage closure.
- The latest completed wrapper synthesis remains
  `runs/thermo5_axil_ooc_full_20261011/`: `synthesized.dcp` plus utilization
  report for `xczu15eg-ffvb1156-2-i`, 218.75 MHz core, 100 MHz AXI-Lite,
  INTERP_TAPS=2, DPD_MAX_TAPS=4, XPM FIFO. Resources: 71,537 LUTs, 52,255
  registers, 1,936 DSPs, and 334.5 BRAM tiles. No routed checkpoint, timing
  summary, WNS/WHS, or implementation PASS exists for this wrapper yet.
- A clean full OOC rerun was started in
  `runs/thermo5_axil_ooc_full_20261012/` but manually stopped during synthesis
  after host free memory fell to about 0.26 GiB. It produced no new checkpoint
  or timing result. Re-run implementation when host memory is available.
  Parent-level I/O timing, CDC/RDC, mailbox bundled-data timing review, and
  independent reset stress remain OPEN.

## 2026-10-11 - Optional thermo5 AXI-Lite DPD control plane

- Added an optional AXI4-Lite thermo5 wrapper with shadow tap/coefficient
  registers, COMMIT snapshot, a bundled-data request/ack mailbox CDC, sticky
  status/W1C, and synchronized run control. The existing parallel-config SKU
  remains available. Configuration changes apply atomically on the next
  accepted DPD input vector carrying the frame-start marker.
- Carried the one-bit frame marker alongside valid data through the frame-gain
  stages, first x2 interpolation stages, and the DPD input elastic buffer; the
  payload math and legacy top-level interfaces remain unchanged.
- Added a reusable AXI-Lite UVM agent/access sequence/configuration test and
  `dv/uvm/sim/run_thermo5_axil_xsim.ps1`. Fixed the new test's early-exit race
  so it waits for both source sequence completion and configuration/scoreboard
  checks. The UVM top releases AXI-Lite reset synchronously in its own clock
  domain after the common reset assertion.
- Checks run: Windows XSim P0 regression 7/7 PASS; DSM IP smoke PASS; direct
  56-word four-plane MATLAB bit-true test PASS for generic and XPM FIFO builds;
  new Vivado UVM 1.2 test PASS for generic and XPM (seed 101, zero UVM
  errors/fatals). `git diff --check` PASS.
- VCS-UVM was initially blocked by unavailable license checkout; the focused
  AXI-Lite generic/XPM test was later rerun successfully as recorded above.
  Wrapper synthesis is complete, but implementation has not produced routed
  WNS/WHS. CDC/RDC analysis, bundled mailbox data timing constraint signoff,
  and calibrated nonlinear DPD oracle remain OPEN.

## 2026-10-10 - Remove two unreferenced standalone testbenches

- Removed `dv/verif/block/interp/tb/tb_interp_cic_polyphase_unit.sv` and
  `dv/verif/block/dpd/tb/tb_dpd_poly.sv` after checking all project source,
  filelists, scripts, and docs for consumers. Neither had a regression entry;
  the DPD bench also requires CSV inputs absent from the repository.
- Kept all RTL modules: the first-pass source/reference scan found no
  unreferenced RTL module definitions. Preserved generated `runs/` and root
  `verif/` artifacts, plus all current user changes.
- Checks: reference scan before/after; no RTL behavior changed. Full DV was not
  rerun because neither removed bench was part of any configured regression.

## 2026-10-09 14:12 SGT - Thermo5 fault-injection and CI resume

- Re-ran the existing isolated XSim fault-detection suite. Clean controls
  passed and four injected faults were detected: PA-plane swap, output-stall
  corruption, late gain activation, and stale FIFO data after reset.
- Added `dv/uvm/sim/run_thermo5_fault_detection_vcs.py` for isolated
  full-chain VCS-UVM mutations (baseline plus plane-swap, late-gain and
  interpolation-LSB faults). The first run stopped before compile because VCS
  could not connect to the license server; no VCS-UVM fault-detection PASS is
  claimed.
- Extended the clean-runner CI Python syntax list to include the VCS mutation
  runner and natural counter audit helper. A copied clean scratch workspace
  passed Python compilation/workflow-structure smoke checks. GitHub Actions and
  a clean licensed checkout regression remain OPEN.
- Updated the execution frontier and added
  `docs/verification/thermo5-coverage-resume-20261009.md`. Natural counter bits
  23-31, four generic interpolation clamp bins/arms, exact XPM reset tuples,
  XPM FWFT stage1-valid-to-invalid, and other unreviewed XPM bins remain OPEN.
- No canonical RTL, MATLAB arithmetic, golden vectors, or scoreboarding
  criteria were changed. Generated tool output stays under `runs/`.

## 2026-10-08 21:35 SGT - Thermo5 bit21 natural-counter closure

- Generated a 2,097,158-word independent integer oracle and checked its eight
  files against the 36-word MATLAB fixture. Generic and real Vivado XPM
  long-counter UVM tests both passed four-plane bit-true checking, reset all16
  DPD lane counters, and reported zero UVM errors/fatals. CPU times were
  1,434.900s / 1,444.450s.
- Same-binary URG explicitly included the nested `bit21/cov_bit21.vdb` in
  addition to all root coverage databases. An initial merge omitted that nested
  VDB and was not used. Correct raw scores are generic87.52% / XPM80.31%; both
  hit both directions through `sample_count[21:0]`. Bits31:22 remain320
  reachable toggle directions/FIFO OPEN.
- Regenerated exact exclusion files and reran adjusted URG with the same VDB
  inputs. Scores are generic99.66% / XPM96.71%, still partial rather than
  100%. Generic retains four interpolation lines/arms and320 reachable
  counter toggles. XPM retains14 vendor line,44 condition,46 branch,37 toggle
  bins and one FWFT transition;19 exact vendor branch candidates remain
  unmapped and OPEN, not excluded.
- Updated coverage/frontier docs. Evidence:
  `docs/verification/thermo5-reachability-closure-20261008.md`,
  `runs/thermo5_bit21_oracle_20261008/`,
  `runs/thermo5_bit21_urg_20261008/`, and
  `runs/thermo5_bit21_reviewed_exclusions_20261008/`.
- No RTL, MATLAB model, UVM testbench, or bit-true checker was changed.

## 2026-10-08 20:44 SGT - Thermo5 bit20 coverage and reviewed exclusions

- Generated an independent 1,048,579-word range-stress oracle; all eight
  outputs matched the MATLAB fixture. Generic and real Vivado XPM frozen-SKU
  VCS tests passed all four-plane comparisons, then verified all16 DPD counters
  clear on reset. Zero UVM errors/fatals.
- Same-binary raw URG is generic87.51% and XPM80.31%. The `sample_count[20:0]`
  group toggled both ways in all16 counters; bits31:21 remain352 reachable
  toggle directions per FIFO and are not waived.
- Generated exact exclusions only for current-source configuration/scoped
  evidence, reran URG with those `.el` files, and recorded adjusted scores
  generic99.66% / XPM96.71%. These are partial adjusted views, not100% or
  raw coverage. Generic interpolation payload bins, XPM vendor gaps, and the
  missing FWFT transition remain open. Nineteen XPM vendor candidate bins did
  not map to reviewed native signatures and were left unexcluded.
- Evidence: `docs/verification/thermo5-reachability-closure-20261008.md`;
  detailed raw/adjusted reports and manifests are under
  `runs/thermo5_bit20_urg_20261008/` and
  `runs/thermo5_bit20_reviewed_exclusions_20261008/`.
- Began a bit21 natural-toggle closure attempt after MATLAB fixture validation;
  its generic simulation is still running. No RTL, MATLAB fixed-point model,
  testbench, or scoreboard criterion was changed.
- Updated `docs/exec-plans/active/execution-frontier.md` to the current status.

## 2026-10-08 19:10 SGT - Thermo5 bit18 counter coverage closure

- Generated a 262150-word independent integer range-stress oracle after the
  long MATLAB call remained CPU-active for about four hours without emitting
  vectors. All eight oracle outputs matched the 36-word MATLAB fixture;
  fast/legacy MATLAB outputs matched across 18 short configurations (144
  `.mem` files), plus an extreme-gain/nondefault-step probe.
- Generic and real-XPM current-source VCS long-counter tests passed at seed
  610073 with 262150 four-plane words checked, 16-counter post-stream reset,
  and zero UVM errors/fatals. Exact same-binary final URG merges cover bit18
  in both directions in all 16 DPD counters/FIFO; bits 19 through 31 remain OPEN
  (416 directions/FIFO). Raw DUT scores: generic87.50%, XPM80.30%. No waivers.
- Required MATLAB P0 persisted result: `matlab/out/p0_bittrue_compare.csv`,
  seven designs x 65536 samples, zero mismatch; command is
  `scripts/run_matlab_p0_bittrue_check.cmd`.
- Evidence and remaining bins: `docs/verification/thermo5-bit18-counter-closure-20261008.md`.
- Updated source-matched raw per-bin ledger:
  `runs/thermo5_high_counter_xpm_bin_audit_after_bit18_20261008.json`.
- Changed `matlab/tx_bandpass_if/gen_tid32_thermo5_frontend_bittrue_vectors.m`
  to add a selectable generator-local fast TID engine while retaining the
  legacy oracle; fixed-point production models and RTL were not changed.
  The earlier 32-minute MATLAB attempt record remains unchanged and describes
  that separate attempt.

## 2026-10-08 13:58 SGT - Current-source licensed package and coverage resumption

- Ran a fresh Rocky licensed package at
  `runs/thermo5_current_source_dv_resume_20261008/dv_package.json`. Coverage,
  scoped formal, and historical bug-control jobs all PASS on RTL/DV digest
  `0e1d0d9040bb4f7aba2905295cf7f117d432a2fdf1b2ebfe38300674ca1089f8`
  (202 source files). The independent 131075-word/four-plane closure measured
  raw generic87.49% and XPM80.27%; exact current-source details are in the
  coverage docs and run directory. Hosted current-source CI remains OPEN.
- Confirmed the earlier XPM final same-binary record is8/9 FWFT transitions;
  its earlier isolated experiment-only report was7/9. The remaining
  `stage1_valid->invalid` transition and XPM reset tuples stay OPEN.
- Re-audited adjusted-coverage ledger applicability. Raw denominators match,
  but4,358 project dispositions cite a changed UVM testbench hash and6,124
  vendor XPM records are unhashed. Adjusted URG is NOT_RECOMPUTED; no old
  candidate dispositions or exclusions were applied.
- Attempted one legal bit18 counter stream using
  `generate_thermo5_sku_vectors.ps1 -Profile range_stress -Words 262150
  -Seed 610073`. MATLAB remained CPU-active, but the process was stopped at
  after about32minutes near the agreed30-minute resource cap before producing vectors (launcher exit
  `MATLAB vector generation failed: -1`). No VCS test ran and no coverage hit
  is claimed. Exact attempt details are in
  `runs/thermo5_bit18_20261008/attempt.json`. This is NOT_RUN/OPEN, not a
  verification failure.
- Updated `docs/exec-plans/active/execution-frontier.md`,
  `docs/verification/thermo5-coverage100-assessment.md`, and
  `docs/verification/thermo5-uvm-coverage.md`, and
  `docs/verification/thermo5-xpm-exact-followup-20261007.md`; added the
  reviewed unique-run task in `tools/rocky-bridge.tasks.json`. No production
  RTL or numerical behavior changed. No commit was created.

## 2026-10-08 12:43 SGT - Modified-source UVM regression and XPM core-first release

- Added an optional core-first release to the common-reset UVM BFM and reset
  phase test. Both reset requests still assert together. The test now checks
  for source and PA handshakes throughout the common reset epoch, then checks
  a 56-word independent four-plane oracle replay.
- The modified-source generic/XPM frozen regression passed with digest
  `33a22d92726cd7a5f3c9681ed7687a049eede8fb628ecb86865120209e69b0fe` at
  `runs/thermo5_frozen_regression_20261008/manifest.json`. The 131075-word
  same-build closure passed at
  `runs/thermo5_modified_source_gap_closure_20261008/closure.json`. Final raw
  DUT scores are87.49% generic and80.29% XPM.
- The exact condition delta is
  `runs/thermo5_modified_source_gap_closure_20261008/xpm_coverage_core_first_final/exact_condition_delta.json`.
  Same-binary URG newly hit wrapper line52 tuple `1/0`; line57 tuple
  `1/1/0/1` was already covered in the frozen baseline. Line57 tuple
  `1/1/1/0` and line59 tuples `1/0/1/1`, `1/1/1/0` remain OPEN. The adjusted
  full-regression score was not recomputed. No RTL or vendor source changed.
- Corrected stale VHDX/license-blocker descriptions. Rocky and the license
  server responded; hosted CI for the dirty source remains unrun.

## 2026-10-07 23:38 SGT - Rocky restored; current-source DV blocked by license server

- Changed `tools/rocky-bridge.tasks.json`,
  `docs/exec-plans/active/execution-frontier.md`, and
  `docs/verification/thermo5-xpm-exact-followup-20261007.md` to record a
  source-bound licensed run and a redacted license-health check. No RTL,
  MATLAB, bit-true oracle or coverage database was changed.
- The Rocky/XPM preflight passed. The first package attempt used a 1008-word
  vector where 16387 words were required and stopped before coverage. The
  corrected unique run `runs/thermo5_current_source_dv_20261007_02/` matched
  source SHA256 `5257dffafaeddd7eb0b063b8e85faf00c68843927f52c4f2b9d98d4d43a0e979`
  but both VCS compiles failed with `Cannot connect to the license server`.
  No current-source VCS/URG/CI PASS was produced. A redacted `lmutil lmstat`
  check found a configured license variable but no server response.
- Reviewed parent reset RTL against the XPM missing conditions. Full-chain
  single-sided resets are outside the common parent reset epoch. A legal
  core-first release is a candidate test, not a coverage hit or proof.
  Remaining: restore licensed compile, run exact XPM directed tests and
  same-source package, preserve raw high-counter misses. Previous raw
  87.49%/80.27% and adjusted 99.64%/97.08% remain the latest complete run.

## 2026-10-07 22:53 SGT - Current-source CI preflight blocked; exact XPM triage

- Added `docs/verification/thermo5-xpm-exact-followup-20261007.md` and
  updated `docs/exec-plans/active/{execution-frontier,thermo5-gap-closure}.md`
  plus `docs/verification/{thermo5-uvm-coverage,thermo5-convergence-20261007}.md`.
  The latest adjusted
  XPM remainder is explicitly partitioned: 15 line, 32 condition, 461 toggle
  directions (448 high DPD counter directions plus 13 other directions), 50
  branch arms and one FWFT FSM transition. Source-only/core-only reset,
  stage1-valid reset, collision-window proof and exact vendor mappings are
  separate OPEN checks; no bulk vendor exclusion was applied.
- The reviewed `thermo5-xpm-preflight` Rocky bridge command exited 1 before
  tools: the registered distro's `F:\WSL\Rocky-8.10\ext4.vhdx` is missing and
  the F: drive is absent. `wsl --list --verbose`, `Get-PSDrive F` and
  `Test-Path` confirm the environment issue; the failure status is preserved at
  `runs/thermo5_current_source_ci_preflight_20261007/manifest.json`.
  No VCS/URG/SpyGlass or GitHub
  current-source CI result was generated by this attempt; no automatic retry.
- Checks: inspected exact same-build XPM remaining CSVs, production reset
  wrapper and UVM test, read-only Vivado 2024.1 XPM source, scoped reset-default
  and FWFT formal manifests. Fixed-clock half-period proof is limited to the
  exact 125/218.75-MHz testbench and has not been applied as a URG exclusion.
  Remaining: restore a licensed Rocky environment,
  run source-hash-bound DV CI, then measure each exact XPM candidate.

## 2026-10-07 22:45 SGT - Current thermo5 evidence synchronized before CI

- Updated `docs/exec-plans/active/execution-frontier.md` from the completed
  `runs/thermo5_followup_long_20261007/evidence_index.json` and same-build
  VCS/URG logs. Both FIFO variants passed an independent 131075-word,
  four-plane bit-true stream with 74900 accepted AXI beats. Raw coverage is
  87.49% generic / 80.27% XPM; scoped adjusted coverage is 99.64% / 97.08%.
  The remaining adjusted directions are 448 generic and 461 XPM toggles;
  neither raw nor adjusted coverage is 100%.
- Reason: the active frontier still cited the earlier 65541-word run and
  older XPM adjusted ledger. This change is documentation only; RTL, MATLAB,
  UVM behavior, synthesis scripts and constraints were not modified.
- Checks: read the follow-up evidence index, closure PASS manifest, both
  131075-word VCS logs (four-plane PASS; zero UVM errors/fatals), independent
  oracle manifest and adjusted remainder inventory. Current-source licensed
  CI is the next gate; the previous GitHub PASS belongs to an older commit.
- Limitations: XPM exact residual bins, high counter bits, scoped formal
  boundaries, physical RDC/GT/board timing and current-source CI remain OPEN.

## 2026-10-07 13:32 SGT - Actual coverage convergence and scoped proof delivery

- Added thermo5_convergence_harness.sv, run_thermo5_convergence.{py,tcl}, public
  UVM FIFO reset phase test0..11 and same-source baseline reuse in gap closure.
  Added tools/hw/thermo5_urg_exclusions.py, thermo5_xpm_bin_review.py; extended
  thermo5_gap_ledger.py for flat matching-baseline reports and portable paths.
- Generated MATLAB65541-word range_stress seed610701 oracle without changing
  arithmetic. Ran VCS fresh20-case baseline and24 legal directed cases PASS;
  both FIFOs checked four PA planes, all16 lane counts and post-stream reset.
  TID162 rows hit both directions; bit15/16 add64 directions per FIFO;
  remaining reachable directions544 ->480. No force/deposit/width/VDB edits.
- Actual same-binary URG raw87.01 ->87.49 generic,79.96 ->80.26 XPM. Strict
  native configuration/scoped exclusions give99.63%/96.40%; raw retained.
  Exact bin/instance/checksum/proof/vendor hashes recorded. Reviewed5845/5990
  vendor records;145 unreviewed. No blanket vendor/file/hierarchy exclusion.
- Final scoped formal: DPD19/20 assertions proven, no-saturation/count-zero
  closed, full identity inconclusive; valid interpolation16/5 PASS; actual
  XPM residual7/9 PASS; reset2 assertions/4 covers/2 unreachable reentries PASS.
  All exact finalized source hashes match, no blackboxes/setup violations.
  Qualified FWFT reset cover remains inconclusive; unqualified initial covers
  and failed phase12 are excluded. Valid-only interpolation lemma deliberately
  does not exclude invalid-slot clamp bins.
- LEC now actually PASS:170869 compare points equivalent, zero fail/abort/
  unmatched with original mapped netlist/SVF. Updated convergence record,
  execution-frontier and active closure plan to remove stale running-LEC and
  generating-oracle instructions. Evidence index under
  runs/thermo5_converge_long_20261007 links raw/adjusted/remaining artifacts.
- Checks: actual VCS/URG/formal above; source/binary/vendor/proof/exclusion and
  counter-delta gates PASS; Python compilation and selected diff checks.
  Remaining: generic4 line/0 condition/480 toggle/4 branch; XPM26/45/517/60,
  FWFT transition, full identity formal, current-source CI, physical lint/RDC,
  ASIC cap/leakage and GT/board boundaries. Full100% is NOT achieved. No new
  production RTL/MATLAB/synthesis edit; corresponding implementation checks
  were not repeated for this verification-only change.

## 2026-10-07 12:08 SGT - Execution-plan consolidation and cleanup

- Replaced docs/exec-plans/active/execution-frontier.md with one current
  status table, authoritative paths, exact live LEC inspection steps,
  residual limits and next priorities. Deleted obsolete/contradictory status
  paragraphs, repeated coverage scores and stale license/task assignments
  from the active frontier.
- Rewrote active/thermo5-gap-closure.md with remaining DV/DE work and explicit
  exit gates: LEC, incremental legal counter streams, exact XPM transitions,
  proof transfer/arithmetic, lint/RDC, cap/leakage, CI and board boundaries.
- Preserved byte-identical snapshots of the three old plans in inactive/;
  removed the already-delivered thermo5-dv-closure.md from active/ after
  archive hash verification. Added inactive/README.md and docs/README.md links.
- Corrected AGENTS.md migrated P0/IP-smoke paths and stale frozen-thermo5
  mapping status. Original raw run evidence, RTL/DV/MATLAB, vendor/PDK content
  and the live Formality process are retained.
- At12:08SGT actual Formality remains RUNNING in verify; no final PASS claimed.
  DV CI37462007850 PASS, raw87.48/80.26 and ASIC constraint/GT/board OPEN
  limits are preserved. Checks: archive hashes, local document links,
  navigation validation and git diff --check; no implementation rerun is
  needed for this documentation-only change. Archive hash/local link/migrated
  command-path checks, navigation validation and git diff --check PASS.

## 2026-10-07 11:25 SGT - Actual restored-feature LEC retry and source gaps

- Launched actual Formality V-2023.12-SP3 equivalence-only run at
  runs/thermo5_fm_restored_20261007_retry1 using the original DC mapped
  netlist/SVF. Reference RTL elaborated; implementation netlist is reading.
  Actual equivalence is RUNNING; no PASS or fresh license failure claimed.
- Updated execution-frontier.md, thermo5-dv-de-delivery.md and
  thermo5-coverage-reasons-20261007.md with current execution and concrete
  unhit source locations, counter thresholds and proof/configuration limits.
  Corrected stale mapping status and toggle-denominator wording.
- tools/hw/thermo5_coverage_reason_report.py now preserves actual saved
  URG statements/conditions/predicates/signals in reasons CSVs, including
  vendor records without inventing vendor source hashes; audit rerun PASS.
  Detailed URG FSM extraction additionally reconciles the three missing
  XPM transitions to the two original aggregate records and hashes reports.
- Exact reason/hash/denominator audit and Python syntax checks PASS;
  git diff --check PASS. Raw URG remains87.48/80.26%, no exclusions.
- Mandatory run_ooc_all_dsm.ps1 -Part xc7z020clg400-1 actually launched;
  completed reports under syn/reports/ooc_xc7z020clg400_1_20261007_112340.
  Actual summary12/14PASS; mb_ef2=-0.093ns and mb_mash22=-0.688ns
  FAIL_TIMING reproduced. Command process exit is not a full timing PASS.
- Canonical RTL/MATLAB unchanged. Counter544 directions per FIFO, XPM5990
  vendor/134 proof-transfer records and physical integration remain OPEN.
- At11:56 SGT actual FM still RUNNING in verify;170869 compare points
  matched,0 unmatched compare points,26148 SVF commands accepted/0 rejected.
  No DUT hierarchy paths in blackbox report. Kept process running; final
  status/failing/aborted reports and provenance manifest await completion.

## 2026-10-07 - Exact missing-bin reasons and restored Formality request

- Added tools/hw/thermo5_coverage_reason_report.py and corresponding
  verification document. Both FIFO reasons CSVs reconcile every missing
  line/condition/branch/toggle to original URG denominators and gate hashes.
  Candidate generic disposition line/cond/branch100%, toggle99.3461%;544
  reachable directions remain OPEN. Raw87.48/80.26 unchanged; no exclusions.
- Detailed parameter guards, external taps/history/pair1, identity/average
  bounds, reset/CDC scope and vendor proof limits. Corrected coefficient-port
  explanation and URG toggle-denominator note. XPM5990 vendor/134 transfer
  records remain OPEN, FSM detail aggregate only. Generated bit15..31 legal
  counter plan with measured simulation extrapolation (~16days for bit31).
- FM script/runner now supports separate mapped input and fresh outputs,
  checks DC provenance/library/RTL and mapped artifact hashes, exports
  blackbox report. Original mapped evidence is preserved.
- Python compile/help, actual local reason extraction/hash/denominator
  gates and git diff --check PASS. No canonical RTL/MATLAB change.
- WSL retest unavailable: sandbox E_ACCESSDENIED; auto-review403 model
  authorization error prevented escalation execution. User's latest
  Formality restoration not tested. Actual FM and required FPGA OOC after
  flow edits remain unrun pending execution-access recovery.

## 2026-10-06 20:22 SGT - Restored-license retest

- Fresh ordinary DC/Formality startup and checkout PASS. Actual frozen
  ASIC compile_ultra/max2 run is in progress; no mapped or equivalence
  PASS is claimed before reports exist.
- Actual GitHub Actions37462007850 at commit a9b0bc6f67f575e9bb98085b1e064f9eddc886f2
  passes hosted syntax and licensed VCS/UVM/URG, four scoped VC Formal jobs,
  four fixed/faulty bug controls and SpyGlass. Latest protocol-error reset
  test passes both FIFOs. Ephemeral runner auto-unregistered.
- Same-build raw generic87.01->87.48%, XPM79.96->80.26%; no exclusions.
  Fresh exact ledger/reports copied to runs/thermo5_real_ci_37462007850;
  no extraction gaps. Formal48 assertions proven across four jobs; raw
  high counters544 directional records per FIFO remain reachable/unhit.
  XPM vendor5990 records and134 generic-proof transfer records remain OPEN.
- Unified logs:12 expected negative controls,3 compiler warnings, zero
  unexpected checker/assertion diagnostics. SpyGlass39 warnings+4 synthesis
  warnings, zero errors; physical reset-use review remains OPEN.
- Updated frontier, DV/DE delivery, coverage, lint review and bug evidence.
  Fresh normalized-evidence validation and git diff --check PASS.
  No canonical RTL or MATLAB change in this retest; previous mandatory
  Windows check results and unrelated FPGA OOC failures are retained.

## 2026-10-06 20:01 SGT - Separate DV/DE delivery and actual CI

Final20:09SGT: Rocky recovered; DC ultra DCSH-1, valid license service
missing. Modified license-check preloads are not used. ASIC mapping/FM/area
blocked on valid permitted license. Follow-up CI37460826993 cancelled for
license failures and licensed CI variable disabled. Required OOC complete
12/14PASS; mb_ef2=-0.093ns and mb_mash22=-0.688ns FAIL_TIMING. Documentation
distinguishes last successful commit from later untested protocol-reset fix.

- Added explicit frozen thermo5 ASIC wrapper, dual-domain min/max SDC,
  DC/SVF and Formality scripts, reproducible hash/exit manifest runner and
  mapped area/architectural-rate summary. Fixed missing GT boundary sources
  in ASIC filelist; original configurable tops unchanged.
- Actual SpyGlass zero errors/blackboxes,39 warnings,4 synthesis warnings;
  individual review records retain two reset-use RDC items OPEN. Added
  machine-readable lint summary and exact coverage gap ledger; corrected
  omitted-cell-close URG parser, recovering24 vendor condition records.
- Real GitHub Actions37458132897 passed hosted syntax and licensed VCS,
  same-build URG, four scoped formal jobs, bug controls and SpyGlass on
  review branch; local evidence copied. Ephemeral runner auto-unregistered.
- Fresh VCS/XSim bug fixed/faulty controls pass; case-study interview table
  added. Expanded generic CDC formal7 assertions/9 covers PASS. Legal
  gain0/max/min closes33 generic toggle directions, raw87.48%; XPM80.25%.
- Added public-reset check after protocol-error negative control. Initial
  CI37459008266 failed on an old source transaction crossing reset epoch;
  corrected stimulus waits for source completion. This change still needs
  licensed CI retest after Rocky recovery; failure is retained.
- P0 XSim7/7 and IP smoke PASS; mandatory FPGA OOC reproduces mb_ef2
  WNS=-0.093ns (not thermo5 ASIC timing). Final OOC row still running.
- Classic DC mapping runs stopped without netlists; huge flattened mapping
  made WSL unresponsive. WSL restart returned HCS connection timeout;
  service restart unavailable to current process. ASIC mapping/FM/area
  remain OPEN, next attempt compile_ultra/max2 cores. No raw100% claim,
  no exclusions, no board/real-parent timing claim.

## 2026-10-06 17:59 SGT - Generic residual formal closure

- Replaced the large AXIS payload stability assumption with a constructed
  registered source and executable stability assertion. Corrected formal
  clocks to exact integral 7:4 periods; the rounded 4.572-ns clock made an
  unnecessarily expensive time grid. Added focused `--jobs` diagnosis.
- `runs/thermo5_coverage100_residual_exact_20261006/` passes four assertions,
  all nine covers, non-vacuous source stability, zero black boxes and selected
  setup checks, completing in 47.93 seconds. Earlier inconclusive experiments
  are retained. Generic residual default is unreachable within this modeled
  environment. No raw URG exclusion or vendor-XPM/metastability claim.
- Updated assessment, coverage record, gap plan, formal README and frontier.
  Raw generic/XPM scores remain 87.47/80.25; arithmetic formal and all
  previously stated hardware/vendor/high-counter URG limits remain OPEN.
- The intermediate registered-source run with rounded clocks at
  `runs/thermo5_coverage100_formal_driver_20261006/` was interrupted after
  the exact-ratio replacement passed; it has no completed summary and is
  not PASS evidence. Final syntax, whitespace and exact closure validation pass.

## 2026-10-06 17:52 SGT - Board-free coverage follow-up and 100% assessment

- Extended MATLAB vector generator with optional signed frame gains while
  preserving defaults. Added `-SaturatingGain`; generated independent legal
  endpoint/gain and 16,387-word plateau vectors. Required MATLAB P0 check
  passed seven x 65,536 samples, zero mismatches.
- Added pre-first-frame quiet-core UVM test and post-long-stream public reset
  count checks. Gap runner accepts configurable oracle length and gain set.
  Fresh baseline plus ten directed VCS runs pass; exact validation passes
  TID 162/162, all sixteen counter bits5:14 both directions and gain branches.
  Raw matching-build URG: generic 87.00 -> 87.47, XPM 79.96 -> 80.25.
- Fixed URG audit omission of single-instance shared sections and modules
  without condition coverage. Added complete denominator/line/branch/FSM/
  assertion exporter and strict exact-bin validator. Macro header aggregates
  and expanded dotted lines are counted once; split source pages included.
- Added unbounded full-width production counter proofs (35 assertions, four
  covers, zero black boxes). Optional identity/residual experiment is not
  PASS: identity latency proven but arithmetic inconclusive; residual three
  assertions prove, six of nine covers hit, remaining covers and assumption
  vacuity inconclusive. Retain failed experiment; no waivers follow from it.
- Extended package/Windows launcher flags, validated DRY_RUN and syntax;
  complete extended package not rerun as one job. GitHub CI not executed.
  Initial launcher tuple-list mutation failed during DRY_RUN and was fixed
  before successful validation. Canonical RTL not edited in this follow-up.
- Updated coverage assessment, portfolio, coverage record, gap plan, formal
  README and frontier. Raw all-DUT 100% cannot be claimed for this frozen SKU;
  no exclusions applied. Counter31:15, scoped reset timing, vendor bins,
  SpyGlass lint signoff, ASIC mapping, GT CDC-11/I/O/RX/physical board remain OPEN.

## 2026-10-06 17:05 SGT - Graduate-DV coverage closure and engineering package

- Changed the interpolation test to arm public PA backpressure from an
  observed empty-stage1/occupied-stage2+output state at a core falling edge,
  following 24 accepted beats and an 80-cycle legal source bubble. Fresh
  generic/XPM VCS tests observe 138/139 target cycles and independently
  check 32 beats / 56 four-plane MATLAB words. Generic exact line71 bin is
  newly Covered; XPM baseline already covers it.
- Added complete URG toggle row export and per-bit expansion in
  `tools/hw/thermo5_audit_reports.py` and
  `dv/uvm/sim/run_thermo5_gap_closure.py`. Same-build endpoint+plateau merge
  hits both directions for all 162 TID gaps per FIFO and counter bits5:10
  in all 16 lanes. Raw DUT scores: generic 87.00% -> 87.19%, XPM
  79.96% -> 80.06%; different hierarchy, not comparable to each other.
- Added `thermo5_gap_harness.sv`, `run_thermo5_gap_fpv.tcl` and
  `run_thermo5_scoped_formal.py`. Reset scope is runtime falling-edge
  assertion/release: three proven/non-vacuous assertions, four covered
  normal scenarios, exact collision cover uncoverable. Counter scope is
  <=2072 accepted samples/reset epoch: equality, budget and high-zero
  assertions proven; four acceptance/stall/recovery covers hit; assumptions
  non-vacuous. Review found missing saturation helper definitions; added
  production `dpd_poly.v` and a zero-black-box gate before accepting proof.
- Added Python and Windows/Rocky one-command package, automatic coverage
  summary and normalized checker/assertion/negative-control diagnostics.
  Source state, hashes, tool banners, seeds, commands, exit codes and VDBs
  are recorded. Missing vector/oracle/report/checker or unexpected diagnostic
  fails the package. Added compiler port-lint diagnostics to thermo5 VCS.
- Added `.github/workflows/thermo5-dv.yml` for hosted syntax and explicitly
  enabled trusted licensed CI simulation/formal. GitHub itself was not run;
  local package execution is the current evidence. Compiler diagnostics are
  not SpyGlass lint signoff. An optional SpyGlass probe is preserved under
  `runs/`; its first Tcl command was rejected. Its exploratory default-top
  run then completed with 3 errors and 49 warnings (missing XPM model and
  tool memory threshold among the errors), so no frozen-SKU lint PASS is
  inferred. The package uses VCS lint diagnostics and scoped formal gates.
- Added `thermo5-dv-portfolio.md` with both requested review tables and
  updated coverage, counter/reset/TID audits, handoff, UVM/formal READMEs,
  the active gap plan and frontier. Corrected an accidental literal newline
  marker in the frontier and Linux formal shell-script CRLF execution issue.
  Scoped formal uses absolute source paths while keeping its runtime and
  learned data under the selected `runs/` directory; older root-level
  learned data was preserved in its originating evidence directory.
- Checks: fresh complete VCS/URG baseline and directed follow-ups; scoped
  VC Formal; fixed/faulty historical commit VCS controls; Python compilation
  and package dry-run. The final package manifest is PASS with zero errors;
  reset/counter proofs have zero black boxes. CI YAML parsing, Windows
  launcher PowerShell parsing, and diagnostic negative controls pass (four
  expected negative lines and one deliberately unexpected BITTRUE fatal are
  correctly separated). The final real diagnostics contain only three
  known compile warnings and 12 expected negative-control lines. Scoped
  `git diff --check` passes. Evidence directory:
  `runs/thermo5_dv_package_delivery_20261006/`. No canonical RTL or MATLAB
  arithmetic changed. Raw reset/high-counter coverage, unrestricted counter
  and asynchronous reset timing, GT CDC-11, real I/O, RX, and physical board
  remain outside the completed scope.

## 2026-10-06 16:10 SGT - Commit bug evidence and long-stream DV

- Added `dv/uvm/tb/tb_dsm_commit_bug_repro.sv`,
  `dv/uvm/sim/run_commit_bug_repro.py`, and
  `docs/verification/commit-bug-case-studies.md`. XSim and VCS each pass two
  current-RTL cases and detect two isolated historical regressions. Legal
  AXI-Lite stimulus reproduces stale-rejection contamination and reset
  cancellation failure during a busy commit; source hashes are in manifests.
- Extended the thermo5 vector generator with an isolated `range_stress`
  profile and UVM source/oracle arrays with configurable word counts.
  MATLAB P0 passes 7/7 with zero mismatches. A fresh generic/XPM frozen VCS
  regression passes 14 cases and six payload runs; additional 2072-word
  runs pass all four golden planes and all 16 sample/saturation counters.
- Added the same-build gap closure runner and legal interpolation timing
  probes. The exact interpolation schedule is still being retargeted;
  no condition hit is claimed from failed probes. Focused reset VCS/URG
  succeeds, but both `1/0` condition bins remain unhit and OPEN.
- Updated the execution frontier. Remaining limits: URG per-direction
  toggle review, exact interpolation hit, scoped reset disposition, two
  GT CDC-11 paths, real parent timing provenance, RX loopback, and absent
  physical board. No canonical RTL was changed in this follow-up.

## 2026-10-06 - Instance-level thermo5 gap closure started

- Added `docs/exec-plans/active/thermo5-gap-closure.md` and linked it from
  the execution frontier. The priority is the exact full-chain interpolator
  condition, both reset-release condition bins, and both GT CDC-11 paths;
  then DPD branch/counter and TID input-range toggle rows. Each row requires
  a new instance-level hit, parameter/RTL proof, or an explicit OPEN result.
  No new coverage or CDC closure is claimed by the plan itself.

## 2026-10-06 - Frozen thermo5 DV traceability, endpoints, and fault detection

- Added `docs/verification/thermo5-frozen-sku-signoff-plan.md` and enhanced
  `tools/hw/thermo5_audit_reports.py` to inventory instance/source-level
  condition, branch, toggle, and assertion coverage for generic and XPM
  separately. Updated `docs/verification/thermo5-uvm-coverage.md`; the
  remaining reachable/uncertain bins are OPEN, not waived.
- Added accepted signed-min/max functional bins and an explicit test gate.
  Fresh licensed VCS runs passed generic seed 606101 and real-XPM seed
  606102: each observed 32 accepted beats, 56 golden-matched four-plane
  words, 32 min-hit and 32 max-hit beats, with zero UVM errors/fatals.
  These one-case VDBs were not merged into the earlier seven-case URG scores.
- Added the isolated XSim fault-detection runner and documented four
  compiled/detected mutants in `docs/verification/thermo5-fault-detection.md`:
  plane swap, PA-stall word drop, early gain, and stale FIFO after reset.
  Matching clean baselines passed; this is not a VCS-UVM mutation result.
  Review exposed a soft-error/PASS-marker risk; source/PA scoreboard
  mismatches now call `uvm_fatal` before incrementing checked counts.
- Added `dv/uvm/sim/run_thermo5_frozen_regression.py` and
  `docs/verification/thermo5-regression-handoff.md`. Dry-run and parser
  checks passed. The default WSL Python 3.6 stopped the first launch before
  simulation; Rocky Python 3.12 enabled a fresh full licensed PASS. The
  post-checker-hardening repeat also passed at
  `runs/thermo5_frozen_regression_hardened_20261006/manifest.json`: 14
  directed-case results, six independent-payload results, two separate URG
  merges, all ten commands exit zero, and zero launcher errors. Merged DUT
  hierarchy scores are 87.00% generic and 79.96% XPM, not comparable across
  vendor hierarchy. The new per-instance gap inventories remain OPEN where
  no hit or scoped proof exists.

## 2026-10-06 00:01 +08:00 - Thermo5 reset/CDC evidence inventory

- Added `docs/verification/thermo5-reset-cdc-evidence.md`, mapping the latest
  routed report's two XPM Gray-pointer CDC-6 rows, both reset-request paths,
  XPM common-reset propagation, and both GT TX-active CDC-11 rows to exact
  instances, source, directed checks, and remaining OPEN items.
- Reran `dv/verif/scripts/run_xsim_xpm_async_fifo_reset.ps1`; XSim exited 0
  and logged `DSM_XPM_ASYNC_FIFO_RESET_PASS` in
  `verif/out_xsim_xpm_async_fifo_reset/console_xsim.log`. No RTL, constraint,
  UVM, waiver, or false-path change was made for this evidence inventory.
- The parent reset-only GT test remains indirect evidence for the generated
  reset controller. Its RX comparison was skipped. No CDC/RDC or board-level
  signoff is claimed.

## 2026-10-05 - Thermo5 DV closure work packages opened

- Added `docs/exec-plans/active/thermo5-dv-closure.md` with five scoped work
  packages: requirement/test/checker/bin traceability, owned-RTL coverage
  audit, isolated fault-detection experiments, clock/reset and GT evidence,
  and reproducible generic/XPM regression handoff. The work is planned and
  in progress; this entry does not claim new tests or coverage hits.
- Updated `docs/exec-plans/active/execution-frontier.md` with the next DV
  action. Read-only baseline review covered the existing thermo5 filelist,
  seven-case Makefile regression, functional covergroups, scoreboard, and
  coverage record. The dirty worktree and unrelated user changes were left
  intact. No RTL, MATLAB, or tool output was changed in this planning step.

## 2026-10-05 22:28 +08:00 - Fresh direct parent route and GT CDC-11 audit

- Generated a new current-source parent `synthesized.dcp` and routed it in
  `runs/thermo5_parent_cleanroute_20261005_2117/`.  The direct end-of-route
  report is WNS `+0.264 ns`, WHS `+0.011 ns`, TNS/THS zero and zero failing
  setup/hold endpoints under provisional OOC I/O budgets.  This is a new
  direct-route result; it does not erase the earlier direct/reopened-report
  discrepancy, and the 11-ps hold margin is deliberately recorded as fragile.
  The synthesis wrapper again ended with a late Vivado feature-license error
  after writing the checkpoint, so no clean synthesis-wrapper PASS is claimed.
- Reran parent reset-only XSim in that same output directory.  It passed 64
  accepted AXI beats to 112 TX words, idle, power-good recovery, TX-active
  recovery and common-reset recovery.  RX comparison was intentionally
  skipped; four-lane RX recovery remains open.
- Audited both remaining CDC-11 paths without a false-path or waiver.  One is
  the parent `ASYNC_REG` TX-active two-flop synchronizer and is exercised by
  the directed active-loss/recovery test.  The other is the generated Wizard
  reset controller's explicit `bit_synchronizer`.  Both remain OPEN pending a
  supported GT reset/CDC disposition; source-side duplication is unsafe when
  the TX user clock stops on link loss.  Updated the active frontier and the
  integration CDC contract.

## 2026-10-05 21:02 +08:00 - Real-XPM UVM and current-source parent reroute

- Used the Windows Vivado 2024.1 XPM sources mounted at
  `/mnt/d/Xilinx/Vivado/2024.1` in licensed Rocky VCS. Seven thermo5 UVM
  cases and their URG merge passed; evidence is in
  `runs/uvm_thermo5_i2_d1_xpm_rerun2_20261005/`. XPM-inclusive score is
  81.38%; the separate generic regression reports 87.22%, and the hierarchy
  makes these percentages non-equivalent. Instance-level open bins remain.
- VCS exposed `ICPD_INIT` single-writer errors on the initialized reset-sync
  registers. In `rtl/axis/dsm_xpm_async_fifo.sv`, changed only three
  `always_ff` keywords to clocked `always`; no event control, assignment,
  reset/data behavior, or fixed-point arithmetic changed. Fresh focused XPM
  reset XSim, P0 XSim 7/7 (65,536 samples each, zero errors) and IP smoke
  passed. Source SHA256:
  `53C6143CA99AC2743A64C9C1CF09B1463EF51262D8FCD82E89362EEE70FA174B`.
- An independent route of the immediately preceding CDC-fix checkpoint
  completed at `runs/thermo5_parent_cdcfix_synth_retry_20261005/`: provisional
  OOC WNS +0.292 ns, WHS +0.012 ns, TNS/THS zero. Prior CDC-7/10 critical
  rows disappeared, but two GT TX-active CDC-11 critical rows remain OPEN.
- The new current-source synth wrote
  `runs/thermo5_parent_cdcfix_vcsfix_20261005_164803/synthesized.dcp`
  but its wrapper exited 1 due a late Vivado feature-license error; do not
  label synthesis clean PASS. Route from the **same output directory** opened
  that DCP and completed with exit 0. The direct end-of-route report gives
  WNS +0.301 ns/TNS 0 and WHS -0.106 ns/THS -0.106 ns at one short TID
  hold path; the route checkpoint reopened in a fresh Vivado process gives
  WNS +0.301 ns, WHS +0.011 ns, TNS/THS 0 and all specified timing met.
  `phys_opt_design -hold_fix` performed no modification because the reopened
  analysis was already positive. Both reports are retained; this is a report-
  state discrepancy, not a claimed physical hold repair.
- Updated `docs/verification/thermo5-uvm-coverage.md`, the CDC contract and
  active frontier. Added a reusable Rocky XPM source preflight task, but
  removed a one-off regression task that hard-coded a used output directory.
- Added `syn/holdfix_thermo5_qsfp_gt14_parent.{tcl,ps1}` as a reproducible
  post-route audit/hold-repair flow. On this checkpoint it made no physical
  modification because the freshly reopened timing state was already positive.
  Remaining: retain/reproduce the direct-route versus checkpoint-timing
  discrepancy, inspect critical CDC/RDC, obtain real parent I/O/clock/board
  data, resolve GT RX comparison and instance-level coverage bins. No board
  RF output claim.

## 2026-10-05 11:33 +08:00 - Retry licensed VCS environment access

- Retried the reviewed Rocky bridge's read-only `toolchain-doctor` after the
  user enabled the VCS license. The bridge failed while enumerating WSL
  distributions (exit code -1), before entering Rocky or invoking VCS.
- No generic/XPM UVM simulation or URG merge ran; prior coverage scores remain
  historical and unchanged. The next attempt requires a Codex WSL runtime or
  a user-opened licensed Rocky terminal.

## 2026-10-05 11:15 +08:00 - CDC fix candidate and rerun availability

- Routed CDC path review located the prior CDC-7/10 critical reset paths at
  the parent `tx_active` asynchronous-clear use. Added an unverified RTL
  candidate: synchronize TX-active in the free-running domain for link/reset
  qualification, preserve raw TX-active only in the immediate PA blanking
  gate, and synchronize reset release into the health controller.
- Required validation could not be rerun from this Windows agent: Vivado
  launchers returned exit 1 with empty stdout. P0 and IP smoke both stopped at
  `xvlog` before producing logs. WSL enumeration returned
  `Wsl/EnumerateDistros/Service/E_ACCESSDENIED`. No fresh simulation, synth,
  routed CDC/STA, VCS VDB, or URG result is claimed for the candidate.
- The actual SI5341 register table/lock procedure and real parent SoC clock
  launch/capture delays are not present in the repository. Existing 125-MHz
  reference and I/O min/max values remain assumptions; no guessed timing was
  written into the board constraints.
- Updated the execution frontier and CDC/UVM coverage notes to distinguish
  the unverified candidate and tool access boundary from measured evidence.

## 2026-10-05 10:40 +08:00 - Parent route/CDC audit and GT RX experiment

- Completed the detached four-GTH parent route at
  `runs/thermo5_qsfp_parent_route_retry_20261005_0015/`: WNS +0.278 ns,
  WHS +0.010 ns, TNS/THS 0, and no setup/hold failing endpoints against the
  currently applied provisional budgets. Utilization is 32,389 LUT logic,
  7,640 LUTRAM, 48,213 FF, 496 DSP, 6.5 BRAM tiles, four GTH channels.
  This is not board/system I/O signoff: actual clock sources, package pin
  locations, and measured I/O min/max delays are still missing.
- Routed CDC report no longer lists the previous eight XPM reset CDC-1 or two
  parent CDC-11 rows, but now reports four CDC-10 critical async-clear paths
  from `gtwiz_userclk_tx_active` to `health_meta_reg[4:7]/CLR` and one CDC-7
  critical path to `link_ready_q_reg/CLR`. CDC-15, CDC-26 and XPM CDC-6
  warnings remain open; no blanket waiver was added.
- GT parent reset-only XSim passes 64 accepted AXI beats / 112 TX words and
  power-good, TX-active and common-reset recovery. A PMA near-end loopback
  configuration synthesizes, but full RX comparison times out with no RX
  frame (`rx_done=1`, `rx_cdr=1`, `rx_clk=0`, data `55...`). Its reset-only
  diagnostic passes; neither proves RX data recovery or physical deskew.
- No new UVM/URG database was generated; coverage closure is unchanged.
- Updated the execution frontier, CDC contract and four-PA contract with the
  exact pass/fail boundary. `git diff --check` ran; all EDA output stays under
  the corresponding `runs/` directory. Remaining: CDC-7/10 root-cause work,
  real parent timing inputs, RX loopback recovery, and UVM coverage closure.

## 2026-10-04 22:12 +08:00 - Reset/CDC, parent I/O and loopback closure attempt

- Synchronized both XPM FIFO reset requests into `wr_clk`; either request now
  immediately blocks both public FIFO handshakes during synchronization.
  Remote reset guards asynchronously assert and synchronously release in the
  opposite clock domain. Added a focused supported-depth XSim for initial,
  read-only and write-only reset, stale data
  flush and recovery. Corrected the initial depth-4 test setup to XPM's
  supported minimum of 16. The focused XSim passes.
- Updated the four-GT parent health controller to remove its extra
  `tx_active` status synchronizer fanout; `tx_active` now asynchronously
  asserts readiness reset/PA blanking and recovery remains freerun-qualified.
  Added provisional min/max I/O delays to the parent XDC and expanded the
  parent TB source for three four-lane, 56-word RX loopback comparisons,
  power-good/TX-active loss, a deliberate mid-frame interruption, common
  reset and replay. The modified parent TB has not yet run.
- Added UVM observation/stimulus for the still-open interpolator stage-1
  empty/downstream-blocked condition and reset-with-enable. The stimulus has
  not been run; licensed VCS in Rocky WSL fails before compile with
  `Cannot find license file`. New related URG evidence does not exist.
- Added a reproducible route-from-synth-checkpoint command, preserving the
  fresh synthesis evidence while collecting routed timing, utilization, CDC,
  clock interaction, check_timing, methodology and DRC reports.
- Verification: raw-64 mid-frame/plane/health-loss XSim, XPM reset XSim,
  fresh P0 XSim 7/7 and IP smoke PASS. Final parent synth with recovered
  RX-word min/max delay is running in
  `runs/thermo5_qsfp_parent_closure_20261004_2216/`; no STA result yet.
  route, generated-GT RX-loopback simulation, P0 XSim, IP smoke, generic/XPM
  UVM and URG are pending. No updated parent CDC/RDC or routed STA closure is
  claimed. The prior eight XPM CDC-1 and two GT CDC-11 rows remain open until
  a fresh routed checkpoint is audited; the vendor-owned CDC-11 is not waived.
- Archived the previous long execution frontier at
  `docs/exec-plans/completed/execution-frontier-archive-20261004.md` and
  replaced the active frontier with a 100-150-line current-state handoff.

## 2026-10-04 20:07 +08:00 - Route and audit the four-GT parent revision

- Changed `fpga/zu15eg/rtl/thermo5_qsfp_gt14_parent.sv` to keep the
  continuous TX boundary's readiness in the 218.75-MHz domain and feed the
  two reset synchronizers from registered GT health. No arithmetic, vector,
  coefficient or lane-order behavior changed. Updated the parent verification
  contract and execution frontier with the exact routed evidence.
- Checks: generated-GT parent XSim PASS (32 AXI beats, 56 four-plane words,
  post-frame idle/stop/reset); P0 XSim 7/7 PASS; IP smoke PASS. The second
  parent implementation produced `routed.dcp` and formal internal routed
  WNS/WHS +0.257/+0.010 ns at 218.75 MHz, TNS/THS zero, four GTH, with
  40,027 LUT, 48,207 FF, 496 DSP and 6.5 BRAM tiles. Independent read-only
  DCP audit of methodology, DRC and worst setup/hold paths completed. CDC-1
  reduced 273 to eight; CDC-10 reduced two to zero.
- Tool caveat: the route wrapper surfaced a late Vivado feature-license
  failure despite completed route/reports/checkpoint and a normal Vivado exit
  marker; the DCP was independently reopened for audit. The eight XPM-reset
  CDC-1 and two GT-related CDC-11 critical rows remain open. There are 468
  inputs and six outputs without parent I/O delays, missing AXI/free-run
  `HD.CLK_SRC`, no dedicated RDC signoff, no proved serial phase alignment,
  no verified board 125-MHz reference or PA blanking timing. Hardware/RF
  output is not claimed. The required legacy xc7z020/100-MHz P0 OOC
  regression completed 12/14 PASS. `p0_ooc_mb_ef2` (-0.093 ns) and
  `p0_ooc_mb_mash22` (-0.688 ns) fail timing with identical status and
  slacks in the 2026-09-19 baseline report; this is not a new thermo5
  GT-parent regression. The complete CSV is
  `syn/reports/ooc_xc7z020clg400_1_20261004_200739/summary_all.csv`.

## 2026-10-04 15:50 +08:00 - Correct four-GT parent reset crossings and rerun integration

- Changed `rtl/axis/dsm_xpm_async_fifo.sv`,
  `rtl/axis/dsm_axis14_to_core8_cdc.sv`, and
  `fpga/zu15eg/rtl/thermo5_qsfp_gt14_parent.sv`: each XPM handshake is
  gated by its local reset, while the common FIFO reset still spans both
  domains; GT health is synchronized and stable-qualified before releasing
  source/core reset. Added explicit asynchronous AXI/free-run/GT clock
  groups in `syn/run_thermo5_qsfp_gt14_parent.tcl`. No sample arithmetic,
  coefficients, bit order or golden vectors changed.
- The first routed parent had WNS -1.336 ns, WHS +0.006 ns; read-only
  asynchronous-clock re-timing showed WNS +0.293 ns, WHS -0.011 ns. Its CDC
  report motivated the reset-control changes. Checks after the edits:
  generated-GT XSim PASS (32 AXI beats / 56 four-plane words), XPM full-chain
  bit-true PASS, continuous-boundary XSim PASS including link loss, P0 7/7
  PASS and IP smoke PASS. The GT simulation launcher now checks the PASS
  marker after Vivado exits because `simulate.log` is buffered in-process.
- The corrected run `runs/thermo5_qsfp_parent_20261004_141521/` has a
  synthesized checkpoint with a 4.571-ns GT user clock and four GTH
  channels; place/route is ongoing. No corrected routed WNS/WHS, final CDC
  disposition, physical lane phase alignment, programmed 125-MHz board
  reference, PA blanking calibration or RF output is claimed yet.

## 2026-10-03 23:15 +08:00 - Integrate frozen thermo5 with continuous four-GTH TX boundary

- Added the 14.000-Gb/s/125-MHz four-channel GT Wizard parent and its
  package-clock/pin constraints, a continuously consumed raw64 four-plane
  boundary, directed XSim tests, and reproducible GT simulation/OOC scripts.
  The boundary uses idle `0xAAAA...` words with `pa_enable=0`, detects
  partial plane-valid, mid-frame gaps, partial-frame stop and stopped
  residual payload, and permits idle only between 56-word superframes.
  Added `ASYNC_REG` to the existing two-flop reset synchronizer; no
  arithmetic, quantization, bit order, or golden vector was changed.
- Checks: continuous-boundary XSim PASS, including a complete-frame clean
  stop; generated-GT parent XSim PASS with 32 AXI beats/56 four-plane words,
  post-frame idle, clean stop, and common-reset recovery. P0 XSim 7/7 PASS;
  IP smoke PASS. `git diff --check` has no whitespace errors. A parent route
  attempt is still running; a previous attempt stopped during netlist
  optimization after Vivado reported loss of its `vivado` license feature.
- Remaining: no routed parent WNS/WHS, CDC/RDC disposition, full board I/O
  timing budgets, deterministic four-lane serial phase alignment, calibrated
  PA blanking, verified SI5341 125-MHz reference, or hardware/RF output.
  Generated GT IP and behavioral XSim are not physical output signoff.

## 2026-10-03 - Separate digital GT contract from board clock validation

- Changed `docs/exec-plans/active/execution-frontier.md` and
  `docs/verification/thermo5-integration-cdc-contract.md` to make the ideal
  125-MHz GT reference clock an explicit digital integration assumption.
  This unblocks digital verification planning without silently claiming a
  programmed SI5341 or measured 14.000-Gb/s board output.
- Checks: reviewed the existing four-lane GT Wizard feasibility probe and
  frozen thermo5 clock/reset contract. Re-ran
  `dv/verif/scripts/run_xsim_tid32_thermo5_serdes_loopback.ps1`: PASS, 64
  input words and 4,096 serial bits on each of four planes. Changed only the
  testbench coefficient declaration from 64 to 16 bits (the DUT port width
  for DPD1) to remove an XSim width warning; the identity value is unchanged.
  No transmitter RTL, MATLAB model or timing constraints changed.
- Remaining: parent CDC/RDC and routed STA; SI5341 configuration, power
  repair and physical output measurement are board-level gates.

## 2026-10-03 20:00 +08:00 - Audit four-lane QSFP parent feasibility

- Added read-only Vivado package-pin and GT Wizard feasibility probes;
  generated projects/logs are isolated under `runs/`. Updated the four-PA
  serializer contract, integration CDC contract and execution frontier.
  No transmitter RTL, bit-true arithmetic or frozen clock target changed.
- Checks: target `xczu15eg-ffvb1156-2-i` package audit confirms four QSFP
  TX/RX lanes at `GTHE4_CHANNEL_X0Y4..X0Y7` and bank-128 common refclk;
  schematic pages 8/19/25 show the connector and 156.25-MHz source.
  Four-channel GT Wizard rejects 14.0 Gb/s / 156.25 MHz, but generates
  14.0625 / 156.25 and 14.0 / 125 MHz configurations. IP generation is
  not synthesis, route or STA.
- Remaining: no verified 125-MHz SI5341 bank-128 output configuration or
  powered board. The exact-14.0-Gb/s parent, coordinated resets, CDC/RDC,
  constraints and routed STA cannot yet be signed off. Do not substitute
  14.0625 Gb/s without a new architecture decision.

## 2026-10-03 15:39 +08:00 - Recompile and merge thermo5 boundary coverage

- Changed `dv/uvm/sim/Makefile` to accept an explicit extra VDB in the
  thermo5 URG merge and refined `tools/hw/thermo5_audit_reports.py` so the
  remaining interpolation stage-1 bin stays open. Updated coverage/frontier
  documents. No DUT RTL, arithmetic, or latency changed.
- Checks: licensed generic and real-XPM seven-case VCS UVM regressions PASS;
  independent extreme seed 404 passes 32 source beats/56 words on all four
  planes in both configurations; both eight-VDB URG merges PASS. Generic
  overall/condition/toggle 87.20/79.79/84.20%, 69/216 condition bins unhit;
  XPM 80.16/69.68/81.56%, 74/228 unhit (vendor hierarchy included).
  Full-chain extreme 576/1,008 XSim passes generic/XPM with 16 DPD lane
  counters checked; exhaustive DPD1 VCS/XSim, two-tap interval proof,
  interpolator block reset/stall XSim, MATLAB P0 7/7, GT BERT and ideal
  serializer loopback pass. Generated reports remain in `runs/`.
- Remaining: one additional interpolation stage-1-empty condition, full-chain
  reset-with-enable, other per-instance condition/branch/toggle gaps, parent
  run-request/reset CDC/RDC, physical GT/board/RF verification. The board
  power fault is unresolved; no hardware output is claimed.

## 2026-10-03 15:19 +08:00 - Close directed thermo5 boundary stimuli; retain licensing/signoff gates

- Changed `dv/uvm/tests/thermo5/thermo5_sku_corner_tests.svh` to require both
  empty/backpressured interpolation states after legal AXI bubble/PA-stall
  phasing. Added a reproducible phase probe, exhaustive DPD1 RTL testbench,
  independent 16-bit arithmetic and two-tap interval checkers, an optional
  `extreme` MATLAB vector profile, XSim boundary runners, and corrected
  migrated GT/serializer runner paths. The ideal serializer test now uses
  frozen 2-tap/DPD1 rather than a default 4-tap frontend. DUT RTL unchanged.
- Checks: existing generic/XPM `simv` seed-2 targeted runs PASS and count
  empty/backpressured states 13/39 and 42/14, respectively; both extreme
  payload runs PASS 32/56 four-plane bit-true. XSim actual DPD1 pipeline
  exhausts 196,608 accepted/output complex samples with zero saturation;
  interpolator reset/bubble, GT BERT, and frozen four-plane ideal serializer
  loopback XSim PASS. MATLAB P0 7/7 and two arithmetic checkers PASS.
  Generated evidence stays under `runs/`.
- Remaining: the new DPD VCS compile attempt failed because no license
  environment was configured, so the changed UVM source was not recompiled;
  URG merge failed with `URG-NLC` missing coverage key. No new
  merged score or fresh instance/bin hit list is claimed. DPD counter bits
  above bit 17, TID toggle closure, full-chain reset/release bins, parent
  CDC/RDC/STA and physical four-lane GTH/board output remain open.

## 2026-10-03 - Exercise full-chain bubbles and independent payloads

- Changed thermo5 UVM source items/sequence/driver to insert legal AXI valid
  gaps, added observation-only interpolator/DPD backpressure probes and a
  seventh directed full-chain test, and made PA stall percentage configurable.
  Updated the UVM Makefile, MATLAB-vector launcher output selection, and
  added `dv/uvm/sim/run_thermo5_payload_matrix.sh`. No DUT RTL, golden model,
  fixed-point behavior, or interface changed.
- Checks: generic and real-XPM seven-case VCS regressions PASS with zero UVM
  errors/fatals (expected negative illegal-frame assertion); both final URG
  merges PASS sequentially. Generic total/condition 86.97%/78.72%, XPM
  80.14%/69.83% including vendor hierarchy. The targeted probes hit valid
  pipeline holds at i1 stage 0/1, i2 stage 1, both outputs, plus existing
  empty-blocked bubbles; two additional empty/backpressure condition probes
  remained at zero and were left open. MATLAB R2025a generated
  independent payloads 101/202/303; all six generic/XPM payload simulations
  PASS 32 AXI beats/56 four-plane bit-true words. Python audit parser and
  shell syntax checks pass; output and SHA-256 manifests remain under `runs/`.
- Remaining: 70 generic condition bins, 248 toggle gap rows, and 20 branch
  gap rows still need full-chain tests or exact proof; see the per-instance
  coverage CSV and `docs/verification/thermo5-uvm-coverage.md`. Parent-level
  request/reset CDC/RDC and GT boundary are not signed off.

## 2026-10-03 - Define thermo5 integration timing contract and inventory CDC/URG bins

- Added `syn/thermo5_integration_contract.tcl`,
  `tools/hw/thermo5_audit_reports.py`, and
  `docs/verification/thermo5-integration-cdc-contract.md`; updated the
  coverage record and execution frontier. No RTL, MATLAB, or golden vectors
  changed. The Tcl requires explicit parent I/O budgets and does not waive
  `run_request` or either reset.
- Reparsed the archived routed Vivado CDC report into 46,427 exact paths:
  four clock-to-clock XPM synchronizer paths and 46,423 OOC input-port-clock
  paths. Reparsed generic-FIFO URG into 216 condition bins in 30 DUT
  instances, with 88 uncovered, plus toggle-signal and branch-instance
  inventories. Generated CSV is under `runs/`, not committed.
- Checks: parser completed and counts match the Vivado CDC summary; Tcl
  contract syntax/control flow ran under `tclsh` with mock Vivado commands;
  Python syntax and `git diff --check` checked. No new place/route, UVM simulation,
  parent-level STA, SpyGlass CDC/RDC, or URG merge was run. CDC/RDC and code
  coverage signoff remain open, especially reset release, core-synchronous
  request integration, and full-chain reachable bins.

## 2026-10-03 09:19 +08:00 - Run frozen thermo5 UVM with real XPM and audit routed CDC

- Changed `dv/uvm/tb/thermo5_sku_uvm_tb.sv` and `dv/uvm/sim/Makefile` to
  select generic or vendor XPM FIFO at compile time, with separate run and
  coverage databases; MATLAB vectors and RTL numerical behavior are unchanged.
  Added `syn/report_thermo5_cdc.tcl` and updated UVM simulation/status docs.
- Checks: VCS V-2023.12-SP1 compiled Vivado 2024.1 XPM sources; six-case
  XPM UVM regression PASS, zero UVM errors/fatals (illegal-frame assertion
  intentionally expected); XPM URG merge PASS with 100% functional groups
  and 80.60% overall including vendor internals. The generic-FIFO six-case
  regression also reran PASS. XSim vendor-XPM seed 10 PASS: 32 input beats,
  56 four-plane bit-true words, 14 PA stalls.
- Vivado 2024.1 opened the frozen `thermo5_i2_d1_a1` routed checkpoint and
  produced CDC/clock-interaction/timing reports. Internal timing remains
  WNS/WHS +0.316/+0.027 ns. Real source/core clock-pair crossings include
  XPM Gray-pointer/reset synchronizers, but raw OOC `report_cdc` also emits
  24,512 CDC-1, 2,578 CDC-13, and 32 CDC-7 critical findings, dominated by
  unclocked reset/control interface paths. No blanket waiver or CDC/RDC
  signoff is claimed. The report notes 565 input and 264 output ports without
  delay constraints; integration-level interface assumptions remain open.
- Re-read URG source-level red lines and documented configuration-excluded
  versus still-open categories in `docs/verification/thermo5-uvm-coverage.md`.
  Per-instance condition/branch/toggle closure and SpyGlass lint/CDC/RDC
  remain to be done; XPM's overall URG score is not compared numerically
  against the generic-FIFO score because vendor internals are included.

## 2026-10-01 20:31 +08:00 - Separate UVM DUT targets and repair migrated vector paths

- Moved 47 unchanged UVM class/package files into target-specific
  `env/{axi_ip,thermo5}`, `sequences/{axi_ip,thermo5}`, and
  `tests/{axi_ip,thermo5}` directories. Reusable interface agents, formal
  files, Python model logic, and both testbench tops remain at their existing
  canonical homes. Updated both VCS filelists and role READMEs. Added
  `docs/verification/thermo5-uvm-architecture.md` with the DUT port, RTL
  hierarchy, MATLAB reference, and UVM ownership contract.
- Corrected post-migration `uvm_verif` references in the Python vector
  generator/regression controller, XSim/board helper paths, and MATLAB
  export/compare paths. The seven files accidentally generated under
  `dv/uvm_verif/` were SHA-256 identical to the canonical vectors and were
  moved, not deleted, to `runs/uvm_legacy_generated_duplicate_20261001/`.
- Checks: licensed thermo5 six-case VCS regression PASS, URG merge PASS
  (overall 86.59%), AXI-IP VCS compile plus `dsm_bp_test` PASS, corrected
  one-case Python regression PASS, regenerated Python vectors identical to
  archived copies, Python refmodel unit tests 8/8 PASS from their documented
  working directory, MATLAB P0 7/7 PASS, `git diff --check` no whitespace error.
  A targeted before/after `dv/uvm` inventory found all 47 moved source files
  unchanged and no missing source artifact; modified manifests/docs/scripts
  are intentional. No RTL arithmetic, fixed-point behavior, or UVM checker
  semantics were changed.
- Limits: the repository-wide legacy migration-map verifier cannot validate
  wildcard/historical entries against the target-scoped snapshots; this is
  not a full repository-migration signoff. The corrected older XSim/board
  helper scripts were path-checked but not all individually rerun. XPM FIFO
  UVM, physical GT/PA, and uncovered configuration modes remain outside this
  layout change.

## 2026-10-01 16:23 +08:00 - Target reachable thermo5 coverage leads

- Added independent 2-tap vector interpolator and one-tap programmable-DPD
  directed VCS tests plus a reproducible coverage runner under
  `dv/verif/block/`. Interpolator test covers a blocked output behind an empty
  stage-2 slot, reset with enable high, and checked 12-word half-sample data.
  DPD test covers empty-pipeline backpressure, positive/negative I/Q
  saturation, ordered six-word output, counts, and stalls.
- Checks: licensed VCS simulation PASS for both tests; separate URG reports
  confirm the named line-70, line-140 and valid-output I/Q saturation rows.
  Frozen thermo5 `thermo5_sku_bittrue_test` seed 1 with PA stalls reran PASS
  (32 source beats, 56 four-plane words, zero UVM errors/fatals).
  No RTL or MATLAB source changed. Fixed-SKU thermo5 UVM code coverage remains
  86.59%; block VDBs were not merged into it.
- Limits: low-power-off and identity/DPD1 configuration pins are statically
  fixed in the UVM top, not bulk-waived. DPD invalid-slot saturation and other
  unreviewed URG holes remain open. XPM, GT and RF hardware are outside these
  block-level tests.

## 2026-10-01 16:06 +08:00 - Refactor thermo5 UVM ownership and extend verification

- Added the thermo5 source item, sequencer, monitor, and active agent under
  `dv/uvm/agent/axis/`; moved vector generation into
  `dv/uvm/sequences/thermo5_source_sequence.svh`. Added a SKU configuration
  and control BFM under `dv/uvm/env/`. The scoreboard now receives source
  and four-plane monitor transactions and resets its own index per reset
  epoch. Tests no longer write DUT pins or scoreboard state. Updated the UVM
  package/filelist, Makefile, READMEs, and coverage map.
- Added an XPM-model option to the existing full-chain thermo5 XSim testbench
  and launcher. No DUT RTL, fixed-point arithmetic, MATLAB vector, or PA
  comparison result was changed.
- Checks: licensed VCS six-case thermo5 regression PASS; URG merge PASS
  (functional groups 100%, overall 86.59%, CDC FSM 7/7 states and 12/12
  transitions); 20 additional VCS simulations across seeds 11-20 PASS;
  full-chain vendor-XPM XSim with PA stalls seeds 7/8/9 PASS; generic FIFO
  full-chain XSim seed 1 PASS. Old AXI-IP `make vcs` and `dsm_bp_test` PASS
  with zero UVM errors/fatals. `git diff --check` reports no whitespace errors.
- Remaining: VCS UVM still uses generic FIFO; XPM has directed full-chain
  XSim evidence but no UVM coverage. Condition/branch/toggle holes are not
  waived or closed, physical GT/PA and hardware are outside this result.

## 2026-10-01 13:46 +08:00 - Organize UVM targets and restore AXI-IP compilation

- Moved 14 AXI-IP virtual-sequence files from `dv/uvm/env/` to
  `dv/uvm/sequences/`, and restored one stranded long-run sequence plus two
  bit-true tests from `dv/verif/uvm/` to the canonical UVM tree. Updated
  `dv/uvm/sim/uvm_filelist.f`, role READMEs, and the physical migration map.
  The moved files are Git R100 renames; no DUT RTL or numerical behavior changed.
- Reason: distinguish the old AXI-IP target from thermo5 and remove misplaced
  sequence/test files from the environment and directed-DV trees.
- Checks: both source filelists and all legacy package includes resolve;
  licensed VCS `thermo5-vcs-regression` passes six cases; `make vcs PYTHON=python3`
  compiles the AXI-IP target; `dsm_bp_test` passes with zero UVM errors/fatals.
  `git diff --check` reports no whitespace errors.
- Limits: full old AXI-IP regression was not rerun; thermo5 source and PA
  components are not yet full `uvm_agent` wrappers; generic-FIFO UVM does not
  cover XPM FIFO or physical GT behavior.

## 2026-10-01 12:14 +08:00 - Licensed thermo5 UVM regression and coverage

- The running local Synopsys license service was discovered without recording
  its path, key, or address in the repository. VCS V-2023.12-SP1 compiled the
  frozen thermo5/2-tap/DPD1 UVM testbench after a scoreboard portability fix:
  `$readmemh` now loads each plane through a one-dimensional memory.
- Clarified the finite-stream contract: downstream drain may set sticky CDC
  underflow after all 32 source beats have arrived; normal tests reject only
  earlier starvation. The reset test now interrupts after 24 source beats and
  proves a clean 32-beat/56-word replay without early underflow.
- `make -C dv/uvm/sim thermo5-vcs-regression` passed six tests (positive
  bit-true/PA stalls, FIFO full, FIFO empty, reset/replay, and expected
  illegal-frame assertion, plus reset sweep at residuals 2/4/6/10/12).
  Positive tests report zero UVM errors/fatals;
  the negative test observed the precise RTL assertion and sticky error.
- Fixed URG merge to include the compiled design VDB and fail on error text
  even when URG exits zero. The six-test merge passes: functional groups
  100%, overall 87.30%, DUT hierarchy 86.76%, CDC FSM 100%. Reports are under
  `runs/uvm_thermo5_i2_d1/coverage/`.
- Remaining: triage unhit RTL condition/branch/toggle bins and distinguish intentional
  configuration exclusions from missing stimulus; XPM FIFO UVM and physical
  GT/board checks are not covered by this generic-FIFO UVM regression.

## 2026-10-01 00:40 +08:00 - Add thermo5 UVM corner and coverage regression

- Extended the existing thermo5 UVM source driver, monitor, scoreboard, test
  package, and Makefile with FIFO full/backpressure, FIFO empty/underflow,
  midstream reset/replay, illegal-frame negative assertion, functional event
  coverage, VCS code coverage, and a guarded URG merge target. DUT RTL and
  MATLAB numerical behavior were not changed.
- Checks: `xvlog -sv -L uvm` parsed the complete updated thermo5 filelist;
  the directed full-chain XSim with seed-2 PA stalls passed 32 source beats
  and 56 four-plane words; Makefile regression dry-run resolved all targets;
  `git diff --check` passed. VCS V-2023.12-SP1 was retried on Rocky Linux but
  stopped before HDL parsing with `Cannot find license file`. No UVM runtime
  or coverage PASS is claimed. The repository login wrapper was also tried;
  it selected a `VCS_HOME` directory missing `vcs1`, so it likewise never
  reached HDL parsing.
- Remaining: obtain an authorized licensed shell, run the five-case UVM suite,
  review any errors and URG coverage, then close uncovered bins.

## 2026-09-30 21:15 +08:00 - Integrate thermo5 UVM into canonical tree

- Moved the new thermo5 UVM top, filelist, and MATLAB vector launcher from a
  parallel `dv/uvm/thermo5_sku/` subtree into the existing `agent/`, `env/`,
  `tests/`, `tb/`, and `sim/` roles. The original monolithic top was split
  into interface, driver, monitor, scoreboard, environment, test, and DUT top.
  Removed the redundant local Makefile/README; the existing UVM Makefile now
  has `thermo5-vcs` and `thermo5-vcs-run` targets. The older AXI-IP UVM target
  remains intact because it instantiates a different DUT.
- The post-stall-fix ZU15EG route produced WNS +0.346 ns, WHS +0.026 ns,
  39,512 LUT, 50,181 FF, 6.5 BRAM, and 496 DSP. Its Tcl exited nonzero after
  writing routed timing/resource reports due to an escaped-quote error in the
  power-provenance line; fixed that line. A clean end-to-end rerun remains due.
- Post-move checks: thermo5 filelist paths resolve; both old and new Make
  targets produce correct VCS commands in dry-run; `xvlog -sv -L uvm` parses
  the split RTL/UVM source; the relocated MATLAB launcher regenerates 32
  source beats/56 core words; directed full-chain XSim with seed-2 randomized
  PA stalls passes. `git diff --check` passes. The prior VCS license and
  Windows UVM DPI blockers remain unchanged, so UVM simulation is not PASS.

## 2026-09-30 20:16 +08:00 - Begin frozen thermo5 subsystem UVM

- Added `dv/uvm/thermo5_sku/` with an isolated two-clock UVM source driver,
  four-plane monitor, MATLAB-vector scoreboard, ready-stall checks, and a VCS
  filelist/Makefile. The old UVM top continues to target a different AXI IP.
- Extended `gen_tid32_thermo5_frontend_bittrue_vectors.m` with optional legal
  frame-start positions while preserving its existing defaults. Generated
  448 complex samples, 32 packed 14-lane AXI beats, and 56 four-plane output
  references with frame starts at core words 1, 15, and 36.
- Checks: MATLAB P0 7/7 PASS with 65,536 samples and zero mismatches each;
  frozen thermo5/2-tap/DPD1 frontend XSim PASS for 64 words / 2,048 samples;
  `git diff --check` PASS. Vivado xvlog parsed the UVM and RTL source. XSim
  elaboration failed while linking UVM DPI symbols, so the new UVM test has
  no simulation PASS yet. Rocky WSL VCS V-2023.12-SP1 was also attempted;
  compilation stopped before HDL parsing because no license file was
  configured. A licensed VCS run and coverage are next.
- The UVM smoke uses the generic asynchronous FIFO for simulator portability;
  XPM FIFO behavior remains separately covered by directed XSim. Full reset,
  drain/burst, negative-protocol, and coverage closure remain open.
- A new directed full-axis test exposed output corruption when the four PA
  planes stalled. `tid32_cartesian_fs4_gt_tx.sv` now holds its payload, valid,
  and recursive state when the raw-word boundary cannot advance. The CDC's
  simulation-only stability assertion now checks the cycle after a stall.
  Both continuous-ready and randomized-stall 32-beat/56-word MATLAB-to-XSim
  four-plane comparisons pass; three stall seeds exercised 8/35/20 stalled
  cycles. Required post-RTL checks: P0 XSim 7/7 PASS and
  IP smoke 5/5 PASS; frozen core XSim PASS. The first OOC retry stopped in a
  known Vivado realtime-helper crash before HDL synthesis. A fresh full route
  is running under `runs/uvm_thermo5_i2_d1/ooc_stallfix_retry1/`; routed STA
  for the revised RTL is not yet signed off.

## 2026-09-29 - 18-SKU routed OOC matrix closure and UVM target freeze

- Completed all 18 independent ZU15EG full OOC implementations spanning
  thermo3/thermo5, 2/3/4-tap interpolation, and 1/2/4-tap compile-time
  identity memory-DPD wrappers. Every row passes 218.75-MHz setup and hold.
- The 250-MHz, three-seed, fair-RMS numerical gate selects thermo5 with
  two-tap interpolation. The DPD1 identity-wrapper SKU is frozen because it
  passes with zero raw-word mismatches and the best qualified PPA:
  WNS/WHS +0.316/+0.027 ns, 39,512 LUT, 50,181 FF, 6.5 BRAM, and 496 DSP.
- Evidence: `runs/thermo_sku_matrix/ooc_20260927_111823/` and
  `runs/thermo_sku_matrix/algorithm_full_20260927_111823/`.
- Next action: implement and regress UVM on this frozen SKU, then obtain
  formal lint/CDC/RDC and mapped 28-nm DC reports before making any ASIC or
  static-signoff claim.

## 2026-09-26 - Read-only FPGA JTAG discovery

- Vivado 2024.1 Hardware Manager connected to local `hw_server` at
  `127.0.0.1:3121` and enumerated target
  `xilinx_tcf/Xilinx/15051A`.
- Opening the target reported no JTAG devices. The host-to-cable path is
  present, but the powered FPGA/JTAG chain is not detectable; no FPGA part,
  bitstream status, ILA core, GT link, or board validation conclusion exists.
- The probe used `fpga/zu15eg/scripts/vivado_list_hw_targets.tcl`; it did not
  program, reset, or otherwise change board state. Log:
  `runs/hw_scan_20260926_234032/vivado_hw_scan.log`.

## 2026-09-26 - Matched-SAIF low-power A/B closure

- Fixed the XSim launcher to use native `xelab -log`/`xsim -log`, fixed
  Windows generic/testplusarg handling with fixed top wrappers, normalized
  escaped SAIF hierarchy, and connected the real `run_request`/ingress
  strategy through the LP controller and CDC boundary.
- Added state-hold behavior for LP burst/idle gaps so recursive gain and
  interpolation history is preserved while invalid pipeline activity is
  stopped. Baseline and LP remain bit-true equivalent.
- Thermo3 and thermo5 each passed continuous, burst, and long-idle activity
  simulations with matching accepted words, output words, digest, and cycle
  count. Fresh routed baseline and LP DCPs both pass 218.75 MHz setup/hold.
- Thermo3 matched-SAIF dynamic reduction: 1.14% continuous, 5.45% burst,
  4.01% idle. Thermo5: 1.76% continuous, 6.02% burst, 4.63% idle.
- Thermo5 timing: baseline `WNS/WHS=+0.089/+0.023 ns`; LP
  `+0.139/+0.017 ns`. SAIF direct net matching is 7% for all workloads with
  zero baseline/LP coverage delta. Vivado FPGA power confidence is Medium
  (RTL-SAIF direct match plus Vivado propagation); this is not ASIC or silicon
  signoff.
- Artifacts: `runs/lp_power_ab/20260926_121341_thermo3/` and
  `runs/lp_power_ab/20260926_152500_thermo5/`, including
  `power_comparison.csv`, routed DCPs, timing logs, and per-workload reports.

## 2026-09-22 - ASIC tool/library environment audit

- Rocky-8.10 WSL contains Synopsys DC V-2023.12-SP1 at
  `/opt/Synopsys/syn/V-2023.12-SP1/bin/dc_shell`; `dc_shell -version` runs.
- No usable 28nm standard-cell `.db` was found in the available WSL/project
  paths, and the earlier `/tmp/lumen28/std_ss.db` path is absent.  The DSM
  ASIC flow remains blocked until a licensed, readable 28nm mapping library
  with matching max/min corners is supplied.

## 2026-09-23 - Rocky TSMC28 standard-cell probe confirmation

- The active Rocky terminal successfully ran the DSM standard-cell probe with
  the TSMC28 RVT TT library.  DC loaded the library and reported 839 cells
  with 15 inverter-name matches; this is valid mapping-library evidence.
- The previously referenced SRAM macro `.db` under
  `an external CIMForge project directory/syn/out/pdk_cache/` was not found.  Full macro-aware
  synthesis remains blocked; standard-cell-only synthesis can proceed now.

## 2026-09-21 23:58 SGT - Thermo5 routed closure and CDC/serializer verification

- Completed the thermo5 full AXI/FIFO/frontend routed OOC on
  `xczu15eg-ffvb1156-2-i` at 125/218.75 MHz.  The full
  `opt_design -> place_design -> phys_opt_design -> route_design` flow passed
  with WNS/WHS `+0.308/+0.027 ns`, TNS/THS `0/0`, zero errors, and zero
  critical warnings.  Utilization is 71,869 total LUTs, 97,249 registers, 6.5
  BRAM tiles, and 2,032 DSP48E2.
- Froze the thermo3/thermo5 routed PPA, timing, pipeline-depth, and fanout
  comparison in `docs/THERMO3_THERMO5_ROUTED_PPA.md`.  Relative to thermo3,
  thermo5 adds 11,948 total LUTs, 13,452 registers, and 2 DSPs.  Both now have
  the same fixed core pipeline depth and positive 218.75 MHz timing margin.
- Added simulation-only assertions for reset release, generic-FIFO Gray-pointer
  transitions, prohibited full/empty transactions, legal gearbox residual
  counts, frame-boundary alignment, and stable backpressured output.  The CDC
  test now explicitly requires four accepted source words before core enable
  and rejects any pre-enable core output.  Generic and XPM CDC tests both pass.
- Fixed the thermo5 serializer-loopback file list to include the frontend's
  elastic-buffer dependency.  The four-path ideal behavioral serializer test
  passes 64 recovered words / 4,096 bits per path against MATLAB golden data.
  This is not a GT primitive, electrical channel, BERT, or board result.
- Required checks after the RTL/assertion changes: project P0 XSim `7/7` PASS;
  IP smoke PASS; generic CDC XSim PASS; XPM CDC XSim PASS.  The thermo5 full
  routed OOC and four-path behavioral serializer loopback also PASS.
- Added `docs/GT_VERIFICATION_WITHOUT_HARDWARE.md` to separate simulation and
  implementation evidence from measurements that require physical hardware.

## 2026-09-22 - Vendor-neutral raw-link PRBS31/BERT endpoint

- Added `rtl/gt/gt_link_bringup_bist.sv`, a synthesizable 64-bit user-word
  endpoint above the physical GT.  It provides known-word training, PRBS31
  generator/checker, ready filtering, link/reset FSM, sticky error and error
  counters, clear/retrain recovery, and deterministic error injection.
- Added executable protocol assertions for TX valid/ready state ownership,
  link-up versus enable, and error-counter/sticky-status consistency.
- Added `dv/verif/block/gt/tb_gt_link_bringup_bist.sv` and
  `dv/verif/scripts/run_xsim_gt_link_bringup_bist.ps1`.  XSim passes the clean
  PRBS31 loopback, injected-error detection, sticky status, clear/retrain, and
  known-word recovery sequence:
  `GT_LINK_BRINGUP_BIST_PASS prbs_words=49 errors_detected=0`.
- The endpoint is vendor-neutral and attaches to the existing 64-bit raw user
  boundary.  This evidence does not claim GTH PLL/CDR lock, electrical BER,
  eye/jitter, package/channel behavior, or board loopback.

## 2026-09-22 - ZU15EG GT Wizard generation probe

- Ran `fpga/zu15eg/scripts/generate_ti64_raw_gt14_ip.tcl` with Vivado 2024.1
  for part `xczu15eg-ffvb1156-2-i`.  The generated configuration is GTH
  `X1Y12`, TX/RX 14.0 Gb/s, 125 MHz refclk, 64-bit RAW user data, and both
  synthesis and simulation targets.  Vivado accepted the IP and wrote the XCI
  and generated HDL under `tmp/gt_wizard_probe_20260922/` outside the source
  RTL tree.
- This is an IP-generation/configuration PASS only.  Vendor behavioral GT
  simulation, package-constrained implementation, PLL/CDR lock, physical
  loopback, BER/BERT, eye, and jitter remain separate gates.
  Changed source/check files are `rtl/axis/dsm_reset_sync.sv`,
  `rtl/axis/dsm_async_fifo.sv`, `rtl/axis/dsm_axis14_to_core8_cdc.sv`,
  `dv/verif/block/axis/tb_dsm_axis14_to_core8_cdc.sv`, and
  `dv/verif/scripts/run_xsim_tid32_thermo5_serdes_loopback.ps1`.

## 2026-09-21 - Refresh active execution frontier

- Replaced the stale and partially encoded active execution frontier with a concise English source of truth. It records the passing full thermo3 OOC, the active AXI/FIFO/identity-DPD architecture, checked functional evidence, RF-model limits, and the thermo5/CDC/low-power/PPA next steps.
- No RTL, algorithm, constraints, or generated implementation artifact changed in this documentation-only update.

## 2026-09-21 - Close full thermo3 AXI/FIFO/frontend routed OOC

- Completed the full timing-driven implementation of `tid32_thermo3_axis_frontend_tx_ooc` on `xczu15eg-ffvb1156-2-i` at the unchanged 218.75 MHz core clock and 125 MHz AXI clock.  The result is `PASS`: WNS `+0.290 ns`, WHS `+0.027 ns`, TNS/THS zero, 0 errors, and 0 critical warnings.  This used `opt_design -> place_design -> phys_opt_design -> route_design`, not the earlier Quick diagnostic flow.
- The final core clock has 208,286 setup and hold endpoints with no failures; the AXI clock has 145 setup/hold endpoints with WNS/WHS `+4.966/+0.047 ns`.  Post-route utilization is 59,921 LUT (17.56%), 83,797 registers (12.28%), 6.5 BRAM tiles (0.87%), and 2,030 DSPs (57.54%).
- The word-atomic pre/post-DPD elastic slices remain functionally covered by targeted thermo3/thermo5 bit-true XSim (64 words / 2,048 output complex samples, zero mismatch), project P0 7/7, and IP smoke 5/5.  The full passing OOC is fabric-only: it does not prove GTH target timing, physical serializer/PA paths, board loopback, or RF performance.
- Remaining warnings include OOC `HD.CLK_SRC`/`HD.PARTPIN_LOCS` estimation warnings and synthesis trimming messages.  They are non-critical in this OOC run, but actual board/GT integration must supply real clock and boundary constraints.  Next action: run the equivalent full thermo5 OOC rather than extrapolating from thermo3.

## 2026-09-21 - Runtime identity-DPD input route isolation

- The last complete thermo3 AXI/FIFO/frontend routed OOC (`20260920_230344`) is `FAIL_SETUP`: WNS `-1.524 ns`, WHS `-0.019 ns`, with 0 errors and 0 critical warnings.  The limiting path is an inter-module route from first-x2 output to a memory-DPD DSP input: `5.809 ns`, of which `5.732 ns` is routing (fanout 173).  It is not a DSP arithmetic path.
- Added a word-atomic elastic buffer before the 16-lane runtime identity memory-DPD; the existing post-DPD buffer is retained.  The change preserves all fixed-point data and DPD-history semantics and adds only fixed latency.  Fresh targeted thermo3/thermo5 XSim both pass 64 words / 2,048 complex output samples with zero mismatch (940 ns / 970 ns respectively).  Required P0 runs 7/7 and the five IP-smoke tests complete without errors.
- Vivado 2024.1 then reproduced two optional realtime-helper failures while opening vendor `unimacro_vhdl.tcl` and `unimacro_verilog.tcl`; both files exist and are SHA-256 readable.  Updated the OOC Tcl to unset `BUILTIN_SYNTH` before `synth_design`, disabling only the helper pre-spawn path while retaining normal synth/place/route/STA.  A new thermo3 routed OOC is in progress; no new WNS/WHS is claimed until its `summary.csv` exists.
- The rerun completed routed implementation with 0 errors and 0 critical warnings but remains `FAIL_SETUP`: WNS `-1.392 ns`, WHS `-0.019 ns`.  The input elastic buffer is preserved in the netlist, but the worst setup path is still its packed-data register to a memory-DPD DSP input (`5.656 ns`, `5.578 ns` routing, fanout 173).  This is a `+0.132 ns` setup improvement over the preceding `-1.524 ns`, not closure.  Vivado reports that timing-driven physical synthesis was skipped in the current `place_design -directive Quick` flow; a full timing-driven implementation is required for a fair comparison to the earlier single-clock passing OOC.
- Added explicit `quick|full` implementation selection to the OOC scripts.  The `full` mode retains the same RTL and clock targets but runs `opt_design -> place_design -> phys_opt_design -> route_design`.  A direct environment-variable workaround did not reliably suppress Vivado's internal helper; the OOC Tcl now restores the vendor realtime database and explicitly sets `enableParallelHelperSpawn=false`.  The resulting full thermo3 run passes the previous helper-startup point and is in synthesis; no full-flow WNS/WHS is available yet.

## 2026-09-20 - OOC rerun helper failure

- The first routed-OOC retry after adding the accumulation stage did not reach HDL elaboration or STA: Vivado 2024.1 failed during `synth_design` because its realtime helper reported `retarget_vhdl.tcl` unreadable.  The referenced vendor file exists at the reported path; this is an intermittent tool/helper failure rather than RTL, DRC, or timing evidence.
- Retried the identical isolated thermo3 OOC in a new Vivado process.  The prior valid routed result remains WNS `-0.397 ns`, WHS `+0.001 ns`; no substitute timing conclusion is made from the failed retry.
- A second fresh process repeated a missing helper-Tcl error; a third passed helper startup and RTL component statistics but terminated with `EXCEPTION_BREAKPOINT` before placement.  Vendor Tcl files were independently verified present and hash-readable, and no stale Vivado process or memory exhaustion was found.  Further timing closure is blocked on a stable Vivado execution, not a reproducible RTL failure.

## 2026-09-20 - Pipeline second-interpolator accumulation

- The routed thermo3 OOC after removing the DSP clock-enable fanout completed with WNS `-0.397 ns` and WHS `+0.001 ns`.  Setup is improved by `+1.598 ns` over the preceding run and hold is now closed, but the design remains `FAIL_SETUP`.
- The worst path is now arithmetic-only: second-x2-interpolator DSP product register through four-term ACC_W addition and signed round/saturate to an output register (`4.918 ns`, 12 logic levels).  The former valid/CE route is no longer the limiting path.
- Added a third elastic stage between accumulation and round/saturate.  Its accumulator uses the exact legacy ACC_W procedural sum; valid remains word-atomic and datapath writes stay unconditional for invalid slots.  Thus the change adds one fixed core cycle only.
- Thermo3/thermo5 bit-true XSim pass after the change (64 words / 2,048 output complex samples).  Project P0 completes 7/7 PASS and IP smoke completes 5/5 PASS.  A new complete thermo3 routed OOC is running at the unchanged 218.75 MHz target.

## 2026-09-20 - Remove second-interpolator valid clock-enable fanout

- The third full thermo3 routed OOC completed at WNS `-1.995 ns`, WHS `-0.019 ns`, with 0 errors and 0 critical warnings.  It improved setup by `+0.219 ns` over the frame-gain-pipelined run but remains unclosed.
- Root cause moved to the second x2 interpolator: elastic occupancy `full_reg` drove the stage-1 multiplier DSP `CEA2` enable through a fanout-672 control net (`6.219 ns` route in a `6.386 ns` path).  It is a control-distribution path, not a multiplier arithmetic limit.
- Changed the two elastic interpolator stages to write payload datapath registers whenever their slot advances.  Invalid payload values are explicitly don't-care and remain blocked by the separately pipelined word-valid bit; history still changes only for an accepted valid input word.  This preserves coefficient, fixed-point, ordering, state, and latency contracts.
- Targeted thermo3 and thermo5 bit-true XSim pass (64 words / 2,048 output complex samples).  Project P0 completes 7/7 PASS and IP smoke completes all five tests PASS.  A new thermo3 routed OOC is running; no timing-pass claim is made before its final WNS/WHS are available.

## 2026-09-20 - Localize runtime-DPD valid control for frontend timing closure

- Replaced the thermo TID's single enable with eight registered lane-bank enables per TID plane.  A single accepted packed word is first captured in a fixed one-core-cycle input register; each bank then updates only its local four-lane state slice.  This preserves the temporal state transition, quantization, raw-bit ordering, and only adds fixed latency.
- Changed the post-DPD elastic slice so a valid DPD word controls only its one-bit occupancy state; when the slice is writable it captures the wide payload unconditionally.  This removes the `in_valid` clock-enable fanout to 512 payload registers without changing valid/ready semantics.
- Targeted thermo3/thermo5 MATLAB-to-XSim vectors pass (64 words / 2,048 output complex samples, zero raw mismatch).  The required P0 regression is 7/7 PASS and the DSM IP smoke suite is PASS.
- A fresh full ZU15EG thermo3 routed OOC after the lane-bank change completed with WNS `-3.052 ns`, WHS `-0.019 ns`, 0 errors, and 0 critical warnings.  This is an improvement from `-7.183 ns`; its new limiting net is the DPD output-valid to the elastic payload CE (fanout 513, 7.439 ns route), confirming the remaining control-fanout root cause.
- The follow-up implementation with the elastic-payload CE removal is currently running.  No 218.75 MHz timing-pass or GTH/board claim is made until that routed STA completes.

## 2026-09-20 - Move thermo3 frontend bottleneck from control to frame-gain datapath

- The routed thermo3 OOC with the elastic-payload CE removal completed at WNS `-2.214 ns`, WHS `-0.019 ns`.  This is a further `+0.838 ns` setup improvement.  The DPD-valid fanout is no longer the worst path.
- The new worst path is `dsm_frame_gain_vector`: Q2.14 gain register to output vector register through one DSP48E2 multiply, signed round/saturate logic, and 13 logic levels (`6.768 ns`, including `4.359 ns` route).  This is an arithmetic-pipeline issue, not a CDC or FIFO failure.
- Split gain multiply and round/saturate into separate elastic stages.  The change adds one fixed core-clock latency without changing Q2.14 arithmetic, frame-start gain selection, sample ordering, or backpressure behavior.  Thermo5 bit-true XSim, P0 7/7, and IP smoke all pass after the change.
- A third full ZU15EG thermo3 routed OOC is running to measure this datapath-pipeline change.  Timing remains unclosed until it produces a positive setup and hold result.

## 2026-09-19 - Close ZU15EG CDC gearbox routed STA

- Replaced the optional 14:8 CDC gearbox's dynamic residual part-select/mux network with the equivalent fixed seven-state sequence (`0, 6, 12, 4, 10, 2, 8` residual samples).  This preserves 14-complex AXI beats to 8-complex core words, lane-0-first ordering, frame/gain rules, and the exact 1.75 GS/s average rate while producing a regular synthesis network.
- The generic Gray FIFO and FPGA XPM FIFO asynchronous XSim tests both passed after the change: 112 contiguous complex samples, 14 core words, zero order/frame/gain mismatches, no bubbles, no underflow, and no protocol error.
- Routed the complete XPM CDC wrapper on `xczu15eg-ffvb1156-2-i` with 125 MHz and 218.75 MHz asynchronous clock groups.  The result passes: WNS `+1.807 ns`, WHS `+0.042 ns`, TNS/THS zero, 896 LUT, 749 FF, 6.5 BRAM tiles, and 0 DSP.  This supersedes the earlier tool-crash-only CDC status; it is fabric/CDC PPA evidence, not a thermo5 frontend or GTH target signoff.
- Re-ran required project regressions: P0 XSim 7/7 PASS and IP smoke (top, AXI, active reset, BP AXI, DPD v1.1) PASS.  The required baseline DSM OOC run on `xc7z020clg400-1` found 12/14 PASS; `p0_ooc_mb_ef2` fails 100 MHz setup by `-0.093 ns`, and `p0_ooc_mb_mash22` by `-0.688 ns`.  These two independent base-IP timing risks are recorded for follow-up and are not attributed to the CDC wrapper.
- Remaining limitation: no four-GTH target STA, board loopback/BERT, or physical PA evidence exists.  The next implementation action is the distinct DPD-free thermo5 frontend routed OOC, then the main-path PPA comparison.

## 2026-09-19 - Add FPGA XPM CDC implementation and reproduce tool failure

- Added an FPGA-only `xpm_fifo_async` implementation for the optional `125 MHz / 14-complex AXI-S -> 218.75 MHz / 8-complex` ingress, while retaining the existing Gray-pointer FIFO as the generic RTL reference.  XPM uses a common reset, so source traffic begins only after both clock domains leave reset and the FIFO prefill contract is satisfied.
- Added an XPM-specific asynchronous-clock XSim and updated the existing CDC test to prefill before enabling the recursive core.  Both generic and XPM tests pass 112 contiguous complex samples through the 14:8 gearbox with no order, frame/gain, bubble, underflow, or protocol mismatch.
- Repeated the ZU15EG CDC OOC with XPM block memory and the same `AreaOptimized_high` directive as the known-good thermo5 core.  RTL parsing and `synth_design` completed, but Vivado 2024.1 crashed with `EXCEPTION_ACCESS_VIOLATION` while loading part/timing information before checkpoint, utilization, placement, or STA.  No CDC WNS/WHS/resource result is claimed.
- Added isolated routed XPM probes to distinguish the FIFO primitive from the full wrapper.  Both pass on `xczu15eg-ffvb1156-2-i`: 32-bit FIFO WNS/WHS `+3.250/+0.041 ns`, 0.5 BRAM tile; production-width 465-bit FIFO WNS/WHS `+2.907/+0.039 ns`.  This is valid FIFO PPA evidence, but not full CDC-wrapper timing.
- Revised the FPGA XPM branch to use the AXI/system reset as its single FIFO reset; `core_aresetn` separately resets the gearbox/consumer, and integration must assert both resets together.  The XPM CDC test remains bit-true.
- Full CDC OOC remains blocked by intermittent Vivado realtime-helper failures (`rtSynthCleanup.tcl`/`unimacro_vhdl.tcl` reported absent despite existing on disk) or `EXCEPTION_ACCESS_VIOLATION`.  Checks: CDC generic XSim PASS; CDC XPM XSim PASS; project P0 XSim 7/7 PASS; DSM IP smoke (top, AXI, active reset, BP AXI, DPD v1.1) PASS.  Next action is to rerun full CDC OOC in a stable Vivado process or repaired installation before recording full PPA.

## 2026-09-19 - Make thermo5 primary path DPD-free

- Set `tid32_thermo5_frontend_tx` to `BYPASS_DPD=1` by default.  The selected generate branch directly joins the two x2 interpolators, so no memory-DPD module is instantiated or synthesized; coefficient ports remain only as a stable compatibility boundary.
- Updated the MATLAB oracle and XSim compilation list to exclude the identity-DPD stage and all DPD RTL.  The DPD-free frontend XSim passed 64 ingress words, 2,048 final complex samples, and all four raw planes with zero mismatch.
- Two fresh ZU15EG OOC attempts failed before HDL elaboration in the Vivado realtime helper (`missing realtime Tcl`, then `rt-undefined`).  No new WNS/WHS or resource result is claimed; the older identity-DPD OOC remains historical evidence only.
- Next action: repair or isolate the Vivado helper environment, rerun routed DPD-free OOC, then compare thermo3/thermo5 and interpolation choices for PPA.

## 2026-09-19 - Retire unclosed temporal BP/SMASH experiments

- Removed the CRFB-SMASH temporal8/temporal64 prototype and the TID32 MASH1-1 experiment, including their dedicated MATLAB models, vectors, XSim testbenches, and OOC scripts.  They had useful research evidence but did not constitute a deployable 64-lane streaming implementation.
- Retained scalar BP/EFDSM/MASH IP, the P0 regression set, and the thermo5 frontend.  The behavioural screening script no longer advertises the removed CRFB candidate.
- Rationale: keep the repository focused on the bit-true, routed thermo5 digital frontend and prevent unclosed experimental temporal chains from being mistaken for a 218.75-MHz implementation.
- Checks after removal: MATLAB P0 passed all seven designs at 65,536 samples with zero mismatch; XSim P0 passed 7/7; IP smoke passed top, AXI, active-reset, BP-AXI, and DPD-v1.1.
- Remaining limitation: this cleanup does not create four physical GTH or PA paths; serializer/PA evidence remains simulation-only until board resources exist.

## 2026-09-19 - Four-path raw serializer loopback contract

- Added a simulation-only four-path raw-64 serializer/receiver model and a full thermo5 frontend loopback test.  Each path serializes `TXDATA[0]` first at a 64x serial clock, and all paths share reset and word cadence.
- Corrected the initial model so the launch edge emits bit 0.  The prior version consumed 65 serial edges per word and reinterpreted a level-valid word as repeated requests; the toggle-based launch contract now consumes each user handshake exactly once.
- The full frontend serializer loopback passed: 64 ingress words recovered on all four paths, 4,096 serial bits per path, zero word mismatches.  This is functional digital evidence only; it is not a GT analog, channel, PA, or board-loopback result.
- Added `fpga/zu15eg/THERMO5_FOUR_PA_SERIALIZER_CONTRACT.md`.  The current public board mapping remains dual-SFP only, so four physical GT/PA pin assignments are deliberately left pending actual board resources.

## 2026-09-18 - Five-level streaming frontend RTL and routed OOC

- Added the Q2.14 `dsm_frame_gain_vector` streaming contract and the complete `8-lane -> x2 polyphase -> identity memory-DPD -> x2 polyphase -> thermo5` frontend wrapper.  Frame gain is accepted with its frame-start word, is applied to that word, and remains active until the next accepted frame start; reset initializes unity gain.  The deployed memory-DPD coefficients remain identity because the held-out qualification gate remains rejected.
- Added a MATLAB vector generator, a four-plane XSim testbench, and a ZU15EG OOC flow for the wrapper.  The new frontend XSim passed 64 ingress words / 2,048 final complex samples with zero mismatches on all four raw planes, including three frame-gain changes.
- Routed `xczu15eg-ffvb1156-2-i` OOC at 218.75 MHz passed: WNS `+0.178 ns`, WHS `+0.027 ns`, TNS/THS zero, 0 critical warnings, and 0 errors.  Post-route utilization is 70,233 LUT, 88,839 FF, 2,064 DSP48E2, and 0 BRAM.  The OOC timing report warns that `HD.CLK_SRC` is unset and some OOC boundary ports have no `HD.PARTPIN_LOCS`; this is a fabric result, not a board/GTH clock-skew or serializer signoff.
- Re-ran the required checks: MATLAB P0 (seven designs, 65,536 samples each, zero mismatch), project XSim P0 (7/7 pass), and IP smoke (top, AXI, active-reset, BP-AXI, and DPD-v1.1 pass).

## 2026-09-18 - Strict five-level 250-MHz fair-RMS gate

- Upgraded `entry_tid32_thermo5_fullchain_250_mild_three_seed.m` from an insufficient 2/2/3-symbol smoke to isolated 12/10/12-symbol fit/validation/held-out frames.  The fixed fair-RMS drive remains `0.095`; its worst measured PAPR over the nine fixed frames is `3.6673`, so it remains below the explicit 0.35 peak contract.
- The full two-x2-interpolator, four-branch behavioural DPA/BPF/DDC chain has zero raw-word mismatches for all three seed sets, but only the first set passes: `3.2241%` EVM / `29.8318 dB` SNDR.  The second and third are `4.5765%` / `26.7894 dB` and `4.5525%` / `26.8350 dB`.  Therefore 250 MHz is not qualified under a constant-RMS drive policy.
- Added a separate peak-normalized 12/10/12-symbol entrypoint.  It is an explicitly different, unclipped per-frame drive policy and will be reported separately from fair-RMS; it is not a replacement for the failed constant-average-power gate.

## 2026-09-18 - Peak-normalized five-level 250-MHz identity baseline

- The new full-chain peak-normalized gate uses the same mild behavioural DPA/BPF/DDC profile, two x2 interpolators, four code planes, BPF/DDC receiver, independent 12/10/12-symbol frames, and three seed sets as the strict fair-RMS run.  It scales each input frame without clipping to the fixed 0.35 peak contract; consequently the average drive is PAPR dependent and this result is intentionally not comparable as a constant-power result.
- All three identity cases pass with zero raw-word mismatches: `2.8221%` / `30.9884 dB`, `3.0846%` / `30.2161 dB`, and `3.1831%` / `29.9432 dB` (EVM / SNDR).  This is the first accepted 250-MHz **parameterized behavioural** point for the complete digital/DPA/BPF/DDC model, not a PA measurement, GTH target result, physical four-serializer result, or board result.
- Added the matching four-tap Q2.14 memory-DPD three-seed qualification entrypoint.  Its validation and held-out results must both improve before any coefficient replaces the identity RTL deployment.

## 2026-09-18 - Peak-normalized 250-MHz memory-DPD gate

- Ran the four-tap Q2.14 1/3/5 memory-polynomial indirect-learning candidate against the accepted peak-normalized identity baseline, using the identical mild four-branch DPA/BPF/DDC profile and isolated 12/10/12-symbol seed sets.  All six identity/candidate endpoints retained zero raw-word mismatches.
- The candidate is not deployable: seed 101 regressed from `2.8221%` / `30.9884 dB` to `2.9352%` / `30.6472 dB`; seed 307 regressed from `3.0846%` / `30.2161 dB` to `3.1281%` / `30.0945 dB`; only seed 503 improved marginally from `3.1830%` / `29.9432 dB` to `3.1796%` / `29.9525 dB`.  The first two validation gates also regressed, so `HeldOutDeploymentAccepted=0` and the Q2.14 RTL coefficients remain identity.
- This is a generalization decision, not a statement that DPD cannot help another PA profile.  Further DPD work must follow a demonstrated frontend/drive improvement and retain the same isolated train/validation/held-out gate.
- Re-ran `scripts/run_matlab_p0_bittrue_check.cmd`: LPDSM, LPDSM2, EFDSM, EFDSM2, MASH11, MASH111, and MASH22 all passed 65,536 samples with zero mismatch.

## 2026-09-17 - Five-level full-frontend 250-MHz isolation

- Parameterized `run_tid32_thermo3_frontend_pa_dpd.m` for an explicitly selected three- or five-level thermometric TID while retaining its default three-level behavior.  The five-level wrapper reuses the same two x2 interpolators, Q2.14 memory-DPD interface, DPA/BPF, DDC, OFDM receiver, and acceptance rules; it does not fork a second, drifting behavioral chain.
- Added five-level full-chain/profile entrypoints.  Four-plane raw-word sanity at 250 MHz passed with zero mismatches; ideal RF/DDC NMSE was `1.0981e-4`.
- The complete 250-MHz frontend does not yet qualify: even ideal four-path PA/BPF returned `5.4454%` EVM / `25.2794 dB` SNDR.  Nominal DPA/BPF identity returned `3.7758%` / `28.4598 dB`; four-tap memory-polynomial DPD returned `3.8513%` / `28.2878 dB` and was rejected by validation and held-out gates.  The synthetic mild profile failed all three isolated seeds, worst case `4.1122%` / `27.7185 dB`.
- The evidence isolates the current limit to the two-stage frontend/TID working point before DPA compensation.  Next work is polyphase image-rejection and drive/threshold co-optimization, followed by the same three-seed DPA/BPF/DDC gate.  No 250-MHz full-system, GTH, PA, or board claim is made.
- A six-tap causal Lagrange x2 exploration improved ideal-PA EVM from `5.4454%` to `5.0474%` but did not meet the gate.  A 31-tap windowed-sinc exploratory mode produced `5.7814%`; its group delay is not yet represented by the OFDM crop/equalizer contract.  It is MATLAB-only and deliberately not promoted to RTL.  The default four-tap MATLAB/RTL contract is unchanged.

## 2026-09-17 - Five-level thermometric RTL milestone

- Added the conservative four-branch `tid32_thermo5_fs4_multipa_tx` RTL, its MATLAB fixed-point vector generator, bit-true XSim testbench, and a ZU15EG 218.75-MHz OOC flow.  The four branch thresholds are `{+3, +1, -1, -3} * STEP`, producing four aligned raw code planes for a five-level thermometric switching-PA architecture.
- Corrected only the testbench memory loading topology after `$readmemh` failed to load a selected row of an unpacked two-dimensional memory reliably.  The testbench now uses four one-dimensional memories; RTL arithmetic, state update order, quantization, and vector contents are unchanged.
- Checks: five-level MATLAB-to-XSim PASS for 128 continuous words / 4,096 complex samples with zero mismatches on all four raw streams.  Routed ZU15EG OOC at 218.75 MHz PASS: WNS `+2.894 ns`, WHS `+0.030 ns`, estimated Fmax `596.15 MHz`, 22,699 LUT, 21,464 FF, 0 BRAM, 0 DSP.  Required P0 regression PASS: 7/7 designs, 65,536 samples each, zero errors.  Required IP smoke completed and passed its top, AXI, active-reset, BP-AXI, and DPD-v1.1 tests.
- Limitation: the result verifies only the four-code-plane fabric.  It is not a four-GTH target STA, physical four-PA implementation, board loopback/BERT result, full DPA/BPF/DDC qualification, or a 250-MHz system claim.

## 2026-09-17 - Five-level 250-MHz digital receiver gate

- Added `entry_tid32_thermo5_250mhz_three_seed_rawddc.m` to make the five-level raw-Fs/4 acceptance reproducible.  It uses `STEP=7168`, three isolated seeds (`101/307/503`), eight OFDM symbols per seed, fair-RMS drive `0.11`, the physical raw Fs/4 DDC receiver, and a 0.35 peak-drive ceiling.
- The initial fair-RMS `0.13` trial correctly stopped at the input peak assertion: the 250-MHz OFDM waveform exceeded the configured 0.35 peak drive.  This is an explicit back-off constraint, not a timing or bit-order failure.
- At RMS `0.11`, actual occupied bandwidth `249.51171875 MHz` / OSR `28.055`, all three seeds passed with zero raw-stream mismatches.  Worst case was `3.2249%` EVM and `29.8298 dB` SNDR; maximum input peak was `0.3220`.
- This is a digital raw-TID/Fs/4/DDC receiver gate.  The current result excludes both x2 interpolators, the memory-DPD deployment path, behavioral DPA/BPF, four-GTH target STA, and board verification; it must not be presented as a full 250-MHz transmitter signoff.

## 2026-09-17 - ASIC synthesis preflight

- Added the reviewed `asic-dc-preflight` Rocky bridge task and ran it through the audited Windows-to-Rocky bridge.  Rocky 8.10 resolves `dc_shell` at `/opt/Synopsys/syn/V-2023.12-SP1/bin/dc_shell`.
- The preflight stopped before synthesis because `DSM_ASIC_STDCELL_DB` is unset.  No standard-cell `.db`, mapped netlist, PPA number, or ASIC timing claim was generated.  A permitted nominal logic-cell `.db` is required before probing the library and running the existing pre-layout DC flow.

## 2026-09-17 - Readable DPD deltas and five-level TID feasibility screen

- Updated `plot_tid32_thermo3_dpd_four_way_delta.m` to give every non-identity DPD its own `DeltaPSD` panel (negative is lower BPF-side emission).  It makes explicit that the four-tap candidate is best only on one held-out EVM/SNDR point, not on ACLR; no visual inference of deployment quality is made.
- Added a behavioral four-branch five-level thermometric TID oracle and an offset-step screen.  Every screened point had zero temporal32/scalar raw mismatch.  The original screen used an I/Q shortcut that bypassed the raw Fs/4 sequence and produced a false low-bandwidth failure.  After replacing it with direct 14-GS/s Fs/4 DDC, fixed-RMS/seed-101 smoke passes at 17.09 MHz: thermo3 `3.0637%` / `30.275 dB`, and thermo5/step-6144 `3.0613%` / `30.282 dB`; the corresponding 99.12-MHz values are `1.4275%` / `36.909 dB` and `1.2639%` / `37.966 dB`.  These are single-seed behavioral screens only; no five-level RTL, serializer, or wideband deployment claim is made.
- Re-ran the existing two-stage MASH TID XSim: PASS for 128 words / 4,096 samples on both code planes.  Its previously recorded routed OOC remains timing-clean, but the independent OFDM qualification remains failed; more MASH stages are frozen pending a corrected transfer equation.
- Added input RMS/peak reporting, fixed-RMS mode, and selectable raw-Fs/4 DDC receiver mode to the OFDM screen.  The current sweep defaults to the raw DDC path; the I/Q shortcut is retained only to reproduce legacy data.
- In the same raw-DDC, fixed-RMS, seed-101, four-symbol smoke, thermo5/step-6144 also passes 157.23/198.24/239.26/259.77/276.86 MHz occupied bandwidth (OSR `44.52/35.31/29.26/26.95/25.28`).  The 276.86-MHz edge point is `3.4209%` EVM and `29.3171 dB` SNDR.  This is a single-seed behavioral feasibility boundary, not a DPA/BPF/full-frontend or RTL/FPGA qualification.

## 2026-09-17 - Four-way thermo3 DPD stress comparison

- Added `plot_tid32_thermo3_dpd_four_way_stress.m` plus a non-interactive entrypoint.  The comparison holds the exact thermo3 frontend, two switching-PA paths, BPF/DDC, 17.09-MHz OFDM frame, seeds, and synthetic memory-stress profile constant while changing only the DPD: identity, 1/3/5 memoryless polynomial, 16-bin LUT, or four-tap 1/3/5 memory polynomial.
- Held-out results were identity `2.0065% / 33.9512 dB`, memoryless `1.9927% / 34.0111 dB`, LUT `21.8888% / 13.1956 dB`, and four-tap memory polynomial `1.9664% / 34.1266 dB` (EVM / SNDR).  The LUT candidate fails 256-QAM.  All four raw-word checks were zero mismatch.
- None of the candidates met the existing validation/held-out deployment gate, so the vector16 RTL coefficient table remains identity.  The comparison is behavioral; LUT and memoryless candidates are not current vector16 RTL integrations.
- Exported PNG, PDF, metrics CSV, PSD CSV, and profile CSV under `matlab/out/tid32_thermo3_dpd_four_way_stress/`.  Checks: MATLAB P0 bit-true PASS (7/7 designs, 65,536 samples each, zero mismatch); no RTL changed.

## 2026-09-17 - Full-seed qualification and DPD spectrum export

- Added: `matlab/tx_bandpass_if/plot_tid32_thermo3_dpd_spectra.m`; updated the endpoint result to export diagnostic identity/candidate waveforms and made the MATLAB DPD model configurable for one to four active taps.
- Full 12/10/12-symbol, three-seed identity qualification passed for all three synthetic profiles at 17.08984375 and 19.6533203125 MHz.  Worst qualified case was mild/19.6533203125 MHz: 3.4734% EVM and 29.1849 dB SNDR.
- Exported nominal 17.09-MHz ideal/identity/candidate spectra plus EVM, SNDR and model-only ACLR CSV/PDF/PNG.  The candidate is diagnostic only: held-out EVM/SNDR regress versus identity, so deployment remains rejected.
- Checks: `scripts/run_matlab_p0_bittrue_check.cmd` PASS (7/7 designs, 65,536 samples each, 0 mismatch).

## 2026-09-17 - Corrected severe-profile interpretation

- Corrected: `docs/exec-plans/active/execution-frontier.md`.
- The synthetic severe profile uses `Q=60`, which is a wider (not narrower) second-order BPF than nominal `Q=100` and mild `Q=140`.  Its preliminary 99.9755859375-MHz pass is therefore retained only as a coupled-model result; no single-parameter mechanism or physical-PA inference is claimed.

## 2026-09-17 - Parameterized profile/bandwidth screen

- Added: `matlab/tx_bandpass_if/run_tid32_thermo3_profile_bandwidth_sweep.m`.
- Added a reproducible synthetic mild/nominal/severe switching-DPA/BPF profile sweep around the unchanged full digital frontend.  OSR is explicitly evaluated at the 7-GS/s complex DDC interface, consistent with the baseline.
- Identity screen (4/4/4 OFDM symbols, one isolated seed triplet) passed through 19.6533203125 MHz for mild and nominal profiles and through 99.9755859375 MHz for the synthetic severe profile.  The severe result is attributed to its narrow behavioural BPF and is not a physical-PA claim.
- Memory-DPD candidate screen (2/2/2 symbols, same isolated seed triplet) accepted no candidate on held-out data; the RTL deployment table remains identity.
- Checks: `scripts/run_matlab_p0_bittrue_check.cmd` PASS (7/7 designs, 65,536 samples each, 0 mismatch); profile sweep raw-word checks were 0 mismatch.  No RTL changed, so XSim, OOC, and GTH STA were not rerun.

## 2026-09-17 - Digital/FPGA simulation scope

- Changed: `docs/exec-plans/active/execution-frontier.md`.
- Confirmed that this project is scoped to digital IC/FPGA implementation and parameterized PA/BPF/DDC simulation.  Physical PA characterization, coupler feedback capture, and measured-RF signoff are explicitly out of scope.
- Replaced the feedback-capture dependency with reproducible mild/nominal/severe behavioral-DPA profiles, isolated train/validation/held-out OFDM datasets, robust memory-DPD acceptance gates, and a complete 20-to-200 MHz simulated bandwidth sweep.
- No RTL, fixed-point behavior, simulation result, or hardware evidence changed.  No regression was required for this documentation-only scope decision.

## 2026-09-17 - Execution-frontier consolidation

- Changed: `docs/exec-plans/active/execution-frontier.md`, `docs/exec-plans/completed/20260917-152449-completed-history.md`.
- Moved completed implementation and verification milestones out of the active execution frontier.  The active document now records only the current architecture, signed evidence, acceptance gates, active risks, and dependency-ordered next actions.
- No RTL, fixed-point behavior, simulation vector, synthesis result, or board state changed.  `docs/exec-plans/completed/20260917-152449-completed-history.md` preserves the completed-history summary.
- Checks: `git diff --check` PASS.

## 2026-09-17 - Parameterized switching-DPA model and held-out DPD decision

- Changed: `matlab/tx_bandpass_if/run_tid32_thermo3_frontend_pa_dpd.m`, `docs/exec-plans/active/execution-frontier.md`.
- Replaced the gain-mismatch/linear-FIR PA surrogate with `behavioral_switching_dpa_v1`: per-branch pulse-density AM-AM thermal memory, polarity asymmetry, finite output FIR memory, analytic-signal AM-PM, and a causal second-order RLC-equivalent BPF (`Q=100`, `0.6 dB` insertion loss).  Every profile parameter is exported as `tid32_thermo3_frontend_pa_profile.csv`; the profile is configurable, not a measured PA calibration.
- Corrected the Fs/4 receiver to search both 14-to-7-GS/s timing phases rather than hard-code a phase.  The raw-word sanity gate remains 0 mismatches; the ideal BPF/DDC numerical gate is `1.8799e-6` NMSE at phase 0.
- Ran 12/10/12-symbol fit/validation/held-out 256-QAM OFDM DPD experiment.  The Q2.14 4-tap 1/3/5-order candidate improved validation from `2.5254 %` / `31.9535 dB` to `2.5122 %` / `31.9990 dB`, but regressed held-out test from `2.3917 %` / `32.4257 dB` to `2.3980 %` / `32.4032 dB`.  Deployment is rejected and the exported deployment table remains identity; the candidate table is retained for diagnosis.
- The identity DPA endpoint remains 256-QAM-decodable at 17.08984375 MHz occupied bandwidth / OSR 409.6.  Its model-only PA-side ACLR is `-24.0769 dBc` and causal-BPF-side ACLR is `-30.6297 dBc`; neither is physical-RF signoff.
- Checks: `scripts/run_matlab_p0_bittrue_check.cmd` PASS (7/7 designs, 65,536 samples each, 0 mismatch).  No RTL changed, so no XSim, Vivado OOC, or GTH timing result was rerun.

## 2026-09-16 - TID32 frontend RF/DDC gate and memory-DPD hold

- Changed: `matlab/tx_bandpass_if/run_tid32_thermo3_frontend_pa_dpd.m`, `docs/exec-plans/active/execution-frontier.md`.
- Added a raw-word receiver gate. The two thermometric PA words decode to the independent scalar thermo3 reference with 0 mismatches after the fixed 1,056-sample latency. Ideal equal-weight PA combining, ideal BPF, Fs/4 DDC, LPF and the required 14-to-7-GS/s odd-phase selection reproduce that decoded reference with normalized MSE `4.6754e-7`; this finite numerical value is from floating-point FFT filters, not a bit-order error.
- Corrected the end-to-end receiver's DDC decimation order and FFT/CP parameterization. The two causal x2 interpolators introduce a deterministic per-subcarrier response, so a separately generated validation OFDM frame now estimates one pilot channel coefficient per active subcarrier. At 17.08984375 MHz occupied bandwidth (OSR 409.6), ideal equal PA paths and no DPD give held-out EVM `2.1503 %` and SNDR `33.3501 dB`; the deliberately stricter single-complex-gain diagnostic is `4.3397 %` / `27.2507 dB`.
- Exercised Q2.14, four-tap, 1/3/5-order indirect-learning memory DPD on the current gain-mismatch/linear-memory PA model. The validation candidate marginally reduced rate-MSE (`0.99008` to `0.98747`) but failed the held-out OFDM test (`8.3732 %` EVM / `21.5422 dB`) versus identity (`1.1380 %` / `38.8773 dB`). The script now writes identity as the deployment coefficient table and preserves the rejected candidate separately; no memory-DPD coefficient is authorized for RTL programming.
- Checks: frontend RF/DDC raw-word gate PASS; ideal endpoint 256-QAM pilot-EQ gate PASS; nonideal-model DPD candidate held-out gate FAIL/rejected; `scripts/run_matlab_p0_bittrue_check.cmd` PASS (7/7 designs, 65,536 samples each, 0 mismatch).
- Limitation: the present PA branches are gain-mismatched linear FIRs, not a calibrated nonlinear DPA. Their ideal brick-wall BPF drives filtered ACLR to a numerical floor, so neither the reported filtered ACLR nor the rejected DPD candidate is RF-signoff evidence. A calibrated nonlinear PA/feedback model or measured feedback capture is required before another DPD-training attempt.

## 2026-09-15 — TID32 OFDM-domain qualification correction

- Changed: `matlab/tx_bandpass_if/tid_pipelined_first_order_step.m`, `matlab/tx_bandpass_if/run_256qam_tid32_ofdm_demod.m`, `docs/exec-plans/active/execution-frontier.md`.
- Corrected TID32 EFM signed-input handling to 16-bit offset binary and restored adjacent-MSB XOR at the output.  The initial time-domain pointwise OFDM score is retained only as historical debug data: it is not a QAM demodulation EVM.
- Added an OFDM receiver qualification path with startup/tail guards, CP removal, FFT and active-carrier EVM.  At 14 GS/s and Fs/4 = 3.5 GHz, occupied BW 17.08984375 MHz (OSR 409.6), scalar EFM is 3.3545 % / 29.487 dB and TID32 is 3.3658 % / 29.458 dB (EVM / SNDR); the TID32 de-interleaved stream has zero mismatches to scalar after its fixed 1,056-sample latency.
- Checks: `run_tid_pipelined_scalar_contract` PASS (8,192 samples, 0 mismatch); TID32 16-symbol OFDM demodulation PASS for EVM/SNDR.  RTL XSim, rerun OOC and GTH payload integration remain pending.

## 2026-09-15 — TID32 RTL word-level contract

- Added: `matlab/tx_bandpass_if/gen_tid32_bittrue_vectors.m`, `dv/verif/block/bp_dsm/tb/tb_tid32_cartesian_fs4_gt_tx_bittrue.sv`, `dv/verif/scripts/run_xsim_tid32_cartesian_fs4_gt_tx.ps1`.
- Added the payload-target board top and build Tcl.  SFP0 receives the actual TID32 raw word; SFP1 retains a distinct known word.  Its local source is explicitly a board smoke pattern, not a substitution for the future 256-QAM sample feeder.
- Checks: `run_xsim_tid32_cartesian_fs4_gt_tx.ps1` PASS — 128 words / 4,096 samples, MATLAB-to-RTL 64-bit GT word 0 mismatch.

## 2026-09-15 — TID32 routed OOC closure

- Check: `syn/run_ooc_tid32_cartesian_fs4_gt_tx.ps1` PASS on `xczu15eg-ffvb1156-2-i` at 218.75 MHz: WNS +3.045 ns, WHS +0.034 ns, TNS/THS 0, estimated Fmax 655.12 MHz; implementation completed with 0 critical warnings and 0 errors.
- Limitation: This is an OOC fabric result.  It does not replace the pending payload-plus-GTH target STA or physical SFP loopback.

## 2026-09-16 — TID32 20-MHz-class qualification boundary

- Check: The OFDM-domain TID32 screen at the next 4096-point grid point, 20.5078125 MHz occupied BW / OSR 341.33, returned EVM 3.8036 % and SNDR 28.396 dB.  This fails the fixed 256-QAM gate.
- Decision: Retain 17.08984375 MHz / OSR 409.6 as the only currently verified 256-QAM operating point for the single-bit first-order TID32.  Do not characterize it as a 20-MHz-qualified transmitter.

## 2026-09-16 — GTH timing target decoupled from ILA

- The ILA-bearing payload build stalled before main synthesis because its ILA OOC child terminated without an end marker; GT Wizard synthesis did complete.  No GTH payload STA result was produced.
- Added `USE_ILA` to the payload top and a no-ILA payload STA Tcl.  This preserves the ILA build for board bring-up while preventing a debug-core failure from blocking TID32+GTH timing signoff.

## 2026-09-16 — TID32 dual-SFP GTH payload closure

- Check: The no-ILA target routed on `xczu15eg-ffvb1156-2-i` with the real TID32 SFP0 payload and independent SFP1 known word.  Post-route detailed STA: WNS +0.480 ns, WHS +0.014 ns, TNS/THS 0.  Bitstream generation completed with 0 warnings, 0 critical warnings and 0 errors.
- Artifact: `D:/TraeTemp/tid32_cartesian_gt14_dual_sfp_sta_20260916/tid32_cartesian_gt14_dual_sfp_sta.bit`.
- Limitation: The local board source is deterministic payload smoke data.  Hardware loopback/BERT and a verified board 256-QAM sample feeder remain required.

## 2026-09-16 — Regression after TID32/GTH integration

- Checks: `dv/verif/scripts/run_xsim_p0_all.ps1` PASS — 7/7 configurations, 65,536 samples each, Failed=0. `dv/verif/scripts/run_xsim_ip_smoke.ps1` PASS, including BP AXI route and DPD v1.1 smoke.

## 2026-09-15 20:55 - Seven DSM scalar reference/temporal64 contracts

- Changed files: `matlab/tx_bandpass_if/dsm_scalar_transition.m`, `matlab/tx_bandpass_if/run_all7_scalar_reference_equivalence.m`, `matlab/tx_bandpass_if/run_all7_temporal64_contract.m`, `docs/exec-plans/active/execution-frontier.md`.
- Reason: freeze observable sample phase and PA-branch outputs against the behavioral models that generate the EVM evidence before starting temporal64 RTL.
- Checks run: `run_all7_scalar_reference_equivalence('samples',16384)` and `run_all7_temporal64_contract('words',256)`; all seven candidates reported zero mismatch, and every packed word-end state matched the serial reference.
- Remaining limitation: these are MATLAB reference contracts only; no candidate has temporal64 RTL/XSim/OOC/GTH qualification yet.

## 2026-09-15 21:15 - Dual-SFP GTH CDC correction in progress

- Changed files: `fpga/zu15eg/rtl/ti64_raw_gt14_dual_sfp_loopback_top.sv`, `fpga/zu15eg/constraints/ti64_raw_gt14_dual_sfp_loopback.xdc`, `docs/exec-plans/active/execution-frontier.md`.
- Reason: the clock-port target met WNS/WHS but methodology reported TIMING-7 because an RX-clocked ILA sampled `tx_ready` directly. TX and recovered RX user clocks are asynchronous domains.
- Change: added a marked two-flop TX-to-RX status synchronizer and an explicit asynchronous clock group.
- Checks run: P0 XSim 7/7 PASS; IP smoke 5 checks PASS. The corrected physical target build is still running; no board or final GTH claim is made.

## 2026-09-15 21:30 - Dual-SFP GTH CDC target timing closure

- Changed files: `fpga/zu15eg/rtl/ti64_raw_gt14_dual_sfp_loopback_top.sv`, `fpga/zu15eg/constraints/ti64_raw_gt14_dual_sfp_loopback.xdc`, `docs/exec-plans/active/execution-frontier.md`.
- Checks run: xczu15eg-ffvb1156-2-i dual-SFP `cdcfix` target route. Detailed STA: WNS +1.355 ns, WHS +0.014 ns, TNS/THS 0; methodology has zero critical warnings.
- Remaining limitation: TIMING-28 is a non-critical warning on auto-derived clocks used by the async group. Hardware loopback/BERT remains unrun; the result qualifies only the generic serializer platform, not DSM payloads.

## 2026-09-15 21:32 - CRFB-SMASH2 exact temporal8 RTL prototype

- Changed files: `rtl/tx_bandpass_if/crfb_smash2_temporal8.sv`, `docs/exec-plans/active/execution-frontier.md`.
- Reason: start the bounded 8-step transition-composition proof before attempting 16/64 samples.
- Checks run: `xvlog -sv rtl/tx_bandpass_if/crfb_smash2_temporal8.sv` PASS.
- Remaining limitation: MATLAB-vector XSim, state/stream bit comparison, and 218.75-MHz OOC are not yet run; the design is an exact serial composition prototype, not a timing-safe lookahead implementation.

## 2026-09-14 18:37 +08:00 — Cartesian x4/TI64 timing closure

- Replaced the unpipelined x4 vector polyphase FIR with a five-stage elastic
  implementation. Fixed-point arithmetic, rounding, saturation, history and
  lane ordering are preserved; latency increased.
- The final ZU15EG `TXUSRCLK2=218.75 MHz` routed build completed with zero
  errors and zero critical warnings: WNS `+0.387 ns`, WHS `+0.010 ns`, TNS/THS
  `0`, 20,835 LUTs, 21,203 FFs, 385 DSPs and 4 BRAM tiles.
- Checks: independent x4 bit-true XSim PASS; P0 XSim 7/7 PASS, 65,536 samples
  per test; five IP-smoke tests PASS.
- Remaining boundary: timing closure does not prove an SFP0 physical link,
  serialized word order, RF quality, or a 14 GHz RF carrier.

## 2026-09-14 18:45 +08:00 — Documentation consolidation and verification-first decision

- Consolidated current x4/TI64 design and implementation facts into `SPEC.md`
  and its required verification gates into `VPLAN.md`.
- Removed obsolete prototype, interview, resume, notebook, bridge, timing and
  duplicate evidence-index documents. `docs/exec-plans/` is deliberately
  unchanged.
- The next project milestone is digital verification closure before FPGA
  loopback or ASIC implementation.

## 2026-09-14 19:00 +08:00 - Stale experiment and generated-artifact cleanup

- Removed the unreferenced BP-EFDSM2 parallel/look-ahead/map-compose experiment family, its dedicated OOC launchers, testbenches/refmodels, raw-playback experiment, and RF7G MATLAB generator.
- Retained every static EDA task and its current source dependency: P0, IP smoke, TI64 core/frontend/x4 frontend, OOC, GT generation, and ZU15EG build flows.
- Removed explicitly scoped ignored Vivado/XSim/VCS caches, generated vectors, crash dumps, logs, and temporary PDF text; `.gitignore` now prevents their reintroduction.
- Checks: P0 XSim 7/7 PASS, IP smoke PASS, and Cartesian x4/TI64 frontend XSim PASS after cleanup. Restricted `fpga/hardware/`, `ads/`, and `data/` content was intentionally left untouched.

## 2026-09-14 22:55 +08:00 - Rocky VCS and board-connectivity preflight

- Added reviewed Rocky bridge tasks for a read-only VCS installation audit and linux64 compiler-launch probe.
- The VCS compiler exists at `V-2023.12-SP1/linux64/bin/vcs1`, but it explicitly rejects the active WSL2 kernel. The QAM-OFDM UVM task therefore fails before RTL compilation; no UVM or coverage result is claimed.
- Vivado 2024.1 Hardware Manager and local hw_server start correctly, but no JTAG target is visible at `127.0.0.1:3121`; no bitstream was programmed.
- Next action: connect and power the ZU15EG USB-JTAG path (or provide a reachable remote hw_server), then repeat target discovery before programming the x4/TI64 bitstream.

## 2026-09-14 23:10 +08:00 - Correct TI64 Fs/4 translation ownership

- Confirmed and fixed a duplicate Fs/4 translation in the Cartesian x4/TI64 path. The frontend now sends `[I,Q,I,Q]` to the TI lanes; TI64 alone applies the one-bit `+,+,-,-` translation.
- The prior x4 bitstream is invalid for 3.5 GHz IF/RF metric claims because the two sign translations cancel under odd-symmetric lane quantization.
- Checks: x4 frontend bit-true XSim PASS; P0 XSim 7/7 PASS; IP smoke PASS.
- Remaining: implement the vector memory-polynomial state chain and a waveform-level RF metric oracle before rebuilding/programming the corrected board image.

## 2026-09-15 08:45 +08:00 - Experimental BP-EFDSM4 candidate and 256-QAM screen

- Added an explicitly experimental, one-bit Fs/4 BP-EFDSM4 core with
  `v=x-2e[n-2]-e[n-4]`, its Python integer golden model, direct-input XSim
  bit-true test, and MATLAB screen candidate. Its linearized NTF is
  `(1+z^-2)^2`; this does not establish a usable stability range by itself.
- Checks: BP-EFDSM4 Python-to-RTL XSim PASS for 2,048 random/boundary samples;
  P0 XSim 7/7 PASS; IP smoke PASS. At 39.31 MHz occupied bandwidth and
  drive 0.15, the idealized 256-QAM screen reports 3.725% EVM, 28.578 dB SNDR,
  and -32.888 dBc ACLR. It improves the second-order candidates but misses the
  frozen 3.5% / 29.12 dB gate and is not a board, PA, or RF result.
- Corrected the x128/x256 ingress-rate planning contract: fixed 16-sample
  words arrive once per 32/64 output clocks respectively, not through a
  superficial x4-style data interface.

## 2026-09-15 09:00 +08:00 - EFDSM4 feasibility boundary and x128 cadence contract

- Parameterized the experimental BP-EFDSM4 feedback terms and ran an integer
  coefficient plus drive sweep. The only non-divergent nearby combination was
  the original `C2=-2, C4=-1`; high-resolution 39.31-MHz results over drive
  0.08--0.20 remain 3.724--3.727% EVM and 28.573--28.579 dB SNDR. No point
  meets the frozen 256-QAM gate.
- Added `dsm_interp_word_cadence16`, a synthesizable x128/x256 ingress timing
  contract. With x128 it accepts one 16-sample source word every 32 output
  words and records underflow; it intentionally contains no FIR arithmetic.
- Checks: BP-EFDSM4 Python-to-RTL XSim PASS (2,048 samples); interpolator
  cadence XSim PASS; P0 XSim 7/7 PASS; IP smoke 5/5 PASS. The x128/x256
  polyphase FIR and SMASH multi-output implementation remain active work.

## 2026-09-15 09:10 +08:00 - MASH multi-PA interface reset correction

- Added a research-only MASH1-1 multi-PA/serializer boundary which exposes the
  two quantizer bitstreams and the uncompressed four-level combiner result.
  It is explicitly not the paper-derived CRFB-SMASH candidate.
- Fixed `dsm_core_mash11` reset state for its delayed stage-2 sign from zero to
  positive one, matching its MATLAB model and preventing an illegal initial
  combiner level of zero or plus/minus two.
- Checks: multi-PA interface XSim PASS (128 samples); P0 XSim 7/7 PASS.

## 2026-09-15 16:55 +08:00 - Packed BP2 and MASH feasibility screen

- Added the exact temporal packed-BP2 oracle and the existing BP-MASH1-1
  multilevel combiner to the identical 256-QAM IF screen. At 39.31 MHz
  occupied bandwidth and drive 0.15, packed BP2 is exactly BP-EFDSM2:
  4.409% EVM / 27.114 dB SNDR / -22.543 dBc ACLR. BP-MASH1-1 reports 4.410%
  / 27.112 dB / -22.518 dBc. Neither meets the frozen 3.5% / 29.12 dB gate.
- The initial CRFB-SMASH2 oracle reports 99.892% EVM and is declared invalid
  pending a verified state-equation derivation; it is not used to judge the
  referenced CRFB-SMASH architecture and has no RTL implementation.
- Check: `run_256qam_dsm_if_screen` completed at Fs=14 GS/s, Fc=3.5 GHz with
  identical BPF/DDC/synchronization/demodulation settings for every candidate.

## 2026-09-15 17:00 +08:00 - MASH11 reset-contract correction

- MATLAB P0 comparison reproduced one MASH11 mismatch at sample 2 after an
  attempted reset change. The source-of-truth fixed-point model initializes
  the cancellation-delay state to zero, so RTL was restored to that contract.
  The multi-PA interface test now permits only the resulting first-sample
  +/-2 transient; all later values must be normal four-level codes.
- Checks after restoration: P0 XSim 7/7 PASS; MATLAB-to-RTL P0 comparison
  7/7 with zero mismatches over 65,536 samples each; IP smoke PASS; multi-PA
  interface XSim PASS (128 samples).

## 2026-09-15 17:10 +08:00 - CRFB-SMASH paper transfer-function audit

- Added `crfb_smash2_transfer_audit.m` from Xu et al. Fig. 2 and equations
  (7), (10), and (14). It reports per-stage and two-stage NTF polynomials,
  zeros, poles, stability, Fs/4 notch depth, and the three-level PA-code
  contract without pretending to be a fixed-point state model.
- Checks: at 14 GS/s and 3.5 GHz, `g=[2,2]`, `a=[-1,-1]` is stable with the
  expected `-(1+z^-2)^2` total NTF; `a=[-0.5,-0.5]` is also stable. The
  next required artifact is the Fig. 2 state-equation derivation and its
  independent fixed-point oracle, before RTL or 256-QAM qualification.

## 2026-09-15 17:20 +08:00 - Three-level BP DSM feasibility screen

- Added fixed-point three-level BP-EFDSM2 and BP-EFDSM4 behavioral models.
  The {-1,0,+1} output maps to two one-bit PA branches with fixed gain
  normalization; it does not alter the final 14-GS/s OSR.
- At the frozen 39.31-MHz/drive-0.15 256-QAM point, three-level BP2 reports
  4.371% EVM / 27.189 dB SNDR and three-level BP4 reports 3.726% / 28.575 dB.
  Neither meets the gate; quantizer level count alone is therefore not the
  acceptance path. Check: `run_256qam_dsm_if_screen` completed.

## 2026-09-15 17:30 +08:00 - Final-rate OSR and channel-bandwidth screen

- Swept requested 5/10/20/40 MHz channels at the fixed final interleaved
  rate of 14 GS/s and Fc=3.5 GHz. OSR is therefore Fs/(2B), not a function of
  the 218.75-MHz fabric clock or an ingress interpolation factor.
- At actual 9.40 MHz (OSR 744.7) and 19.65 MHz (OSR 356.2), BPDSM2,
  BP-EFDSM2, BP-EFDSM4, packed TI64-BP2 and the existing BP-MASH1-1 pass the
  frozen EVM/SNDR gate. BP-EFDSM4 at 19.65 MHz reports 2.078% EVM, 33.649 dB
  SNDR and -34.180 dBc ACLR. No candidate passes at actual 39.31 MHz (OSR
  178.1). The 5-MHz run has too few occupied tones/BPF FFT bins and is marked
  as an oracle-resolution issue pending a longer-vector rerun.

## 2026-09-15 17:40 +08:00 - CRFB-SMASH temporal-64 architecture constraint

- Verified Xu et al. equation (15), `v1=y1-y2` for two stages, and its stated
  de-interlacing/parallel-DSM/interlacing implementation with delay-register
  state propagation. The project CRFB route is consequently constrained to an
  exact 64-step state composition per word, not 64 independent DSM lanes.
- The scalar CRFB state transition remains the required predecessor; no
  temporal-64 RTL or timing claim is made yet.

## 2026-09-15 17:55 +08:00 - Causal CRFB transition and temporal-64 oracle

- Added the causal fixed-point scalar transition derived from the audited
  CRFB transfer functions, plus a 64-step composition contract. At
  `g=[2,2]`, `a=[-1,-1]`, scalar and temporal-64 agree on y1, y2, v1 and final
  state for 256 words / 16,384 random samples with zero mismatches.
- The checked CRFB transition replaces the invalid initial CRFB candidate in
  the common screen. It passes at 19.65 MHz: 2.075% EVM / 33.659 dB SNDR /
  -34.837 dBc ACLR; it fails at 39.31 MHz: 3.725% / 28.578 dB / -33.492 dBc.
- This is behavioral evidence only. A naive 64-way unroll is a 64-deep
  data-dependent chain and cannot inherit 203.125/218.75-MHz closure from a
  single scalar core. State-map lookahead/prefix composition is now the next
  implementation gate before RTL/OOC/serializer work.

## 2026-09-15 18:05 +08:00 - 256-QAM candidate consolidation

- Consolidated all behavioral-pass candidates at the actual 19.65-MHz,
  OSR-356.2 point. The two implementation branches are BP-EFDSM4 (single
  one-bit serializer) and CRFB-SMASH2 (two one-bit serializer/PA branches);
  other passing models remain comparison baselines.
- Existing 100-MHz AXI-IP OOC matrix has reached 48/70 rows, but contains
  neither exact-temporal64 BP-EFDSM4 nor CRFB-SMASH2. It is not evidence of
  timing closure for either selected branch.

## 2026-09-15 18:15 +08:00 - Unified temporal64 qualification scope

- Clarified the active rate as 64 lanes at 218.75 MHz = 14 GS/s (3.5-GHz
  Fs/4 IF). The 203.125-MHz figure belongs only to an alternate 13-GS/s rate.
- Every behavioral-pass candidate now has the same required qualification:
  scalar fixed-point, scalar-vs-temporal64 word/state equality, temporal64
  RTL, 218.75-MHz OOC STA, and raw-serializer ordering. One-bit candidates
  need one stream; CRFB/three-level candidates need two phase-aligned streams.

## 2026-09-15 18:20 +08:00 - GT serializer is a mandatory timing gate

- Expanded the qualification contract: 218.75-MHz fabric OOC proves only the
  raw-GT user-word boundary. Each candidate must also use a real 14-Gb/s GTH
  target-routed build, pass TXUSRCLK2/reset/clock timing, and demonstrate
  serialized-loopback/BERT recovered-word and bit-order equality. Multi-PA
  candidates require every phase-aligned serializer branch to pass.

## 2026-09-15 18:30 +08:00 - Two-PA GTH collateral audit

- Confirmed that the checked board integration supports one physical 14-Gb/s
  RAW GTH stream on SFP0/X1Y12, including its GT Wizard, 218.75-MHz user clock,
  target build and recovered-word observability. No checked second GTH/SFP
  channel constraints or clock/routing data are in the repository.
- CRFB/two-PA physical serializer work is blocked on that board collateral;
  pin assignment will not be guessed. Single-stream candidate integration can
  proceed independently after temporal64 RTL closure.

## 2026-09-15 19:25 +08:00 - Seven-candidate scope and SFP1 collateral recovery

- Replaced the active frontier with the concise seven-candidate qualification
  matrix requested for BPDSM2, BP-EFDSM2, BP-EFDSM4, both three-level BP
  variants, BP-MASH1-1, and CRFB-SMASH2. All seven now require the identical
  scalar-to-temporal64-to-GTH-to-loopback acceptance chain; no branch is a
  baseline-only exception.
- Inspected the repository's restricted ZU15EG schematic and vendor UCF
  without copying board collateral into project sources. They identify SFP1
  TX `D6/D5`, RX `C4/C3`, and the same quad-230 reference clock `C8/C7` used
  by SFP0. The adjacent GT site still requires a Vivado device-site query
  before a dual-channel Wizard or XDC is generated.
- Reviewed the verified 19.65-MHz screen data from
  `crfb_smash2_verified_screen/screen.csv`; it remains behavioral evidence
  only. The older OSR-sweep CRFB rows are retained as historical invalid-model
  output and must not be used for decisions.

## 2026-09-15 19:35 +08:00 - Seven scalar temporal64 contracts

- Added the common scalar fixed-point transition and exact 64-step composition
  harness for all seven requested candidates. The BP-MASH transition explicitly
  follows its behavioral bandpass reference rather than reusing the existing
  low-pass MASH RTL under a misleading name.
- Check: `run_all7_temporal64_contract('words',256)` PASS. Every candidate
  has zero mismatches across all emitted one-bit/level streams and an equal
  word-end state after 16,384 random samples.
- This is reference-model evidence only; the temporal64 RTL, 218.75-MHz STA,
  GTH route and board loopback gates remain open for all seven candidates.

## 2026-09-15 20:05 +08:00 - Dual-SFP GTH timing-root cause

- Added the two-channel SFP0/SFP1 RAW GTH infrastructure, including the
  `X1Y12 X1Y13` Wizard configuration, dual-channel wrapper, dual-SFP known
  word ILA top, and the board-derived SFP1 pins.
- The first target-routed build produced a bitstream with WNS `+1.419 ns` and
  WHS `+0.013 ns` at the real 218.75-MHz user-clock rate. Detailed STA still
  raised TIMING-3/6/7/14 critical warnings because manually created user
  clocks duplicated the Wizard's generated clocks. This build is explicitly
  not accepted.
- Removed the duplicate primary user-clock constraints while retaining the
  primary clock at the GT reference-buffer output. The next identical build
  must show the Wizard-derived 218.75-MHz clocks and zero critical warnings.

## 2026-09-15 21:49 +08:00 - CRFB temporal8 functional baseline and timing limit

- Added MATLAB-vector generation and XSim comparison for the exact eight-step
  CRFB-SMASH2 transition. The test now compares both two one-bit output words
  and all nine word-end state registers. Check:
  `run_xsim_crfb_temporal8.ps1 -Words 256` PASS, zero mismatches across 2,048
  samples.
- During bring-up every word mismatched. The RTL implemented quantization
  error as `u-q`; the audited scalar reference uses `q-u`. Correcting that
  sign restored bit-true output and state equality. The runner now requires
  an explicit XSim PASS marker instead of trusting the simulator exit code.
- Check: routed ZU15EG OOC at 218.75 MHz FAIL, WNS `-12.088 ns`, WHS
  `+0.453 ns`; implementation completed without critical warnings or routing
  failures. The causal eight-transition combinational chain is therefore a
  functional reference baseline, not a timing-safe lookahead or a 64-lane
  implementation. A finite state-map/branch-prediction representation is now
  required before further exact temporal64 RTL expansion.

## 2026-09-15 22:24 +08:00 - Exact CRFB scalar timing boundary

- Added a `STEPS` synthesis knob to the temporal8 prototype so the routed
  OOC flow can measure causal-chain depth without changing arithmetic,
  latency, or the normal eight-step functional contract.
- Check: at 218.75 MHz on `xczu15eg-ffvb1156-2-i`, `STEPS=1` fails routed
  STA: WNS `-0.909 ns`, WHS `+0.074 ns`. Explore placement/routing plus
  pre/post-route `AggressiveExplore` physical optimization improved it only
  to WNS `-0.827 ns`, WHS `+0.084 ns`.
- The failing path is 5.461 ns from `e1d2_r` to `e2d1_r`, including 31 logic
  levels (21 CARRY8) and 2.726 ns routing. The blocker is therefore the
  exact scalar fixed-point transition, not merely its 8/64-way unroll.
- The OOC runner now fails its PowerShell invocation when `summary.csv`
  reports timing `FAIL`; `-AllowTimingFail` is an explicit measurement-only
  override. Vivado's successful implementation exit code can no longer be
  mistaken for a timing pass.
- Regression checks after the RTL update: P0 XSim 7/7 PASS, IP smoke 5/5
  PASS, and the serial MATLAB-to-RTL P0 comparison 7/7 PASS (65,536 samples
  per design, zero mismatches). A first parallel MATLAB launch correctly
  failed because its P0 dump had not yet been generated; the final serial
  result is the valid evidence. The updated default `STEPS=8` temporal test
  also passes MATLAB-vector XSim for 256 words / 2,048 samples, including all
  two-branch output bits and nine word-end state registers.

## 2026-09-15 23:10 +08:00 - 14-Gb/s 256-QAM architecture correction

- Audited the Firmansyah MASc thesis equations for the pipelined first-order
  TIDSM and the MGS serializer. At `Fc=3.5 GHz`, its DSM sample rate is
  `2Fc=7 GS/s` and its MGS line rate is `4Fc=14 Gb/s`. With this project's
  fixed `218.75 MHz` fabric and 64-bit GTH user word, the matching topology
  is `L=32` polyphase channels per I and per Q path, not 64 independent
  real-valued LP1 lanes.
- The thesis-derived pre-summation / feedback / XOR architecture has a
  one-adder critical path independent of `L`; this is architecturally distinct
  from the exact 28-bit CRFB transition that failed at 218.75 MHz. The active
  implementation path is therefore a new fixed-point-reference pipelined Cartesian TIDSM,
  followed by payload GTH integration and loopback, rather than further CRFB
  unrolling.
- Corrected the active project scope after review: this is a fully digital
  `3.5 GHz` `Fs/4` transmitter with `14 GS/s` equivalent sample rate and a
  `14 Gb/s` raw-GTH line rate. It has no external LO/mixer. The number `14`
  must not be described as a 14-GHz RF carrier.

## 2026-09-15 23:28 +08:00 - Pipelined Cartesian TIDSM routed timing

- Added `tid32_cartesian_fs4_gt_tx`, its MATLAB fixed-point transition model,
  a ZU15EG OOC wrapper and a routed OOC script. The design implements 32
  polyphase channels per I/Q path and emits a 64-bit raw-GT word.
- Check: routed OOC on `xczu15eg-ffvb1156-2-i` at 218.75 MHz PASS, WNS
  `+3.053 ns`, WHS `+0.032 ns`, estimated Fmax `658.58 MHz`.
- `xvlog` compiled the RTL/wrapper and a 64-word MATLAB model smoke test
  passed. MATLAB-to-XSim vectors, 256-QAM metrics, GTH payload target-route
  and physical loopback remain open; this result alone is not a bit-true or
  transmitter-system acceptance claim.

## 2026-09-15 23:35 +08:00 - First TIDSM 256-QAM screen failure

- Added a standalone 256-QAM screen that drives the new 32-channel-per-I/Q
  fixed-point TIDSM at 7 GS/s, applies its deterministic 14-GS/s Fs/4 word
  ordering, and evaluates EVM/SNDR/ACLR.
- Check: the first run requested 19.65 MHz and used the nearest 4096-point
  OFDM occupied bandwidth of 17.08984375 MHz. Its equivalent OSR was 409.6,
  yet EVM was `99.420 %`, SNDR `0.050 dB` and ACLR `-7.857 dBc` (FAIL).
- The timing-clean TIDSM is therefore not accepted for any QAM modulation.
  The next investigation is the EFM input representation, STF/NTF and I/Q
  serializer sequence; MATLAB-to-XSim bit-true verification is intentionally
  deferred until those behavioral invariants pass.
- Regression check: `scripts/run_matlab_p0_bittrue_check.cmd` PASS for all
  seven retained legacy P0 designs, each with 65,536 samples and zero
  mismatches. This guards existing IP only; it does not validate the new
  TIDSM candidate.

## 2026-09-16 09:18 +08:00 - Two-stage Cartesian TID-MASH prototype

- Added a new `tid32_mash11_fs4_multipa_tx` architecture with two cascaded
  `L=32` first-order Cartesian TIDSM stages. Stage 2 receives the aligned,
  saturated stage-1 `x-q1` residual. The two raw stage streams remain separate
  64-bit PA/serializer branches; no lossy one-bit recombination is applied.
- Added the corresponding MATLAB fixed-point oracle, deterministic vector
  generator, XSim bit-true testbench, and ZU15EG routed OOC flow. The reset
  token and registered inter-stage handoff are explicit parts of the oracle.
- Checks: MATLAB-to-XSim PASS for 128 words / 4,096 I/Q samples with zero
  mismatches on both PA branches. Routed OOC on `xczu15eg-ffvb1156-2-i` at
  218.75 MHz PASS: WNS `+1.315 ns`, WHS `+0.029 ns`, TNS/THS `0`, estimated
  Fmax `307.08 MHz`; 14,276 LUT, 13,439 FF, 0 DSP, 0 BRAM.
- Regression checks: `run_xsim_p0_all.ps1` PASS, 7/7 tests at 65,536 samples;
  `run_xsim_ip_smoke.ps1` PASS.
- Limitation: this proves only fixed-point/RTL equivalence and fabric timing.
  The two PA branches are not yet connected to the dual-SFP GTH payload top,
  and no 256-QAM OFDM EVM/SNDR/ACLR qualification has been claimed.

## 2026-09-16 09:23 +08:00 - TID-MASH OFDM qualification failure

- Added a corrected OFDM-domain screen for the two-stage TID-MASH. It models
  the required MASH cancellation `y1 + y2 - z^-1 y2` as two 1-bit PA code
  planes with ideal 1:2 analog combining; direct equal-weight stage outputs
  are explicitly rejected as an invalid MASH realization.
- At 17.08984375 MHz occupied bandwidth and OSR 409.6, drive values
  `0.05/0.10/0.20/0.35` produced EVM `32.380/32.316/32.338/32.362 %` and
  SNDR `9.794/9.812/9.806/9.799 dB`. None meets the 256-QAM gates.
- Root cause: the current aligned `x-q1` inter-stage recurrence/cancellation
  does not have the required STF. This is algorithmic; routed TID timing and
  PA backoff cannot repair it. The prototype remains a functional/timing
  research baseline and is excluded from GTH payload integration.

## 2026-09-16 09:36 +08:00 - Three-level BP behavioral OFDM gate

- Extended `run_256qam_tid32_ofdm_demod.m` with a common OFDM/DDC receiver
  path for the fixed-point three-level BP-EFDSM2 and BP-EFDSM4 feasibility
  models. This is a scalar behavioral comparison only; it is not a TID RTL
  or serializer implementation.
- At 19.6533203125 MHz occupied bandwidth (OSR `356.17`), three-level
  BP-EFDSM2 measured EVM `1.5327 %`, SNDR `36.291 dB`, ACLR `-31.627 dBc`;
  BP-EFDSM4 measured EVM `1.5261 %`, SNDR `36.328 dB`, ACLR `-32.246 dBc`.
  Both pass the project 256-QAM EVM/SNDR gate in this ideal digital model.
- At 99.9755859375 MHz (OSR `70.017`), BP-EFDSM2 measured `2.2725 %` /
  `32.870 dB`, while BP-EFDSM4 measured `0.60936 %` / `44.302 dB`; both pass
  the same ideal-digital gate. At 999.755859375 MHz (OSR `7.0017`),
  BP-EFDSM4 fails: EVM `13.527 %`, SNDR `17.376 dB`.
- Consequence: three-level output is a credible bandwidth path, but it must
  first receive a derived scalar-vs-pipelined-TID state/output contract. No
  GTH, PA, or FPGA-ready claim follows from these behavioral results.

## 2026-09-16 10:32 +08:00 - Two-PA three-level Cartesian TID prototype

- Added `tid32_thermo3_fs4_multipa_tx`: two threshold-symmetric, `L=32`
  first-order Cartesian TID branches. The branches share acceptance and output
  readiness, so their 64-bit raw-GT words remain locked for two equal-weight
  1-bit serializer/PA paths. This is a thermometer-coded three-level TID
  implementation, not BP-EFDSM2/4.
- Added a MATLAB fixed-point transition/vector source, a 128-word two-branch
  XSim test, and a ZU15EG routed OOC flow. Checks: MATLAB-to-XSim PASS for
  128 words / 4,096 I/Q samples, zero bit mismatches on both raw streams and
  no valid-alignment failure.
- Routed OOC on `xczu15eg-ffvb1156-2-i` at 218.75 MHz PASS: WNS `+2.953 ns`,
  WHS `+0.033 ns`, TNS/THS `0`, estimated Fmax `617.88 MHz`; 11,170 LUT,
  10,732 FF, 0 BRAM, 0 DSP. Standard OOC clock-source/port warnings remain
  non-signoff limitations of OOC, not errors or critical warnings.
- The same RTL’s required regressions passed: P0 `7/7` (65,536 samples each)
  and IP smoke (top, AXI, active-reset, BP AXI, DPD v1.1).
- The ideal equal-weight combined OFDM model passes 256-QAM at actual
  19.6533203125 MHz / OSR `356.17`: EVM `1.5283 %`, SNDR `36.316 dB`, ACLR
  `-32.094 dBc`; at 99.9755859375 MHz / OSR `70.017`: EVM `1.0781 %`, SNDR
  `39.347 dB`, ACLR `-26.414 dBc`. A dual-SFP GTH payload target build,
  physical PA-combiner calibration, and board loopback/BERT are still open.

## 2026-09-16 10:54 +08:00 - Dual-SFP 14-Gb/s target closure

- Added `tid32_thermo3_gt14_dual_sfp_payload_top`: the two locked 64-bit
  thermometer code planes feed GTH `X1Y12` and `X1Y13`, sharing the 125-MHz
  reference, generated 218.75-MHz TXUSRCLK2, reset, and deterministic
  lane-distinct bring-up stimulus. This is a target-STA build, not an OFDM
  sample feeder.
- The first target build reproduced five hierarchy-specific clock-group
  critical warnings and was rejected. A payload-specific XDC with identical
  physical pins/primary clocks and no nonexistent TX/RX data crossing fixed it.
- Acceptance build `D:/TraeTemp/tid32_thermo3_gt14_dual_sfp_sta_20260916_104432/`
  produced the bitstream. Post-route STA: WNS `+0.324 ns`, WHS `+0.013 ns`,
  TNS/THS `0`; link, opt, place, phys-opt, route, and bitstream all reported
  0 critical warnings and 0 errors.
- Board loopback, physical two-PA equal-gain/phase alignment, BPF/DDC and RF
  EVM/SNDR/ACLR measurement remain required.

## 2026-09-16 - Repeatable OFDM bandwidth screen for thermo3 TID

- Ran the same ideal two-PA thermo3 TID receiver contract at 14 GS/s with
  `NFFT=16384`, `NCP=2048`, eight OFDM symbols, drive `0.35`, and five
  independent seeds (`11/29/47/71/101`).  The 229.86 MHz occupied point
  (OSR `30.454`) passed all five; the 234.99 MHz point (OSR `29.789`) also
  passed all five with EVM `3.188--3.246 %` and SNDR `29.772--29.930 dB`.
- At 237.55 MHz (OSR `29.468`) every completed seed failed the 256-QAM
  EVM/SNDR gate; 240 MHz showed mixed failures and 259.77 MHz failed all five.
  The highest repeatably tested passing point is therefore about 235 MHz;
  230 MHz is the current margin-bearing digital recommendation.  This is not
  an RF signoff because PA, clock/GT jitter, board loss, and physical filtering
  are not modeled.

## 2026-09-16 - Vector x4 interpolation and memory-DPD frontend

- Added a synthesizable ingress chain: eight complex samples per 218.75-MHz
  word, causal x2 polyphase interpolation, 16-lane shared-history 4-tap
  complex memory polynomial DPD, a second causal x2 stage, and the existing
  32-lane thermometer Cartesian TID output. The DPD supports Q1.15 complex
  coefficients for orders 1/3/5 and provides explicit cross-word tap windows.
- Added a matching fixed-point MATLAB vector generator and full-chain XSim.
  With nonzero test coefficients, 64 ingress words / 2,048 final complex
  samples produced zero mismatches on both PA raw bitstreams.
- Corrected `tid32_cartesian_fs4_gt_tx` valid handling: a bubble no longer
  repeats stale raw-GT data. Continuous raw-GT transmission remains a system
  contract; an upstream feeder FIFO must detect underflow rather than insert a
  bubble into a running RF stream.
- Checks passed: full-chain frontend XSim, P0 XSim `7/7`, IP smoke, and MATLAB
  P0 bit-true check. The ZU15EG frontend OOC has completed synthesis with zero
  errors/critical warnings and 2,064 DSP48E2; routed STA is still running, so
  no timing-closure claim is made in this entry.
- The first placed OOC result was not accepted: post-placement WNS was
  `-0.850 ns`. The four-tap DPD reduction is now a registered balanced tree;
  it preserves numerical results and adds one cycle of latency. The full-chain
  bit-true test, P0 `7/7`, and IP smoke were rerun successfully. A fresh OOC
  implementation is in progress; the interrupted prior run also reproduced a
  transient Vivado realtime-helper Tcl-file failure before HDL elaboration.

## 2026-09-16 - Frontend timing closure and RF-model boundary

- The revised `tid32_thermo3_frontend_tx_ooc` routed implementation on
  `xczu15eg-ffvb1156-2-i` now passes 218.75 MHz detailed STA: WNS `+0.255 ns`,
  WHS `+0.027 ns`, TNS/THS `0`. The implementation reported 0 errors and 0
  critical warnings. This closes the fabric OOC boundary only; it does not
  include GTH payload integration or board loopback.
- Added `run_tid32_thermo3_frontend_pa_dpd.m`, a behavioral endpoint scaffold
  for the exact `8 -> x2 -> 16-lane memory DPD -> x2 -> 32-lane thermo3 TID`
  path, two switching-PA paths, equal-weight combining, BPF/DDC, and Q2.14
  indirect-learning DPD fitting. Its first RF/DDC reconstruction fails its
  mandatory sanity check even with ideal PA paths. Consequently its present
  EVM/SNDR/ACLR values are not accepted as PA/DPD results: Fs/4 receiver
  phase, latency and reconstruction must first match the established digital
  TID receiver on the same raw-word vectors. An ideal brick-wall BPF also
  makes post-filter ACLR unsuitable as an ACLR claim.
- Re-ran the required MATLAB P0 fixed-point regression after adding the
  behavioral model: LPDSM, LPDSM2, EFDSM, EFDSM2, MASH11, MASH111 and MASH22
  each passed 65,536 samples with zero mismatches. The new RF model is outside
  that P0 scope and remains blocked by its independent receiver sanity check.
- Added a separately runnable raw-word gate to the same model. It decodes both
  generated 64-bit PA words into Cartesian I/Q and compares them with an
  independently stepped scalar thermo3 reference after the known 1,056-sample
  TID latency. The gate passed with 0 mismatches, which eliminates raw-word
  order, branch polarity, and TID latency as causes of the RF-model mismatch.
# 2026-09-19 - Add optional 125-MHz AXI-stream CDC ingress

- Added `dsm_async_fifo`, per-domain reset synchronizers, and the exact 14-complex-to-8-complex CDC gearbox.
- Added the optional `tid32_thermo5_axis_frontend_tx` integration wrapper.  The existing 218.75-MHz 8-lane frontend remains unchanged.
- The ingress contract is 14 complex samples at 125 MHz and word-aligned frame starts every 56 samples.  This preserves 1.75 GS/s complex throughput and the core's frame-granular state contract.
- `run_xsim_axis14_to_core8_cdc.ps1` passed: 8 source words became 14 ordered core words without frame/gain mismatch, bubble, or underflow.
- Project RTL P0 regression passed 7/7; IP smoke passed 5/5.
- Added a two-clock CDC OOC flow.  The first Vivado run ended in `EXCEPTION_ACCESS_VIOLATION` before a timing/resource report; no CDC timing result is claimed.
- A second isolated CDC OOC reproduced the same Vivado access violation after successful `synth_design`, while loading ZU15EG timing/device information.  It also reported that the generic asynchronous-read FIFO cannot infer BRAM and is implemented in registers; this is a future PPA decision, not a functional failure.

# 2026-09-20 - Full AXI/FIFO frontend OOC baseline

- Added the thermo3 AXI/FIFO frontend wrapper and a shared ZU15EG OOC flow for thermo3 and thermo5.  Both flows include the 125-MHz AXI ingress, XPM asynchronous FIFO, 14:8 gearbox, frame gain, two x2 interpolators, and a structurally instantiated four-tap memory-polynomial DPD configured with runtime identity coefficients.
- Thermo5 identity-DPD frontend XSim passed 64 words / 2,048 complex output samples with zero raw-plane mismatches; the existing thermo3 frontend bit-true XSim also passed.  A composition XSim for the new thermo3 AXI wrapper remains pending.
- The first fully routed thermo3 AXI frontend run completed without errors or critical warnings but failed 218.75-MHz setup: WNS `-4.407 ns`, WHS `+0.001 ns`, 5,159 setup endpoints.  The worst path is the high-fanout `dpd_vector16_memory_poly` valid reduction into the second interpolator enable, with 8.416 ns of routing delay in an 8.796 ns data path.  This is a real full-chain timing failure, not a functional failure; runtime DPD coefficient ports also create OOC part-pin/clock-source warnings that must not be treated as board constraints.

# 2026-09-22 - ZU15EG GT/BERT integration entry points

- Added `ti64_raw_gt14_sfp0_bert_top.sv`, connecting the vendor GT Wizard user
  port to the PRBS31/known-word endpoint through an asynchronous RX-word FIFO.
- Added RAW RXSLIDE alignment and repeat-seed acquisition hooks, plus vendor
  behavioral simulation and implementation Tcl scripts.
- The vendor model reaches TX/RX active/done, power-good, and CDR-stable.  The
  current model still exposes variable-latency PRBS acquisition; no vendor
  BERT PASS or routed GT timing claim is made yet.
- The ZU15EG BERT top implementation then completed with 0 DRC errors and
  constrained setup/hold slack of +1.844/+0.052 ns.  This is not board BER
  evidence.

# 2026-09-22 - GT BERT training boundary and regression hardening

- Added an explicit run-arm/drain state in `gt_link_bringup_bist.sv` so the
  one-word loopback latency cannot shift the first PRBS31 word.
- Corrected the training-aware protocol assertion and hardened the XSim
  launcher to require the PASS marker and reject fatal/error diagnostics.
- Checks: GT BERT XSim PASS, P0 regression 7/7 PASS, IP smoke PASS.

# 2026-09-20 - Word-atomic DPD control and elastic timing cut

- Replaced the vector-DPD AND reductions with lane-0 word-transaction control
  and executable simulation assertions that every lane's `valid` and `ready`
  remains lockstep.  The data, history update, coefficient interface, Q2.14
  arithmetic, rounding, saturation, and temporal lane order are unchanged.
- Added `dpd_vector_elastic_buffer` between the memory-DPD and the second x2
  interpolator.  It holds one complete complex word and adds exactly one core
  clock of latency, preventing the DPD output-valid pipeline from directly
  driving the interpolator enable network.
- Replicated the second-stage interpolator's internal valid state per lane,
  with `KEEP`/`MAX_FANOUT` guidance and simulation assertions.  Lane 0 remains
  the word-level handshake, while local replicas gate their corresponding lane
  datapaths.
- Checks passed after the change: thermo3 frontend XSim and thermo5 frontend
  XSim each matched 64 input words / 2,048 final complex samples bit-for-bit;
  all new control assertions passed.  Project P0 regression passed 7/7.
- The replacement thermo3 full AXI/FIFO frontend OOC completed synthesis with
  0 errors and 0 critical warnings (2,058 DSP48E2) and is currently in
  placement/routing.  Final WNS/WHS are not yet available; the prior thermo3
  `-4.407 ns` and thermo5 `-3.968 ns` reports are explicitly pre-fix baselines.

- The replacement thermo3 routed OOC completed: 0 errors and 0 critical
  warnings, but it failed 218.75-MHz timing with WNS `-7.183 ns` and WHS
  `-0.019 ns`.  The DPD reduction path is absent from the worst path.  The new
  critical net is `u_interp_2/out_valid_reg -> u_tid/u_p/in_valid`, with
  14,294 routed loads and 11.569 ns of routing delay (zero combinational logic).
  Therefore this change is functionally correct but not a timing fix; the next
  implementation must distribute registered valid/ready at the TID plane
  boundary before rerunning thermo3 and thermo5.
2026-09-23
- Added `eda.yaml`, ASIC thermo3/thermo5 DC wrappers, source list, dual-clock SDC,
  and reproducible TSMC28 DC launcher under `syn/asic`.
- Fixed the existing 8-lane vector width declarations in the AXI thermo wrappers;
  DC elaboration had exposed the mismatch against the CDC and frame-gain ports.
- Checks: Rocky-8.10 DC V-2023.12-SP1 invoked with TSMC28 RVT TT DB; thermo3
  mapping run is active, thermo5 baseline launch previously completed only with
  the pre-fix empty/unmapped result and must be rerun after thermo3 completes.
- Limitations: no ASIC final area/timing/power claim until the current real
  mapped runs emit reports; power is vectorless without SAIF.
- Fixed `syn/asic/parse_dc_reports.py` to run on Rocky's Python 3.6 (removed
  unsupported future annotations and newer union/generic type syntax).
- Project organization pass: physically migrated `verif/` to `dv/verif/` and
  `uvm_verif/` to `dv/uvm/` with `git mv`, updated root-relative filelists,
  Makefiles, formal/Tcl/Python/PowerShell consumers, and corrected the UVM
  include path. The migration map records the completed moves.
- Post-migration GT BERT XSim reached compile/elaboration but the existing
  Vivado Windows simulator returned `-1073741790` at run time; this is recorded
  as an unavailable simulator result, not a migration PASS.
- The active thermo3 DC session ended with `Process terminated by hangup` during
  compile mapping optimization. Intermediate checks exist, but no final ASIC
  area/timing/power/netlist result is claimed.
2026-09-24
- Audited the persistent bounded TSMC28 DC runs for thermo3 and thermo5. Both
  Rocky DC processes are still in standard-cell mapping after
  analyze/elaborate/link; no area, setup/hold, power, DDC, or mapped-netlist
  artifacts exist yet. ASIC signoff remains pending.
- Confirmed the physical verification migration is complete under `dv/verif/`
  and `dv/uvm/`; updated consumers remain the canonical flow boundary.
- Added ignore rules for DC shell runtime files and run PID files. Existing
  copies are retained locally; index cleanup requires a normal writable Git
  clone because this session cannot create `.git/index.lock`.
- Implemented the stage-1 FPGA low-power experiment as an opt-in
  frame-safe activity controller (`rtl/axis/dsm_frame_power_ctrl.sv`). It uses
  native clock-enable style qualifiers, waits for four AXI words (one
  56-sample superframe), and drains accepted core words before IDLE; it never
  gates a fabric clock or pauses an active recursive frame. Added thermo3/5
  low-power OOC variants and a focused XSim controller test. Baseline wrappers
  keep `ENABLE_LOW_POWER_CTRL=0`.
- Re-audited the persistent TSMC28 DC runs: both were still alive in mapping,
  but invalid because `gt_tx_raw64_boundary` was omitted from the ASIC source
  list and remained unresolved at link. Added the missing GT RTL sources to
  `syn/asic/dc_thermo_frontend.tcl`; the existing runs must not be used and
  need a clean restart before any ASIC result is reported.
- Attempted the corrected thermo3 restart in
  `runs/20260924_123132-dc-thermo3-tsmc28/`; DC exited before analyze with
  `DCSH-1 Design Compiler is not enabled`. The Rocky FlexNet log reports a
  license TCP-port open failure. No synthesis result is claimed until the
  license service is restored and the run is restarted.
- Rechecked the Rocky FlexNet service: `lmutil lmstat -a -c <configured-license-endpoint>`
  reports the server and `snpslmd` UP with the SSS feature available. Started
  a new thermo3 bounded run with an explicit `.db` and
  `<configured-license-endpoint>`; it loaded all 17 source designs including the previously
  missing GT boundary and is still processing pre-compile checks. No ASIC
  result is claimed yet.
- Thermo3 bounded DC completed successfully in
  `runs/20260924_1240-dc-thermo3-tsmc28/` after restoring the license and GT
  source list. Generated DDC, mapped Verilog, area, setup/hold, power, QoR,
  and constraint reports. TT timing has zero violating paths (clk125 slack
  7.51 ns; clk218 slack 1.45 ns). Standard-cell-only cell area is
  1,623,296.698 library units; vectorless power is 181.0777 mW dynamic plus
  1.0081 mW leakage. These numbers are pre-layout and not multi-corner or
  SAIF signoff.
- The first thermo3 LP OOC completed synthesis/implementation but failed timing
  at WNS -10.281 ns (quick implementation). A concurrent thermo5 LP attempt
  hit Vivado's private realtime-helper crash (`rt-undefined`) before synthesis;
  removed the private `rt::*` calls from the OOC Tcl so subsequent LP runs use
  only the bounded thread settings and public Vivado flow.
- LP evidence audit: the subsequent thermo5 quick OOC aborted with Vivado
  `EXCEPTION_BREAKPOINT` during iterative area optimization. Its incomplete
  vectorless report is diagnostic only (`7.033 W` total on-chip, `0.756 W`
  device static). No LP timing or power PASS is claimed.
- Retried thermo3 LP with a fresh output directory and direct `vivado.bat
  -mode batch` invocation. RTL read and synthesis licensing succeeded, but
  Vivado 2024.1 again aborted in its realtime helper with `rt-undefined` before
  timing reports. This remains a tool/runtime blocker, not a new timing result.
2026-09-24
- Revised stage-1 low-power datapath control to use registered local CE at the
  gain and thermo frontend boundaries while leaving the AXI/CDC ready/valid
  network untouched. This targets the measured routing-dominated LP failure
  without changing active-frame DSM state evolution or the baseline branch.
- Added `syn/run_lp_power_compare.ps1` and SAIF provenance support in the OOC
  Tcl. Baseline and LP now have a reproducible same-device/full-route
  comparison entry point; reduction percentages remain unreported until both
  reports are present.
2026-09-24
- Re-tested the host Vivado 2024.1 outside the GUI with a minimal batch smoke
  (`puts [version -short]; exit`) and the LP RTL read/elaboration diagnostic.
  Both terminate with Windows status `-1073741790` and produce an empty log.
  This is a Vivado runtime/install failure before RTL parsing, not a project
  synthesis or timing result.
2026-09-26
- Exposed structural interpolation and memory-DPD tap parameters through the
  thermo3/thermo5 AXI and OOC tops.  Added 2/3/4-tap unity-DC-gain
  interpolation presets while retaining the 4-tap cubic default unchanged.
  Compile-time DPD SKU mode fixes the active tap count so unused memory taps
  can be synthesized away; the default remains runtime programmable.
- Corrected migrated `dv/verif` paths in the P0 and thermo frontend XSim
  launchers.  Default thermo3 and thermo5 frontend bit-true XSim pass after
  the parameter plumbing.  Started the first full routed timing run for the
  thermo5 2-interpolation-tap / 1-memory-tap SKU; no new PPA result is
  claimed while the implementation is running.
- Added a routed-checkpoint functional-netlist export and post-route XSim/SAIF
  activity launcher.  Thermo3's 55.6-MB netlist compiles and elaborates, and
  the launcher now resolves the escaped generated DUT hierarchy correctly.
  The bounded host could not complete full activity simulation of the
  2,030-DSP netlist (about 7.7 GB during elaboration), so no post-route SAIF
  coverage or revised power reduction is claimed.
- Added and executed `run_tid32_thermo_algorithm_ppa_screen.m` at 100 MHz and
  250 MHz with three isolated seeds, raw Fs/4 DDC, and the routed default
  thermo3/thermo5 PPA points.  At 250 MHz, only thermo5 meets the 256-QAM
  gate for all three seeds; the output CSV records EVM/SNDR/ACLR, stream
  mismatches, resource, and timing provenance.  No RTL numerical behavior was
  changed.
- Corrected `matlab/bittrue/p0_compare_rtl_xsim.m` to use the canonical
  migrated `dv/verif` vector and XSim-output locations.  Check:
  `scripts/run_matlab_p0_bittrue_check.cmd` PASS, seven 65,536-sample models
  with zero mismatches.
- Rechecked the thermo3 routed-DCP/RTL-SAIF hierarchy mapping with the
  recorded strip path. Vivado reproduced `19,984/293,705` direct net matches
  (7%). The SAIF includes the full DUT hierarchy, confirming that the limit is
  RTL-to-routed-netlist name/optimization mismatch rather than a strip-path
  error. No RTL behavior, timing, or prior power number changed.
- Created independent managed Vivado OOC projects under `fpga/thermo3_lp/` and
  `fpga/thermo5_lp/` for the complete low-power two-clock AXI frontends on
  `xczu15eg-ffvb1156-2-i`. Both projects preserve wide internal interfaces as
  OOC partition ports instead of consuming package I/O.
- Completed full synthesis, placement, physical optimization, and routing at
  218.75 MHz. Thermo3 LP passes with WNS/WHS `+0.147/+0.027 ns`; thermo5 LP
  passes with `+0.103/+0.026 ns`. Both have TNS/THS 0, zero route errors, and
  zero critical warnings. Routed checkpoints and timing/utilization/power
  reports are retained in each project's `reports/` directory.
- Routed utilization: thermo3 LP uses 60,094 CLB LUTs, 84,693 registers,
  6.5 BRAM tiles, and 2,032 DSPs; thermo5 LP uses 71,713 CLB LUTs, 97,796
  registers, 6.5 BRAM tiles, and 2,032 DSPs.
- Vectorless routed power is 6.040 W for thermo3 LP and 6.540 W for thermo5 LP
  (Medium confidence). No reduction percentage is claimed: the matched
  baseline/LP SAIF workload experiment is still required, and Vivado warned
  that vectorless reset activity is unrealistic.
- Fixed the managed-run completion check to use the routed DCP as the source of
  truth when `Performance_ExplorePostRoutePhysOpt` is intentionally stopped at
  `route_design`; this avoids falsely reporting a successful route as failed
  because the optional post-route phys-opt step is not started.
- Check: `dv/verif/scripts/run_xsim_frame_power_ctrl.ps1` PASS with
  `DSM_FRAME_POWER_CTRL_PASS`. Full frontend bit-true regression after the
  local-CE change remains pending.
- Low-power evidence audit: these routed projects prove timing closure, not a
  power-reduction percentage. Their OOC wrappers tie `core_enable` high, so
  vectorless power never models a normal IDLE/DRAIN workload, and the generated
  `lp_ingress_enable` is not yet connected to AXI/FIFO acceptance. Classify the
  implementation as frame-safe local activity gating pending full integration,
  transition regression, and matched baseline/LP SAIF measurements.
- Implemented the next low-power integration revision: OOC tops now expose a
  real `run_request`; LP ingress gates AXI acceptance; the controller owns CDC
  enable through DRAIN; and CDC has an explicit `core_drain` condition so a
  legal end-of-run empty FIFO is not reported as streaming underflow.
- Added `tb_tid32_thermo_axis_lp_power.sv`, its XSim/SAIF launcher, a routed-DCP
  SAIF power reporter, and `syn/run_lp_power_ab.ps1`. The flow uses identical
  useful transactions for baseline/LP continuous, burst, and long-idle cases,
  requires output-count/digest equality before power analysis, implements each
  mode once, reopens a clean DCP per workload, and reports SAIF matched-net
  coverage and dynamic-power reduction.
- Execution is pending rather than PASS: Windows `xvlog` currently terminates
  before RTL parsing with `-1073741790`, while Rocky WSL/VCS fallback could not
  be accessed because the host escalation service failed. The XSim controller
  launcher was hardened to check every tool exit status, exposing that its
  apparent earlier rerun had reused a stale PASS log. Existing LP routed DCPs
  are explicitly pre-revision evidence and must be rebuilt.
- Hardened the matched-SAIF experiment contract: the continuous case now sends
  512 no-bubble AXI beats; every baseline/LP pair uses the same fixed
  core-clock observation window; comparison includes accepted words, output
  words, output digest, and observation cycles; and the power flow rejects
  Vivado SAIF design-net coverage below 80%. PowerShell parsing and
  `git diff --check` pass. A fresh EDA run remains blocked because the current
  Windows tool process exits before emitting version or compile output and the
  external-execution approval service did not grant a runnable session.
- Diagnosed the thermo3/thermo5 `xelab` failure from the generated logs. It was
  a launcher file-handle collision, not an RTL elaboration error: PowerShell
  occupied `xelab.log` through `*> xelab.log` while Xilinx `xelab` attempted to
  open its own default log of the same name. Updated the activity launcher to
  use native `-log xelab.log` and `-log xsim.log` arguments with no shell
  redirection. The user's normal terminal must perform the post-fix smoke run
  because EDA executables still terminate before logging in the restricted
  agent process.

2026-09-27
- Added a sparse-TDD activity workload consisting of four frame-safe short
  grants separated by deterministic idle intervals. XSim/SAIF generation
  passes for thermo3 and thermo5 baseline/LP pairs with identical accepted
  words, output words, digest, and observation cycles; only LP completes with
  no underflow, as intended by the drain protocol. Routed power reporting is
  still running and no new reduction percentage is claimed yet.
- Added `run_tid32_thermo_sku_matrix.m` and
  `run_ooc_tid32_thermo_sku_matrix.ps1` for the fair 18-SKU
  thermo/interpolation/identity-DPD matrix. A thermo5/2-tap/1-tap algorithm
  smoke passed three held-out seeds with zero raw-word mismatches. Full MATLAB
  and independent full-routed OOC matrices were launched; pending rows remain
  pending rather than inferred from default PPA.

## 2026-10-07 10:44 SGT - Mapped ASIC result and equivalence retest

DC mapped synthesis completed PASS at runs/thermo5_asic_retest_20261006_2016:
unmapped_cells=0, zero macros/blackboxes, 544463 cells (170605 sequential),
cell area507779.648216 library units. Actual mapped Verilog/DDC/SDC/SVF and
reports exist. Original DC source before/after hashes match. Dual-domain
pre-layout TT setup slack: clk125 +6.79ns, clk218 +1.76ns; reported hold
minimum rounds to0.00ns, no setup/hold violating paths. check_timing reports
no missing input delays or unconstrained endpoints in its selected checks.
Electrical/constraint signoff is NOT PASS: one rd_bin_q[3] max-capacitance
violation and a zero max_leakage_power target violation remain. High-fanout
modeling/ideal clocks and assumed parent I/O budgets remain limitations.
Do not quote library area as square micrometres without the unit basis.
Architectural ideal limits:1.75G complex input samples/s,7G interpolated
samples/s,14G code bits/s per plane; these are not measured sustained rates.

Initial Formality failed before verification on unsupported read_verilog -sv.
Corrected syn/asic/fm_thermo5_frozen.tcl to read_sverilog -r and report_status
using installed command manuals; canonical RTL is unchanged. Preserved
fm_shell_initial_option_failure.log and flow_manifest_mapping_initial.json.
Fresh equivalence-only retest on2026-10-07 fails License Failure(-16):
Not authorized for feature Formality. No RTL/netlist equivalence result
exists; latest flow_manifest.json is FAIL for the equivalence-only attempt.
The restored-license DV CI37462007850 remains PASS at its recorded commit.
Next: restore permitted Formality feature authorization, rerun equivalence
against this mapped netlist/SVF, and close the cap/leakage constraint items.
Do not rerun the completed multi-hour synthesis just for the FM option fix.

## 2026-10-08 12:48 SGT — bounded XPM FWFT reset attempt

- Changed: added read-only FWFT state/reset observation and a plusarg-gated
  legal reset-phase target in `dv/uvm/agent/interfaces/thermo5_sku_if.sv`,
  `dv/uvm/tb/thermo5_sku_uvm_tb.sv`, and
  `dv/uvm/tests/thermo5/thermo5_sku_corner_tests.svh`.
- Reason: test whether a legal common public reset can hit the remaining XPM
  `stage1_valid->invalid` FSM transition without force/deposit.
- Checks: VCS XPM baseline bittrue PASS (56 words/four planes); directed common
  reset test PASS after observing `stage1_valid` with `rd_rst_i=0`, then complete
  56-word/four-plane replay; same-binary URG before/after PASS. Exact transition
  remained Not Covered (7/9 transitions before and after). Experiment-only
  total score 72.07% -> 72.24%; not a full regression score.
- Evidence: `runs/thermo5_xpm_fwft_reset_attempt_20261008/` and exact JSON delta.
  Frontier and exact-bin follow-up updated. No RTL/vendor source or waiver
  changed; FWFT target remains OPEN.

## 2026-10-08 12:58 SGT — latest-source frozen regression and exact XPM merge

- Checks: full frozen generic/XPM regression PASS and 131075-word four-plane
  gap closure PASS after the read-only FWFT observation edit. RTL/DV digest:
  `0e1d0d9040bb4f7aba2905295cf7f117d432a2fdf1b2ebfe38300674ca1089f8`.
- Raw generic/XPM DUT scores: 87.49% / 80.27% after closure; final XPM is
  80.29% after core-first release. Core-first and FWFT-target resets both ran
  on the new baseline XPM `simv`; no VDB from another binary was merged.
- Exact same-binary results: wrapper line 52 tuple `1/0` changed Not Covered to
  Covered; line 57 tuple `1/1/1/0`, line 59 tuples `1/0/1/1` and `1/1/1/0`, and
  FWFT `stage1_valid->invalid` remain OPEN. FWFT remains 8/9 transitions.
- Evidence: `runs/thermo5_frozen_regression_fwftmon_20261008/manifest.json`,
  `runs/thermo5_gap_closure_fwftmon_20261008/closure.json`, and
  `runs/thermo5_gap_closure_fwftmon_20261008/exact_final_delta.json`.
  Adjusted score not recomputed; no waiver/exclusion added. Hosted current-source
  CI remains unrun.

## 2026-10-08 23:00 SGT - Graduate DV closure refresh and bit22 run

- Updated `docs/verification/thermo5-frozen-sku-signoff-plan.md` with the
  current-source raw/adjusted coverage, scope limits, package digest, and links
  to the exact bin ledger and four-fault detection record. Added a current
  status pointer in `dv/uvm/sim/README.md` so historical score tables are not
  mistaken for the latest result. Updated `execution-frontier.md` with this
  active experiment.
- Confirmed the local licensed one-command package report is PASS for current
  RTL/DV digest `0e1d0d9040bb4f7aba2905295cf7f117d432a2fdf1b2ebfe38300674ca1089f8`
  (202 source files); this is a dirty-worktree local result, not hosted CI.
- Generated `runs/thermo5_bit22_oracle_20261008/` for 4,194,309 output words.
  Before generation, the independent integer model matched all eight files of
  the 2,097,158-word MATLAB-validated fixture. Generic/XPM VCS full-chain
  bit22 tests are running on the same-source compiled binaries with seeds
  610078/610079; their coverage is not credited until scoreboard, reset, and
  same-binary URG gates pass.
- Remaining limits: reachable high counter directions above bit22, four
  generic interpolation line/branch bins, XPM vendor/FWFT bins, and
  board/GT/system signoff remain open. No exclusions or RTL changes were made.

## 2026-10-08 23:47 SGT - Bit22 generic/XPM closure and report refresh

- Changed: added `tools/hw/thermo5_long_counter_delta.py` to expand same-source
  URG toggle ranges and require a both-direction hit for all 16 instances of a
  selected DPD sample-counter bit. Refreshed the frozen-SKU signoff matrix,
  reachability ledger, DV portfolio, simulation README, and execution frontier.
- Checks: generic seed610078 and real-XPM seed610079 passed 4,194,309 ordered
  four-plane words with zero UVM errors/fatals; both passed the public-reset
  check clearing all16 DPD counters. Same-source URG merges passed. Exact
  delta audit hit `sample_count[22]` both ways in 16/16 lanes for both FIFO
  models. Latest raw DUT coverage is generic87.16%, XPM80.12%; no exclusion was
  added. `python -m py_compile tools/hw/thermo5_long_counter_delta.py` passed.
- Evidence: `runs/thermo5_bit22_oracle_20261008/`,
  `runs/thermo5_frozen_regression_fwftmon_20261008/`, and
  `runs/thermo5_bit22_urg_20261008/`. Adjusted scores remain the reviewed
  bit21-only view and are not paired with the bit22 raw report.
- Remaining: bits31:23 (288 reachable directions/FIFO), four generic
  interpolation line/branch bins, XPM vendor/FWFT residual bins, hosted CI,
  and system/GT/board signoff remain open. No RTL or testbench behavior changed.

## 2026-10-10 14:27 SGT - Local build-artifact cleanup and Git hygiene

- Added ignore rules for local `runs/`, `syn/out/`, and root `verif/out_xsim_*`
  products. These paths contain generated databases and experiment outputs;
  reviewed summaries/reports and rerun scripts remain the shareable record.
- Inventory identified about 3.2 GiB of re-creatable simulator/project caches
  and old Vivado outputs. The environment rejected the recursive deletion
  command, so no local generated files were removed. All run-level reports,
  MATLAB vectors, routed checkpoints, ASIC netlists/LEC evidence, and the two
  report sets referenced by `docs/THERMO3_THERMO5_ROUTED_PPA.md` remain intact.
- Validation: path-scoped cleanup inventory and `git diff --check`; no RTL or
  testbench behavior changed. A project-wide regression was not rerun because
  only ignore rules and documentation changed.

## 2026-10-12 12:02 SGT - AXI-Lite UVM functional coverage closure

- Changed: expanded `thermo5_sku_axil_config_test` with PA backpressure,
  post-traffic common-reset/default readback, busy-commit rejection, DONE W1C,
  all coefficient shadow-register read/write paths, byte strobes, and unmapped
  address DECERR checks. Added an AXI-Lite illegal-frame negative test and the
  reusable `thermo5-axil-vcs-regression` Make target. Updated the UVM README and
  execution frontier.
- Checks: generic and real-XPM AXI-Lite VCS regression each passed the positive
  56-word/four-plane MATLAB bit-true test and expected illegal-frame assertion
  plus reset recovery; zero UVM warnings/errors/fatals. Both same-binary URG
  merges report 100.00% functional groups. Positive-test counters now report
  one public reset reassertion and five PA-stall cycles. `git diff --check` was
  run after edits.
- Raw code coverage is not 100% and is not represented as such. The AXI-Lite
  top-level instance reports generic score80.05 (line90.75, condition72.00,
  toggle74.48, FSM66.67, branch76.39) and XPM score77.16 (line80.07,
  condition66.38, toggle73.36, FSM78.79, branch64.39); XPM includes vendor
  hierarchy. The AXI-Lite config-register module line coverage is98.12%; its
  remaining source lines are a valid-parameter guard, an unreachable default
  selected by the coefficient-read helper's caller, and the intentional
  mailbox-corruption error guard. These are not blanket-waived or forced into
  the legal functional database. Run evidence is under
  `runs/thermo5_axil_covclose2_generic_20261012/` and
  `runs/thermo5_axil_covclose2_xpm_20261012/`.
- Remaining: raw code coverage100% is OPEN; VCS-UVM fault-injection, full frozen
  SKU code-coverage gaps, CDC/RDC, routed timing for the optional wrapper, and
  parent/GT/board signoff remain separate tasks.

## 2026-10-12 18:08 SGT - Generic bit23 long-stream coverage closure

- Checks: current-source generic VCS/UVM long-counter test seed610080 PASSed
  8,388,611 four-plane bit-true output words, signed endpoints, and reset of
  all16 lane counters; UVM_ERROR/UVM_FATAL=0. Same-binary URG before/after
  reports and the exact delta helper confirm `sample_count[23]` toggles both
  directions in all16 generic DPD lanes.
- XPM seed610081 is still running; no cross-FIFO merge was made. The per-bit
  audit reports bits24-31 still unhit in this run and open/reachable. Its narrow
  raw hierarchy percentage is not a full regression result. No bins were
  waived. Raw code coverage100% remains open.
- Evidence: `runs/thermo5_bit23_vcs_generic_20261012/` and
  `docs/verification/thermo5-bit23-counter-closure-20261012.md`.

## 2026-10-12 13:02 SGT - AXI-Lite exception coverage and synthesis retry

- Changed: added directed checks for zero-strobe CONTROL/STATUS writes, legal
  AR backpressure while R is stalled, the coefficient-read helper default,
  illegal `MAX_TAPS=0/5` elaborations, and a mailbox-corruption negative test.
  Updated the coverage ledger, UVM README, execution frontier, and closure
  record. No URG exclusions were applied.
- Checks: licensed VCS generic and real-XPM AXI-Lite focused regressions PASS;
  positive four-plane/56-word bit-true run, illegal-frame and mailbox-fault
  tests pass with expected RTL error detection; separate invalid-parameter
  test passes for both bounds. Merged functional covergroups are 100%.
  `git diff --check` passes (only existing line-ending warnings).
- Coverage: targeted three-test raw full-hierarchy URG is generic 74.54% and
  XPM 74.43%. In `thermo5_dpd_axi_lite_cfg`, line/condition/toggle/branch are
  99.38/95.95/33.50/97.50%. Reachable boundary tuple and coefficient-bank
  toggles remain open; fixed-parameter and protocol-invariant candidates are
  not blanket-waived. This is not 100% raw code coverage.
- Synthesis: repeated optional-wrapper OOC synthesis. Both runs wrote a
  synthesized checkpoint and utilization report, but the Vivado launcher
  returned nonzero with `Failed to load feature 'vivado'`. Independent Vivado
  reopen/report on the retry DCP exited 0. Resources: 71,537 LUTs, 52,255
  registers, 1,936 DSPs, 334.5 BRAM tiles. No routed checkpoint, WNS/WHS, or
  parent I/O signoff was produced; launcher exit handling remains open.

## 2026-10-13 10:42 SGT - Generic bit24 URG and XPM bit24 restart

- Checks: the saved generic seed610704 VDB was merged with its same-binary
  baseline and passing regression VDBs. URG and the exact `sample_count[24]`
  delta audit completed with exit0; all16 generic `.u_dpd` lane counters show
  both toggle directions. The merged raw generic hierarchy score is87.01%
  (line87.09, condition76.46, toggle85.50, FSM100, branch73, assertion100).
- XPM license: a fresh 56-word bit-true smoke on the existing XPM binary,
  seed610709, passed with four-plane bit-true output and zero UVM warnings,
  errors, or fatals. A new detached XPM long run is active with seed610708 and
  VDB `cov_thermo5_sku_long_counter_test_seed610708.vdb`; an automatic
  finalizer will run the separate XPM URG merge and 16-lane bit24 audit after
  the long test completes.
- Evidence and launch/status scripts are under ignored
  `runs/thermo5_bit24_oracle_20261012/` and the XPM run directory. Earlier
  XPM VDBs from seeds610705-610707 remain excluded. Bits25-31 and raw100% code
  coverage remain open. No RTL, MATLAB arithmetic, or test expectations
  changed.

## 2026-10-13 10:50 SGT - XPM bit24 local-input restart

- Diagnosis: the first fresh XPM attempt, seed610708, was blocked in WSL
  `p9_client_rpc` while streaming 2.5 GB of vectors from an external mounted
  drive; after 47 CPU
  seconds it was stopped (exit255), and its partial VDB is explicitly
  excluded. No functional failure was observed.
- Change/check: copied the eight unchanged oracle `.mem` inputs to
  `/tmp/thermo5_bit24_xpm_610710/vectors` on WSL ext4 and started seed610710
  with a new VDB. The simulator entered `thermo5_sku_long_counter_test`; the
  process was runnable with CPU time advancing, unlike the prior 9P-bound
  attempt. The detached finalizer will run XPM-only URG and the exact 16-lane
  bit24 toggle audit on a passing long stream.
- Remaining: seed610710 long-stream, URG, and per-lane audit are pending. No
  XPM bit24 PASS or overall100% raw coverage is claimed. The earlier short
  XPM smoke seed610709 and generic bit24 URG/audit remain PASS.

## 2026-10-13 20:15 SGT - AXI-Lite coverage and verification closeout

- Changed: refreshed the AXI-Lite verification closeout, frontier and control
  architecture status. Added exact waiver-ledger rows for the formally proven
  successful-write case default and the frozen `MAX_TAPS=4` elaboration guard;
  the existing line-88 waiver remains the only prior waiver. No functional RTL
  behavior or coverage database was altered. Corrected the simulation-only
  reset assertion to avoid checking stale pre-NBA state during asynchronous
  reset assertion on a clock edge.
- Checks: VCS generic and real-XPM tap4 identity tests passed (seeds610160 and
  610162); nonlinear memory-DPD coefficient tests passed (610161 and610163),
  each with 56 four-plane MATLAB bit-true words and zero UVM errors/fatals.
  AXI-Lite write/read/reset functional covergroups are100% for both builds.
  Current merged raw module URG is98.21% (line99.38, condition95.95,
  toggle100.00, branch97.50). Legal line315 tuple tests were separately
  confirmed; low16 coefficient payload toggles are closed. VC Formal proves
  3/3 assertions. Invalid `MAX_TAPS=0/5` tests observed their expected errors.
  Current-source XSim tap4 generic/XPM passed; required P0 is7/7 and IP smoke
  passed. `git diff --check` was run after the edits.
- Limitations: the integrated raw URG remains98.21%; supplemental standalone
  reset-window VDB cannot merge because its hierarchy differs. The high-
  coefficient nonlinear XSim run terminated with an XSim kernel exception at
  6.41us (not a DUT mismatch); VCS passes the same vector. Full Vivado OOC
  reached route but failed setup and stopped before CDC/report finalization;
  the timing-driven rerun is active. The 10ns bundled-data constraint is
  provisional. Integrated reset/CDC/RDC and
  routed STA are not signed off. No blanket coverage waiver or adjusted100%
  score is claimed.
- Evidence: `runs/thermo5_axil_final_vcs_{generic2,xpm2}_20261013/`,
  `runs/thermo5_axil_cfg_formal_final_20261013/`,
  `runs/thermo5_axil_cfg_unit_20261013/`, and
  `runs/thermo5_axil_close_ooc_full_20261013/`.

## 2026-10-14 15:34 SGT - AXI-Lite checkpoint OOC route attempt

- Changed: refreshed the active execution frontier and AXI-Lite architecture
  status with current implementation evidence. No RTL or verification behavior
  changed.
- Checks: resumed current-source `optimized.dcp` using
  `syn/run_route_ooc_thermo5_axil_from_checkpoint.ps1` in
  `runs/thermo5_axil_route_resume_20261014_1405/`. `place_design` completed
  with 0 errors/0 critical warnings and one high-congestion warning, saving
  `placed.dcp`. `phys_opt_design` completed with 0 errors/0 critical warnings
  and eight ordinary warnings, saving `physopt.dcp`. Pre-route DRC passed with
  zero errors. Placement WNS was -0.577 ns; phys-opt estimated WNS/TNS was
  -0.592/-19.509 ns; the intermediate routing summary was
  WNS/TNS/WHS/THS=-0.588/-13.508/-0.015/-0.060 ns. The router estimated
  congestion level 6 and entered rip-up/reroute Global Iteration 0.
- Limitations: the route was stopped when Windows available memory fell to
  about 0.60 GB. Memory recovered after stopping. `placed.dcp`, `physopt.dcp`,
  and the Vivado log are preserved; no routed checkpoint, final route status,
  or final WNS/WHS exists. OOC part-pin and parent I/O-delay constraints remain
  incomplete. This attempt is not a routed timing PASS or physical signoff.

## 2026-10-14 15:38 SGT - XPM counter bit24 coverage closure

- Changed: updated the current verification frontier and bit24 closure record.
  No RTL, oracle data, or coverage database was modified.
- Checks: existing licensed VCS/UVM XPM seed610710 completed with exit0 and
  PASSed 16,777,222 four-plane bit-true output words, all16 counter resets,
  signed endpoints, and zero UVM warnings/errors/fatals. Its same-binary XPM-
  only URG and exact 16-lane audit completed with exit0; all16 DPD lanes saw
  both sample-count bit24 directions. Raw XPM hierarchy score after merge is
  80.18% (line76.99, condition67.89, toggle82.91, FSM90.91, branch62.37,
  assertion100). Generic bit24 had already closed at87.01% raw score.
- Limitations: reachable bits25-31 remain OPEN (224 directional misses per
  FIFO). The XPM FWFT transition and unrelated generic/XPM code-coverage gaps
  remain open; this is not raw100% code-coverage closure.
- Evidence: `runs/thermo5_bit23_vcs_xpm_20261012/` and
  `runs/thermo5_bit24_oracle_20261012/finalizer_610710_launcher.log`.

## 2026-10-14 16:32 SGT - AXI-Lite routed OOC continuation

- Changed: extended the checkpoint route helper with an explicit `-NoPsir`
  option and refreshed the AXI-Lite physical-status notes. No RTL or functional
  behavior changed. PowerShell syntax parsing and `git diff --check` passed.
- Checks: two timing-driven continuations from the saved physopt checkpoint
  reached Phase 8.2; both were deliberately interrupted when available RAM
  reached 0.36 GB and 0.33 GB. Intermediate WNS/TNS/WHS/THS was
  -0.630/-23.610/+0.027/0.000 ns. A `Quick -no_psir` route then completed with
  zero routing errors; all 209,406 routable nets are fully routed and
  `routed.dcp`, timing, route-status, and utilization reports were generated.
- Result/limits: Quick-route WNS/WHS=-4.240/-0.019 ns (FAIL_SETUP). Because
  Quick is non-timing-driven, it is not timing signoff. The current wrapper
  lacks I/O delays on 527 inputs and 308 outputs; parent-level timing is open.
  The prior full timing-driven OOC also failed setup at WNS=-0.630 ns. Resume
  timing-driven route only with sufficient RAM headroom; no PASS is claimed.
- Evidence: `runs/thermo5_axil_route_resume_20261014_1405/`,
  `runs/thermo5_axil_route_resume_20261014_1545_runtimeopt/`,
  `runs/thermo5_axil_route_resume_20261014_160131_no_psir/`, and
  `runs/thermo5_axil_route_resume_20261014_161911_quick/`.

## 2026-10-14 22:41 SGT - DSP/TID timing optimization and OOC rerun

- Changed: retimed the existing memory-DPD gain reduction across s5/s6 in
  `rtl/dpd/dpd_memory_poly.v`, reusing s7 for complex products; replicated the
  TID I/Q feedback state into local four-row banks in
  `rtl/tx_bandpass_if/tid32_cartesian_fs4_gt_tx.sv`. Intended arithmetic,
  output ordering, and total pipeline latency are unchanged. Added optional
  timing report output to `syn/validate_thermo5_axil_checkpoint.tcl`.
- Verification: required P0 XSim 7/7, IP smoke, current-source 56-word generic
  and real-XPM AXIL tests, tap4 identity tests, and nonlinear DPD VCS/UVM tests
  on generic/XPM all passed; four-plane output matched MATLAB with zero UVM
  warnings/errors/fatals. `git diff --check` passed.
- OOC: `run_ooc_all_dsm.ps1 -Part xc7z020clg400-1` completed (launcher exit0),
  with 12/14 configurations PASS. `p0_ooc_mb_ef2` failed timing at WNS=-0.093 ns
  and `p0_ooc_mb_mash22` at WNS=-0.688 ns. These are separate small DSM tops.
  Full reports are in
  `syn/reports/ooc_xc7z020clg400_1_20261014_221303/summary_all.csv`.
- Thermo5 AXIL synthesis created and separately reopened a 56.3 MB DCP
  (83,557 LUT, 84,847 FF, 1,936 DSP48E2, 6.5 BRAM tiles); the original
  synthesis launcher returned nonzero after saving the DCP. The unplaced
  diagnostic WNS=-0.734 ns is not route timing. Placement saved only
  `runs/thermo5_axil_timing_opt_place_physopt_20261014/optimized.dcp` and was
  stopped at 1.24 GB available RAM. No placed/physopt checkpoint or timing-
  driven route exists for this RTL. After the small OOC suite, available host
  memory was about 8.3 GiB, below the observed need for a safe large-design
  placement/route retry.
- Limits: previous thermo5 routed baseline remains FAIL_SETUP at WNS=-0.630 ns;
  the modified RTL is not timing-signed off. Parent XDC still uses provisional
  budgets and omits delay on 527 inputs/308 outputs in the AXIL OOC report.
  Real parent I/O constraints remain OPEN pending actual clock source,
  producer Tco, receiver setup/hold/capture budgets, and SI5341 configuration.

## 2026-10-16 - Thermo5 DV tree organization

- Changed: grouped focused AXIS/FIFO, TID32, and raw64 tests under
  `dv/verif/block/`; grouped thermo5 full frontend, four-plane, and serializer
  loopback tests under `dv/verif/subsystem/tx_frontend/`. Updated runner paths,
  regression/readme navigation, reset/CDC evidence references, and the physical
  migration map. Added a missing standalone TID32 MATLAB vector generator so
  its existing block test is runnable; no RTL or bit-true arithmetic changed.
- Cleanup: removed obsolete non-thermo5 block/subsystem documentation and
  generated vectors from this focused branch; the multi-SKU source remains on
  `main`. Preserved ignored local simulator/build output by archiving it under
  `runs/local_dv_artifacts_20261016/`.
- Checks: generic/XPM AXIS CDC, frame-power, XPM FIFO reset, reset-release
  audit, TID32 Cartesian bit-true, thermo5 frontend, four-plane multi-PA,
  raw64 continuous TX, serializer loopback, and frozen 56-word full-chain XSim
  all PASS. Additional structural/path checks and `git diff --check` are part
  of final review.
- Limitations: these checks validate the reorganized directed-DV sources; they
  do not change the separately reported UVM coverage status or close parent
  CDC/RDC, physical GT/board, or parent I/O timing signoff.
# 2026-10-16 — Split thermo5 AXI-Lite register and integration tests

- Extracted AXI-Lite register-map/protocol checks from the full configuration
  stream test into `thermo5_sku_axil_register_access_test`; it exercises ID,
  STATUS, TAPS, all coefficient words, AW/W skew, WSTRB, DECERR/SLVERR, and
  response backpressure without sending AXI-Stream payload.
- Kept the commit/mailbox/frame-boundary/PA-stall/reset/bit-true scenario as a
  separate wrapper integration test. Existing coefficient-image, tap-4,
  nonlinear-image control-only, boundary-phase, mailbox-fault, and illegal
  frame scenarios remain individually named.
- Added `docs/verification/thermo5-test-level-matrix.md` to map each tested
  block and subsystem to stimulus, intent, expected result, and current limits.
- Checks: VCS compile PASS; full generic `thermo5-axil-vcs-regression` PASS,
  including register-only, default integration, coefficient transport,
  nonlinear-image control, tap-4 identity, boundary phase, expected negative
  frame/mailbox checks, parameter guard and URG merge. All UVM positive tests
  report zero UVM_ERROR/FATAL; negative RTL assertions are explicitly expected
  and the runners verify them. Run output is
  `runs/thermo5_axil_refactor_suite_retry_20261016/`. XPM has not been rerun
  after this UVM test extraction.
- Limits: nonlinear DPD arithmetic remains without a matching bit-true oracle;
  current tests do not close parent-level CDC/RDC, physical GT, or board output.

## 2026-10-18 - Thermo5 full-IP UVM scenario file split

- Changed: extracted shared setup/check helpers into
  `thermo5_sku_base_test.svh`, left the nominal test in
  `thermo5_sku_bittrue_test.svh`, and moved each of the ten full-IP corner UVM
  test classes from `thermo5_sku_corner_tests.svh` into its own source file
  under `tests/thermo5/full_ip/`. Retained the old corner file as an include
  hub; public test class names and regression targets are unchanged. Added a
  scenario README and updated `dv/uvm/README.md`.
- Checks: structural source/class/include-order check and `git diff --check`
  PASS. VCS compile was attempted from Rocky WSL but the license server
  connection failed before a simulator executable was produced; no VCS/UVM
  PASS is claimed.
- Limits: no RTL or test behavior changed. Re-run generic and XPM full-IP UVM
  regressions in a licensed environment to validate simulator preprocessing,
  compile, and runtime after the source split.

- RTL datapath and fixed-point behavior were not changed by this refactor.

- Simulation artifacts remain under ignored `runs/`; only source, runner,
  and documentation changes are part of this update.
# 2026-10-19 - Split thermo5 formal harnesses by proof topic

- Split combined formal wrappers into reset, DPD counter, generic CDC/gearbox,
  DPD identity, identity lemma, interpolator-bound, and XPM FIFO sources.
- Updated focused Tcl/Python runners, coverage-reason citations, formal README,
  and reset audit documentation to use the new topical sources.
- No RTL behavior changed. The first split identity run found obsolete s6
  product references left behind after the Oct15 datapath pipeline retiming;
  these are now aligned to the current s7 products and two redundant
  product-delay checks for the removed stage were dropped.
- Checks: fresh VCF PASS for reset, bounded/unbounded counter, generic CDC,
  interpolation bounds, XPM reset, and XPM residual. Identity has 5 proven and
  13 inconclusive assertions; FWFT state legality is proven, but its reset-
  transition cover is inconclusive. Manifests are under
  `runs/thermo5_formal_harness_split*20261019/`.
- Limitations: proof scope remains limited to the harness assumptions and
  parameters documented in each run; this does not sign off whole-chip CDC/RDC.

## 2026-10-25 - Add and run thermo5 VCU118 synthesis-only flow

- Added `syn/run_synth_thermo5_vcu118.ps1` and its Tcl flow for the frozen
  no-AXI-Lite AXI-Stream top on `xcvu9p-flga2104-2L-e`; documented its scope in
  `syn/README.md`.
- Checks: PowerShell parser and `git diff --check` PASS. Vivado 2026.1 synthesis
  PASS; 44,444 LUTs, 53,517 FFs, 496 DSP48E2, 6 RAMB36E2 + 1 RAMB18E2, 0 URAM.
  Synthesized timing estimate at 125/218.75 MHz: WNS +1.140 ns, WHS +0.039 ns.
  Vivado reported 201 warnings, 0 critical warnings, 0 errors. Full log,
  checkpoint, utilization, timing, and check-timing reports are in
  `runs/thermo5_vcu118_synth_retry2_20261025_2132/`.
- Limitations: this is synthesis-only OOC evidence; 570 inputs and 264 outputs
  have no I/O delays. It does not include placement/routing, VCU118 board I/O,
  or the ZU15EG-specific GT parent. The memory-inference and DPD set/reset
  warnings need review before promoting the mapping.

## 2026-10-30 00:23 SGT - Establish product-scoped Thermo5 TX coverage baseline

- Audited the stacked PR #2 → #3 → #4 → #5 dependency chain and the Gate 3
  source/artifact manifest. All 84 source hashes and 22 individually hashed
  artifacts match their PR #5 contents. Five of 12 historical directory-tree
  hashes do not reproduce; exact observed digests and limits are documented
  in `thermo5-tx-coverage-closure.md` and its evidence JSON.
- Scoped VCS coverage to `thermo5_sku_uvm_tb.dut`; added a test-only
  `DPD_MAX_TAPS` override and a one-tap identity configuration check matching
  the actual GT-parent settings. The RTL algorithm and RX/AI-DPD were not
  changed. Candidate 2/4-tap DPD and PAIR_LOOKAHEAD remain separate reports.
- Checks: five selected AXI-Lite product-config VCS tests PASS with zero UVM
  errors/fatals; VCS V-2023.12-SP1 / URG generated raw product coverage.
  Product raw score is 75.96% (line 3190/3796, condition 579/846, branch
  440/637, toggle 82919/104478, FSM 13/13 states and 15/22 transitions,
  assertion score 86.67%). Eight functional groups score 97.97%; no waiver
  or exclusion is applied. Python coverage-gate syntax and source-hash audit
  pass; strict mode correctly remains open (`RAW_100_OPEN`) and rejects an
  active exclusion directive.
- Evidence and commands: `docs/verification/thermo5-tx-coverage-closure.md`,
  `docs/verification/thermo5-tx-product-coverage-evidence.json`,
  `runs/thermo5_tx_product_axil_cov_20261030/` (ignored local VDB/log/report),
  and the separate candidate report under
  `runs/thermo5_tx_candidate_cov_20261030/`.
- Remaining: complete Functional Coverage and eligible code closure in Tasks
  4–6; audit the five historical directory digest mismatches without rerunning
  full regressions; real XPM, GT Wizard/raw64, and physical FPGA evidence are
  unavailable in this Linux baseline.

## 2026-10-30 12:22 SGT - Continue Thermo5 TX Linux coverage closure Tasks 4-6

- Added a legal AXI-Lite reset sweep that hits all five previously missing
  Generic CDC residual FSM transitions, with five public reset epochs and a
  post-reset four-plane identity replay. Added the test to the UVM package and
  Linux Make targets; RTL and frozen TX algorithms are unchanged.
- Reused the five selected product VDBs from PR #6 and merged the reset-sweep
  and one-tap coefficient-transport runs only. Product Raw URG is 81.95%
  aggregate; FSM is 13/13 states and 22/22 transitions. Functional URG is
  170/174 raw bins (97.97% average group score); adjusted code coverage equals
  raw, with zero approved waivers and exclusions. The fail-closed gate returns
  `RAW_100_OPEN`.
- Added a separate expected-negative AXI-Lite assertion report, EF2 Formal
  evidence, retained Generic CDC Formal evidence, and a PA0 bit-true scoreboard
  mutation run. DPD identity Formal and dedicated frame-tail reachability remain
  open; fresh CDC rerun was blocked by the license server. Candidate DPD and
  PAIR_LOOKAHEAD remain separate from the product coverage merge.
- Updated `thermo5-tx-linux-coverage-closure.md` and its evidence JSON,
  linked the current product result from the historical coverage signoff,
  refreshed the execution frontier, and recorded exact artifact hashes.
- Checks: reset-sweep UVM PASS (seed 610802; five resets, 56 post-reset
  four-plane words); one-tap coefficient transport UVM PASS (seed 610803; 56
  four-plane words); illegal-frame expected assertions observed separately
  (seed 610804); PA0 checker mutation caught (seed 610805); EF2 VC Formal PASS
  (6/6 assertions, 3/3 covers); prior exact Generic CDC proof retained (7/7,
  9/9); coverage gate `RAW_100_OPEN`; JSON parse and evidence-consistency checks pass,
  as do the fail-closed gate re-evaluation and `git diff --check`.
- Limits: line/branch/condition/toggle closure remains open; DPD identity
  arithmetic proof remains inconclusive; fresh CDC Formal rerun could not
  reach setup; real XPM/GT Wizard, routed FPGA PPA, and physical QAM256 BER are
  unavailable. The Python worst-case campaign is a model screen without a
  defined product BER/BLER acceptance target.

## 2026-10-30 12:29 SGT - Record blocked boundary-phase coverage attempt

- Attempted the legal AXI-Lite boundary-phase test at seed 610806 to continue
  Task 4 branch closure after opening PR #7.
- VCS exited 255 before UVM started because the license server could not be
  reached. No coverage result was produced and the attempt VDB was not merged.
- Preserved the invocation, simulator output, and exit status under the ignored
  `runs/thermo5_tx_product_axil_reset_cov_20261030/boundary_phase/` directory;
  indexed the log hashes in the machine-readable evidence.
- The product Raw coverage remains unchanged at 81.95% aggregate and the gate
  remains `RAW_100_OPEN`. Further VCS branch/condition/line/toggle closure
  requires a working license service.

## 2026-10-30 13:01 SGT - Resume licensed TX coverage closure

- After VCS/VC Formal license recovery, reran the blocked AXI-Lite boundary
  phase at seed 610806 and exercised offsets 1/2/4/8/16/32, RUN+COMMIT with
  AW/W skew, source gaps before beats 8 and 20, and six RUN-relative COMMIT
  delays. All 16 legal cases passed the four-plane bit-true checker with zero
  UVM errors/fatals. No RTL, RX, AI-DPD, or frozen TX algorithm changed.
- Added the six RUN-relative COMMIT VDBs to the positive product Raw merge
  and regenerated URG, the exact raw denominator/gate, and source-linked gap
  ledger. The merge contains 23 positive simulation VDBs plus the compile
  VDB. One condition bin was newly hit by RUN+COMMIT overlap; the later delay
  sweep did not change aggregate code counters. Current Raw is 81.97%:
  line 3,190/3,796, condition 582/846, branch 440/637, toggle
  86,951/104,478, FSM states 13/13 and transitions 22/22. Functional raw
  coverage remains 170/174 bins, with 170/170 applicable positive bins hit.
  Raw equals adjusted; zero approved waivers and exclusions; gate
  `RAW_100_OPEN`.
- Audited the EF2 `PAIR_LOOKAHEAD` branch against the actual GT-parent
  parameter chain. The four product instances inherit the module default 0;
  their unhit line-231 true-arm bins remain in the denominator as
  `OPEN_CONFIGURATION_REVIEW`. No exclusion or waiver was applied, and the
  candidate branch remains separately reported.
- Fresh Generic CDC VC Formal passes 7/7 assertions and 9/9 covers with zero
  black boxes in 56.67 seconds. Identity DPD Formal completed but remains
  inconclusive: 1/5 assertions proven, 4/5 inconclusive, 4/4 covers hit,
  zero black boxes. A second run with 2-minute per-property and 6-minute
  total effort limits reached max effort after 367.39 seconds with the same
  four assertions inconclusive and no counterexample. Identity remains OPEN;
  no DPD bins are waived.
- Refreshed `thermo5-tx-linux-coverage-closure.md` and its evidence JSON,
  updated the historical coverage-signoff landing note and execution frontier.
  Evidence hashes cover the latest URG report, gate, gap ledger, VDBs, and
  fresh formal reports.
- Checks: 16/16 boundary/traffic UVM tests PASS; refreshed URG/denominator and
  gap-ledger generation PASS; coverage gate reports `RAW_100_OPEN`; fresh CDC
  Formal PASS; identity Formal signoff gate fails to converge and remains
  explicitly OPEN; boundary/coverage/formal evidence consistency checks,
  JSON parse, and `git diff --check` PASS.
- Limits: line/branch/condition/toggle closure remains incomplete; identity
  arithmetic and frame-tail reachability remain open. Real XPM, GT Wizard,
  FPGA PPA/routed timing, and physical QAM256 BER remain outside Linux scope.

## 2026-10-30 13:09 SGT - Extend product PA backpressure stress

- Added a bounded `AXIL_PA_STALL_CYCLES` override to the existing AXI-Lite
  config test; its default remains the prior four-cycle stall. The test rejects
  values outside 4..4096 cycles.
- Recompiled the unchanged product configuration and ran seed 610822 with all
  four PA ready signals held low for 64 core cycles after output-valid. The
  56-word four-plane identity stream passed the independent bit-true checker;
  UVM warnings/errors/fatals were all zero.
- Merged that positive product VDB into the Raw URG report (24 simulation
  VDBs plus compile VDB). Code metrics, functional group scores, and the 18,594
  open/review ledger rows did not change. No waiver, exclusion, denominator,
  or DUT algorithm change was made.
- Checks: licensed VCS compile and targeted product run PASS; URG merge,
  denominator extraction, gap-ledger extraction, and coverage gate PASS with
  `RAW_100_OPEN`; source manifest and evidence hashes refreshed; JSON parse
  and `git diff --check` PASS.
- Limits: the longer PA hold did not hit additional DUT code bins. Coverage
  convergence, identity DPD proof, frame-tail formal reachability, vendor
  XPM/GT Wizard, FPGA PPA, and physical QAM256 BER remain open.

## 2026-10-30 13:59 SGT - Prove centered frame-tail parameter reachability

- Added a scoped VC Formal harness for the centered interpolator's two
  frontend parameter settings (`APPEND_TAIL_VECTOR=1` and `0`, W=16,
  LANES=8). Added the corresponding scoped Formal runner job and recorded the
  exact result in the TX closure evidence and signoff notes.
- VC Formal V-2023.12-SP2: 3/3 assertions proven; all three legal covers hit;
  the append-disabled tail cover is expected `uncoverable`; zero black boxes
  and zero clock/glitch/loop/multidriver setup violations. The source-stability
  assumption is non-vacuous. Repeated the proof from clean source SHA
  `23214fbe4b7a06bcf489e39ec9110d76885eda9e`; the manifest hashes the
  production interpolator RTL and reports a clean worktree.
- The proof is module-level parameter reachability, not end-to-end composition
  of the cascaded interpolators. It does not add URG hits, alter the coverage
  denominator, or approve a waiver.
- Rechecked the existing product Raw gate without rerunning VCS/URG:
  `RAW_100_OPEN`, Raw equals Adjusted, zero waivers/exclusions; line
  3,190/3,796, condition 583/846, branch 440/637, toggle 86,951/104,478,
  FSM states 13/13 and transitions 22/22.
- Checks: Formal proof PASS; coverage gate recheck PASS with `RAW_100_OPEN`;
  evidence JSON parses; `git diff --check` PASS.
- Remaining: product Raw code coverage and DPD identity arithmetic Formal
  remain open. The module-level proof does not qualify full-chain frame-tail
  composition. Real XPM, GT Wizard, FPGA PPA, and physical QAM256 BER remain
  outside this Linux signoff.

## 2026-10-30 22:04 SGT - Formal reachability closure for TX coverage bins

- Added exact product-configuration Formal Covers/assertions for the two
  centered-interpolator stage settings and AXI-Lite default/parameter paths.
  Removed two reset-coupling assumptions from the AXI-Lite harness after VC
  Formal reported them vacuous; the accepted harness run has no environment
  assumptions.
- Added a fail-closed AXI-Lite Formal runner and a formal-bin disposition
  updater. The updater validates exact semantic Bin IDs, instances, source
  positions and source-file hashes against the raw ledger, plus proof/Cover
  status, setup report, black-box count and non-vacuous assumptions. It changes
  ledger status only and cannot edit URG denominators or `.el` exclusions.
- Applied six exact `PROVEN_UNREACHABLE` dispositions: three interpolator
  product-parameter bins and three AXI-Lite default/parameter bins. Raw URG
  denominator and counters remain unchanged; 18,587 of 18,593 code-gap rows
  remain OPEN. No waiver or exclusion was approved.
- Added `thermo5-tx-coverage-final-signoff.md`, refreshed the root-cause
  closure report, evidence manifest, task table and execution frontier.
- Checks: VC Formal frame-tail 6/6 assertions, 5/9 Covers reached and 4/9
  uncoverable; AXI-Lite 5/5 assertions with exact three unreachable Covers,
  0 assumptions, 0 setup violations and 0 black boxes; EF2 6/6 assertions and
  3/3 Covers; product EF2 parameter 2/2 assertions and 2/2 expected
  uncoverable Covers; bounded counter 3/3 assertions and 4/4 Covers; unbounded
  counter 35/35 bit-transition assertions and 4/4 shallow Covers. Formal
  disposition script validated all six exact ledger mappings. JSON, gzip
  integrity and `git diff --check` were also checked.
- Limits: Identity DPD remains inconclusive (direct 5/18 proven, staged
  auto-lemma 1/13 proven). The 2,072-sample counter proof budget is not a
  product traffic contract. Targeted product UVM did not hit the interpolator
  pop/push branch and was not merged into URG. Fresh VCS/URG is blocked by the
  installed VCS platform check rejecting WSL kernel
  `6.6.87.2-microsoft-standard-WSL2`; product Raw remains reused, Adjusted is
  identical with zero waivers, and `RAW_100_OPEN` remains. The observed
  16-cycle source-gap underflow remains an interface/service-rate risk.
- 2026-10-30: Reconciled the active execution-frontier branch name with draft
  PR #10 (`codex/thermo5-tx-final-signoff`). No RTL, evidence database, coverage
  denominator, or verification result changed; `RAW_100_OPEN` remains.

## 2026-10-31 10:22 SGT - AXI-Lite coefficient-read Branch Formal closure

- Re-ran the committed AXI-Lite configuration Formal harness with VC Formal V-2023.12-SP2 after VCS license recovery. The exact current-source run passed 4/4 assertions; the legal coefficient-read Cover was hit; the exact default-arm Cover was uncoverable; assumptions=0, non-vacuous assertions=3, black boxes=0, setup violations=0.
- Added the exact coefficient-read `case (addr & 8'hf8)` default Branch bin `TXB-65f3dfeee7bc0b854f52` to the fail-closed Formal dispositions, bound to instance, line 135, RTL source SHA, Formal result hashes, and existing current Raw evidence. Corrected its root-cause note from write-address decode to coefficient-read decode. Raw URG and denominator are untouched.
- Updated the coverage closure/signoff and execution frontier. The audit now contains six `PROVEN_UNREACHABLE` bins and 18,587 OPEN rows; Raw code metrics are unchanged at line 3190/3796, condition 583/846, branch 440/637, toggle 86951/104478. Waivers=0, `.el` exclusions=0, `RAW_100_OPEN`.
- Checks: Formal runner PASS; Formal disposition updater PASS with the existing VCS/URG refresh evidence; focused VCS AXI-Lite config test seed 610931 PASS (0 UVM warnings/errors/fatals); no full regression or URG remerge was needed because product sources and Raw inputs did not change.
- Limitations: a temporary mailbox Formal check was inconclusive; its selected-property trace did not execute the AW/W assumptions and is not accepted as legal-protocol evidence. The focused VCS case does not resolve that gap. DPD Identity Formal and the 16-cycle source-gap underflow contract remain OPEN. No RTL or product algorithm changed.

- Current-worktree coverage-gate recheck returned exit 3, `FAIL_CLOSED_SOURCE_HASH_MISMATCH`. The baseline compile manifest is pinned to `913be930bfcbbad0f78dbc90e06299db3d1bb337`; exactly three compiled UVM files differ in the current tree. All product RTL hashes match. The Raw URG and denominator were not edited, and no full regression/remerge was run to paper over the source mismatch. The exact invocation, hashes, and log are captured under the local ignored `runs/thermo5_tx_final_closure_20261031/` evidence directory and summarized in the tracked audit JSON.

## 2026-10-31 10:31 SGT - Negative-only AXI-Lite assertion and Branch check

- With the restored VCS license, compiled and ran the current-source negative-only early-TLAST test (seed 420102) and generated a separate URG report. The independent UVM checker saw both expected protocol assertions, sticky error state, and reset recovery; UVM warning/error/fatal counts were 0/0/0. The separate URG report hit Branch `TXB-646dd03c99766d877d30` at RTL line 141.
- Kept the negative VDB separate from product Raw. Its legal-product Raw ledger row remains OPEN; no product Raw metric, denominator, waiver, or exclusion changed. The complete command, source/log/URG/VDB hashes, and observed outcomes are in `docs/verification/data/thermo5-tx-negative-assertion-evidence.json`.
- Remaining: current-worktree Raw source-manifest mismatch, legal-product pop/push cadence bins, mailbox-stability Formal, DPD Identity Formal, and source-gap service contract remain unresolved. The negative-only Branch hit is not positive-product coverage closure.

## 2026-10-31 10:47 SGT - Product-bound outstanding counter Formal attempt

- Added an exact-product Formal harness for the two outstanding-word guard Branches at RTL lines 203–204 (`TXB-e99262dd92665c3b9ea8`, `TXB-c16debdf7d9cbab220ac`). It uses the frozen Centered-Cubic/EF2/identity-DPD/Generic-FIFO configuration, legal 32-beat AXIS and AXI-Lite RUN sequencers, arbitrary PA backpressure, and exact scaled clock periods 35/28/16.
- VC Formal V-2023.12-SP2 ran 489.77 seconds with no external SVA assumptions, two non-vacuous assertions, source/core/output Covers reached, and zero clock/glitch/loop/multidriver setup issues. Saturation assertion/Cover were INCONCLUSIVE at depths 142/141; underflow assertion/Cover were INCONCLUSIVE at depths 102/103. There was no counterexample, but no proof; both ledger rows remain OPEN and no disposition was added.
- Saved the machine-readable status and hashes in `docs/verification/data/thermo5-tx-outstanding-counter-formal-evidence.json`; full local logs/properties/setup are in ignored `runs/thermo5_axil_outstanding_formal_20261031_retry/`. The fail-closed runner now classifies depth-limited outcomes as `INCONCLUSIVE` rather than a generic fail.
- Checks: formal result/source/log hashes cross-check; Python `py_compile` and JSON/ledger validation; `git diff --check`. Raw URG, denominator and product RTL are unchanged.

## 2026-10-31 10:54 SGT - Centered-Cubic test-scope audit

- Confirmed VCS V-2023.12-SP1 license recovery by compiling the fixed TX product profile: Centered-Cubic x2+x2, EF2 ORDER=2/STEP=5120, one-tap identity DPD, AXI-Lite parent and Generic FIFO.
- Ran `thermo5_sku_interp1_empty_blocked_test` at seed 620131 as a targeted coverage experiment. Compilation passed; the UVM run timed out at 10,000 core cycles with one fatal before its independent bit-true checker/pass marker. Root cause: the test waits for the causal-FIR-only `interp1_stall_window`, which the Centered-Cubic top explicitly ties to zero. Its stage-1 hit probe is also tied low under that product define.
- Kept the failed-test VDB separate; no URG merge, Raw coverage claim, denominator, waiver, or exclusion changed. Added machine-readable hashes and exact command in `docs/verification/data/thermo5-tx-centered-test-scope-evidence.json`; corrected the full-IP test README and execution frontier to state this scope boundary.
- Next: use only Centered-Cubic-specific legal events/checkers or non-vacuous product-bound Formal for product coverage. The earlier 26-phase product cadence sweep remains zero-delta; do not repeat causal tests or blind phase/seed sweeps.

## 2026-10-31 12:28 SGT - Audit current-source CDC Branch and preserve report history

- Reviewed exact Product Raw Branch `TXB-85afd49f35a994cc290c` at
  `rtl/axis/dsm_axis14_to_core8_cdc.sv:146` against clean-source VC Formal
  `19d295360aa6438f4af20e7a6ab44bfebf2fc1ea`. Assertion proven, matching false-arm
  Cover uncoverable, legal end-arm and completed-frame Covers reached, no SVA
  assumptions, zero black boxes, zero selected setup violations. Scope is the
  14:8 Generic-FIFO harness and documented 32-beat packet contract.
- Updated only the exact audit status: 1 of 22,626 focused Raw gaps is
  `PROVEN_UNREACHABLE`, 22,625 remain OPEN. Raw URG and denominator are intact;
  waivers and exclusions remain zero.
- Fixed the Formal disposition reporter so a current-source update appends a
  source-SHA-qualified section and does not overwrite historical coverage
  counts. Added a unit test for preservation of prior source sections.
- Restored the original SHA `c1fa9f3` count table and Formal dispositions in
  the report, then added the complete focused `19d2953` snapshot. Refreshed
  evidence hashes and added a root-cause-manifest checksum sidecar.
- Checks: Formal disposition updater; Python unit tests 4/4 (Formal) and 8/8
  (root-cause); Python byte-compile; exact ledger ID/source/instance audit.
  Extended DPD identity Formal remains running; full product Raw and mutation
  have not been rerun.

## 2026-10-31 12:39 SGT - Add TX-only actual GT Parent VCS/URG evidence

- After VCS license recovery, compiled and ran the actual
  `thermo5_qsfp_gt14_parent` testbench at fixed source SHA
  `19d295360aa6438f4af20e7a6ab44bfebf2fc1ea`, using centered-cubic, EF2
  ORDER=2/STEP=5120, one-tap identity DPD, and Generic FIFO. The link-fault
  test passed immediate PA blanking, sticky fault, and reset-recovery checks.
- The first parent subtree report included two testbench model modules. Rebuilt
  the coverage hierarchy to exclude only the behavioral `IBUFDS_GTE4` and
  `thermo5_qsfp_gt14_probe` module definitions, then reran the same test. The
  accepted TX-only Raw URG ratios are line 3119/3868, condition 435/889,
  toggle 59820/107486, FSM 14/22, branch 351/671, and assertion 14/19. The
  compile-time scope exclusions are source-audited testbench replacements, not
  DUT-bin waivers. This one parent test does not bit-true check TX payload;
  its behavioral GT replacement keeps RX inactive. Its Raw is not merged with
  the separate 12-test AXI-Lite frontend Raw.
- Added the source/configuration/command/hash manifest
  `thermo5-tx-gt-parent-linux-coverage.json` and clarified report/frontier scope.
- Checks: VCS V-2023.12-SP1 compile and test PASS; URG V-2023.12-SP1 report
  PASS; `-show ratios` counts checked against hierarchy scope; evidence JSON
  hashes recorded. Extended DPD identity Formal remains running; no full
  product regression or final signoff was run.

## 2026-10-31 12:41 SGT - Audit DPD identity Formal and current-source closure queue

- The 16-minute VC Formal effort completed at source SHA
  `19d295360aa6438f4af20e7a6ab44bfebf2fc1ea`: 4/5 assertions proven, one
  non-vacuous `a_identity_payload` inconclusive at depth 252, and 4/4 Covers
  reached. No-saturation I/Q, saturation-count-zero, and valid-latency are
  proven. Setup reports zero selected violations and the design has zero black
  boxes. DPD identity remains OPEN; no saturation Bin disposition was applied.
- Reconciled current-source closure-task counts against the gzip ledger:
  22,626 unhit Raw bins grouped into 493 tasks (197 Branch, 264 Condition,
  606 Line, 21,559 Toggle); 1 exact CDC Branch is `PROVEN_UNREACHABLE`,
  22,625 bins / 492 tasks remain OPEN. Raw counters and denominators are
  unchanged. The four zero-hit Functional Coverage rows are exact type and
  monitor-instance views of two illegal-only bins; applicable legal coverage
  remains 210/210.
- Checks: Formal property and setup reports reviewed; evidence hashes added;
  parent TX-only URG hierarchy excludes only source-audited behavioral
  testbench models; JSON parses and evidence/VDB/source hashes reconcile.
  Complete parent bit-true checking, payload Formal, current-source full Raw,
  mutation, and final signoff remain OPEN.

## 2026-10-31 13:14 SGT - Refresh TX coverage closure at 13 tests; bind current Formal dispositions

- Recompiled the frozen TX product profile with VCS V-2023.12-SP1 and replayed 13 focused positive tests. The additional AXI-Lite one-tap DPD saturation test used a legal non-identity coefficient image and independent four-plane Python bit-true checking; 56 words and one TLAST matched, with I/Q positive/negative clamp events on all 16 DPD lanes. No product algorithm, RX, or AI-DPD RTL changed.
- Fresh same-compile URG Raw is Branch 520/637, Condition 601/849, Line 3334/3796, Toggle 83575/104480; FSM 13/13 states and 22/22 transitions. The 12-to-13 test delta is +80 Branch, +16 Condition, +144 Line, +654 Toggle. Legal Functional Coverage is 210/210; four illegal-only zero-hit records remain in Raw and the separate negative test hits them. Twelve existing URG-model Illegal/Excluded records remain visible.
- Rebuilt the source-linked closure queue: 21732 Raw miss records in 470 grouped tasks. Five exact current-source records are `PROVEN_UNREACHABLE` and remain in Raw (two CDC branches; AXI-Lite write-case default branch; coefficient-read default branch and its matching line); 21727 records across 465 tasks remain OPEN. Raw equals Adjusted; there are zero waivers and zero `.el` exclusions; gate status remains `RAW_100_OPEN`.
- Reused AXI-Lite Formal results only after checking the current DUT/config/harness/Tcl source hashes. The non-vacuous write/read default properties and matching Covers close three exact source records. The AXI-Lite tuple condition property is proven but not non-vacuous, so it remains OPEN. A fresh current-19d CDC outer-case default Formal run passed 2/2 assertions, reached legal advance/frame Covers, and proved the exact default path uncoverable; no assumptions, setup violations, black boxes, or tautological goals.
- DPD identity-only saturation Formal proves 4/4 no-clamp assertions, but its clamp Covers are uncoverable only for the reset unity coefficient. Legal runtime AXI-Lite coefficient writes make that proof inapplicable to product clamp reachability; the new legal UVM stress test hits those branches. The DPD identity payload proof remains INCONCLUSIVE at depth 252. EF2 PAIR_LOOKAHEAD product parameter goals are tautological and remain OPEN.
- Mutation run passed its baseline and detected both `late_gain` and `plane_swap` faults through the independent `[BITTRUE]` scoreboard. The 16-cycle source-gap test still fails its independent checker with 54 underflows and remains an OPEN service-rate contract.
- Updated `thermo5-tx-coverage-root-cause-closure.md`, `thermo5-tx-coverage-final-signoff.md`, the execution frontier, and the machine-readable closure index. Run products, commands, source/log/report hashes, exact Formal disposition map, and mutation evidence are linked through `docs/verification/data/thermo5-tx-coverage-closure-index.json`.
- Checks: current-source root-cause auditor PASS; fail-closed Formal disposition updater PASS; focused VCS/UVM 13/13 PASS; URG and coverage gate PASS with `RAW_100_OPEN`; CDC Formal runner PASS; AXI-Lite Formal source-hash/property review PASS; mutation runner PASS. Final validation on 2026-10-31 13:16 SGT: 13 focused Python unit tests PASS, Python byte-compile PASS, `git diff --check` PASS, all 39 closure-index artifact hashes match, gzip ledger integrity PASS (21,732 records: 21,727 OPEN and 5 `PROVEN_UNREACHABLE`).
- Remaining: reachable/applicable code bins remain OPEN; DPD payload Formal, 16-cycle gap contract, full GT Parent payload check, real XPM/GT Wizard, FPGA PPA, and physical QAM256 BER remain unclosed. No final signoff or 100% code-coverage claim is made.

## 2026-10-31 15:34 SGT - Prove consecutive product-frame CDC alignment

- Added a standalone VC Formal harness for two consecutive legal 32-beat packets through the production 14:8 CDC and Generic FIFO. The non-vacuous frame-start alignment and protocol-clean assertions are proven; first/second frame-start, second frame-end, and output-frame-end Covers are reached; the exact misaligned-start Cover is uncoverable. VC Formal V-2023.12-SP2 reports no SVA assumptions, selected setup violations, black boxes, or tautology warnings.
- The first harness attempt failed because a 6-bit accepted-beat counter could not represent the 64-beat stop value. It produced no traffic; the runner recorded INCONCLUSIVE_OR_FAIL. The counter was widened to 7 bits and the exact proof rerun successfully. The failed attempt is retained and explicitly excluded from disposition.
- Classified only Raw semantic Branch `TXB-158c42868bfe37061f07` at `rtl/axis/dsm_axis14_to_core8_cdc.sv:224` as `PROVEN_UNREACHABLE`. Raw URG/VDB, denominator, and gate inputs remain unchanged: Branch 520/637, Condition 601/849, Line 3334/3796, Toggle 83575/104480; legal Functional Coverage 210/210; ledger 354 proven-unreachable and 21,378 OPEN records. Waivers=0; `.el` exclusions=0; gate remains `RAW_100_OPEN`.
- Updated the source-bound Formal review, gap ledger/task table/summary, root-cause closure and final signoff snapshots, Formal README, execution frontier, and coverage evidence index. The index now includes the exact successful and failed run artifact hashes.
- Checks: VC Formal runner PASS; `python3.12 -m unittest discover -s tools/hw/tests -v` 15/15 PASS; Python byte-compile PASS; fail-closed Formal disposition updater PASS; static coverage-gate recheck `RAW_100_OPEN` with Raw=Adjusted and zero waiver/exclusion; ledger/source/bin and evidence-index hash audits PASS; `git diff --check` PASS. No product RTL, VCS compile input, RX, AI-DPD, algorithm, or Raw coverage data changed; full VCS product regression was not repeated.
- Remaining: 21,378 OPEN Raw code bins, DPD identity payload Formal inconclusive, source-gap/service-rate contract, full GT Parent payload checking, real XPM/GT Wizard, FPGA PPA, and physical QAM256 BER remain open. No final signoff or 100% code-coverage claim is made.

## 2026-10-31 15:41 SGT - Publish the CDC alignment Formal increment as PR #20

- Published draft PR #20, stacked on PR #19; initial remote HEAD was
  `a2b0bf55c177e2804e2d6ef237e916229e729647`. Its tree
  `6563fc936668b7fdef9bd0a37a7f49d2810abcaa` matches the reviewed local tree.
- Confirmed PR #17 → #18 → #19 → #20 base/head dependencies via live GitHub
  metadata. All four PRs are open and unmerged; no branch was deleted.
- Updated the branch integration review and execution frontier with this
  current dependency chain. The PR remains a single-bin Formal increment, not
  a final coverage signoff; `RAW_100_OPEN` and all remaining OPEN bins persist.
- Checks: local tree SHA matched the published tree; the 15-file change set
  passed `git diff --check`; exact-source Formal and static coverage evidence
  are recorded in the PR #20 evidence index. `git push` was unavailable because
  this shell has no GitHub credential; publication used the connected GitHub
  integration after verifying every uploaded blob and the resulting tree SHA.

## 2026-10-31 15:50 SGT - Prove the product 14:8 CDC final-word threshold

- Added an independent source-hashed Formal harness for the exact product
  `SRC_LANES=14` / `CORE_LANES=8` CDC and Generic FIFO. Two legal consecutive
  32-beat packets reach the final frame-end pop. The first run exposed an
  ignored immediate assertion in the harness, so it was removed and the
  runner was made fail-closed on ignored assertions. The clean VC Formal
  V-2023.12-SP2 rerun proves 3/3 assertions, reaches 4/6 Covers including
  frame end at depth 119, and reports the exact short-final-word branch target
  Cover uncoverable. There are no SVA environment assumptions, selected setup
  violations, black boxes, tautology warnings, or ignored assertions.
- The source-bound updater classified only Bin
  `TXB-7ea7a7506f13f31ca4a9` at `dsm_axis14_to_core8_cdc.sv:215` as
  `PROVEN_UNREACHABLE`; Raw URG/VDB and denominator are unchanged. The ledger
  now has 355 proven-unreachable and 21,377 OPEN records; waivers=0,
  exclusions=0, and the gate remains `RAW_100_OPEN`.
- The static gate recheck reproduces Raw=Adjusted Branch 520/637, Condition
  601/849, Line 3334/3796, Toggle 83575/104480; legal Functional Coverage
  remains 210/210. Full VCS/URG was not rerun because product RTL, compile
  inputs, and the Raw VDB are unchanged.
- Checks: Python hardware utility tests 15/15 PASS, runner byte-compile PASS,
  Formal disposition updater PASS, static coverage gate PASS with
  `RAW_100_OPEN`, and `git diff --check` PASS. Complete reports and hashes are
  recorded under `runs/thermo5_tx_cdc_frame_end_threshold_20261031_pr21_retry3/`;
  the superseded first Formal run remains under `..._retry2/` for traceability.
- Remaining: 21,377 OPEN Raw bins, DPD identity payload Formal, the 16-cycle
  source-gap/service-rate contract, XPM/GT Wizard, FPGA PPA, and physical
  QAM256 BER remain open. Published as [Draft PR #21](https://github.com/cwu766485-ctrl/dsm_ip/pull/21),
  stacked on PR #20; initial remote commit `8fc3cf519ee100b681edb751c38d2a8a9b536523`
  has the same tree as local submission `e2d3d171aa982ad5dc1a7fd62300061bc64eca87`.
  The PR remains unmerged.

## 2026-10-31 - Audit fixed-product parameter Branch reachability

- Added a fail-closed source-chain audit for 17 exact unhit product Branch bins:
  frame-gain and centered-interpolator Hold parameters, centered Lane/Q14 guards,
  EF2 shape guards, AXI-Lite DPD tap guards, and the four-plane GT bridge width
  guard. Every Bin ID is bound to the exact Raw source position, expression,
  decision path, normalized instance, and source SHA; the ten-file product
  parameter chain is cross-checked against the exact product compile manifest
  and active 13-test positive VCS witness.
- The first updater attempt correctly rejected an overlap with a previous OPEN
  candidate based on tautological Formal evidence. The candidate is now
  dispositioned only by the separate exact static-parameter review; no
  tautological property is accepted as proof. The initial rejection is retained
  in the ignored audit run directory.
- Ledger status changed only for the 17 reviewed bins: 372 total
  `PROVEN_UNREACHABLE` (11 Formal + 344 EF2 pair-lookahead static + 17 fixed
  parameter) and 21,360 OPEN across 470 tasks (108 fully dispositioned, 362
  OPEN). Raw URG/VDB and denominators remain unchanged; Raw Branch 520/637,
  Condition 601/849, Line 3334/3796, Toggle 83575/104480; legal Functional
  Coverage 210/210; zero waivers/exclusions; gate remains `RAW_100_OPEN`.
- Updated final signoff, current-source closure report, formal review,
  root-cause summary/manifest, source-bound ledger/task table, execution
  frontier, and the dedicated fixed-parameter Branch audit report.
- Checks: `python3.12 -m unittest discover -s tools/hw/tests -v` 17/17 PASS;
  Python byte-compile PASS; disposition updater PASS; fail-closed Raw/Adjusted
  coverage gate PASS with `RAW_100_OPEN`; `git diff --check` PASS. Product VCS/
  URG was not rerun because no product RTL, compile inputs, or Raw VDB changed.
- Remaining: all other reachable/applicable code bins stay OPEN; DPD payload
  Formal and the source-gap/service-rate contract remain OPEN; real XPM/GT
  Wizard, FPGA PPA, and physical QAM256 BER remain outside Linux signoff. The
  Published as [Draft PR #22](https://github.com/cwu766485-ctrl/dsm_ip/pull/22), stacked on PR #21. The GitHub publication commit is `9bcbe5c829c4bd8d957949865da1009073fc7da6` (tree `0af067229fa54f6ce2e3ab887e05bcb50afb170f`), matching local submission commit `90be89937ca4110385c3d37d6e592ea45ddb6449` by tree. PR #22 is open and mergeable; no PR is merged and no branch is deleted.

## 2026-10-31 17:05 SGT - Refresh current TX code-union signoff and Linux checks

- Reconciled the current Product code-coverage union and replaced stale Step 1/2
  snapshot counts. The exact current Product SHA remains
  `19d295360aa6438f4af20e7a6ab44bfebf2fc1ea`; legal Functional Coverage is
  210/210. Raw code coverage is Branch 524/637, Condition 610/849, Line
  3350/3796, Toggle 83587/104480, FSM states 13/13 and transitions 22/22.
- Refreshed the ledger summary in the evidence index: 21,691 Raw misses, 371
  `PROVEN_UNREACHABLE` records retained in Raw, and 21,320 OPEN across 429
  tasks. Waivers=0, active `.el` exclusions=0, Adjusted=Raw, gate
  `RAW_100_OPEN`. Four illegal-only Functional rows remain visible in the
  scoreable union report and are separated from legal positive Functional
  scoring.
- Added saved Linux check logs under ignored
  `runs/thermo5_tx_final_closure_20261031/checks/`. Hardware tool tests
  passed 19/19; Python reference-model tests passed 44/44; Python byte-compile
  passed. A fresh static gate recheck returned `RAW_100_OPEN` with the above
  counters. No full VCS regression was rerun because Product RTL, compile
  inputs, and the exact-source VDB set were unchanged; 13/13 legal Product VCS
  results and targeted source-gap/negative runs remain source-linked evidence.
- Updated the current closure and final signoff snapshots, branch-consolidation
  audit, machine-readable final evidence, expected-negative evidence, evidence
  index, and execution frontier. The
  early-TLAST legal Formal run remains INCONCLUSIVE and does not disposition a
  bin. No TX algorithm, RX, or AI-DPD RTL changed.
- Remaining: 21,320 Raw misses are OPEN; DPD Identity and outstanding-word
  Formal, the 16-cycle source-gap contract, real XPM/GT Wizard, FPGA PPA, and
  physical QAM256 BER remain unclosed. The independent Integration PR is still
  to be published from the current PR #22 tree; no PR was merged or branch
  deleted.

## 2026-10-31 17:13 SGT - Publish the TX Linux closure Integration Review

- Published the reviewed 27-file Linux closure package as Draft PR #23 targeting
  `thermo5`, based on the exact PR #22 tree. GitHub reports the PR open, draft,
  mergeable, and unmerged. No PR was merged and no branch was deleted.
- Local reviewed commit `66676223e098b7eef258a681ea3e53fa2710f351` and initial
  GitHub publication commit `ad6a4016baea9f0abdaa5736067cd1aed007b6d5` have
  identical tree `2960653d7caab56de4f15bbcf3adf663d2930e9d`. The cumulative PR
  diff is 145 files (+68,521 / -1,323 lines).
- GitHub branch/PR audit after publication found 27 branches and 22 open PRs
  (#2-#23). The earlier PR chain remains intact.
- Updated the branch consolidation audit, execution frontier, final evidence,
  and closure index with the PR URL, refs, and current review status.
- Checks remain: hardware utility tests 19/19 PASS; reference-model tests
  44/44 PASS; Python byte-compile PASS; final coverage gate `RAW_100_OPEN`;
  evidence index SHA/size audit PASS. Current Product Raw metrics and OPEN bins
  are unchanged from the frozen Linux package.
- Remaining: 21,320 Raw code bins OPEN; physical/vendor XPM/GT Wizard, FPGA
  PPA, and QAM256 BER remain outside this Linux signoff.

## 2026-11-02 12:32 SGT - Thermo5 TX Dynamic Oracle Phase A

- Completed PR-A work on `codex/thermo5-tx-dynamic-oracle`, based on
  `thermo5` SHA `2d7a58df43f7bffecd3d34edd2f21bb3262abe2b`. No product RTL or
  frozen algorithm changed.
- Extended the independent Python trace oracle for sequence/epoch integrity,
  partial-frame reset causal prefixes, transaction-derived STATUS, and strict
  COMMIT/Pending/Frame Apply/ACK/completion order. Added checker mutations for
  PA data, STATUS, trace order, and commit ordering.
- Added source-valid gap length recording, replaced the UVM RUN_ACTIVE/DRAINING
  predictor's use of DUT core status outputs with accepted-transaction-derived
  lifecycle state, and extended the product reset sweep for partial DSP frames.
- Evidence report and machine-readable manifest:
  `docs/verification/thermo5-tx-phase-a-evidence.md` and
  `docs/verification/data/thermo5-tx-phase-a-evidence.json`. Detailed VCS logs,
  JSONL traces, Python suite log, and their SHA-256 values are retained under
  the ignored local `runs/thermo5_tx_system_phase_a/` directory.
- Checks: Python suite 57/57 PASS; Python byte compilation PASS; VCS
  V-2023.12-SP1 STOP/Restart seed 610215 PASS (112/112 PA words); one-cycle
  source-gap seed 610216 PASS (112/112, gap=1, underflow=0); reset sweep seed
  610802 PASS (4 partial-frame resets, 5 CDC residual resets, 56/56 replay,
  91 accepted PA words); all three dynamic trace replays PASS; `git diff
  --check` PASS.
- URG aggregation/Raw-Adjusted code-coverage review and VC Formal were not run. No FPGA, XPM/GT
  Wizard, RF, or BER signoff is claimed. Phase B/C random verification,
  Phase D coverage/formal closure, and Phase E benchmark review remain open.

## 2026-11-02 12:42 SGT - Thermo5 TX Phase B agent organization

- Added an active/passive PA sink agent as the only procedural `PA_READY`
  writer, an active Control agent for reset/direct-core enable, a virtual
  sequencer, and an AXIL packet RUN/STOP/drain smoke sequence. Migrated test PA
  backpressure requests to the PA agent API. Added a configuration guard around
  the AXIL-only outstanding-counter SVA bind after non-AXIL compile exposed
  references to signals absent from that DUT.
- Implementation source commit: `35115626a95c14db76e29ee36bf68f5d80132aba`.
  Product RTL, TX algorithm, and product defaults are unchanged.
- VCS V-2023.12-SP1 product tests passed: AXIL virtual-sequence seed 620301,
  graceful STOP/Drain seed 620304, and reset sweep seed 620305. All had 56
  post-reset/product PA words as applicable, zero PA/predictor mismatches,
  zero underflow, and zero UVM errors/fatals. The reset sweep included four
  partial-DSP-frame resets and five CDC residual resets.
- The legacy non-AXIL bubble test is retained as diagnostic only: its default
  80-cycle gap run recorded 361 underflow cycles (180 before final source
  acceptance) despite printing its existing PASS marker. With a one-cycle gap,
  early underflow was zero but the direct-core/no-drain test still recorded
  100 sticky underflow cycles after source completion. Neither run is counted
  as a legal product regression. Phase C must use the AXIL packet/drain path
  and reject unexpected underflow.
- Evidence commands and log SHA-256 values are recorded in
  `docs/verification/thermo5-tx-phase-b-evidence.md` and
  `docs/verification/data/thermo5-tx-phase-b-evidence.json`. Per-test coverage
  instrumentation was enabled, but no URG aggregation or Raw/Adjusted
  percentage was run. Dynamic clock fault control, Phase C randomization,
  Phase D Formal/coverage closure, and Phase E benchmarking remain open.
- Checks: AXIL VCS compile + virtual-sequence smoke, AXIL graceful STOP/Drain,
  AXIL reset sweep, non-AXIL compile and diagnostic bubble runs, SVA bind
  configuration check, direct `PA_READY` writer scan, `git diff --check`, and
  JSON manifest parse. No RTL/XSim, RX, AI-DPD, Vivado, or physical flow ran.

## 2026-11-02 13:01 SGT - Thermo5 TX Phase C minimum random qualification

- Completed the minimum runnable Phase C campaign on implementation source SHA
  `26a9f0482e952f70ed62c438aa9201e626bd103e`; the frozen product RTL and TX
  algorithm remain unchanged.
- Ran 100 56-word packet seeds and 10 112-word long-stream seeds. All 110 VCS
  UVM tests and 110 independent Python trace-oracle replays passed with exact
  four-plane PA comparison, zero unexpected underflow, and zero predictor,
  protocol, transaction-count, UVM error, or fatal failures. URG merge passed.
- Added the Phase C evidence report and machine-readable evidence/VDB manifests.
  Independently checked all 110 trace/UVM/oracle log hashes, 111 VDB file
  counts, byte totals and tree fingerprints, evidence hashes and JSON syntax.
  The canonical sorted-path/size/file-SHA algorithm is recorded in the VDB
  manifest.
- Updated the system-verification specification and execution frontier to
  distinguish the completed minimum random milestone from remaining Phase C
  work. The URG percentages are mixed-hierarchy exploratory results, not
  DUT-only Raw/Adjusted signoff.
- Checks: Python 3.12.13 reference suite 57/57 PASS; VCS V-2023.12-SP1 and URG
  campaign 110/110 PASS (run before this documentation-only follow-up); trace
  and evidence integrity checks PASS; JSON parse PASS; `git diff --check` PASS after documentation edits.
- Remaining OPEN: non-Identity runtime DPD randomization, randomized COMMIT
  and reset epochs, exact SV cross closure, Phase D DUT-only Code Coverage /
  Formal / Waiver signoff, Phase E Linux benchmark review, and separate XPM,
  GT Wizard, FPGA PPA and physical RF/QAM256 validation.

## 2026-11-02 13:06 SGT - Publish Thermo5 TX Phase C PR #29

- Published `codex/thermo5-tx-system-random` as PR #29 targeting the exact
  open PR #28 head `991591dca3bf710405e5cd3a35ea855f23248dfa`.
- GitHub head commit is `983c1a4ad217d0abf68b2e14a3ccb2d34f79b0b6`; its tree
  `22fa3cd65eec9869ff58f0dd9646104ba6228f74` matches local reviewed tree
  `22fa3cd65eec9869ff58f0dd9646104ba6228f74`. GitHub reports the PR open,
  mergeable, 17 files, and unmerged. PR #27 and PR #28 are also unmerged.
- No product RTL or frozen algorithm changed. Phase C remains a minimum random
  qualification; deferred DPD/COMMIT/reset dimensions, complete exact cross
  closure, Phase D/E, and FPGA/physical signoff remain open.

## 2026-11-03 10:18 SGT - Thermo5 TX Linux system verification closure

- Closed the previously open Phase C test dimensions with retained evidence:
  110 packet/long-stream seeds, a 60-tuple runtime DPD × gain × profile
  matrix, 48 randomized reset/COMMIT trials, directed reset/commit and source
  gap/PA-stall/FIFO-full crosses, and an expected-starvation test with an
  independent bit-true PA checker. The frozen product RTL and algorithm remain
  unchanged.
- Regenerated Raw and Adjusted URG from the same 243 test VDBs and current
  product design VDB. The 243-test provenance is mixed: 240 positive and two
  expected-negative prior test VDBs plus one additive starvation VDB. RTL
  sources are unchanged across the two source revisions. Raw and Adjusted
  remain equal; the gate is `RAW_100_OPEN`, with 21,078 open code records.
- Repaired waiver-pipeline handling so PENDING candidates can map to exact
  current OPEN Raw bins without producing exclusions. APPROVED candidates
  still require exact proof, source/configuration binding, reviewer and
  approval reference. The fresh audit reports 371 PENDING, zero approved and
  zero active exclusions.
- Legal applicable functional coverage is 392/392; 24 URG-model-excluded rows
  and the illegal-only frame bins remain in the audit artifacts. Positive
  assertion inventory has 13 successes, zero failures, two uncovered and two
  without attempts. Expected negative assertion failures are reported
  separately.
- VC Formal counter-guard run was non-vacuous but INCONCLUSIVE after 502 s;
  DPD Identity Formal remains inconclusive. Neither was waived. XPM, GT Wizard,
  Vivado PPA/routed timing and physical RF/QAM256 remain open.
- Updated `docs/verification/thermo5-tx-linux-system-verification-signoff.md`,
  its machine-readable evidence manifest, a superseding addendum to the Phase C
  report, and the active execution frontier. Committed the waiver-pipeline correction and tests as
  `52892f66b4fc80ac41557272a1434ac216ddd073` (local commit; not pushed or
  merged).
- Checks: Python reference tests 58/58 PASS; hardware utility tests 34/34
  PASS; Python compile and `git diff --check` PASS; starvation UVM/Python
  oracle PASS; Raw/Adjusted URG PASS; functional coverage gate 392/392 legal
  bins and `RAW_100_OPEN` code result. Counter Formal remains INCONCLUSIVE.
- Evidence, logs and VDBs are under ignored `runs/thermo5_tx_closure_current/`;
  generated data is SHA-indexed in
  `docs/verification/data/thermo5-tx-linux-system-verification-signoff.json`.

## 2026-11-03 16:10 SGT - Thermo5 TX outstanding-counter long-stream refresh

- Extended the public-interface outstanding-counter stress to 2,072 accepted
  samples across 37 legal 32-beat packets with source and PA backpressure. Seed
  930901 passed the independent four-plane bit-true checker for 2,072/2,072
  output words, observed maximum outstanding occupancy 28, and recorded zero
  saturation/underflow guard events or UVM warnings/errors/fatals. Product RTL
  and frozen algorithm remain unchanged.
- Refreshed Raw and Adjusted URG from the same 246-test VDB inventory plus one
  design VDB. Raw equals Adjusted with zero approved waivers and zero active
  Exclusions. Toggle increased by 160 hits to 84340/104480; Branch remains
  525/637, Condition 658/849, Line 3351/3796, FSM states 13/13 and transitions
  17/22. Applicable Functional Coverage remains 392/392. The gate remains
  `RAW_100_OPEN`; 20,893 code records in 457 root-cause groups remain OPEN.
- Rebound the 371 waiver candidates to the 246-test report and current compile
  manifest. 361 remain configuration-unreachable candidates and 10
  formal-unreachable candidates; all remain PENDING. No reviewer approval or
  Exclusion was fabricated.
- Both exact outstanding-counter Branch bins remain OPEN. The product-bound
  counter assertions and guard Covers remain INCONCLUSIVE; the long-stream
  maximum is simulation evidence, not a reachability proof.
- Added `thermo5-tx-outstanding-counter-stress-20261103.md` and its evidence
  JSON, plus the round-3 waiver audit review note. Updated the Linux system
  signoff, execution frontier, and current waiver status.
- Checks: VCS V-2023.12-SP1_Full64 targeted UVM PASS; Raw/Adjusted URG refresh
  and fail-closed gate PASS (`RAW_100_OPEN`); Python reference suite 59/59 PASS;
  hardware utility suite 38/38 PASS; Python compile checks PASS; `git diff
  --check` PASS before final documentation-only edits. Full regression was not
  rerun. Exact VCS/URG logs and VDBs remain under ignored `runs/` and are
  SHA-indexed in the evidence JSON.
- GitHub PR #27 → #28 → #29 → #30 → #31 dependency chain was checked; all are
  open and unmerged, with #30 and #31 drafts. No PR was merged in this step.

## 2026-11-03 20:47 SGT - Centered frame-tail Condition Formal follow-up

- Added exact line-309 Formal targets for the three OPEN centered-cubic
  Condition records. Two reset-low operand bins are unreachable after a
  non-vacuous runtime-reset proof. The active stage-2 bin is unreachable in a
  directly composed two-stage centered-cubic model using the legal 56-sample
  DSP-frame / 448-sample packet metadata contract.
- Corrected an initial exploratory schedule after checking the interface
  contract: frame starts mark each 56-sample DSP frame, while `frame_end/TLAST`
  occurs at the 448-sample AXIS packet boundary. The superseded run is not used
  as evidence.
- No product RTL/algorithm, Raw VDB, URG denominator, waiver approval, or `.el`
  Exclusion changed. All three exact Raw rows remain pending independent
  waiver review; coverage delta is zero and the gate remains `RAW_100_OPEN`.
- Added the Formal report and machine-readable evidence under
  `docs/verification/thermo5-tx-frame-tail-condition-formal-20261103.md` and
  `docs/verification/data/thermo5-tx-frame-tail-condition-formal-20261103.json`.
  Full logs remain locally in ignored `runs/` and are indexed by SHA-256.
- Checks: VC Formal V-2023.12-SP2, both targeted jobs PASS (2/2 assertions
  each, all non-vacuous; 12 activity/reset Covers reached and 4 exact
  line-309 Covers reported uncoverable); setup violations 0 and black boxes
  0. Python `py_compile` and `git diff --check` PASS. VCS and URG were not
  rerun because product RTL and simulation/VDB inputs are unchanged.
- Remaining review: the composed active-bin proof omits the two intervening
  elastic FIFOs and DPD metadata pipeline; audit those product connections
  before approving a waiver. Other code-coverage roots and the two outstanding
  counter guards remain OPEN/INCONCLUSIVE.

## 2026-11-07 — Thermo5 TX Linux final signoff Round 13 update

- Rechecked the Round 13 checkout and corrected the earlier environment conclusion: VCS V-2023.12-SP1, URG V-2023.12-SP1, and VC Formal V-2023.12-SP2 all ran successfully in Rocky 8.10 / WSL2. The existing product compile source is a03c2ddf2b997a3aff7ea54acdd2f6e2f6cdcce0, with product fingerprint 9f5e2d49d42795bb4b38f62b909cc690dcb726f1217efcdc4cd50029a0d4184a; all 97 compile-input file hashes match the current checkout.
- Revalidated the homogeneous coverage set of one Design VDB plus 232 Test VDBs. All 3,040 VDB file hashes match. Regenerated Raw and official Adjusted URG from this identical manifest. Branch is 524/637, Condition 657/849, Line 3338/3796, Toggle 91288/104480; FSM states 13/13 and transitions 22/22. There are 13,955 uncovered Raw code bins. Raw equals official Adjusted because 0 waivers are approved and 0 Exclusions are active.
- Fresh current-source Generic Centered-Cubic/EF2 and AXI-Lite product regressions passed. System random 110/110, legal DPD/gain/profile 60/60, COMMIT boundary with PA stall 2/2, reset-pending-COMMIT 8/8, direct SystemVerilog scoreboard mutation 6/6, Python reference model 64/64, and hardware/coverage utilities 45/45 passed. Separate current-build VDBs were not mixed into the official same-manifest coverage report.
- Reproved four waiver candidates with current-source focused VC Formal harnesses. The assertions are proven with positive legal activity witnesses as documented, but exact URG mapping and independent approval remain pending. The other 361 candidates remain pending independent review; four centered-interpolator candidates remain unresolved. No waiver approval or Exclusion was generated.
- Legal-only assertion URG has 13 successes, 0 failures, and two product q1_tail properties without attempts. Three expected-negative assertion failures remain isolated in the negative-only report. Outstanding-counter and full-chain DPD Identity Formal remain INCONCLUSIVE.
- Added docs/verification/thermo5-tx-linux-final-signoff-round13-20261107.md, the complete compact VDB/source evidence index docs/verification/data/thermo5-r13/thermo5_tx_r13_final_coverage_manifest.json, and the 369-row current waiver review docs/verification/data/thermo5-r13/thermo5_tx_r13_final_waiver_reproof_review.csv. Added a superseding-status note to the initial Round 13 report and refreshed this execution frontier.
- Checks: current-source hash validation 97/97; VDB file validation 3040/3040; Raw/Adjusted report generation PASS; Generic and AXI-Lite VCS regressions PASS; Python tests 64/64 and 45/45; direct SV mutation 6/6; four focused Formal candidate proofs PASS; git diff --check and artifact schema/count checks are recorded in the final report.
- Final status remains OPEN (RAW_100_OPEN): no approved Waiver, 13,955 Raw uncovered bins, two legal q1_tail assertion attempts missing, counter/DPD Formal inconclusive. No RTL or frozen algorithm changed. XPM, GT Wizard, Vivado, FPGA, physical RF, and QAM256 signoff remain unrun. No commit, push, or merge was performed.
## 2026-11-07 — Thermo5 Round 14 integration preflight

- Audited the dependency chain for PR #42 and PR #43. PR #42 contains no product
  RTL changes; PR #43 is stacked on PR #42. Both are still Draft/Open, and
  GitHub currently reports no CI statuses or submitted reviews. Neither was
  merged during this preflight.
- Corrected `tools/hw/thermo5_tx_round13_audit.py`: regenerating the Round 13
  manifest now takes current VCS/URG/Formal status from the final signoff
  manifest. The initial VC Formal frontend failure remains identified as an
  initial attempt and is no longer misreported as the final tool status.
- Added unit tests covering superseding tool evidence and missing-evidence
  fail-closed behavior.
- Checks: Python hardware/coverage unittest suite 47/47 PASS; Python bytecode
  compile PASS; Round 13 audit generator end-to-end PASS with all 97 source
  inputs and 3,040 VDB files verified; the generated tool summary reports
  targeted VCS regression PASS, same-manifest Raw/Adjusted URG PASS, and four
  focused Formal reproofs with three required obligations still open. Temporary
  validation outputs were removed individually after confirming the exact file
  inventory.
- VCS V-2023.12-SP1 `vcs -ID` PASS. The direct SV Unified Scoreboard mutation
  regression PASS (6/6 fault classes detected, seven expected checker reports,
  zero unexpected UVM_ERROR/UVM_FATAL). A first invocation with an explicit
  invalid `VCS_ARCH_OVERRIDE=linux` stopped before compile; it is excluded from
  regression results.
- Product RTL, product parameters, official waivers, and URG exclusions remain
  unchanged. Round 14 full product regression and fresh Raw URG are not yet run.

## 2026-11-24 22:13 SGT — Thermo5 UVM new-hardware coverage addendum

- Added read-only centered-cubic stage probes and strengthened the two-frame
  AXI-Lite Product Top test to require generated, accepted, and discarded tail
  transactions, plus a check of any sampled `q1_tail` assertion context.
- Added that 112-word test to the AXI-Lite product regression. Separated legal
  product coverage from expected-negative coverage so intentional assertion
  failures appear only in the negative report.
- Checks: Generic FIFO VCS regression passed 6 legal tests and the expected
  negative test; AXI-Lite VCS product regression passed 8 legal scenarios,
  2 expected-negative tests, the parameter guard, and both URG merges. The new
  two-frame test produced 2/2 tail fire/accept/drop events and matched all 112
  four-plane outputs.
- The legal product URG has zero assertion failures. The two product `q1_tail`
  assertions remain without attempts; the negative-only URG observes the
  intended failure once per stage. Full Raw coverage remains OPEN, and XPM,
  board integration, routed timing, and formal reproof were not run.
- Added the report and machine-readable source/vector/log hashes at
  `docs/verification/thermo5-uvm-new-hardware-closure-round14-20261124.md` and
  `docs/verification/data/thermo5-r14/thermo5_uvm_frame_tail_closure_manifest.json`.
  Product RTL and formal harnesses were unchanged; no merge was performed.

## 2026-12-02 00:38 CST — Thermo5 Round 21 CDC `Ac_glitch03` ECO & 5-Point Audit Closure

- **Changed files:**
  - `rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv`
  - `dv/uvm/env/thermo5/thermo5_axil_register_predictor.svh`
  - `dv/uvm/formal/thermo5_product_lifecycle_fpv_harness.sv`
  - `tools/hw/thermo5_r15_open_bin_disposition.py`
  - `docs/verification/thermo5-round21-cdc-eco-and-audit-closure-20261201.md`
  - `docs/verification/data/thermo5-r21/thermo5_r21_bound_signoff_manifest.json`
  - `docs/verification/data/thermo5-r21/thermo5_r21_open_bin_disposition.csv`
  - `docs/verification/data/thermo5-r21/thermo5_r21_whatif_bin_mapping.csv`
  - `docs/verification/data/thermo5-r21/thermo5_r21_candidates255.ANALYSIS_ONLY.el`
  - `docs/exec-plans/active/execution-frontier.md`
  - `docs/UPDATE_LOG.md`
- **Reason for change:** Eliminate all 5 SpyGlass CDC `Ac_glitch03` errors by registering the 4 combinational launch signals (`prefill_gray_s_q`, `ingress_closed_s_q`, `core_tx_active_cdc_q`, `core_draining_cdc_q`) before their 2-FF synchronizers, and close all 5 audit review points with complete post-ECO re-verification and bound evidence manifest.
- **Checks run (all on post-ECO RTL):**
  - SpyGlass Lint (`lint/lint_rtl`): PASS (0 Fatals, 0 Errors).
  - SpyGlass CDC (`cdc/cdc_verify_struct`): PASS (0 Fatals, 0 Errors, 0 `Ac_glitch03`).
  - VCS 503-VDB code-coverage & bit-true closure (`run_thermo5_code_coverage_closure.py`): PASS (6/6 suites, 503/503 VDBs, 258 raw open bins = 255 `EXCLUSION_CANDIDATE` + 3 `FORMAL_OPEN`).
  - Strict URG (`-excl_strict` on `candidates255.ANALYSIS_ONLY.el`): PASS (0 Warnings, 0 covered-bin harm; Line/Branch/Toggle/FSM/Func 100.00%, Cond 626/629 = 99.52%).
  - Scoped VC Formal (`9/9` jobs): PASS.
  - Product-lifecycle VC Formal (`20:20:10`, zero black boxes): PASS (6/6 base lemmas + 6/6 target assertions PROVEN, `c_dut_218_0_1` uncoverable).
  - Control-plane compositional Formal (`70:56:32` = `100/125/218.75 MHz`, non-aligned phases): 1 PROVEN, 2 bounded hold depth 299/244, 0 falsifications.
  - `dsm_frame_gain_vector` Formal sequential-equivalence miter vs `c8fe429`: PASS (4/4 assertions PROVEN unboundedly, 0 assumptions).
  - `tools/hw/tests`: PASS (47/47 unit tests).
- **Remaining limitations:** Windows XSim and Vivado OOC were not run (unavailable on this Linux host); SpyGlass RDC `Ar_resetcross01` remains an open parent SoC/FPGA reset-contract item (no artificial equivalent-reset SGDC); 3 `FORMAL_OPEN` bins remain unwaived; approved waivers remain `0` pending explicit user sign-off.

## 2026-12-02 00:59 CST — Thermo5 Round 21 Official Waiver Approval (`approved255.el`)

- **Changed files:**
  - `docs/verification/data/thermo5-r21/thermo5_r21_approved255.el`
  - `docs/verification/data/thermo5-r21/thermo5_r21_bound_signoff_manifest.json`
  - `docs/exec-plans/active/execution-frontier.md`
  - `docs/UPDATE_LOG.md`
- **Reason for change:** Explicit project-owner sign-off promoting the 255 audited exclusion candidates (bound to frozen SKU and post-ECO checkpoint commit `4bb4c40`) to the official `thermo5_r21_approved255.el`, while keeping the 3 `FORMAL_OPEN` condition bins unwaived (Cond = `626/629 = 99.52%`).
- **Checks run:**
  - `urg -full64 -elfile docs/verification/data/thermo5-r21/thermo5_r21_approved255.el -excl_strict` against post-ECO 503 VDBs: **PASS** (`0` warnings, `0` errors, `0` covered-bin harm; Line `3046/3046`, Branch `531/531`, Toggle `93676/93676`, FSM `100%`, Functional `100%`, Cond `626/629 = 99.52%`).
- **Remaining limitations:** Windows XSim, Vivado ZU15EG OOC synthesis/timing, and parent SoC/FPGA RDC/integration signoff remain outside this Linux IP signoff environment.

# 2026-11-25 — DSM V1.3 multi-SKU UVM and MASH 1-1 Round 1

- Created isolated branch/worktree `work/dsm-v13-mash-uvm-round1` from
  baseline `c8fe4299e4d87ead3daca41800ce6c331e6c0ea6`; the CDC/RDC worktree was
  not modified. Product RTL was not changed.
- Added a compile-time multi-SKU UVM selector for EF1, EF2, and an imported
  legacy MASH 1-1 block; added independent float/fixed MASH reference models,
  vector generation, scoreboard, assertions, traces, coverage reports, and
  repeatable Make targets. The MASH core/wrapper were imported byte-for-byte
  from source revision `8d260dacbece071bc3f53546fd2b2ee3d08c64cb` to ignored
  run output, not added to Product RTL.
- Fixed the EF1 reset test's architecture-specific state observation and
  generated a dedicated short-frame FIFO-empty oracle. Both fixes are in
  verification infrastructure and preserve Product behavior.
- Added the Round 1 audit, SKU contract/gap matrix, verification plan, results,
  coverage closure, digital/RF comparison, failed-seed record, regression
  summary, coverage hole matrix, assertion report, source manifest, and
  SHA-256 evidence under `docs/dsm_v13_*.md` and
  `docs/verification/data/dsm-v13-round1/`.
- Checks: fresh combined EF1/EF2/MASH UVM regression PASS; separate EF1/EF2
  AXI-Lite configuration tests PASS; ten MASH directed-plus-random seeds
  PASS (39,400 rows / 35,432 accepted transactions); Python reference suite
  72/72 PASS; original default Thermo5 top regressions PASS for EF1/EF2;
  Make help target shows the new regression targets; RTL PA capture analysis
  PASS; URG reports generated separately for each SKU/build; source and raw
  log hashes recorded.
- Coverage closure remains OPEN: code coverage targets are not met, and MASH
  Product Top/AXIS/AXI-Lite/FIFO/lane/PA/serializer and MATLAB alignment
  contracts remain undefined. A compile-time common selector is present, but
  a shared class-based UVM environment spanning MASH and Thermo5 remains OPEN.
  Formal, CDC/RDC, PPA, standard RF metrics, and hardware BER were not run. No
  waiver or suppression was added.

# 2026-11-25 16:14 SGT — DSM V1.3 Three-SKU UVM Round 2

- Added the MASH 1-1 Product candidate to the existing Thermo5 top and optional
  AXI-Lite wrapper (`DSM_ARCH=3`), including a sequential MASH core, four-plane
  weighted PA adapter, candidate interface/arithmetic contract, independent
  Python reference, and UVM scoreboard/monitor/coverage integration. Physical
  PA weights, serializer mapping, and MATLAB latency alignment remain OPEN.
- Extended the shared UVM tests and coverage model for MASH Product, STOP and
  restart, drain/prefill, reset context, four-plane codebook, and key crosses.
  Corrected covergroup applicability by architecture/control build without
  deleting legal bins. Added per-SKU random regression, URG merge, evidence
  extraction, and fail-closed audit targets.
- Added `docs/dsm_v13_round2_report.md`,
  `docs/dsm_v13_multi_sku_uvm_status.md`,
  `docs/dsm_v13_verification_matrix.md`, refreshed
  `docs/dsm_v13_coverage_closure.md`, added
  `docs/dsm_v13_coverage_before_after.md`, and generated all seven requested
  machine-readable evidence files under `docs/verification/data/dsm-v13-round2/`.
  The evidence generator enumerates the source delta from the recorded Round 1
  baseline, so the manifest includes RTL already committed in the separate
  Product integration commit as well as the DV/evidence working-tree files.
- Fresh final3 VCS/URG regression PASS: seven configurations, 38 UVM summary
  logs, zero positive UVM warning/error/fatal counts. Nine random campaigns
  (one smoke, one standard, one stress seed per Product SKU) passed with
  333,120 accepted AXIS beats, 582,960 matched PA words, and 10,410 TLAST
  markers. Python reference suite PASS (74/74).
- Evidence data audit PASS. Closure audit intentionally returns exit 2 with
  OPEN status: 2,887 open coverage-matrix rows; no code-coverage target or
  final DV sign-off is claimed. Raw equals adjusted; no waiver/exclusion is
  active.
- Required Windows XSim command was not run because `powershell`, `pwsh`, and
  `xsim` are unavailable in this Linux environment. Formal, CDC/RDC,
  synthesis/PPA, serializer physical integration, and board/RF checks remain
  NOT RUN. The 10/50/10 seed goal was reduced to 1/1/1 per SKU for runtime.
- Final `git diff --check`: PASS. RTL/contract and DV/evidence changes are
  separate commits: RTL/contract `dbc531d` and DV/evidence `341cfef`. Both
  commits were pushed to `origin/work/dsm-v13-mash-uvm-round2`; the branch is
  not merged.

## 2026-12-20 — V2.1 architecture entry research

- Added isolated research binding, candidate state probes, cycle checker, fresh VCS/UVM and RF/communication runners, STEP spectral audit, abstract formal components, DC/PrimeTime and activity-power flows under `research/v2/entry_v21/`. Original product RTL, DV, constraints, and previous research were hash-protected before execution.
- Fresh RTL evidence: 48/48 UVM cases and exact D0/D1/D2/D4 trace agreement; 48/48 long frontend trials; six ASIC RF-boundary tests; standalone G4/K8 and continuation/stall mutation; independent D1 FIFO accounting; five proven abstract properties and two covered witnesses.
- PPA and multicorner admission are in progress in `runs/dsm_v21_entry/entry.n45iHYhX`; no release integration or architecture approval has been performed.
- 02:34 CST checkpoint: completed five single-scope designs and G8/K4 four-branch results (35 independent PrimeTime corners, 12 mapped activity-power sessions). Fixed the research-only gate testbench's SDF filename and DC-flat port binding after preserving the failed-attempt logs. Added the G8 targeted local/group/residual path reports; no release source changes. A0 four-branch and three ASIC-top synthesis jobs remain active.
- 04:40 CST final evidence: 13 mapped scope/variant combinations, 65 PrimeTime corners, eight Formality LEC passes, 43 activity-power reports. Final A0/g8/K4 external functional comparisons remain exact. A0 four-branch and K4 top gate-only fanout ECOs closed their observed design-rule violations with independent checks. V2.1 entry decision: B1-G8 GO as primary, K4 GO as qualified alternate, fixed STEP 7168. G4/K8, alternate STEP, C2, and DEM remain HOLD for further consideration. SDF high-PAPR checks used pre-layout cell delays and disabled simulation timing checks; independent STA checked timing. The real RF filter/mask and implementation signoff remain outside this research gate. See `runs/dsm_v21_entry/entry.n45iHYhX/handoff/DSM_V21_Entry_Feedback.zip` for the Chinese decision and actual report evidence. All product files and previous research hashes match the pre-run snapshot.

### 2026-12-20 V2.1 integration (in progress)

- Added compile-time `EF1_IMPL` selection along the ASIC and both frontend paths; native G8/K4/P2 share the same candidate shell, A0 remains the default. Updated EF1 filelists, UVM parameter/state observations, and V2.1 DV and EDA runners. The independent source protection, frozen A0 16-case UVM baseline, arithmetic model and eight-seed RTL miter ran locally. Remaining work includes native UVM trace audit, formal, PPA and physical implementation.
- Native four-way UVM alignment, 64 required long frames plus four high-PAPR runs, eight RF runs, 8/8 compiled mutations, four configuration negatives, EF2 and MASH11 smoke, and G8 `thermo5-vcs-regression` all passed. Eight native URG populations completed with no new exclusions. Two infrastructure static source-chain checks initially rejected the new explicit parameter; the checks now recognize and verify its zero default and exact pass-through, and all 50 tests passed. ICC2 opened the matching NDM, technology and typical TLU+ in a disposable library. XSim was blocked by the Windows executable format on the Linux host. Fresh DC/PT/LEC/physical evidence remains in progress.

### 2026-12-20 12:56 CST — V2.1 implementation diagnostics

- Added actual feedback-recurrence assertions for A0/G8/K4/P2 and A0 stage-local assertions under `verification/v21/`, with VC Formal launchers in `asic/v21/`. Added content-index reproduction and explicit activity sensitivity scheduling.
- G8 four fresh mapping, five-corner project timing analysis, Formality, GLS and five mapped activity scenarios completed. The independent tightened guardband analysis remains in the evidence, including its violations. A0 four and G8 top mapping continue.
- Single G8 detailed route and extracted typical RC were exercised with ICC2/PrimeTime. The run has signal routing success but PG DRC and hold violations. Updated the common physical experiment to use confirmed five PVT views and derived via regions. Retain each failed attempt and diagnostic report in the run directory.

### 2026-12-20 13:22 CST — Physical boundary and equivalence diagnostics

- Five actual ICC2 PVT views matched the installed library. The second completed single-G8 route extracted all five typical-RC temperature views. Signal routing reported zero open nets and zero signal DRC. Full PG DRC reported 3,430 violations and PG connectivity had floating standard cells.
- PrimeTime independently showed negative input hold across all five corners (worst about -0.24 ns). Reapplying the unchanged 0.10 ns external minimum input delay with explicit block-port network-latency semantics inside ICC2 reproduced -0.23 ns with the propagated clock. Added the boundary-specific SDC wrapper and a reapplication after CTS to the common physical experiment.
- The first post-route gate-to-gate Formality attempt reported 20 failing points with cloned ICGs. The documented `verification_clock_gate_hold_mode low` algorithm for latch-based gating resolved the mapping, and the same mapped and routed netlists verified 5,339 passing compare points. Both attempts are retained.
- Explicit 0.10 um rails verified against all 35 initially mapped G8 standard-cell types and the added direction-aligned M5 mesh restored PG connectivity at placement. PG spacing and minimum-edge DRC remain. A further common experiment includes standard-library filler insertion and external boundary timing correction; full PG checks remain enabled.

### 2026-12-20 13:49 CST — First full top mapping and pre-layout audit

- Fresh A0 four area is 425,927.399786 um2 before the targeted ECO. Five project-SDC PT corners each identify two 44-load drivers. The current-run ECO resolves both actual driver nets and partitions 22 sinks onto each same-library buffer. The re-read mapped area is 425,928.183786 um2. Original and ECO netlists and manifests are preserved, and the ECO five-corner PT/LEC/GLS/power stages remain queued.
- Fresh G8 top area is 311,186.946884 um2. Original-project five-corner worst setup/hold are 0.094707/0.023261 ns with zero reported violations. The setup margin is below 0.10 ns and is tracked as a physical risk. The strict optimizer-guardband analysis is independently retained.
- G8 top slow-corner untested setup/hold are each 121 pre-existing false-path checks and two constant-disabled checks. ICG test-enable checks are constant-disabled in functional mode. Minimum pulse width is 118,712 asynchronous CDN/SDN no-clock checks and 7,448 constant-disabled checks; the parent pulse/reset and CDC contracts remain explicit signoff items. The original CDC bounds report is kept separate. Native FM is processing the mapped top.
- The latest single-G8 physical trial completed route, filler insertion, five extracted PT runs and 5,339-point gate-to-gate LEC. Signal DRC/open nets and PG floating cells are zero. Full PG DRC remains 3,729 and post-route PT still reports worst input hold around -0.24 ns. These remain actual physical failures rather than signoff.

### 2026-12-20 14:01 CST — Top gate verification and balanced-prefix control

- G8 native top RTL-to-netlist Formality verified 63,447 compare points. Zero-delay GLS passed directed (112 payload words, reset/underflow/link loss checks) and QAM (1,232 payload words). Slow-corner SDF directed passed its functional checks but reported 204 setup/hold timing checks, with 203 at 1,611,428,570 fs and one at 1,785,142,856 fs. No timing-check suppression was introduced. The same compiled slow-corner QAM and both fast-corner scenes are queued as independent timed checks.
- P2 single-scope fresh DC mapped area is 18,914.097957 um2. G8 is 16,536.911943 um2, a 12.5683% reduction for single scope. All five P2 project timing corners completed without reported violations. Four-scope P2 remains the primary attribution point.
- G8 top fresh active-256QAM FSDB/SAIF capture completed its full 1,152-word measurement window, 5,266.285714 ns, matching the historical transaction count and duration. All 26 regenerated RF/high-PAPR vector files match their historical checksums. The activity PT and remaining independent scenes continue.
- Added separate directed path attribution and full timed-GLS stage continuation. The A0 four ECO and complete A0 top map remain active/queued; no RTL changes were made to DPD.

### 2026-12-20 14:16 CST — Activity and timed-check follow-up

- All five independent G8 native top gate activity cases are complete: 69.2 mW active, 47.2 mW 50% duty, 29.6 mW 10% duty, 24.4 mW idle, 82.7 mW high PAPR. The active window contains 1,152 checked payload words, 5,266.285714 ns and 4.94286 pJ/position. A stalled high-PAPR FSDB converter was terminated after an idle futex wait and the same verified FSDB was converted in a new workspace; both attempts are retained.
- Detailed same-SAIF diagnostic: all 1,862 out-of-range ramps are zero-toggle pins (1,860 functional-mode ICG TE pins and two constant reset synchronizer D pins). The affected cells collectively report 5.845445 mW including their other active pins. This is a pin-level diagnostic and should not be treated as an independent power measurement or a numerical extrapolation error bound.
- G8 top timed QAM passed independently at slow/max and fast/min with zero logged timing violations. Directed functional checks passed at both but reported 204 and 116 timing violations. Instrumented repetition of unchanged slow-corner directed stimulus confirmed common reset assertion at 1,610,000,000 fs, then the 203 gate checks at 1,611,428,570 fs. A crossing input changed at 1,785,123,000 fs before the additional synchronizer check at 1,785,142,856 fs. Functional reset/link behavior passes, and the timing events remain explicit failed checks.
- K4 single fresh DC area is 33,812.449731 um2, P2 single is 18,914.097957 um2; all four architectures' five project-SDC single-scope analyses are complete without violations. Four-scope P2 mapping and A0 top mapping continue. No release/default change.

### 2026-12-20 15:10 CST — Complete four-plane primary PPA matrix

- The A0 repaired baseline uses two measured 44-load fanout splits, post-repair area 425,928.183786 um2. Its five project-SDC corners have zero constraint violations; LEC 140,945 compare points and directed/backpressure/high-PAPR plus typical SDF GLS pass. Independent five-scene activity reports are complete.
- Current four-plane final area (A0 ECO/G8/K4/P2) is 425,928.183786 / 68,168.995765 / 137,242.530919 / 77,672.937818 um2. Measured full-activity power is 214.9 / 31.3 / 67.4 / 33.5 mW with equal 1,096-word, 5,010.285714 ns windows. The corresponding pJ/position values are 15.35 / 2.235714 / 4.814286 / 2.392857. All 20 primary scene windows match input/output hashes, payload count and duration. K4/P2 native LEC compare points 45,065 / 21,377 and the four-plane project-SDC/GLS screens pass.
- G8 area/active-energy reductions are 84.0%/85.44% vs current A0 ECO, 50.33%/53.56% vs K4, and 12.24%/6.57% vs P2. Three separate G8/P2 sensitivity pairs preserve a 5.90–6.31% energy benefit. These establish the four-plane measured comparison only; the separate strict optimizer guardband, global SEC and top timed reset/physical findings remain open.
- A0 top mapping remains in the common hold-repair stage. P2 and K4 top maps follow in the priority queue. No commit, product-default change, release action or DPD optimization has been performed.

### 2026-12-20 15:52 CST — A0 top map and original four-plane GLS

- A0 top DC completed under the shared mapping/hold/design-rule sequence; the final area is 669,256.206855 um2. Fresh G8 top area remains 311,186.946884 um2. This yields a measured top-level cell-area reduction of 53.50% before the remaining paired activity and closure gates are evaluated.
- Original A0 four-plane zero-delay normal, high-PAPR and backpressure plus typical SDF normal GLS pass. The original implementation's five-window activity is running to document the repair comparison. The selected A0 ECO already passed the same checks.
- The report generator now emits individual timed GLS scene outcomes and includes qualifying local physical-stage logs alongside report evidence. Completed STA markers are required before recorded setup/hold samples are classified as measured. The project-SDC and guardband profiles remain independent. P2 top hold repair, A0 top STA and K4 activity sensitivity are active; the remaining implementation and physical experiments remain pending.

### 2026-12-20 16:02 CST — All four-plane sensitivity pairs and A0 top STA

- All 12 four-plane sensitivity runs completed with independent gate activity and matching 1,096-word windows. G8 energy reduction is 85.09–85.23% versus A0 ECO, 52.88–53.08% versus K4 and 5.90–6.31% versus P2. The actual results are indexed by `sensitivity_summary.csv`.
- A0 top five-corner original-project-SDC PT completed with zero constraint violations, worst setup 0.094775 ns and worst hold 0.023261 ns. The separate optimization-guardband profile completed as well. Formality and independent A0 top activity are next in the current run; P2 top hold repair continues.

### 2026-12-20 16:54 CST — Top A0/P2 LEC, timed checks and activity

- A0 top native Formality passed 183,039 compare points. P2 top DC completed at 320,675.992917 um2 and original-map Formality passed 63,471 points. Its five project-SDC reports identify the same 35 DPD stage S6 fanout violations; the gate-only ECO draft resolves all 35 uniquely instantiated driver nets, moves 606 loads and keeps the original map available. No DPD RTL edit was made.
- A0 and P2 top zero-delay payload/reset/link tests pass. Slow and fast timed QAM runs pass with zero timing events. Directed timed GLS remains open with A0 140/116 and P2 173/80 checks. For A0 slow, 139 checks have the same reset-associated sample timestamp as G8 and one the same synchronizer sample timestamp. All counts remain actual failed timing outcomes.
- Original A0/P2 full-activity power is 208.0/70.3 mW versus G8 69.2 mW, with 1,152 payload words, a 5,266.285714 ns window and equal vector hashes. The A0 first conversion failed because the non-login shell omitted the Verdi converter path; the waveform and failure were preserved and the login-shell retry completed the first power measurement. Remaining duty/high-PAPR activity is active.
- Duplicate point execution now uses scope/variant-specific file locks, validated by same-run reuse of G8 map, GLS and power. The report includes individual timed checks and separate repaired-map numerical selection/qualification. The High-PAPR SDF-typical sensitivity runner captures independent delayed gate activity while retaining the original zero-delay power windows. Actual delayed sensitivity jobs are queued behind the active K4 top DC.

### 2026-12-20 17:15 CST — Completed A0/P2 original top activity and first timed sensitivity

- A0 top active/50%/10%/idle/high-PAPR power is 208.0/118.5/45.8/26.5/250.7 mW. P2 original top power is 70.3/47.7/29.7/24.4/84.5 mW. The A0 activity retry completed all five scenes. G8 top values remain 69.2/47.2/29.6/24.4/82.7 mW.
- P2 gate-only fanout ECO re-read completed at 320,689.712916 um2, an area increase of 13.719999 um2 for 35 buffers. The original lock-wait pre-tool draft was retained and the independent priority run regenerated the same measured repair. Strict five-corner STA completed; original-project-SDC STA, LEC, GLS and fresh activity follow. The main ECO monitor exited before K4 project analysis, so a separate K4 monitor remains active to perform measured fanout repairs after its five new project reports exist.
- G8 four-plane TT SDF high-PAPR delayed gate activity completed at 31.5 mW, equal to its reported zero-delay value at report precision. The netlist digest, three vector digests, 1,096 checked words and exact duration match the original activity window. Other paired timed activity points are active/queued. The source trees were rechecked and the 75 research and six release dirty entries remain byte-identical with identical Git status.

### 2026-12-20 17:58 CST — Complete original DC matrix and repaired P2 activity

- K4 top DC completed at 380,367.890014 um2, closing the twelve original mapping points. It remains under the same guardband and project-SDC analysis sequence. Five-corner project-SDC reports will determine the actual K4 ECO requirements.
- P2 ECO project-SDC PT has zero reported violations in all five corners; worst setup/hold 0.086989/0.023261 ns. LEC passed 63,471 points. Zero-delay and both timed QAM tests pass, with directed timing events 173/80 matching the original. Five independent ECO gate activity scenes completed at 70.3/47.7/29.7/24.4/84.5 mW, matching the original P2 at report precision and with identical vector digests, payload counts and duration.
- All four selected four-plane TT SDF high-PAPR activity points are complete; the reported zero-delay/delayed mW pairs are G8 31.5/31.5, P2 33.2/33.2, A0 ECO 199.5/199.5 and K4 64.5/64.5. Actual G8 SDF annotation entries are 226,889 IOPATH and 137,046 interconnect, all supplied entries annotated. Detailed activity audits for A0 full load (5,599 ramps), G8 (1,862), P2 and P2 ECO (1,862 each) resolve all listed pins and report zero nonzero-toggle affected pins, with associated cell power and classifications in the breakdown.
- The independent G8 top experiment U started actual ICC2 at 17:29, read all 353,797 mapped instances and five PVT views without mismatch, completed initial floorplan and PG creation. Core/chip areas are 582,169/597,529 um2. The coarse placement stage is active. Initial PG DRC is zero; placement, CTS, route and final PG/STA/power have separate actual checks. The 17:19 feedback checkpoint verified its ZIP and 200 reconstructed source files. Additional top delayed sensitivity and physical comparisons remain queued.

### 2026-12-20 18:54 CST — K4 ECO complete STA/LEC and functional gate checks

- Five K4 original top project-SDC corners each show 43 DPD S6 fanout violations; the exact current ECO resolves 43 unique driver nets, moves 752 loads and adds 43 matched-library buffers. DC re-read area is 380,384.746013 um2, 16.855999 um2 above the original. Five repaired project-SDC corners report zero violations, worst setup/hold 0.084038/0.023261 ns. Original and ECO RTL-to-netlist Formality each pass 87,159 compare points.
- K4 original and ECO zero-delay directed/QAM pass, and timed slow/fast QAM both pass with zero timing events. Both report 198/154 directed timing-check events. Independent original and ECO full activity both report 96.6 mW, corresponding to 6.9 pJ/position. The remaining activity scenes continue.
- G8 top U has completed coarse placement and continues the actual optimization/global-routing estimation stage. The initial optimizer setup/hold costs are reduced to zero, with subsequent physical legality, PG, external PT and gate equivalence still required. The actual 12 GiB swap fell to about 6.7 MiB during simultaneous mandatory runs; the optional A0 DFT insertion was deliberately interrupted, its transcript preserved, and a memory-gated retry scheduled. No scan qualification is claimed for the interrupted attempt.

### 2026-12-20 19:06 CST — Complete selected 40-scene pre-layout activity matrix

- The selected four-plane maps A0 ECO/G8/K4/P2 and top maps A0/G8/K4 ECO/P2 ECO each completed all five independent gate activity scenes. All 40 paired windows match the corresponding A0 baseline vector hashes, exact elapsed duration and completed payload count. K4 ECO top active/50%/10%/idle/high-PAPR power is 96.6/61.3/32.8/24.8/115.7 mW. Full-activity top E_pos for A0/G8/K4 ECO/P2 ECO is 14.857143/4.942857/6.900000/5.021429 pJ/position.
- The selected top area values are 669,256.206855/311,186.946884/380,384.746013/320,689.712916 um2. G8 measured top area/full energy savings are 53.50%/66.73% against A0, 18.19%/28.36% against K4 and 2.96%/1.56% against repaired P2. Numerical measurements retain separate qualification gates for timed directed GLS, strict guardbands, full SEC and physical implementation.
- A0 fixed-floorplan F began after the pre-layout map/LEC queue completed. ICC2 created the same five local PVT scenarios, recorded the reference pin positions and core/chip 1,240,639.526/1,263,376 um2. Its initial PG DRC report is clear. G8 U continues actual placement legalization. The primary activity matrix is complete; the optional DFT retry and delayed top activity experiments remain memory-gated. No product default, commit or release action has occurred.

### 2026-12-20 19:17 CST — Resource-contended physical attempt and TT export recovery

- Simultaneous A0 F and G8 U physical processes exhausted the local 12 GiB swap, with measured memory pressure reaching about 20% before A0 placement progressed. A0 F was deliberately stopped at 19:13 CST after saving the actual floorplan and reference pins; the preserved NDM/checkpoint and termination transcript are indexed under `failed_attempts/physical_A0F_resource_contention`. The G8 U run was retained. The physical queue now retries the A0 and other F/U experiments serially. No A0 routed or placed result is claimed from the terminated attempt.
- The first top delayed activity invocation correctly rejected a missing TT SDF: the primary top PT flow had emitted only slow/fast SDF for timed GLS. The follow-up TT SDF export uses the same mapped design, SDC, TT library and 0.95/1.05 derates, and verifies identical setup/hold against the previous completed TT report before permitting independent high-PAPR activity. The original failed invocations are retained. The optional A0 DFT retry is active after memory became available following the A0 F interruption.
- The 19:16 feedback checkpoint contains the complete selected pre-layout PPA matrix (40/40 matched windows), 15 mapped points including the three ECOs, 75 project-SDC and 75 guardband corner reports, and 11 native mapped LEC passes. The ZIP and 200 source file digests were independently verified. Full post-route experiments remain queued/active.

### 2026-12-20 19:40 CST — G8 digital top placement checkpoint

- G8 U actual place_opt completed and `check_legality` succeeded. Placed netlist area is 281,230.80 um2 with 276,977 standard cells; no PG wire, via or standard cell is floating. Congestion report lists 11,987 total overflow with 0.45% overflowing GRCs. Full post-placement PG DRC reports 64,450 M1 violations, comprising 8,826 insufficient spacings and 55,624 minimum metal edges. The same rule families were present in the completed single-plane route diagnostics. CTS is active; no physical closure is claimed.
- The physical queue preserves common constraints. Because the A0 F/U initial outline, pin placement and all mapped inputs are identical under the chosen floorplan calculation, a completed F may be reused as the U baseline with explicit source and artifact checksums, recording one independent run and both matrix points. All other architecture/mode combinations retain separate experiments.

### 2026-12-20 20:34 CST — Complete pre-layout delayed activity sensitivity

- Four independent top TT SDF exports completed and reproduced the associated prior TT STA setup/hold summaries byte-for-byte. All eight top/four high-PAPR delayed activity points completed with matching netlist hashes, vectors, payload counts and exact timing windows. Zero-delay/delayed power pairs agree at report precision: four A0 ECO/G8/K4/P2 199.5/31.5/64.5/33.2 mW; top A0/G8/K4 ECO/P2 ECO 250.7/82.7/115.7/84.5 mW. G8 top SDF counts are 2,232,058 IOPATH and 813,043 interconnect entries, with every supplied entry annotated in the elaborated design. This is independent gate activity evidence.
- The optional A0 DFT second attempt reached scan-cell insertion, scan-chain routing and subsequent mapped optimizer work; the last observed design-rule cost was 188,943. It was deferred to free actual host memory for the required delayed activity and physical experiments. Both attempts and partial evidence are retained, with no scan signoff claim.
- G8 U has legal placement and is executing clock optimization, detailed clock routing and propagated-clock timing optimization. Intermediate post-CTS hold cost remains high; the actual final CTS and independent post-route reports are required. The separate original-project guard-value post-route analysis is prepared against the same resolved physical paths and extracted parasitics, alongside the strict optimizer profile. Remaining physical runs remain in the serial queue.

### 2026-12-20 21:00 CST — Extended actual RTL formal evidence

- With unchanged proof harnesses and the same 2 GiB tool memory cap, the isolated extended runs use a 12-minute global limit and 300-second property limit. A0 pipeline completes 77/515 proven, 438 inconclusive, versus the original 1/515. K4 pipeline completes 1,139/1,139 proven, with 1,075 non-vacuous in the actual tool report, versus the previous 541/1,139. Full end-to-end SEC remains a separately evaluated gate. Extended G8 SEC is active. The initial extended invocation rejected missing `VC_STATIC_HOME` before elaboration, retained under failed_attempts, and was retried with the verified tool environment.
- The 20:44 checkpoint ZIP includes the complete eight delayed activities and the actual G8 placement checkpoint; its source reconstruction verified 203 files. G8 U is still performing clock optimization under the unchanged constraints. Physical closure remains open.

### 2026-12-20 21:10 CST — Extended G8 SEC result

- The extended G8 native RTL SEC selected payload assertion remains inconclusive at depth 34, and the selected nonzero 64-accept cover remains inconclusive at depth 64. The other three assertions were not rerun by this targeted query; their previous proved results and the separate deterministic 64-accept witness are retained. No real counterexample was reported. Full SEC qualification stays open.
- G8 top U actual CTS final optimization continues, including the tool's warning concerning remaining large hold violations. The pre-layout functional and measured PPA gates retain their separately recorded status.

### 2026-12-20 21:33 CST — Four-plane G8 physical placement

- The independent G8 four-plane experiment U saved a legal placement with 43,950 standard cells and 57,143.60 um2 netlist area. Total placement overflow is 887, 0.15% overflowing GRCs. Full post-placement PG check reports 13,550 M1 rule violations (1,570 spacing and 11,980 minimum metal edges), with zero floating PG wires, vias or standard cells. Initial floorplan PG DRC was zero. CTS is running under the common physical configuration; the top G8 U remains in clock optimization.
- `tools/v21/physical_summary.py` and `tools/v21/phase_report.py` now preserve each stage's PG DRC count separately from final route and identify archived interrupted attempts. The summary parser was checked against actual floorplan and placement reports for G8 top and four; no final route conclusion is inferred from placement.

### 2026-12-20 21:54 CST — Evidence archive validation and physical follow-up

- The current checkpoint ZIP is 125,121,804 bytes, SHA-256 `316820142ea6b6ff5e44d0a69032f97fc282f7c86fe394661fc53a8e681dcc81`. ZIP integrity, member checksums and 204 reconstructed modified/new files passed. Original research/release dirty content and status again match their Phase 0 manifests.
- The physical stage summary separates all four PG checkpoints, counts top and four-plane independent runs separately, and packs `physical_readiness.md` and retained attempt reasons. The waiting top queue was reordered to A0/G8/P2/K4 to prioritize the closest P2 control once the A0/G8 pair is available. No active tool was interrupted by this queue change. The physical G8 top and four-plane CTS runs continue.

### 2026-12-20 22:04 CST — Four-plane G8 CTS milestone

- G8 four U completed legal CTS, netlist area 77,385.70 um2 with 72,917 standard cells. Five-corner clock report shows 21,092 sinks, 435 repeaters, worst latency 0.39 ns, global skew 0.25 ns, zero reported clock transition/cap DRC count. Full PG check reports 16,313 M1 errors (1,974 spacing and 14,339 minimum metal edges), zero PG floating objects. Actual data detail routing is active. Top G8 U clock-opt incremental global routing is complete, with final timing/reporting still active. Physical stage qualification remains open.

### 2026-12-20 22:24 CST — Top G8 CTS and four-plane G8 routed evidence

- Top G8 U completed legal CTS, 319,212.26 um2 netlist area, 342,323 standard cells, 63,140 clock sinks and 1,185 repeaters. Maximum corner latency/skew 0.59/0.41 ns, reported clock transition/cap count zero. Full PG DRC 70,827 M1 (9,979 spacing, 60,848 minimum edge), PG floating objects zero. Signal routing is running.
- Four G8 U completed legal detailed route and extracted five PVT views using typical RC, netlist area 75,046.83 um2, total routed wire 734,213 um, zero signal opens/DRC, zero floating PG objects, full PG DRC 15,471 (1,851 spacing and 13,620 minimum edge). Independent strict five-corner PrimeTime worst setup 1.003890 ns and hold -0.009990 ns. TT SPEF annotation includes all 70,894 signal pin-to-pin nets. Gate-to-gate Formality passed 21,353 compare points. First routed VCS activity independently checked all 1,176 words, 1,096 captured payload words and exact matched activity duration; the supplied 223,279 IOPATH and 137,320 interconnect SDF entries were completely annotated. Actual PT power is active.
- `tools/v21/postroute_project.py` now supports both top and four original-project profiles (the measured four source SDC and actual one-clock export anchors verified). `tools/v21/physical.py` invokes both profiles for future physical four points. `asic/v21/power.py` records actual routed SDF, SPEF and SDC digests for new experiments, keeping the same stimuli and activity-window checks. The G8 four original-project independent analysis is queued after the current physical processes; no closure is inferred from physical or activity completion alone.
- First four-plane routed full-load actual power completed at 45.6 mW, 3.257143 pJ per checked parallel position with 100% mapped-net activity annotation. The matching pre-layout point is 31.3 mW; actual clock-network/register/combinational power reports are 18.7/9.552/17.3 mW after routing and 17.4/8.178/5.799 mW before routing. `physical_summary.py` now independently binds the compile SDF, extracted SPEF, SDC and annotation files and reports same-vector/window checks for each routed scene. The parser was verified on this completed actual scene.

### 2026-12-20 22:30 CST — Four-plane G8 routed activity completion

- All five G8 four U routed activity simulations and extracted-TT PrimeTime power analyses completed. Full/50%/10%/idle/high-PAPR power is 45.6/25.1/8.215/3.888/44.5 mW; full activity 3.257143 pJ per checked parallel position. Each vector digest, exact activity duration and checked count matches the corresponding pre-layout point, with 100% mapped-net SAIF annotation. The physical driver returned nonzero for the independently recorded PG and five strict post-route constraint checks, while preserving all successful stage products. P2 four U awaits memory headroom and top G8 U signal detailed routing continues.

### 2026-12-20 22:36 CST — P2 controlled physical experiment

- P2 four U completed actual floorplan with core/chip 148,872.486/156,816 um2, all five PVT views matching and zero initial PG DRC. The same configuration and memory gate are applied to this strong control; placement is active. G8 top U actual first signal-route pass completed and repair is active. The Chinese report now includes explicit per-mode physical stages, signal/PG checks, extracted STA and activity counts in addition to the full machine-readable table.

### 2026-12-20 22:49 CST — P2 four-plane placement checkpoint

- Actual legal P2 four U placement completed with netlist area 67,490.54 um2, 53,067 standard cells, overflow 1,183 and 0.18% overflowing GRCs. PG floating objects zero; full PG DRC 16,808 M1 (2,125 spacing and 14,683 minimum edge), the same rule families as G8. P2 CTS and G8 top route optimization are active. The physical report distinguishes the achieved L3 measurement level from constraint closure; four G8 is L3/NOT_CLOSED. No final routed ranking is inferred from placement.

### 2026-12-21 22:31 CST — Host restart recovery

- Host uptime reports a restart at 22:28:27 CST. The preceding top G8 route optimization, four-plane P2 clock optimization and checkpoint archive process were interrupted externally. Their original NDM, transcripts, input manifests and zero-byte interrupted ZIP are preserved separately. The 21:54 verified archive was restored by SHA-256. Both physical jobs now use copied, byte-verified saved blocks (`cts` for G8 top, `placed` for P2 four) and the identical remaining TCL command sequence, with separate continuation logs and the original start-to-checkpoint transcript retained. The copied stale master lock was moved outside the database after verifying that the old host processes were gone. `tools/v21/physical_resume.py` implements the checked continuation, and `physical.py` consumes its manifest. The waiting top matrix was restarted.
- `tools/v21/report.py` now writes and validates a distinct temporary ZIP before atomic replacement of the canonical verified archive. Historical verified archives and interrupted evidence remain available. All source and report changes remain uncommitted. The previous G8 four route and all five actual routed activity results were verified present.
- The actual resumed blocks both linked their original design tops, with all applicable PVT views reporting no mismatches and new legality checks passing. The G8 CTS continuation started signal route, and P2 placement continuation started clock_opt. Formality's local `man set_svf` confirms support for `-append`, now used to supply both original and continuation SVF data before reading designs in any resumed gate-to-gate check. The native continuation command is documented in `docs/v21/REPRODUCE.md`.
- The 22:39 recovery checkpoint archive initially included untracked tool-help diagnostic files written to the worktree root, including an environment snapshot. That archive and its reconstructed tree were moved into the restricted local Phase 0 evidence directory, the prior valid canonical ZIP restored, and all generated root artifacts moved out of the source worktree. The pack source collector now excludes the known tool-help output names. A new clean checkpoint is being generated; the diagnostic checkpoint is unsuitable for delivery. The active physical runs were unaffected.

### 2026-12-21 22:41 CST — Original-project routed four-plane analysis

- G8 four U completed all five independent original-project post-route PT corners against the same extracted routed design; worst setup/hold 1.303890/0.020010 ns. Each corner has 599 max-fanout and 10 min-capacitance violations (PT abbreviates the latter as `VIOLATED: increase significant digits`). Example real routed CTS driver fanout 280 versus the fixed requirement 32. Total original-project violations are 3,045 across five corners; strict profile 7,178. `tools/v21/physical.py`, `physical_summary.py` and `report.py` now count both full and abbreviated violation markers and separate min-capacitance, while `asic/v21/postroute_pt.tcl` requests six-digit constraint reporting for future runs. Pre-layout original-project reports contain no abbreviated violation marker. The physical closure state remains NOT_CLOSED, including full PG and missing signoff RC mapping.
- The clean recovery archive finished at 22:47 CST (125,980,481 bytes, SHA-256 `ab9ea5958bc069bb713ee95d32093bcd4db0b0d4a9df3434b7d47e1ebf8421d2`). ZIP validation and 205 reconstructed modified/new sources passed, with zero root native-tool diagnostic artifacts in the source entries. Original research and release dirty bytes/status again match the protection manifests. The actual G8 four L3 data and all five project post-route timing reports are included.
- Following resumed G8 route_auto, the actual route-opt initial QoR summary exactly matches the pre-restart tool summary, including setup/hold, TNS, violation counts, leakage, area 319,212.25 um2 and 342,323 cells. `route_resume_comparison.json` preserves both measured rows. P2 four CTS holds are being repaired, with internal hold cost reduced from 1,254.45 to 0.02; no final CTS timing closure is inferred.

### 2026-12-21 23:05 CST — Recovered P2 four CTS milestone

- P2 four U saved a legal CTS block after the checked continuation from placement. Netlist area 84,760.30 um2, 79,383 standard cells; 21,116 clock sinks, 410 repeaters and worst latency/skew 0.43/0.24 ns. Reported clock transition/cap DRC count zero. Full PG check 19,315 M1 errors (2,441 insufficient spacings, 16,874 minimum metal edges), zero PG floating objects. Actual detailed data routing is active. The stage report parser reads anchored continuation markers without duplicating previously completed stages.

### 2026-12-21 23:20 CST — P2 four-plane route and signal repair queue

- P2 four U routed save and five PVT typical-RC extraction completed from the checked placement continuation. Netlist area 83,028.05 um2, routed wire 1,104,159 um, zero opens and one less-than-minimum-area signal DRC. PG DRC totals 18,641 M1 (2,378 spacing, 16,263 minimum edge) with zero floating PG objects. Original independent PT, Formality and activity are running. The new `tools/v21/physical_repair.py` uses a separate hash-verified copy of the completed routed NDM, performs native incremental detail routing under the same settings and re-exports all five SPEFs, checks and activity. `physical.py` shares the routed evaluation without changing the original point. The local ICC2 man page confirms the actual `route_detail -incremental true` syntax. The repair queue is conditional on measured nonzero signal DRC; original P2 and G8 top attempts remain unmodified. A0/G8/P2/K4 top baseline queue waits for these priority diagnostics, and top/four matrix counts exclude repair copies.

### 2026-12-21 23:23 CST — P2 routed timing and gate equivalence

- P2 four U strict five-corner worst setup/hold 1.251066/-0.017246 ns; original-project worst 1.551066/0.012754 ns, each corner 550 fanout and 10 min-capacitance violations. Actual gate-to-gate Formality passed 21,377 compare points. The original pre-restart SVF was invalid (FM-339) and ignored, with only the valid continuation SVF read. The first transcript is retained and a clean valid-continuation-only retry is running. The post-route FM script now uses the valid continuation SVF when present, appending separate repair SVF for any later repair.
- `physical_netlist_audit.py` independently checks real exported clock-gate wrapper and filler connectivity. G8/P2 four each have 652 empty wrappers with no connected outputs, 12 connected real clock-gate outputs and 110,883/124,316 filler instances without signal connections. There are no missing clock-gate module definitions; Formality reports zero unmatched primary inputs/black-box outputs. This explains the expected unmatched black-box input pins, preserving actual exported design and tool evidence. The checks are included in future routed evaluations. P2 routed activity is active; G8 top routed block is saved and report/export stages are in progress.
- P2 four clean resumed gate-to-gate Formality retry exited zero, 21,377 passing points, with no `Error:` line. The original invalid-SVF attempt and clean retry are retained separately. First P2 routed full-load activity completed at 50.5 mW (3.607143 pJ/position), same checked 1,096 words and exact vector/window as G8 four's 45.6 mW (3.257143 pJ/position). All 329,710 IOPATH and 159,310 supplied interconnect SDF entries annotate, and 85,579 mapped nets/72,105 leaf cells annotate at 100%. The remaining four P2 activity scenes continue. Physical closure remains open for both variants.

### 2026-12-21 23:30 CST — Four-plane complete paired physical diagnostics

- P2 four U completed all five actual routed SDF activity and TT extracted power scenes with exact matching original windows and vectors, 100% SAIF net/leaf annotation. Full/50%/10%/idle/high-PAPR 50.5/27.5/8.718/3.915/48.6 mW (full 3.607143 pJ per position). G8 comparison raw values 45.6/25.1/8.215/3.888/44.5 mW and routed area 75,046.83 versus P2 83,028.05 um2. Both L3 experiments remain NOT_CLOSED for actual PG/electrical checks and the unverified signoff RC mapping. `physical_observed_pairs.csv` reports only matched actual stage measurements explicitly as unqualified diagnostics. The P2 signal repair copy is active after successful original FM and power capture.
- G8 top U legal routed block check shows zero signal open nets and DRC, 316,372.71 um2 netlist area, 4,024,900 um wire and zero PG floating objects. Full PG DRC and final extracted SPEF export are still in progress. The original physical mode is kept unmodified.

### 2026-12-21 23:33 CST — Top G8 routed export and P2 signal repair

- Actual G8 top U routed export finished with five PVT typical-RC SPEFs (658–673 MiB each), zero signal opens and DRC, zero floating PG objects, netlist area 316,372.71 um2 and wire length 4,024,900 um. Full PG DRC 69,177 M1 (9,705 spacing, 59,472 minimum edge). Independent PrimeTime is active. Routed netlist audit of the actual export passed 1,763 empty wrapper outputs disconnected, 97 connected real clock-gate outputs and 457,518 filler instances without signals.
- The separate P2 four U_signal_repair1 incremental route succeeded in clearing the one measured signal minimum-area DRC (1 -> 0), open-net count remains zero, netlist area unchanged at 83,028.05 um2 and PG DRC unchanged at 18,641. Re-extraction and independent complete STA/LEC/activity are in progress on the repaired copy. The original point and its constraint/DRC violation remain in the matrix; repair does not provide PG qualification.
- P2 four repaired copy independently reproduced all ten strict/original-project timing summary files exactly, passed gate-to-gate Formality 21,377 points, and repeats the empty wrapper/filler connectivity audit. Repaired five-scene activity is launching. G8 top U strict five-corner post-route PT completed, worst setup/hold -0.012234/-0.014446 ns. Slow-corner setup endpoint is in the unchanged DPD `term_q_s8` register. Independent original-project five-corner analysis is running; the actual strict violations are retained.
- G8 top U independently completed all five original-project post-route PT corners, setup/hold worst 0.287766/0.015554 ns. Report has 2,363 fanout and 9 min-capacitance violations in every corner plus 22 transition violations in ssg0p81v125c (11,882 total). TT extracted parasitic audit covers every one of 381,882 signal pin-to-pin nets. Strict profile remains separate. Valid continuation-guide gate Formality is running. P2 repaired four activity has 4/5 complete at current time, with full power 50.5 mW unchanged at report precision.

### 2026-12-21 23:44 CST — P2 signal repair full independent revalidation

- P2 four signal repair1 completed all five actual routed SDF/TT extracted activity scenes and reproduced the original power values exactly at report precision, 50.5/27.5/8.718/3.915/48.6 mW, with matching vectors, counts, duration and 100% annotation. All ten timing summaries remain identical, native gate-to-gate FM passes 21,377 points, signal DRC 1 -> 0, zero opens, area and PG count unchanged. Before/after evidence in `physical/four/P2/U_signal_repair1/repair_power_timing_delta.json`. The original and repaired physical points remain NOT_CLOSED because of PG and electrical violations and incomplete signoff RC mapping. G8 top gate FM remains active.
- G8 top U clean gate-to-gate Formality completed at 23:45, 63,447 compare points, valid continuation-only guide and no error marker, 531 matched primary inputs and zero unmatched primary inputs/black-box outputs. Real routed SDF activity build started with 425 MiB TT SDF and the actual routed top netlist, followed by independent five-scene extracted-RC power.
- The G8 top first actual routed SDF VCS full workload passed 1,232 words with 1,152 measured payload words and the exact original time window. All 2,202,008 IOPATH and 816,356 supplied interconnect SDF entries annotated. Extracted power analysis is running. The 23:50 clean recovery archive (128,432,406 bytes, SHA-256 `b82dd4005b63ace54a8216571d3c7c8990432980b709fabb82985cdb2961b6bd`) passed ZIP/member validation and 207 source reconstruction, with no root tool diagnostic artifacts. The original worktree protection checks are included; the physical experiments remain active.
- G8 top routed full-load independent power completed at 103.1 mW / 7.364286 pJ per checked position, exact matched 1,152-word window, 100% annotation of 385,889 nets and 329,265 leaf cells. Clock/register/combinational 45.6/13.2/44.3 mW, actual DPD hierarchy total 50.2 mW. Of 109 resolved out-of-range ramp pins, one (`u_cfg/ctosc_gls_inst_40276/I`) toggles; affected-cell total 1.343189 mW is recorded and is not an extrapolation error bound. `physical_summary.py` now includes per-scene power group/ramp evidence. Remaining four top business scenes are active.

### 2026-12-22 00:01 CST — A0 physical baseline continuation

- Resource gate confirmed 14–16 GiB available memory, 7.7 GiB free swap, no other ICC2 process. A0 top F original resource-interrupted floorplan and pin constraints were copied from preserved attempt and byte-verified. `physical_resume.py` now also continues a `floorplan` checkpoint with exactly the original `place_opt` and subsequent TCL commands. An initial copy invocation failed because the destination variant parent was absent, with no tool launch; corrected by copying the whole variant directory and verifying the saved block. A0 resumes as the sole ICC2 process while the remaining G8 top VCS/PT activity tasks run with monitored headroom. The normal serial matrix retains the per-scope lock and checksums, using the verified A0 F or preserving any real retry failure. No original floorplan evidence was modified.

### 2026-12-22 00:12 CST — Top G8 complete L3 diagnostic

- All five actual G8 top U routed SDF activity/TT extracted power reports completed, full/50%/10%/idle/high-PAPR 103.1/64.8/34.5/26.2/136.5 mW, full 7.364286 pJ per position. Every measured vector/count/duration matches its original pre-layout workload, with 100% mapped-net activity annotation. Actual gate-to-gate FM, five strict and five original-project extracted PT corners are complete; zero signal opens and DRC, 69,177 PG DRC and independent electrical constraints remain. Top G8 is L3 measurement / NOT_CLOSED. The signal repair queue correctly skipped G8 because the final signal DRC count was zero. A0 F recovered floorplan is executing coarse placement as the sole ICC2 process, with normal serial matrix waiting on per-scope lock. A0 default remains unchanged.
- A0 F coarse placement is progressing (4% at 00:15 CST), with 167,258 sequential cells selected for slack balancing. An independent additional formal strategy retry is active: unchanged native G8 SEC and A0 pipeline harnesses, same 12-minute/300-second/2 GiB limits, only the native documented `fml_auto_abstraction true` engine setting changes. No new assume, data, clock or reset contract is introduced. Results and previous inconclusive attempts will be reported independently; memory gate protects the sole active ICC2 placement.
- The first auto-abstraction strategy invocation exposed native `FML_VAR_PRECOMPILE_ONLY` because the option was set after elaboration. Its actual warning and interrupted state are preserved under failed_attempts/formal_auto_precompile_setting. Only that formal subprocess tree was stopped; `formal_extended.py` moved the option before `read_file`, and the actual retry has accepted it before design load. No A0 physical interruption or additional proof assumption.

### 2026-12-22 00:21 CST — Concrete replay of formal abstraction counterexample

- The real native auto-abstraction G8 FPV run reports payload falsified depth 4 and the 64-accepted-word cover at depth 4. A new actual trace export reproduced the tool result and generated both FSDBs and saved traces. The concrete VC Formal replay (auto abstraction disabled) rejects both sets of internal state assignments as unsatisfiable at time 3, and an independent depth-5 concrete check reports both goals inconclusive/no falsified or covered. The separate real VCS replay uses only original top-level inputs extracted from each VCD and verifies five sampled post-reset cycles with zero mismatches; accepted count 3 and common valid data `6666666666666666`. The trace disposition JSON binds the actual FSDB, formal and VCS results. The abstract counterexample did not reproduce on the concrete design; whole SEC remains INCONCLUSIVE. The original generated manifest's phrase input-only referred to the intended check; native replay actually includes internal assignments, which is why separate primary-input-only VCS replay was required.
- The alternate A0 auto-abstraction reports 3 proven and 512 falsified pipeline-local properties. Retain the tool result separately and investigate concrete trace replay; it does not establish actual functional differences. The previous real unabstracted A0 pipeline proof remains 77/515 proven. A0 physical placement remains active.
- The 00:19 clean feedback checkpoint, 128,810,189 bytes SHA-256 `e7759390d1461b6d1cbcd93e83179c6e8ce137a4afdda91b1f7c277eb21f7765`, passed member and 207-source reconstruction checks, includes complete top G8 L3 and paired four G8/P2/P2 repair L3 diagnostics and the recovered A0 floorplan. Zero root tool artifacts; original worktree protection evidence matches. Later concrete formal trace replay evidence is retained locally and will be included in the next checkpoint.
- Actual A0 auto-abstraction trace export re-ran all 515 local properties, preserving 3 proven/512 falsified and two compressed native saved counterexample traces. The first concrete replay command rejected missing `-property`, and a pre-tool retry parser found zero properties due to spacing in the native report; both actual failed logs are preserved. The corrected concrete VC Formal replay (automatic abstraction disabled) explicitly selected all 512 reported false properties, replayed both saved traces, reported zero falsified and 512 inconclusive with non-vacuity. Separate unabstracted depth-5 check has 515 inconclusive and zero falsified. The abstract failure patterns did not reproduce in concrete RTL, and no new unbounded proof is claimed. `formal_auto_trace/a0_trace_disposition.json` records result and actual report hashes. A0 physical coarse placement remains active.
- Feedback packing now explicitly includes the small actual G8 abstract counterexample FSDB/VCD, concrete input-only replay benches and native saved trace sets, including the A0 two shared traces, preserving the genuine failure investigation without packaging restricted libraries or large unrelated waveforms. Raw original logs and attempted replay failures remain indexed.

### 2026-12-22 09:31 CST — Second host restart and checkpointed A0 flow

- Host uptime restarted at 09:23:29 CST, with prior A0 F actual placement interrupted at coarse place 46% and no completed new placement block. The entire second interrupted attempt is preserved under `failed_attempts/host_restart_20261222/A0`. The original saved floorplan was again copied and byte-verified. Native ICC2 `man place_opt` and `man clock_opt` confirm each major stage can be directly selected via `-from/-to`. The A0 retry uses the same five place stages and three clock stages in original order with intermediate NDM saves, plus `route_auto` save before `route_opt`. Same original constraint and geometry budgets, host option 4 cores, no stage omitted. The invocation boundaries are changed for resilience, so any paired physical observation will identify this recovery configuration. Actual A0 tool accepted `place_opt -from initial_place -to initial_place`, now running. Subsequent intermediate resume support retains separate interrupted output and verified database hashes. Normal serial top queue restarted; completed G8/P2 L3 and concrete formal replay data remain preserved.
- 09:38 clean checkpoint ZIP 130,293,741 bytes, SHA-256 `e981486a5dd85ca7d1f667fdcb69fa95e50677b32f61fdd402ac2779a1d9ae8d`, with member integrity and 209 rebuilt sources verified. Actual G8/A0 concrete trace dispositions and 13 saved trace files are present; no root native-tool diagnostic artifacts. Both original worktree protection checks match. Future freshly started top modes use the same native stage-split configuration as A0 F when present, and the report records the actual invocation profile for each point. Existing G8 U measured continuation evidence retains its own profile.

### 2026-12-22 10:07 CST — A0 durable initial-placement checkpoint

- A0 top F actual native `place_opt -from initial_place -to initial_place` completed in 34m16s and saved `place_initial` NDM, with the anchored checkpoint marker and saved-block SHA-256 file inventory (`checkpoint_place_initial.json`). Subsequent `initial_drc` is active. This intermediate checkpoint preserves actual completed solver work across a host interruption; final place/CTS/route qualification remains pending. No business, timing or physical rule budget changed.
- A0 F native initial_drc completed in 5m06s and saved the actual `place_drc` block, with verified block file inventory (`checkpoint_place_drc.json`). Initial_opto is active. No fully legalized final placement is claimed from the intermediate point.
- A0 F staged initial_opto completed at 10:51:09 (39m29s) and saved `place_opto`; final_place completed 11:02:59 (11m22s) and saved `place_final`. Both actual markers and saved-block file SHA-256 inventories verified. Final_opto is running. The later coarse placement was in the native final_place stage, as confirmed by the actual stage completion timestamps.
- 11:11 CST clean checkpoint ZIP 130,302,460 bytes, SHA-256 `94b189ddf891e2c9798d455fc6b0a8f0c16bed8ba0a32bff8da0dea0b91a6733`, verified all members and 209 reconstructed source files. A0 four intermediate checkpoint inventories and explicit invocation profile included; original 75/6 dirty worktree checks match. Native final_opto remains active.

### 2026-12-22 11:39 CST — A0 top fixed-floorplan legal placement

- A0 F completed native final_opto (32m24s), passed independent check_legality and saved full `placed` NDM. Actual placement area 504,335.54 um2, 402,167 standard cells, core/chip 1,240,639.526/1,263,376 um2. Total congestion overflow 12,999 (0.23% overflowing GRCs), PG floating objects zero, full post-placement PG DRC 119,240 M1 (13,664 spacing, 105,576 minimum edge). Verified saved-block SHA-256 inventory in `checkpoint_placed.json`. Native CTS build_clock is active. A0 has actual L2 placement evidence and the same observed PG rule families as G8/P2; final physical closure remains open.
- 12:15 CST clean checkpoint ZIP 130,310,317 bytes, SHA-256 `bfbf1c446f22a942955c93e698fcef7c141683f2a7c30bf22e406657f4d47fe8`, all archive integrity checks and 209 reconstructed sources passed. The actual A0 legal placement and saved block hash inventory are included. Both original worktree checks remain byte/status-identical (75 research, 6 release). Phase 7 readiness appended to the original probe record to identify current diagnostic capability, approved PG/signoff RC dependencies and next native continuation command. A0 CTS remains active; no physical ranking claimed.
- 12:38 CST: A0 top F native `clock_opt -from build_clock -to build_clock` completed in 58m28s (3h03m46s aggregate CPU, peak 13,194 MB) and saved the actual `cts_build` NDM block with anchored checkpoint marker and SHA-256 inventory `checkpoint_cts_build.json`. The next native `route_clock` stage is running. This is durable progress within CTS, pending full clock routing, final optimization and independent timing/PG checks.
- 12:47 CST: A0 top F native `route_clock` completed in 8m17s, with 3,570 clock nets detail routed in subsequent extraction output. Saved and hash-verified `cts_route` NDM, with final clock_opt stage active. Full CTS timing and PG reports are pending.
- 13:29 CST: clean feedback checkpoint ZIP 130,315,945 bytes, SHA-256 `97c1713a18ac2b192a8873ddfda32820bebd3b581f94b9e6bc861cd133bf155c`; both archive and source reconstruction passed. Includes A0 build_clock/route_clock hashed snapshots and current Phase 7 readiness. A0 final clock optimization still computing.
- 13:50 CST: A0 CTS final_opto reported two `OPT-209` warnings during a long hold-search interval (Phase 13 internal hold cost 13,713.05). Subsequent Phase 17 actual internal cost was 497.28 with standard-cell area rising from 508,000.16 to 737,852.38 um2 and instance count from 416,241 to 753,814. This is an in-progress optimization observation, pending final placement/CTS reports and independent STA. Congestion-aware timing-driven placement active; no constraints changed.
- 14:16 CST: during A0 final CTS, an independent local SpyGlass process temporarily consumed 5–6 GiB resident memory; available RAM plus swap dropped to ~3.4 GiB. It exited without intervention, and the A0 process remained active. The native global-routing QoR summary now reports setup violation count 0, worst hold violation 0.1901 ns with 18,539 violating paths, area 737,828.38 um2 and 753,739 instances. Intermediate results only; final CTS/route independent checks pending.

### 2026-12-22 16:25 CST — A0 top F complete CTS checkpoint

- Native `clock_opt -from final_opto -to final_opto` completed in 3h32m28s (9h02m17s aggregate CPU; peak 16,711 MB). Clock-opt final QoR reports worst setup -0.0013 ns (3 violating paths), worst hold -0.0944 ns (2,110 paths), 44 max-transition violations, area 718,362.25 um2 and 710,324 instances. Independent `check_legality` succeeds, PG connectivity zero floating, full PG DRC 147,326 (17,864 M1 spacing, 129,462 M1 minimum edge). Full CTS saved, anchored marker `V21_APR_CTS_COMPLETE` verified, and all 22 saved block files inventoried in `checkpoint_cts.json`. Proceeding with the original filler/signal routing sequence. No physical closure claimed.
- 16:53 CST: A0 top F native route_auto completed in 26m22s (1h38m50s CPU), final detail router DRC summary zero. Saved actual signal_route NDM and verified file hashes in `checkpoint_signal_route.json`; subsequent native route_opt active. Full signal/PG DRC, extraction, STA, LEC and SDF power still require final reports.
- 16:59 CST: clean feedback ZIP checkpoint 130,326,639 bytes, SHA-256 `9c9849f8ca0bda69a87bd98001540d69c6f486b2a3aa3b804612f5a3eb458223`; archive integrity, all member hashes and 209 reconstructed sources passed, both original worktree protection checks unchanged. Includes full A0 CTS and signal_route saved-block hashes. Native route_opt initial extracted QoR setup/hold -0.1415/-0.0897 ns (227/3,849 paths); optimization active. No new scope qualification.

### 2026-12-22 17:38 CST — User-directed stopping boundary and storage audit

- The user requested completion of the current backend work and then stopping due to F: disk utilization. Cancelled the waiting physical_follow_retry shell and its blocked Python child (confirmed exited); the active A0 F ICC2/parent remain running. No further top physical mode will launch. Actual guest run storage ~89 GiB and handoff copies ~31 GiB, host F: free ~31 GiB. Raw source and failure evidence retained. Asked for explicit permission to clean only generated duplicate feedback copies and successfully reconstructed temporary trees.
- 18:20 CST: actual A0 top F route_opt completed at 18:13:19 (1h21m18s, 4h00m15s CPU, peak 16,839 MB). Native final QoR setup/hold -0.0154/-0.0925 ns with 59/1496 violating paths, 109 transition violations, 0 maxcap. Independent route legality succeeds, `route_qor.rpt` actual 698,997.74 um2, 625,202 leaf cells (buffer area 199,126.49 um2). Filler and routed NDM saved, actual 26-file hash inventory `checkpoint_routed.json`. Native final check_routes and physical export still running under user-directed stop boundary. Host F: remaining ~30 GiB; no other variant running.
- 18:34 CST: actual A0 F ICC2 route/export ended with anchored completion; wall 9.05 h for the staged continuation, CPU 25.23 h, peak 16,839 MB. Final independent check_routes reports 2 signal DRC and 0 opens, 675,995 nets with 0 not extracted; PG connectivity zero floating, full PG DRC 137,468 (16,764 M1 spacing, 120,704 M1 minimum edge). Five actual typical RC/PVT SPEFs emitted (~6.3 GiB combined), native saved routed block retained. Current A0 independent PT started. Host F: ~24 GiB free, no additional variant campaign running. No separate signal repair or expanded experiment will be started under the requested stopping boundary.
- 19:05 CST: user explicitly authorized cleanup of redundant historic feedback archives/extracted copies and successfully verified temporary reconstruction trees only. Verified the current ZIP SHA-256 and ZIP integrity, enumerated 43 exact permitted paths, removed those copies and recorded 30,884,868,096 allocated bytes (28.76 GiB) in `authorized_cleanup_results.json`. Guest usage dropped to ~420 GiB and handoff to ~3.3 GiB; Windows F: remained ~15 GiB free at this observation. Latest archive and original source/failure/actual run evidence retained. No host virtual disk manipulation. Final report will optionally hardlink stable local evidence to avoid duplicate allocation; ZIP and patch remain independent content-hashed copies.

### 2026-12-22 19:12 CST — User-directed stop at the completed full-load power node

- User requested stopping at the current safe node for disk cleanup and compaction. Paused the A0 power driver while its already-running active_256qam PT child completed, verified exact native `THERMO5_V16_POWER_COMPLETE` marker and captured the completed zombie wrapper exit status 0 before sending TERM/CONT to the driver. Native actual active_256qam SDF GLS passed 1,232 words, matching capture 1,152 payload words / 5,266,285,714 fs, converted SAIF and measured total 268.7 mW. Saved tool log and power summary hashes in `power/active_256qam/pt_user_stop.json`. The driver exit -15 is the deliberate stop; four later scenes were never launched. No other backend tasks queued. No new physical comparison qualification.
- All five strict and all five original-project extracted PT corners completed, worst setup/hold -0.013317/-0.082312 ns and +0.286682/-0.052312 ns respectively. Formality passed 183,039 compare points, zero failing. Host F: ~15 GiB free; clean final stopped-run pack uses hardlinks for stable copied raw reports to avoid additional data allocation. All original/failure evidence retained.
- 19:19 CST: stopped-run feedback ZIP verified: 131,995,378 bytes SHA-256 `b5c19e3eaaf835b9034ad05b21dfea401d199eecfd7ac00753a77053b885ecfb`, all 9,597 members passed ZIP/member checks and all 209 changed/new source files reconstructed. Original research 75 and release 6 dirty files/status identical. Additional user-authorized previous packaging and verified rebuild copies removed (3,706,695,680 bytes), combined allocated cleanup 34,591,563,776 bytes (~32.22 GiB). Final hardlinked handoff shares stable raw evidence data blocks; independent ZIP retained. No backend processes running.
- Online TRIM completed twice with actual output 577.9 GiB and 17 GiB of virtual free extents marked; guest used ~417 GiB. Windows host F: still 14.67 GiB free, actual `F:\WSL\Rocky-8.10\ext4.vhdx` length 496,162,045,952 bytes. Windows interop handler initially missing; re-registered the enabled WSL handler and verified only Rocky-8.10 running, Ubuntu stopped. Normal Windows context is not administrator. Prepared and syntax-checked `F:\DSM_V21_Rocky_Compact_20261222.ps1` which requires UAC and explicit permission to terminate the current Rocky distribution, targets only verified VHDX and records measured before/after size and free space. Awaiting user confirmation on this disruptive host-side operation.

### 2026-12-31 17:37 CST — V2.1 front-end-only scope

- At the user’s request, removed six generated physical implementation run directories and recovery copies. Linux available space increased by 40.80 GiB. Preserved RTL, simulation, formal, pre-layout synthesis and analysis, and the verified historical feedback archive. See `runs/v21_integration/frontend_only_cleanup.json`.
- V2.1 work is scoped to front-end deliverables. Physical implementation is outside the current scope. Paths to removed raw physical artifacts in earlier entries or the historical feedback package describe the original runs.

### 2026-12-31 CST — V2.2 front-end empty-pipeline hold

- Added the opt-in DPD S0-S7 idle data enable, its product and UVM parameter propagation, same-workload front-end comparison runners and `docs/v22/DPD_IDLE_HOLD.md`. Branch `dsm_v2.2_dpd_idle_hold` carries a hash-verified local V2.1 snapshot.
- VCS one-/four-tap directed comparison, G8 RF directed and QAM, seven-case UVM target, 16-case native trace matrix (128 exact trace matches), XSim 56-word default smoke and 50 static infrastructure checks passed. Retained initial license sandbox failure, first test coverage safeguard failure, static audit mismatch and Windows UNC attempts; recovered through licensed execution, explicitly occupied reset stimulus, fail-closed source-audit extension and Windows-local source staging, respectively.
- At 20:06 CST both fresh pre-layout ASIC-top G8 maps completed DC, five PrimeTime corners, 63,399 passing Formality points per build and all five matched gate activity/power windows. Baseline to idle hold, top power changed from 46.90 to 39.10 mW at 50% duty, 29.50 to 15.40 mW at 10% duty, and 24.40 to 9.21 mW at idle. Full 256-QAM and high PAPR power agreed at displayed precision. Idle DPD active ICG outputs fell from 801 to 161. Worst candidate setup and hold slack are +0.095116 ns and +0.023261 ns. Evidence and reproduction are in `docs/v22/DPD_IDLE_HOLD.md`.
- At 20:27 CST the Vivado default FPGA AXI-Lite synthesis-only smoke passed with native exit zero after changing stderr capture. The earlier launcher failure and the recovered feature-load message are preserved beside the verified checkpoint and raw reports.
- The experiment covers front-end implementation. Product build defaults are A0 and idle hold disabled. The V2.2 changes are local and uncommitted.

## 2027-01-01 11:54 CST - V2.4 DPD active-power RTL and verification

- Added compile-time active-power options in the DPD core, vector wrapper
  and Thermo5 frontend entry points. Added compact activity and oracle
  replay in `verification/v24/` and `tools/v24/` and selection plumbing
  for existing G8 UVM, ASIC power, synthesis and LEC drivers. The options
  preserve the A0/7168/idle-hold-off default configuration.
- XSim and Icarus passed the standalone eight-mask one/four-tap
  differential. The XSim default 56-word test and 20-case active-region
  G8 top oracle passed, along with the five combined-mask active-region
  cases. Native Vivado returned zero for the default AXI-Lite synthesis-only
  OOC and produced the checkpoint, clock and utilization reports.
  The 50 infrastructure checks passed. The matched DPD burst sweep confirms the V2.2
  idle-hold enable boundary and documents workload-specific RTL activity.
- Native VCS UVM, design mapping, five-corner STA, LEC and mapped power
  are blocked by the local license service. See
  [V2.4 report](v24/DPD_ACTIVE_POWER.md) for exact profile provenance,
  test commands and raw evidence.

## 2027-01-01 14:55 CST - V2.4 native front-end verification supplement

- Updated `docs/v24/DPD_ACTIVE_POWER.md` and
  `docs/exec-plans/active/execution-frontier.md` with the licensed native
  rerun and commands for all five G8 masks. VCS passed all seven default
  UVM cases, the eight-mask standalone differential at one and four
  taps, and 80/80 G8 cases with 640 byte-identical V2.2 trace pairs.
- Native XSim passed the 56-word default smoke, standalone differential
  and 25/25 G8 active-region cases. All 150 activity comparisons and
  G8 window summaries reproduced the prior report files byte-for-byte.
  `make v15-infrastructure` passed all 50 checks and `git diff --check`
  passed.
- Matched ASIC mapping, timing, LEC and gate-activity power for masks
  0/1/2 are in progress. ASIC admission is pending the completed pairwise
  results. [Evidence and reproduction](v24/DPD_ACTIVE_POWER.md).

## 2027-01-01 16:04 CST - V2.4 matched pre-layout ASIC results

- Updated `docs/v24/DPD_ACTIVE_POWER.md` and
  `docs/exec-plans/active/execution-frontier.md` with the matched native
  G8 results. All three DC maps, 15 positive project-SDC setup/hold
  analyses, three Formality checks and 15 matched activity-power windows
  completed. Each DC map has 30 residual minimum-delay/hold rows under
  the synthesis profile's 0.080 ns hold uncertainty.
  The joined comparison and both independent candidate launchers exited
  zero. The serial baseline exited 1 at its existing-directory guard
  after completing every mask 0 stage. `git diff --check` passed.
- Identity bypass passed the tested pre-layout gates as an opt-in option.
  Area grew 0.27674% and identity/live-update energy fell 17.40%/7.15%.
  Zero-coefficient isolation reduced sparse-workload energy by 12.29%
  and failed the electrical gate. The reports contain 96 fanout
  violations per corner and 3,102 transition violations in the slow
  cold corner.
- Physical implementation and combined-option power remain outside this
  comparison. [Evidence and reproduction](v24/DPD_ACTIVE_POWER.md).

## 2027-01-01 17:38 CST - V2.4 zero-coefficient isolation mapped repair

- Updated `docs/v24/DPD_ACTIVE_POWER.md` and
  `docs/exec-plans/active/execution-frontier.md` with the separate
  repaired mask 2 result. The mapped repair adds 190 buffers in 16 DPD
  lanes, preserving all 1,844 ICG instance paths and connections and
  every project-SDC limit. The original mode 2 reports remain traceable
  from the repair evidence.
- Native DC relink, RTL-to-map Formality, all five PrimeTime corners,
  five matched VCS/SAIF/PrimePower windows and the provenance audit
  passed. The repaired map is 3.71546% smaller than mask 0 and saves
  12.29% sparse energy. All four other measured workloads met the
  1% power-increase limit. `make v15-infrastructure` passed all 50 checks.
- Eight mapped sparse burst cases passed the output oracle and exact
  window checks. Repaired energy savings span 5.99–11.00% for the four
  measured schedules. Physical implementation and combined-option power
  remain open. [Commands and evidence](v24/DPD_ACTIVE_POWER.md#zero-coefficient-isolation-electrical-repair).
- Published source-only replay drivers under `tools/v24/` with explicit
  local map, workload and library inputs. A fresh native replay
  regenerated the topology, linked all 190 splits, passed the slow
  project-SDC corner and reproduced the 112-word repaired burst result.
