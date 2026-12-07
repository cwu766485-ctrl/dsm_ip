# Thermo5 V1.8 Product Functional Coverage Review

This review follows consolidation commit `7fe36b0`. The frozen product
denominator and existing UVM monitor remain the scoring source. Native
URG merged the frozen portfolio populations with the accepted consolidation
inputs. Direct comparison checks the historical product group and item
identities, covers all 38 previously missing bins, and verifies the exact
native bin names for every remaining gap.

| Product scope | Functional bins | Cross bins |
| --- | ---: | ---: |
| EF1 Parallel | 52/52 | 26/26 |
| EF1 AXI-Lite | 140/144 | 66/74 |
| Pipelined MASH11 Parallel | 60/66 | 30/31 |
| Pipelined MASH11 AXI-Lite | 148/158 | 70/79 |
| Total across the four scopes | 400/420 | 192/210 |

The combined raw results are **95.24% functional** and **91.43% cross**.
The 20 functional and 18 cross holes remain in the published denominators.
Approved adjusted coverage is unavailable because actual approval records
are absent. The 100% product functional closure claim remains open.

[Raw coverage and approval columns](v18-functional-closure/PRODUCT_FUNCTIONAL_RAW.csv) ·
[Exact bin dispositions](v18-functional-closure/PRODUCT_BIN_DISPOSITIONS.csv)

## Disposition by evidence

| Remaining entries | Functional | Cross | Evidence |
| --- | ---: | ---: | --- |
| Pipelined MASH11 legacy even levels and startup code | 12 | 2 | All 64 accepted encoder symbols proved the four valid level/code pairs with the monitor's Fs/4 polarity. The first-output cover reaches depth 2. |
| Restart state monitor literal | 4 | 4 | The sole sampling call records empty with literal argument zero, only after STATUS and observed FIFO empty. Partial/full are unsampleable in this monitor. |
| Restart against FIFO occupancy and configuration epoch | 4 | 8 | The monitor samples live occupancy at RUN. A dedicated endpoint property tests the read-side FIFO-empty flag after public STATUS, independently of the broader pointer/gearbox proof. Empty RUN was witnessed at depth 40 in both SKUs. The focused safety proof is Inconclusive at depth 99 for EF1 and 96 for MASH11. |
| Mailbox pending × idle/ACK at reset assertion | 0 | 4 | Both relations proved at the sampled reset edge under the common-reset model. Pending × request reached depth 8. Independent reset falsified the pending-requires-request relation and covered pending × idle at depth 8. The directed VCS replay reproduced both reset-edge samples. Pending × ACK stayed disallowed in both models. Parent integration for the common-reset contract remains open. |

The proof boundary for mailbox common reset is the modeled common
assertion and two local synchronized releases. It describes the RTL
sampling behavior under that contract. Product parent CDC/RDC requires
integration evidence. For the Restart literal bins, the disposition is
a coverage-monitor property. The separate occupancy/epoch group binds
the live FIFO flag. The legacy bins stay visible in the raw model.

[Formal results and hashes](v18-functional-closure/EVIDENCE.json)

## Waiver review

All 540 candidate records were re-evaluated against the refreshed native
reports and evidence. Their statuses match the frozen review ledger
byte-for-byte. The result is 536 ready for independent review, two
needing more evidence and two rejected. Actual approvals are zero. The 38-bin product review has 24 bins ready for independent review,
12 awaiting the Restart occupancy proof and two awaiting parent
integration evidence. These include separate observation bins outside
the 536-item review queue.

[Review groups and approval requirements](v18-functional-closure/WAIVER_APPROVAL_INTAKE.csv) ·
[Frozen instance-level review ledger](v18-dv-final/WAIVER_REVIEW.csv)

## Zero-error audit

The audit validates each simulator log hash and independently parses
UVM severity totals, native diagnostics, assertion failures and
scoreboard mismatch diagnostics. It covers **1,412 legal RTL regression
executions** and **76 expected diagnostic executions**. Across the legal
population all five unexpected diagnostic counters are zero. The
negative population includes 68 expected underflow cases, six expected
alignment assertions and two early-TLAST protocol cases. Fault-injection
checker experiments and ASIC GLS retain their separately reported
scope.

[Per-case audit as gzip CSV](v18-functional-closure/ZERO_ERROR_AUDIT.csv.gz) ·
[Run and source manifest](v18-functional-closure/EVIDENCE.json)

## Reproduction

Run the regression commands from the repository root using licensed
VCS/URG. Set frozen coverage to the final portfolio run's four-mode
coverage tree and consolidation to the accepted expanded coverage tree.
Use both run roots from the evidence manifest for the zero-error audit.

```bash
out=$(mktemp -d "$PWD/runs/v18-functional-closure.XXXXXX")
python3 verification/regression/merge_v18_product_functional.py \
  "$frozen_coverage" "$consolidation/complete_merge" "$out/merged"
python3 verification/regression/report_v18_product_functional_coverage.py \
  "$frozen_coverage" "$out/merged" "$out/reports"
python3 verification/regression/audit_v18_regression_logs.py \
  "$consolidation" "$gate3_run" "$out/reports"
```

For encoder and reset-edge FPV, run
`run_thermo5_v18_functional_bin_fpv.tcl` from independent job directories
with `THERMO5_BIN_PROOF_MODE` set to `encoder`, `mailbox_common`, or
`mailbox_independent`. Use the matching VC Formal release. The focused
Restart check uses `run_thermo5_v18_restart_fpv.tcl` with
`THERMO5_RESTART_OCCUPANCY=1` and `THERMO5_RESTART_DSM_ARCH=1` or `3`.
