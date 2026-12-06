# Thermo5 V1.8 Final DV Evidence Closure

This portfolio freeze closes the planned evidence review on
`dsm_v1.8_asic_gls_final_release` from candidate commit `14114ba`.
The verified products are EF1 and Pipelined MASH11. The release status
is **DV_PORTFOLIO_FROZEN_OPEN**. The published ASIC and DV candidate
snapshot tags retain their original objects. The product RTL,
configuration, filelists and ASIC implementation evidence have the
same source identity as the candidate. DFT remains
`DFT_QUALIFICATION_COMPLETE_OPEN`.
[Product baseline](PRODUCT_BASELINE.json)
[Final evidence manifest](v18-dv-final/EVIDENCE.json)

## Round 1 — Coverage disposition

All 540 frozen candidates were checked against the native coverage
inventory, source and SKU hashes, instance, configuration and evidence.
The independent review package has 536 candidates ready for review,
two needing evidence and two rejected. There are zero approved
waivers. Each of the four populations retains its raw denominator and
the approved adjusted fields are empty.
[Independent review package](v18-dv-final/WAIVER_REVIEW_PACKAGE.md)
[Raw and approved adjusted coverage matrix](COVERAGE_FINAL_MATRIX.csv)

| AXI-Lite metric | EF1 | Pipelined MASH11 |
| --- | ---: | ---: |
| Raw Toggle before this round | 91,642/96,554 | 91,948/97,152 |
| Raw Toggle after this round | 95,067/96,554 | 95,373/97,152 |
| New exact Toggle hits | 3,425 | 3,425 |
| DPD × Gain × Input Profile cross | 4/60 → 60/60 | 4/60 → 60/60 |
| COMMIT × Boundary × Stall cross | 0/2 → 2/2 | 0/2 → 2/2 |

Each SKU accepted 56 directed DPD arithmetic cases chosen from the
native holes, two real apply-and-stall timing cases and two additional
complex-coefficient cases. The same one-tap AXI-Lite ABI programs all
five coefficient classes, the gain classes and the four input
profiles. The suite checks four-plane output against the independent
Python vectors and checks the pre-backend samples online. The
historically named `ef2_saturation` entry is a shared input stimulus,
with separate output oracles for the two products. The arithmetic
groups are local to the DPD testcase and retain their own denominators.

The remaining native bins keep their source locations, instances and
dispositions. The DPD Toggle audit identifies remaining fixed-point
signals and transitions. The Interpolator Condition audit keeps exact
queue, boundary and tail predicates. AXI-Lite control gaps preserve the
exact CSR/decode expressions and register-level evidence scope. These
groups remain open where there is no matching stimulus or proof.
[Directed case records](v18-dv-final/DPD_GAP_CASES.csv)
[Functional coverage populations](v18-dv-final/FUNCTIONAL_DISPOSITIONS.csv)
[Source-level coverage dispositions](v18-dv-final/CODE_GAPS_BY_SOURCE.csv)
[Instance-level code ledger (gzip CSV)](v18-dv-final/CODE_BIN_DISPOSITIONS.csv.gz)

Earlier base regression (39 each), Gate 3 (100 each), stateful
lifecycle (24 each), targeted positives and negatives, RAL and
checker qualification retain their original evidence and scope.
[Candidate regression and checker evidence](V18_DV_PORTFOLIO_CANDIDATE.md)

## Round 2 — Drained Restart Formal

The full-wrapper jobs reuse the seven proved properties for each SKU.
Additional proved, non-vacuous checks cover write pointer hold after
ingress closes, both write-pointer sampling stages and the equality
of real read and write pointers when the empty flag uses a coherent
sample. A separate write-side composition proves the hold from the
actual FIFO push disable, binary-pointer hold and Gray encoding.
The software-model assertion that RUN stays low before the accepted
restart write also proved non-vacuously.

Both SKU witnesses reached depth **108** through a nonempty FIFO
at the actual STOP response, a public idle STATUS response and the
subsequent accepted RUN with equal actual pointers and an empty
gearbox. The witness uses a fixed legal 32-beat packet with actual
backpressure. Its FSDB is indexed by hash. The broader proof uses
arbitrary source payload and PA readiness, constrained AXIS hold
while stalled, and legal modeled AXI-Lite transactions. The discrete
AXI-Lite, source and core clocks use the same 20:16:9 timing grid
as the candidate. Common initialization and reset setup warnings
remain in the native reports.

