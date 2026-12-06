# Thermo5 V1.8 verification closure audit

This report records the 30-execution campaign.
[Latest publication follow-up](V18_COVERAGE_FOLLOWUP.md)

The current EF1 and Pipelined MASH11 Golden RTL, SKU configuration and
Filelists match `c4033e0`. This round changes verification stimulus,
coverage probes, formal proof strategy and evidence reports. The V1.8
academic freeze and `DFT_QUALIFICATION_COMPLETE_OPEN` remain in force.
[Product source binding](PRODUCT_BASELINE.json)

## Testplan and regression

Both SKUs passed all 23 original regression cases and all 21 original
testpoints. Each fresh build also ran the supplemental lifecycle matrix.
The 12 audited requirements map to 25 checker-linked testpoints per
SKU. Each trace row lists the exact test entry point, checker and
applicable coverage references. The reverse lookup is the same matrix
filtered by testpoint, checker or coverage item.
[Traceability matrix](v18-closure/TRACEABILITY.csv)
[Case manifests and tool proof digests](v18-closure/CLOSURE_EVIDENCE.json)

| Latest accepted population | EF1 | Pipelined MASH11 |
| --- | ---: | ---: |
| Original trace testpoints | 21/21 | 21/21 |
| Expanded trace testpoints | 25/25 | 25/25 |
| Parallel / AXI-Lite executions | 9/9 / 21/21 | 9/9 / 21/21 |
| AXI-Lite original functional bins | 113/115 | 121/129 |
| AXI-Lite original cross bins | 42/44 | 46/49 |
| AXI-Lite functional bins including new covergroups | 139/144 | 147/158 |
| AXI-Lite cross bins including new covergroups | 60/74 | 64/79 |
| Parallel functional / cross bins | 51/52 / 24/26 | 59/66 / 28/31 |

