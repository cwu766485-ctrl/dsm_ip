# Thermo5 V1.8 DV Consolidation

The consolidation branch starts at the published DV snapshot
`thermo5-v1.8-dv-final` (`7e8f538`). The implementation is in
`850cff5`. Product RTL, configuration, product filelists, reference models,
ASIC implementation sources and frozen evidence are byte-identical to the
snapshot. The engineering status carried by the snapshot is OPEN.

## Repository and test ownership

- Current dual-SKU runners live in `verification/regression/`. The active
  V1.8 paths in the old sim directory delegate to the same scripts.
- V1.3/V1.4 campaign launchers and historical test notes live under
  `verification/legacy/`. The shared VCS Makefile, historical EF2 tools
  and source-path-bound Formal harnesses retain their working locations.
- Thermo5 UVM groups agents, monitors, scoreboards, predictor, RAL,
  trace, coverage and events by responsibility. The outstanding assertion
  is under `assertions/` and mutation tests are under `tests/checker_unit/`.
- RUN/STOP/restart, DPD profiles and FIFO flow control now use three family
  headers. Reset tests share the monitored full-FIFO reset operation.
  Parallel and AXI-Lite random packet tests share scenario inputs. The
  stateful lifecycle test selects a dedicated virtual sequence.
- All 53 registered Thermo5 test factory names are present. UVM test header
  count is 40, down from 46. The simulator directory now holds 41 regular
  files and eight compatibility links, down from 77 regular files. The roots of the reference model, the
  monitors' acceptance rules and separate scenarios retain their scope.

[Verification map](../../verification/README.md) ·
[Migration map](../exec-plans/active/physical-migration-map.json) ·
[Original case and checker inventory](../../verification/regression/TEST_INVENTORY.csv)

## Regression and raw coverage

| Suite | Accepted | Scope |
| --- | ---: | --- |
| Base | 78/78 | Both SKUs, 11 Parallel and 28 AXI-Lite cases per SKU |
| New randomized positive | 936/936 | 468 per SKU across five families |
| New expected underflow | 64/64 | 32 Parallel boundary cases per SKU |
| Directed DPD arithmetic | 128/128 | All 60 arithmetic cross combinations, two checked COMMIT/stall placements and two complex-coefficient cases per SKU |
| Stateful lifecycle replay | 48/48 | 24 existing seeds per SKU |
| Directed lifecycle replay | 12/12 | Ten legal cases and two expected negatives |
| Compatibility scenarios | 8/8 | Repeated restart, saturation, quiet empty startup and FIFO phase per SKU |
| Historical EF2 DPD | 4/4 | Existing 2-tap and 4-tap Make targets, two lengths each |
| Checker mutation suites | 2/2 | All six expected checker-input mutations detected in both product elaborations |
| PA sample qualification | 4/4 | Clean and injected pin-sampling runs per SKU with the expected scoreboard diagnostics |
| Zero-delay Post-DFT GLS | 8/8 | Four scenarios on each frozen SKU netlist, zero oracle mismatches |

The three runs of the 78-case base agree on class, seed, plusargs,
vector hashes, result and expected diagnostics. In all four build
populations, native URG module, hierarchy, assertion and functional
bin reports compare equal after applying the migration path map. This
covers raw line, branch, condition, toggle, FSM, assertion and functional
coverage under the base suite's scope.

The expanded coverage includes the base suite, 936 legal campaign
additions and 128 directed arithmetic cases. Those runs share the
test-merge build, before the byte-identical move of the stateful
virtual sequence body. The final file layout was rebuilt for the base,
stateful, targeted and compatibility replays. It has its own URG
populations and case manifests. The historical Gate 3, portfolio and
formal runs retain their original coverage scopes. The new underflow
controls have per-case VDBs and separate acceptance records.

| SKU and mode | Line | Branch | Condition | Toggle |
| --- | ---: | ---: | ---: | ---: |
| EF1 Parallel | 2,497/2,651 | 356/432 | 441/540 | 84,682/90,334 |
| EF1 AXI-Lite | 2,862/2,886 | 523/536 | 617/677 | 95,092/96,554 |
| MASH11 Parallel | 2,470/2,627 | 381/461 | 481/575 | 85,298/90,932 |
| MASH11 AXI-Lite | 2,835/2,862 | 548/565 | 643/712 | 95,398/97,152 |

Random DSP stimulus alone covers 46 of the 60 arithmetic cross bins per
SKU. The fresh directed suite exercises all 60 and both COMMIT ×
Boundary × Stall bins. The combined AXI-Lite reports show 60/60 and 2/2.

[1,000-case seed ledger](data/thermo5-v18-dv-consolidation/CAMPAIGN_CASES.csv) ·
[Native results and SHA-256 index](data/thermo5-v18-dv-consolidation/VALIDATION.json)

## Formal and waiver scope

VC Formal replay proved the 64 MASH11 encoder lanes, and the local
common-assertion/synchronized-release replay proved the scoped mailbox
pending/request and pending/ACK relations. The independent AXI-Lite reset
counterexample remains in scope for partial-reset diagnostics. The
parent reset integration and end-to-end Restart proofs remain open.

The 540-item review replays with the same exact ledger and SHA-256 as
the published DV snapshot. It reports 536 ready for independent review,
two needing more evidence and two rejected. Actual approvals are zero.
The raw coverage denominator remains in force.

[Published DV closure and open issues](../evidence/V18_FINAL_DV_CLOSURE.md) ·
[Reproduction](../../verification/regression/README.md)
