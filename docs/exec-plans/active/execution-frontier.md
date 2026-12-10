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
  runner was fixed (stale mutant paths). Tagged `thermo5-v1.9-dv-refactor`.
  Next: D4 agent renames after the owner's pending agent/env edits are
  committed. [Plan](v19-dv-refactor-plan.md)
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

## History

Earlier execution states (V1.3 through the V1.8 coverage closure) are in
the [frontier archive](../completed/execution-frontier-archive-20261210.md).
