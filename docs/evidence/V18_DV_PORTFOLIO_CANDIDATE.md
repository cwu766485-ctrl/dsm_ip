# Thermo5 V1.8 DV Portfolio Candidate

The evidence starts at `f91f0c7` on `dsm_v1.8_asic_gls_final_release`.
EF1 and Pipelined MASH11 retain their frozen RTL, parameters and
filelists. Candidate status is **DV_PORTFOLIO_CANDIDATE_OPEN**.
The independent academic ASIC release and
`DFT_QUALIFICATION_COMPLETE_OPEN` retain their release status.
[Product source hashes](PRODUCT_BASELINE.json)
[Evidence manifest](v18-dv-candidate/EVIDENCE.json)

## Mailbox reset and configuration epochs

The interface contract requires common assertion of the AXI-Lite,
AXI-Stream and core resets, followed by release synchronized to each
port clock. The ASIC wrapper receives these resets from the parent.
It contains no reset supervisor that enforces their common assertion.
The two-flop release model in this audit applies to the digital mailbox
ports. Parent reset implementation, reset recovery/removal, held-data
CDC constraints and parent RDC approval remain open.
[Reset and control contract](../interface/THERMO5_DIGITAL_RF_INTERFACE_SPEC.md#ports-clocks-and-reset)

The earlier AXI-Lite-only reset counterexample is a real digital
transient outside the live-traffic reset contract. The source resets
its request. The synchronized request falls one core cycle before
Pending clears. In the directed replay, a valid DPD boundary in that
cycle sees C1=12,288 from the pending payload while the active bank
holds C1=16,384. The active bank holds its previous image and ACK stays low. This is an
integration risk if the parent permits live partial reset. A block
boundary witness establishes the mux selection. System-level output
impact of violating the contract remains open.

VC Formal proved non-vacuously that Pending implies synchronized
request with common assertion and independently synchronized release.
The same scope proves Pending and ACK mutually exclusive, allowed
apply updates the active bank and sets ACK, the active bank holds
outside apply, and the DPD mux selects Pending on the apply boundary.
The legal apply cover was reached. The product UVM predictor checks
ordered configuration IDs through accepted COMMIT, Pending, apply,
ACK and DONE in the same reset epoch. A common reset cancels the
parked configuration and returns the next epoch to the reset image.
[Formal properties and replay](v18-dv-candidate/EVIDENCE.json)

## Drained restart

The dual-SKU formal harness starts the next RUN through the AXI-Lite
slave after a real STOP response and a STATUS read reporting idle.
Seven proved lemmas per SKU were reused for the composition. They cover closed ingress, outstanding stability, drain
inventory, gearbox residuals, the sampled FIFO write pointer, pointer
equality when the sample is coherent, and the STATUS response latch.
The proof checks use real FIFO pointers and do not constrain the FIFO
to be empty at the accepted RUN. VCS covers drained restart through
both a reset image and an applied configuration epoch. The composed endpoint
remains inconclusive at tool-reported depths 107 for EF1 and 100 for
MASH11. Its standalone run reached the accepted-RUN cover at depth
40 on both SKUs. The proof obligation is continuity of sampled pointer
coherence from drain through STATUS and the next accepted RUN. Neither
nonempty restart bin is approved for exclusion.
[Proof results and status](v18-dv-candidate/FORMAL_PROPERTIES.csv)

## Coverage dispositions

- The 64 MASH11 encoder proofs bind the canonical per-symbol bits after
  reversing the Fs/4 mask. They permit the four one-hot weights −3,
  −1, +1, +3. Legacy even levels and the dual-bit +2 startup code
  retain their raw bins, with an explicit block-proof mapping.
- MASH11 alignment `output_fifo_count` is monotone on live clocks.
  Formal proved its `1→0` transition absent out of reset and covered
  live `1→2`. Reset may clear the state to zero. The raw FSM miss
  remains pending review of URG reset-transition scoring.
- Each Parallel SKU has 32 real DPD component-clamp instances
  (16 I and 16 Q). The exact 128 Line and 64 Branch misses are the two
  clamp directions, with two source statements per direction. The
  64 saturation toggles come from the same instances. The Parallel
  testbench wires a one-tap unity real C1 image. Eight proved stage
  lemmas compose into unbounded I and Q no-clamp proofs with
  arbitrary signed input, valid and downstream ready. Input and stall
  covers were reached. Programmable AXI-Lite
  DPD can legally saturate, as demonstrated by the separate rail test.
- The new accepted merges hit 600 previously unhit Toggle items per
  AXI-Lite SKU. Line, Branch, Condition and FSM counts retain their
  existing open items. The ledger records each native bin, source,
  instance, disposition and approval state. The review register holds
  540 instance-bound candidates. Independent approvals received are
  **0**, so approved adjusted counts are blank.

[Raw coverage matrix](COVERAGE_FINAL_MATRIX.csv)
[Instance-level code ledger (gzip CSV)](v18-dv-candidate/CODE_BIN_DISPOSITIONS.csv.gz)
[Coverage audit by source class](v18-dv-candidate/CODE_GAPS_BY_SOURCE_CLASS.csv)
[Exclusion review register](v18-dv-candidate/WAIVER_REVIEW.csv)

## Software lifecycle and regression populations

Each of the 24 seeds per SKU executes two common-reset epochs and
four drained packets in one VCS run. Each packet has two DSP frames.
A parked COMMIT applies on the first frame and a second configuration
applies during RUN on the second frame. Software validates STATUS
before restart. A common reset cancels a ninth parked COMMIT and the
second epoch replays with fresh RAL and predictor state. Randomized
parameters include lengths, gains, C1 images, clock phase, AXI-Lite
AW/W skew, response backpressure, source prefill gaps and PA readiness.
The sequence uses 128- or 160-beat packets and uses the independent
Python model for each frame's configuration and all four planes.

| Population | EF1 | Pipelined MASH11 |
| --- | ---: | ---: |
| V1.8 base regression, 11 Parallel and 28 AXI-Lite each | 39/39 | 39/39 |
| Earlier Gate 3, including 30 single-scenario lifecycle seeds each | 100/100 | 100/100 |
| Earlier directed arithmetic | 7/7 | 7/7 |
| New multistage stateful lifecycle | 24/24 | 24/24 |
| New targeted legal cases | 5/5 | 5/5 |
| New expected negative frame control | 1/1 | 1/1 |

Each new lifecycle population accepted 13,568 beats and compared
23,744 four-plane words (6,078,464 bits), with 192 applied
configurations and 24 reset-aborted COMMITs. No unexpected UVM
error, fatal, RTL assertion failure or bit-true mismatch was reported.
The negative frame controls satisfy their expected assertion and
reset recovery checks. Their VDBs are outside this round's added
positive coverage population. The independent checker qualification,
RTL base regression and ordinary Gate 3 campaign keep their existing
scoped evidence.
[Per-seed native log hashes](v18-dv-candidate/STATEFUL_CASES.csv)
[Requirements and checkers](v18-dv-candidate/TRACEABILITY.csv)
[Earlier populations and checker qualification](V18_FINAL_DV.md)

## Remaining open issues

| Item | Status and scope | Next evidence |
| --- | --- | --- |
| Parent CDC/RDC and partial reset | Open. Digital proof covers the two local mailbox resets in a common reset epoch. | Parent reset implementation and held-data crossings reviewed against the product contract. |
| Drained restart | Open. Local lemmas and directed restart observations pass. | A non-vacuous proof from synchronized ingress closure and pointer coherence through public STATUS to the accepted RUN. |
| Raw coverage and exclusions | Open. Instance ledger preserves every native miss and zero approved exclusions. | Legal witnesses or exact proofs for unresolved bins, plus independent approval for supported exclusions. |
| ASIC qualification | Academic/Portfolio freeze and DFT qualification-open status. | The existing physical, timed GLS, electrical and integration gates remain in the ASIC issue register. |

[ASIC open issue register](../../asic/release/known_issues/THERMO5_V18_OPEN_ISSUE_REGISTER.md)

## Reproduce

Load the Synopsys environment and use new directories under `runs/`.

```sh
repo=$PWD
run=$(mktemp -d "$PWD/runs/v18-dv-candidate.XXXXXX")
python3 verification/uvm/sim/run_v18_stateful_lifecycle.py "$run/stateful" --count 24
python3 verification/uvm/sim/run_v18_candidate_targets.py "$run/targeted" \
  --parallel-root "$parallel_builds" --axil-root "$run/stateful/build"
python3 verification/uvm/sim/merge_v18_candidate_coverage.py "$run/coverage" \
  --baseline "$v18_final_dv_run" --targeted "$run/targeted" --stateful "$run/stateful"
```

`parallel_builds` identifies a four-population build from
`run_v18_product_refresh.py`. `v18_final_dv_run` identifies the previous
native four-population coverage baseline. The evidence manifest
records the native inputs and hashes.

```sh
for mode in fsm common independent common_sync; do
  mkdir "$run/$mode"
  (cd "$run/$mode" && THERMO5_CANDIDATE_FORMAL="$mode" \
    "$VC_STATIC_HOME/bin/vc_static_shell" \
    -f "$repo/verification/uvm/formal/run_thermo5_v18_candidate_local.tcl")
done
for arch in 1 3; do
  mkdir "$run/restart_$arch"
  (cd "$run/restart_$arch" && THERMO5_RESTART_DSM_ARCH="$arch" \
    THERMO5_RESTART_LEMMAS=1 THERMO5_RESTART_COMPOSE=1 \
    "$VC_STATIC_HOME/bin/vc_static_shell" \
    -f "$repo/verification/uvm/formal/run_thermo5_v18_restart_fpv.tcl")
done
mkdir "$run/identity"
(cd "$run/identity" && "$VC_STATIC_HOME/bin/vc_static_shell" \
  -f "$repo/verification/uvm/formal/run_thermo5_v18_identity_stages.tcl")
python3 tools/hw/audit_v18_candidate_bins.py \
  --baseline "$v18_final_dv_run" --coverage "$run/coverage" \
  --fsm-proof "$run/fsm/properties.txt" --dpd-proof "$run/identity/properties.txt" \
  --output "$run/instance_audit"
```
