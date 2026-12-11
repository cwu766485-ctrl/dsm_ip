# V1.9 DV refactor plan

> Closed 2026-12-11 with V1.9 (tag `thermo5-v1.9-final`). Phases 0, A–E
> done; D4 agent renames deferred. Kept for history; current state is in
> `../active/execution-frontier.md`.

Branch: `dsm_v1.9_dv_refactor`, based on `dsm_v1.9_sw_driver_dv` at
`13df631` (tag `thermo5-v1.9-sw-driver`). The V1.8 branch stays frozen.

## Goal

Make the verification platform easier to read and maintain. Remove
redundant files and merge duplicated code. Keep every test function,
checker and coverage bin.

Out of scope: functional RTL, SKU configuration, RTL filelists, new DUT
features, rewriting frozen evidence reports.

## Non-negotiable acceptance

A phase is accepted only when `tools/dv/run_refactor_equivalence.sh`
passes against the baseline. The script checks out the committed revision
in a clean worktree, so uncommitted edits cannot leak into the evidence.

| Gate | Check | Command or tool |
| --- | --- | --- |
| 1 Structure | Every tracked DV path has an inventory row; all VPLAN paths exist; V1.9 testpoints resolve | `tools/dv/build_dv_inventory.py --check`, `tools/hw/audit_v18_vplan_traceability.py --check`, `tools/hw/check_v19_testpoints.py` |
| 2 Compile | EF1/MASH11 x Parallel/AXI-Lite build | Part of the product regression |
| 3 Test list | Same test names, seeds, plusargs and expected results | `cases.json` comparison in `compare_product_runs.py` |
| 4 Regression | Same vector hashes and outcomes per case | `compare_product_runs.py` |
| 5 Raw coverage | Native URG hierarchy, module, group, bin and assertion text identical after path normalization | `compare_product_runs.py` |
| 6 Adjusted coverage | Strict URG with `approved_el/*` on baseline and candidate: rc=0, no warnings, adjusted text equal in all four scopes | `tools/dv/check_adjusted_coverage.py` |
| 7 Formal | Every harness referenced by a retained waiver still resolves; representative jobs give the same results on both revisions | VC Formal reruns (Phase 5) |
| 8 Checker mutation | All mutation classes still detected | `thermo5-unified-scoreboard-mutation-vcs`, fault-detection runner |
| 9 V1.9 software | 108/108 runs equal per case (status, stimulus, SKU_PASS payload, performance) | `tools/dv/compare_sw_runs.py` |
| 10 GLS | GLS results equal on both revisions | `make v18-gls` with the local cell model (Phase 5) |
| 11 RTL freeze | No diff under `rtl/`, `configs/`, `filelists/` | `git diff` in the equivalence script |

Baseline recorded 2026-12-10 at `13df631`:

- Product: 78/78 PASS (EF1 and MASH11, 11 Parallel + 28 AXI-Lite each), URG rc=0 in all four scopes.
- Software: 108/108 PASS, 10 families.
- Traceability audit: 0 errors. V1.9 testpoints: 0 errors. `make v15-infrastructure`: 50/50.
- Pre-existing failure, not caused by this work: refmodel unit test
  `test_centered_mash11_product_oracle_uses_weighted_pa_planes` (1/74).
  It is a disposition item and is not changed by the refactor.

## Review of the proposed plan

The external review is directionally right. Measured against the tree,
five points change how the work must be done.

1. **Path moves must not rewrite evidence.** `uvm/formal` appears 1,559
   times in 173 files, `uvm/refmodel` 475 times in 83 files and `dv/` over
   5,000 times. Most hits are frozen evidence reports. Moving a directory
   therefore uses a reverse link: the real directory moves and the old path
   becomes a link. `verification/formal -> uvm/formal` already exists and
   only flips direction. The `dv` link stays as a permanent alias.
2. **Gates 4 and 5 already have a tool.** `compare_product_runs.py` was
   written for the V1.8 consolidation and compares native URG text per bin.
   It now takes `--map-key`, and the V1.9 software comparison was added.
3. **Directed XSim tests do not feed VCS URG.** "Zero coverage
   contribution" cannot justify removing a directed test. A directed
   test is retired only when a product test has the same checker on the
   same block boundary, recorded test by test.
4. **UVM test class names stay.** Test names appear in `+UVM_TESTNAME`,
   `TEST_INVENTORY.csv`, VPLAN testpoints and evidence. Agent and
   component classes can be renamed because no runner names them. Each
   rename keeps file name and class name equal.
