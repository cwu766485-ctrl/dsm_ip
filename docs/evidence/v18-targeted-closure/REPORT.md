# V1.8 targeted product coverage closure

**Status: OPEN.** This increment starts from `f01e699` on
`refactor/thermo5-v1.8_dv_consolidation`. Raw URG denominators are
compared at the original four product elaborations. Approved adjusted
coverage has no result. The authorized exclusion count is zero.

## Executed stimulus

- **DPD and numeric rails:** 24 reproducible seeds per AXI-Lite SKU,
  with signed Q2.14 coefficient rails and adjacent values, biased input
  profiles and checked frame gains. All 48 passed the independent
  four-plane bit-true comparison. The first URG merge isolated 450
  newly hit Toggle and five newly hit Condition bins for each SKU.
- **Interpolator timing and gain:** 12 seeds per SKU and control mode.
  All 48 passed. The seeds vary legally aligned frame starts, high PA
  stall probability, source prefill gaps and the source clock phase.
- **Directed inter-packet gap:** both SKU sweeps tested 7 through 15
  source cycles before beat 32. Ten executions passed. Explicit gap
  11 reached single-entry pop/push on both interpolator instances in
  each SKU and passed all 112 four-plane output checks. The eight
  runs at gaps 12–15 triggered source starvation. Their logs remain
  diagnostic evidence and their VDBs are excluded from the legal merge.

## Functional and Cross coverage

Raw Functional remains **400/420 (95.24%)** and raw Cross remains
**192/210 (91.43%)**. The 38 rows in the existing functional ledger
retain their dispositions. The 24 reviewable candidates cover
legacy MASH11 codes, the literal-empty Restart monitor and the
Mailbox pending/ACK predicate. The projected values if all 24
were approved are 400/404 Functional and 192/202 Cross. These
projections have no approval status.

The 12 live Restart occupancy rows still require a proof for the
actual accepted RUN sample after drained STATUS, including the
applied-configuration epoch. The two Mailbox pending/idle rows
still require the real parent common-reset implementation. A block
check under the modeled reset contract cannot qualify an exclusion
at an unverified SoC boundary. The independent-reset observation
and its counterexample remain available.

[Exact functional bin ledger](../v18-final-formal/COVERAGE_BIN_CLOSURE_LEDGER.csv) ·
[Restart and reset proof status](../v18-final-formal/FINAL_DUAL_SKU_COVERAGE_REPORT.md)

## Code coverage and qualification

The code inventory holds the original missing-bin key for every
instance, metric, bin and condition expression. The reporting command
rejects new misses and denominator changes. Code hits and technical
waiver candidates have different dispositions. Proof scope and exact
candidate IDs are recorded alongside existing evidence.

The isolated AXI-Lite block at `MAX_TAPS=1` proved the coefficient
read default, OKAY write default, and the write-fire operand tuple
with BVALID. It also proved the simulation mailbox consistency
guard using three independently proved and non-vacuous lemmas
before assuming them in composition. The mailbox guard sample
was reached at depth six. The ghost tracker reproduces the
simulation guard's clock, capture and reset semantics. This run
supports the exact mapped code bins for both AXI-Lite instances.
The Mailbox operational reset and parent integration claims retain
their separate evidence scope.

The Parallel identity-DPD candidates remain specific to their fixed
coefficient image and mapped saturator instances. A different
elaboration cannot supply product hits for the Parallel denominator.
Full-frame datapath, nonconstant RTL Toggle and remaining Condition
gaps stay in the code ledger until a legal witness or source-bound
proof is available. No URG exclusion files were activated.

## Raw results by configuration

| Scope | Line | Branch | Condition | Toggle | FSM states / transitions | New code hits |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| EF1 Parallel | 2501/2651 | 360/432 | 458/540 | 85744/90334 | 13/13, 22/22 | 39 |
| EF1 AXI-Lite | 2876/2886 | 525/536 | 624/677 | 96340/96554 | 13/13, 22/22 | 1221 |
| MASH11 Parallel | 2474/2627 | 385/461 | 483/575 | 86048/90932 | 16/16, 26/26 | 27 |
| MASH11 AXI-Lite | 2849/2862 | 550/565 | 649/712 | 96646/97152 | 16/16, 26/26 | 1221 |

The two MASH11 reset-directed tests observed an output FIFO count of one,
asserted common reset and verified count zero plus full bit-true recovery.
Native URG counted the existing `1→0` transition in both modes. Earlier
Parallel trials either missed the state or triggered the starvation
checker. Those trials are retained separately. The passing Parallel test
prefills the real 16-entry ingress FIFO before the reset setup and before
the full replay. The ordinary four-configuration regression passed 78/78
after recompilation, with its existing expected diagnostics tracked in the
case manifests.

The 2,508 new hits comprise 28 Line, four Branch, 32 Condition,
2,442 Toggle and two FSM transition bins. Among 10,984 remaining raw
code bins, 9,208 have a scoped technical recommendation, including
8,676 fixed Parallel DPD input Toggle records. Each constant bin maps
to an existing URG port bit and direction. The static check follows
the literal Parallel testbench image through the product wrapper and
the DPD vector port connections to each of the 16 lane instances.
The mapping covers the input pins only. Pipeline state, dynamic AXI
values, and unrelated signals retain their independent dispositions.
The remaining 1,776 code bins still need a legal witness or a
source-bound exclusion argument.

[Code ledger](CODE_BIN_CLOSURE.csv.gz) ·
[Raw denominators and dispositions](CODE_COVERAGE.json) ·
[Parallel source binding](PARALLEL_DPD_BINDING.json) ·
[Tool evidence manifest](EVIDENCE.json)

## Reproduction

Use a distinct output directory for each campaign. For the signed-rail
DPD target, run `run_v18_dpd_gap_targets.py --boundary-seeds 24`.
For the other targeted sets, run `run_product_scenarios.py` with
`--interpolator-seeds 12`, `--interpolator-gap`, or
`--mash11-fsm-reset` and matching coverage-enabled product builds.
The gap sweep exits nonzero because it retains failing cases. The
merge admits each positive PASS independently. Use the
`--targeted-dpd` and repeatable `--targeted-scenarios` arguments of
`merge_v18_product_functional.py` to rebuild the native union.
Run `run_thermo5_v18_coverage_cfg.tcl` in an isolated VC Formal
directory, then export the code ledger with `report_v18_code_closure.py`
using both the helper and final property reports. The manifest points
to the original native population and each accepted addition.
