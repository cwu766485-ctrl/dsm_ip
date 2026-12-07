# V1.8 final dual-SKU formal coverage review

**Engineering status: OPEN.** The audit starts from `e3286c0` on
`refactor/thermo5-v1.8_dv_consolidation`. EF1 and Pipelined MASH11
retain their frozen RTL and test sampling definitions.

| Scope | Raw functional | Raw cross | Approved adjusted |
| --- | ---: | ---: | --- |
| EF1 Parallel | 52/52 | 26/26 | — |
| EF1 AXI-Lite | 140/144 | 66/74 | — |
| Pipelined MASH11 Parallel | 60/66 | 30/31 | — |
| Pipelined MASH11 AXI-Lite | 148/158 | 70/79 | — |
| Total | 400/420 (95.24%) | 192/210 (91.43%) | — |

The retained native URG populations supply these raw figures. The
38 missing bins remain in the denominator. Approved adjusted results
are unavailable because the authorized approval count is zero.
[Raw groups by SKU and mode](../v18-functional-closure/PRODUCT_FUNCTIONAL_RAW.csv)

| Product bin disposition | Count | Current state |
| --- | ---: | --- |
| Legacy MASH11 encoder bins | 14 | Scoped recommendation |
| Restart monitor literal-empty bins | 8 | Scoped recommendation for the monitor only |
| Mailbox pending × ACK bins | 2 | Scoped recommendation tied to the reset-edge proof |
| Live Restart occupancy and configuration-epoch bins | 12 | Inconclusive |
| Mailbox pending × idle bins | 2 | Actual parent integration evidence required |

The recommendations for 24 product bins are tracked separately from
the 540 inherited candidates. Revalidating the inherited mappings
against the four native populations reproduced 536 scoped
recommendations, two needing more evidence and two rejected. This
technical pre-review provides source identity, object, proof, scope
and approval fields. The independent reviewer and signed disposition
are pending. The rejected entries retain their recorded justification.
[Exact product bins](COVERAGE_BIN_CLOSURE_LEDGER.csv) ·
[Waiver review and decision intake](WAIVER_INDEPENDENT_REVIEW.csv)

The inherited zero-error audit retains 1,412 legal passes and 76
expected negative passes. The current round separately reran ten
legal and two expected negative targeted cases from the existing
corpus. Both newly compiled AXI-Lite witness tests passed at seed
215 with zero UVM errors or fatals. Each required nonempty Generic
FIFO at the first STOP response and checked drain, accepted RUN and
112 bit-true output words. ASIC smoke exercised both SKUs, common
reset/underflow and link-loss recovery. These runs supply case and
witness evidence. Raw URG stays bound to the audited populations.
[Prior zero-error audit](../V18_FUNCTIONAL_COVERAGE_CLOSURE.md) ·
[Witness replay results](FORMAL_WITNESS_TO_UVM_MATRIX.csv) ·
[Manifest and run hashes](EVIDENCE.json)

The inventory checks passed 50 unit tests through
`make v15-infrastructure`. `make v18-gls-inputs` validated the selected
Post-DFT inputs and constraints. The current round used those inputs
for integrity checks only.

The Restart endpoint stays open for both SKUs. The ASIC boundary
proved core-reset mute and reached reset/release. The customer SoC
reset source and distribution are outside this repository. The two
parent-dependent bins await that integration proof. No new product
RTL defect was established in the modeled legal Restart path.
[Restart report](RESTART_UNBOUNDED_PROOF_REPORT.md) ·
[Parent boundary and proof obligations](PARENT_RESET_INTEGRATION_PROOF.md) ·
[Formal assumptions](FORMAL_ASSUMPTION_AUDIT.md) ·
[Proof plan](RESTART_FORMAL_PROOF_PLAN.md)