5. **Some tests sit outside every current runner.** Four classes appear
   only in historical evidence:
   `thermo5_sku_axil_cdc_end_remaining_test`,
   `thermo5_sku_axil_product_identity_interframe_gap_test`,
   `thermo5_sku_axil_early_restart_reproducer_test` and
   `thermo5_sku_cdc_end_remaining_generic_test`. None of them is in the
   V1.8 cov100 closure evidence, so retiring them cannot change approved
   coverage. The early-restart reproducer is a diagnostic that was kept
   out of the passing matrix by design; the V1.9 `raw_restart_partial`
   and `raw_restart_full` families now cover RUN during DRAINING at those
   FIFO levels. All four now run in `run_supplementary_cases.py`; see the
   owner decisions below.

## Phases

Each phase is one or more small commits. Each commit passes the
equivalence gate before the next phase starts.

### Phase 0: inventory and gates (done in this branch)

- `tools/dv/build_dv_inventory.py` generates
  `verification/inventory/DV_FILE_INVENTORY.csv` (447 paths, live callers
  apart from documentation references) and `DV_TEST_INVENTORY.csv` (52 UVM
  test classes, runners, base inventory, V1.8/V1.9 testpoints).
- `tools/dv/run_refactor_equivalence.sh` runs Gates 1, 4/5, 9 and 11
  (Gates 3b and 6 were added in Phases B and E).
- Every `proposed_action` in the inventory is a proposal for review, not
  an approval.

### Phase A: remove pure duplicates

- Delete eight `verification/uvm/sim/{run,merge}_v18_*` links that point
  to `verification/regression/` or `verification/legacy/`.
- Delete the eleven `verification/directed/scripts/*.ps1` forwarding
  shims and their README. Repoint `AGENTS.md` and `CONTRIBUTING.md` to the
  runner beside each testbench.
- Update the one live document that named a removed path
  (`docs/verification/v18-audit/TEST_CASE_INVENTORY.csv`).

### Phase B: retire historical runners

Status: B1 done. Removed `verification/legacy/` (29 scripts, notes and
README) and the round campaign targets. Retired four scripts with no
caller or entry document: the Round 15 refactor-equivalence runner and TB
(V1.8 mapping `TP-DSM-071` is `OUT_OF_SCOPE_NA`), the XSim twin of the
live VCS fault-detection runner, `vcs_login_wrapper.sh` and
`run_thermo5_phase_probe.sh`. The other orphan scripts are documented as
focused runners. The directed docs named the multi-PA backpressure runner
with a wrong file name; fixed.

- `verification/legacy/sim/` (29 scripts) is still called by `dsm-v13-*`
  round Make targets (`round2/3/4-urg`, `round3-evidence`,
  `coverage-audit`, `closure-check`, `multi-sku-random-regression`).
  Remove those targets and the scripts together. Keep
  `v15-core-regression` and its target names working.
- Classify the 21 `review-orphan` scripts in `uvm/sim/` and `directed/`.
  Keep a script only if a README or required check names it as a current
  entry point.
- EF2 (10 files) needs an owner decision: archive the EF2 campaigns, or
  keep them as the experimental SKU. The EF2 internal monitor in the
  unified scoreboard is part of the V1.9 legal checks and stays either way.

### Phase C: one physical layout

Status: formal move done. `verification/uvm/formal` (125 files) is now
`verification/formal`; `verification/uvm/formal` is a link to `../formal`.
The 13 Python runners use `parents[2]`. The 19 Tcl runners that derived the
root from their own location now search upward for `rtl/` and
`verification/`: VC Formal's Tcl does not resolve symlinks, so a fixed
`../..` breaks when a run starts from the link or the `dv/` alias. Live
callers (Makefile, CI, runners, env-var Tcl harness paths) use the new
path. `tools/hw` keeps `dv/uvm/formal/...` because those strings are keys
of recorded source hashes. VC Formal check: the V1.8 mailbox-reset job gives
the same final property results from the real path, the link, the `dv/`
alias and the baseline; the outstanding job's assertion and cover results
match the baseline (both INCONCLUSIVE at the baseline, pre-existing).

Pre-existing broken references found, not caused by the move:
`make formal-check-tools` names `check_formal_tools_linux.sh`, and
`run_commit_bug_repro.py` names `dsm_formal_filelist.f`; neither file
exists at the baseline.

Remaining Phase C items, decided:

- `verification/uvm/refmodel` stays in place (owner decision 2026-12-10).
  It is an offline Python golden model, not compiled into UVM; moving it
  would add a link and touch 475 references for little readability gain.
  `verification/README.md` states its role instead.