The original AXI-Lite denominators match the previous campaign.
The four-case pending-COMMIT cross rose from 1/4 to 4/4 for both SKUs.
[Previous verification completeness snapshot](V18_SPECIAL_A_B.md#b-verification-completeness)

The parallel negative case now isolates a misaligned frame start with
a legal packet end. It checks the exact expected CDC assertion, sticky
protocol error and public reset recovery, with zero UVM errors or
fatals. The original simultaneous early TLAST and misaligned start
still triggers an additional interpolation assertion in both SKUs
when explicitly selected with `+THERMO5_COMBINED_MALFORMED_FRAME`.
That diagnostic is outside the acceptance VDBs. The AXI-Lite early
TLAST and illegal-frame tests remain separate passing cases.

## Lifecycle coverage

The added monitor observes actual pending COMMIT, synchronized RUN
and accepted DPD frame boundary. Reset samples the pre-reset mailbox
request/acknowledgement and PA ready/valid state. FIFO occupancy uses
the existing testbench empty/full observations. STOP uses the falling
core RUN request, the most recently accepted source beat's TLAST and
the AXI-Lite wrapper's outstanding-word counter. Restart is sampled
on the subsequent RUN request after software reads drained idle. Its
epoch dimension distinguishes reset image from a prior observed
COMMIT apply, including a legal identity COMMIT.

A real software sequence exercises RUN+COMMIT, delayed COMMIT after
a boundary, STOP and restart after identity COMMIT. Four
pending-COMMIT combinations cover short/long prefixes and legal
attenuating/boosting coefficients. The added reset-under-stall
scenario holds partial PA READY, observes an atomic valid word,
asserts common reset and checks cleared valid followed by the
existing bit-true replay. All added bins come from accepted test
populations. Coverage closure remains open where raw bins are unhit.
[Native cross counts](v18-closure/SOFTWARE_LIFECYCLE_CROSSES.csv)

| New cross | EF1 | Pipelined MASH11 | Observed and open conditions |
| --- | ---: | ---: | --- |
| Commit × RUN × frame boundary | 7/8 | 7/8 | Pending + stopped + boundary remains unhit. |
| Reset × pending commit × mailbox | 2/6 | 2/6 | Reset hit idle and pending request. Request-before-pending, ACK and pending-with-idle combinations remain open for legality review. |
| FIFO occupancy × backpressure × reset | 4/6 | 4/6 | Empty, partial and full without stall, plus one stalled occupancy state. Two stalled occupancy combinations remain open. |
| STOP × TLAST × outstanding | 3/4 | 3/4 | STOP before TLAST with no outstanding words remains unhit. |
| Restart × FIFO state × config epoch | 2/6 | 2/6 | Both config epochs hit with empty FIFO. Partial and full after drained idle remain open. |


Existing raw restart FIFO bins for partial and full remain open.
The current software scope restarts after observing drained idle and
the test checks for empty ingress at that point. MASH11 still reports
the legacy `startup_plus2_code` in its raw denominator. The existing
encoder proof is attached as review evidence. Current approved waivers
remain zero. An assumed reset equivalence or a skipped bin cannot
satisfy closure.

## Checker qualification

The existing focused SystemVerilog scoreboard injection ran using both
current AXI-Lite builds. Each run detected six mutations and emitted
seven expected checker diagnostics, including the five requested
classes. The clean checkpoint drained with zero unexpected UVM
errors and fatals. Injection acts on checker input events.

| Requested fault | Injected event | Diagnostic |
| --- | --- | --- |
| Bit flip | One-bit pre-DSM I lane corruption against the queued independent oracle | `UNIFIED_EF2_DATA`, the historical diagnostic name |
| Data drop | Missing CDC transaction | `UNIFIED_DRAIN` |
| Data duplication | Repeated source transaction index | `UNIFIED_STAGE_INDEX` |
| Data reordering | Reversed transaction event IDs | `UNIFIED_EVENT_ID` |
| Incorrect commit | Apply and pending observations without accepted COMMIT | `UNIFIED_CONFIG_PENDING`, `UNIFIED_CONFIG_APPLY` |

The sixth injection checks wrong frame ID. The test qualifies the
checker reactions at this input boundary. See the manifest for both
independent logs.
[Checker source](../../verification/uvm/env/thermo5/thermo5_unified_scoreboard_mutation_test.svh)

## MASH11 adapter proof

The standalone 32-lane adapter proved 11 assertions and covered all
four witness scenarios in the independent first stage. VC Formal then
reused two independently proven same-source invariants, transaction
balance equals reserved slots and retirement cannot occur at zero
balance. With those lemmas admitted only after the script verified
their reported status, the 17-credit capacity assertion proved
unboundedly. The combined result is 12/12 scoped adapter assertions.
The covers come from the first stage. The scope is the single-clock
adapter harness with its sampled startup-reset contract.
[Independent property report](v18-closure/mash11_properties.txt)
[Compositional capacity report](v18-closure/mash11_capacity_compositional.txt)

## Two historical AXI-Lite Commit defects

Both cases are scoped to the historical AXI-Lite wrapper
`rtl/axi/dsm_ip_axi_top.v`, replayed from `ec2f5bc1`. The corrective
commit is `6deb79903b80a01a8d03b97afe71a247c7319c60`. The replay
compiles the archived fixed sources and two isolated mutations
representing the old mechanisms. The testbench's procedural checks
enforce the required outcomes. Four VCS runs passed their acceptance
criteria. Raw VCDs stay in the run area. Their signal transitions
and content digests are exported here.

| Defect | Trigger and waveform evidence | RTL correction and passing check |
| --- | --- | --- |
| Stale reject | Reject one unsafe coefficient, then send a legal identity COMMIT before clearing the prior sticky reject. Mutant yields ack=0, failed=1, epoch=0, bank=1. | Gate failure when the new commit pulse is active. Fixed replay gives ack=1, failed=0, epoch=1, bank=1. |
| Reset fails to cancel busy COMMIT | Establish epoch 1, submit a pending commit while data is busy and assert soft reset. Mutant later reports ack=1, epoch=2, bank=1. | Gate completion with reset and clear pending/inflight/pulse/ack/fail/target state. Fixed replay confirms real reset overlap, transaction cancellation, epoch=1, bank=0. |

At 345 ns the stale-reject mutant asserts failure for the second commit,
while the fixed trace acknowledges it and advances to epoch 1 at 355 ns.
In the second case, both traces show soft reset at 275 ns. The mutant
reasserts ACK and advances epoch to 2 at 305 ns. The fixed trace retains
epoch 1 and leaves ACK low after reset.
[Clock-by-clock waveform extract](v18-closure/LEGACY_COMMIT_WAVE_TRANSITIONS.csv)

The bug replays qualify the historical wrapper controls with the
specified public bus stimuli. The current product regression provides
its own AXI-Lite status and reset-pending coverage.
[Historical case studies](../verification/commit-bug-case-studies.md)
[Waveform transitions](v18-closure/LEGACY_COMMIT_WAVE_TRANSITIONS.csv)

## Reproduction

Use the licensed VCS/URG and VC Formal environments and an empty output
directory per run.

```sh
mkdir -p runs
run=$(mktemp -d "$PWD/runs/v18-closure.XXXXXX")
python3 verification/uvm/sim/run_v18_product_refresh.py "$run/product"
python3 verification/uvm/sim/run_v18_legacy_commit_evidence.py --out "$run/legacy"
repo=$PWD
mkdir "$run/formal"
(cd "$run/formal" && "$VC_STATIC_HOME/bin/vc_static_shell" \
  -f "$repo/verification/uvm/formal/run_thermo5_v18_mash11_protocol_fpv.tcl")
for sku in ef1 mash11; do
  (cd "$run/product/$sku/uvm/axil_1" && ./simv \
    +UVM_TESTNAME=thermo5_unified_scoreboard_mutation_test +ntb_random_seed=110303)
done
```