The remaining endpoint obligation is to show physical FIFO inventory
and pointer coherence hold from qualifying STATUS through the next
accepted RUN, for all sequences in the proof model. The stronger
composition remains **Inconclusive** at depth 123 for EF1 and 120 for
MASH11. Its companion empty-hold
property also remains open. An earlier RUN guard triggered after the
slave had already accepted RUN and before software consumed B. Its
counterexample record is retained. The repaired guard uses the
actual write-accept flag.
[Final properties and initial diagnostic](v18-dv-final/FORMAL_PROPERTIES.csv)
[Native proof, assumptions and waveform hashes](v18-dv-final/EVIDENCE.json)

## Round 3 — Parent reset contract and final audit

The RTL filelists instantiate the ASIC transmit wrapper as the
digital boundary. Its AXI-Lite, AXI-Stream and core resets are three
separate input ports wired into their local logic. The Generic FIFO
has local release synchronizers. The wrapper has no parent reset
generator. The checked-in instantiation above the boundary is the
ASIC smoke testbench. Its reset task asserts all three signals
together and drives a direct release. The UVM testbench instead
derives its AXI-Lite reset from the core reset. Both benches establish
behavior under their respective sequences. The delivered package
has no SoC parent RTL from which to verify the specified common
assertion and per-domain synchronized release in hardware.

The modeled two-domain common-reset mailbox proof remains valid in
its scope. The independent AXI-Lite reset counterexample and VCS
replay show C1=12,288 selected for a DPD boundary while the active
image stays at 16,384 and ACK stays low. The pending/idle waiver
therefore requires both parent integration evidence and alignment
with the coverage monitor's reset-edge sample. This review preserves
the partial-reset behavior outside the specified live-traffic
contract. The ASIC RTL smoke passed both SKUs, including common reset
recovery, link loss and mute behavior.
[Reset contract](../interface/THERMO5_DIGITAL_RF_INTERFACE_SPEC.md#ports-clocks-and-reset)
[Formal and simulation evidence](v18-dv-final/EVIDENCE.json)
[Requirements traceability](v18-dv-final/TRACEABILITY.csv)
[Remaining open issues](v18-dv-final/REMAINING_OPEN_ISSUES.md)

## Reproduction

Set `candidate` to the indexed candidate run directory and
`previous` to the preceding V1.8 DV evidence run with the four native
URG baseline populations. Use the matching VCS and VC Formal
environments. This round uses previously qualified SKU build
binaries for the new DPD cases.

```sh
repo=$PWD
run=$(mktemp -d "$PWD/runs/v18-dv-evidence.XXXXXX")
python3 verification/uvm/sim/run_v18_dpd_gap_targets.py "$run/dpd" \
  --build-root "$candidate/build"
python3 verification/uvm/sim/merge_v18_candidate_coverage.py "$run/coverage" \
  --baseline "$previous" --targeted "$candidate/targeted" \
  --stateful "$candidate/stateful" --dpd "$run/dpd"
fsm_replay="$run/fsm_replay"
mkdir "$fsm_replay"
mapfile -t mash_sources < <(sed "s|^|$repo/|" filelists/mash11_backend.f)
(cd "$fsm_replay" && "$VCS_HOME/bin/vcs" -full64 -sverilog -cm fsm \
  -top thermo5_v18_fsm_reset_coverage_replay "${mash_sources[@]}" \
  "$repo/verification/uvm/formal/thermo5_v18_fsm_reset_coverage_replay.sv" && \
  ./simv -cm fsm -cm_name reset_replay -l sim.log && \
  "$VCS_HOME/bin/urg" -full64 -dir simv.vdb -report urg -format both)
python3 tools/hw/review_v18_waivers.py --coverage "$run/coverage" \
  --fsm-replay "$fsm_replay" --output "$run/review"
for arch in 1 3; do
  for witness in 0 1; do
    mkdir "$run/restart_${arch}_$witness"
    (cd "$run/restart_${arch}_$witness" && THERMO5_RESTART_DSM_ARCH="$arch" \
      THERMO5_RESTART_LEMMAS=1 THERMO5_RESTART_COHERENCE=1 THERMO5_RESTART_COMPOSE=1 \
      THERMO5_RESTART_WITNESS="$witness" "$VC_STATIC_HOME/bin/vc_static_shell" \
      -f "$repo/verification/uvm/formal/run_thermo5_v18_restart_fpv.tcl")
  done
done
```

To reproduce the write-side derivation, use a separate job directory
and set `THERMO5_RESTART_WRITE_STAGE=1` alongside
`THERMO5_RESTART_COHERENCE=1`. The VCS FSM diagnostic compiles
`thermo5_v18_fsm_reset_coverage_replay` with
`filelists/mash11_backend.f` and `-cm fsm`, then reports the native
VDB using URG in the `fsm_replay` directory. The frozen ASIC input audit and the RTL smoke are
available through `make v18-gls-inputs` and `make v15-asic-smoke`.