- The runners in `verification/uvm/sim/` stay where they are. Moving them
  to `verification/regression/` would touch about 150 references or add
  25 links, and most of them are not exercised by the equivalence gates,
  so a move could break a runner without any gate noticing. The root
  `dv-*` targets (Phase E) give one front door instead.
- Every move is recorded in `physical-migration-map.json` under
  `v19_dv_refactor`.

### Phase D: split and merge code

- D1 done (`8d391d8`): `tests/thermo5/base/thermo5_sku_axil_config_test.svh`
  (742 lines, eight classes) is split into
  `base/thermo5_sku_axil_base_test.svh`, the config test, and one file per
  test class under `datapath/`, `flow_control/` and `reset/`. The package
  includes them at the old position, in the old order.
- D2 not done. The shared AXI-Lite access sequence already exists; the
  remaining per-test tasks differ on purpose (response delays, reset
  timing), and merging them would merge scenarios, which this plan forbids.
- D3 done (`9447794`): `verification/regression/thermo5_regression_lib.py`
  holds the shared constants and the compile, run, digest, vector and
  build helpers, moved verbatim. The runners import it; the two modules
  that other scripts import from keep re-exporting the names.
- D4 (agent and component renames) is deferred (owner decision
  2026-12-10): it starts after the owner's pending edits to the agent and
  env files are committed, in its own commit with the full gate.

### Phase E: unified entry points

Done (`23ea526`). The root Makefile has `dv-help`, `dv-check`,
`dv-regression`, `dv-random`, `dv-sw`, `dv-formal`, `dv-checker`,
`dv-coverage`, `dv-equivalence` and `dv-signoff`. They wrap the existing
runners; version-named targets (`v15-*`, `v18-*`, `v19-*`) remain as
aliases until the documents stop citing them. `verification/README.md`
lists them. `tools/dv/check_adjusted_coverage.py` adds Gate 6 to the
equivalence script.

The same commit fixes `run_thermo5_fault_detection_vcs.py`: both mutant
source paths still named the pre-move `rtl/frontend/` and
`rtl/tx_bandpass_if/` locations, so the filelist substitution never
matched, both mutants ran unmutated RTL, and the runner failed with both
mutants SURVIVED at the V1.9 baseline as well. The paths now name
`rtl/datapath/...`, and the substitution is line-exact and raises
`MUTANT_NOT_APPLIED` when it does not match exactly one filelist entry.

### Phase 5: signoff

Done on `23ea526` against `13df631` (2026-12-10):

| Gate | Result |
| --- | --- |
| 1, 4/5, 3b, 6, 9, 11 | `run_refactor_equivalence.sh` PASS: 78/78 product cases, native URG text equal; 8/8 supplementary; strict URG rc=0 with 0 errors and 0 warnings, adjusted text equal in four scopes; 108/108 software runs equal; RTL unchanged |
| 7 | Waiver harnesses all resolve; 66 harness `.sv` files byte-identical. VC Formal: tail metadata `properties.txt` byte-identical; AXI-Lite config coverage verdicts equal (witness depth of one cover varies 2/4 between repeated baseline runs); mailbox-reset and outstanding equal (Phase C) |
| 8 | Scoreboard mutation PASS; PA sample qualification rc=0; fault detection baseline PASS, both mutants DETECTED after the path fix |
| 10 | `make v18-gls`, zero-delay, both SKUs: 8/8 PASS on both revisions; hashes equal; VCDs equal apart from `$date` |

The cov100 formal jobs were ad hoc runs without a replay entry point, so
Gate 7 reruns representative jobs rather than every job. Tagged
`thermo5-v1.9-dv-refactor` (local, owner decision 2026-12-10).

## Owner decisions (2026-12-10)

1. EF2 stays as the experimental SKU; it is not advertised in the main
   entry points.
2. The `dsm-v13-round*` campaign targets and `verification/legacy/` are
   removed. `dsm-v13-round3-formal` stays until Phase E renames it.
3. The three evidence-only positive tests are added to
   `verification/regression/run_supplementary_cases.py`. The early-restart
   reproducer was planned for retirement, but it is not superseded: the
   V1.9 misuse tests hold PA, so only the reproducer shows the data effect
   of RUN while DRAINING. It is kept as an expected-negative case (partial
   FIFO, exactly one PA scoreboard `[BITTRUE]` fatal). Its `full` target
   times out in stimulus setup with these vectors; V1.9 `raw_restart_full`
   covers that FIFO level.
4. The reference model is not moved.
5. Phase 5 result accepted; tag `thermo5-v1.9-dv-refactor` locally. D4
   renames wait until the owner's pending agent/env edits are committed.
