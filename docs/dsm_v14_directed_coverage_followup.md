# DSM V1.4 directed coverage follow-up

See the [2026-11-27 closure checkpoint](#ef1-and-mash-1-1-product-top-closure--2026-11-27) for the current Product Top results.

Baseline commit `cc97188` and the two SKU-local V1.4 cumulative databases.
Product configuration is EF1 or MASH 1-1, AXI-Lite, Centered Cubic, Generic FIFO,
and one DPD tap. Gate A (95% adjusted) and Gate B (100% adjusted plus sign-off
evidence) remain OPEN.

| Metric | EF1 adjusted (open) | MASH 1-1 adjusted (open) |
|---|---:|---:|
| Line | 97.52% (80) | 97.53% (76) |
| Branch | 95.68% (23) | 95.23% (25) |
| Condition | 93.91% (43) | 93.91% (43) |
| Toggle | 98.67% (1,284) | 98.37% (1,260) |
| Total open bins | 1,430 | 1,404 |

The SKU-local reports credit 528 and 576 new Toggle directions respectively,
and one new Condition tuple per SKU. The exact Condition universe and
rendered Line, Branch, and directional Toggle missing-set audit found no
regression. Gate A is eight Condition hits away at the unchanged 706-bin
adjusted denominator. The [current metrics](verification/data/dsm-v14-coverage/iterative_code_coverage.csv),
[Condition delta](verification/data/dsm-v14-coverage/followup_condition_delta.json)
and [native evidence index](verification/data/dsm-v14-coverage/iterative_evidence.json)
identify the credited result.

## Full-stream checked replay

Both SKU elaborations rebuilt with VCS V-2023.12-SP1 Full64.
For the COMMIT witness, use one 32-beat packet with DSP frame starts
`1,8,15`. Set the AXI-Lite clock phase to 2857 ps and issue the late COMMIT
four core cycles after the first observed DPD boundary. At the next boundary,
the real DUT observes `cfg_req_sync2=1, cfg_pending_valid=0,
dpd_config_boundary=1` at the L333 sample edge. COMMIT subsequently applies
and acknowledges, all 56 PA words match the independent four-plane oracle,
and the test checks STOP, drain and DONE W1C. URG credits the exact tuple
in both SKU-local reports.

Two 8,960-PA-word counter pilots per SKU checked all four planes against the
independent Python oracle. All 16 lanes counted 9,120 accepted DPD samples.
The identity case observed zero saturation. The saturation case had
4,480–8,960 qualifying increments per lane. Both counters cleared after the
public reset. The merge added 64 EF1 and 48 MASH sample-count directions
and 180 saturation-count directions per SKU. Native URG shows both
`sample_count[13]` directions in all 16 lanes of each SKU. Line and Branch
had no changes.

The Cubic diagnostic replay checked 36 legal two-packet PA-stall cases and
12 accepted boundary-gap cases. The remaining 24 boundary-gap diagnostics
failed the stream underflow check and cannot contribute to coverage.
The checked cases observed zero single-entry pop/push target events.
Adding the PA-stall passes to the SKU-local counter/COMMIT reports produced
zero new Line, Branch, Condition and Toggle hits. The next Cubic step is
to constrain the stage-2 tail and stage-1 frame end in a product-level
control witness.

## Formal and waiver review

The extended CDC harness left core ready, enable and drain unrestricted
and emitted continuous legal source beats in 32-beat quanta. VC Formal
V-2023.12-SP2 proved the L151 false-arm safety assertion before any lemma
promotion. The setup had zero black boxes. Pending-under-stall, pending
while disabled, and legal end during drain covered. The false-arm Cover
and read-side TLAST phase helper were inconclusive in that pass. The
proof scope uses continuous source valid after reset and a common reset
epoch. Product applicability with source gaps and reset sampling remains
open, so L151 receives no applied exclusion.

The original 106 pending rows still map one-for-one to currently open
instance/expression or rendered statement/arm keys. The
[static follow-up ledger](verification/data/dsm-v14-coverage/static_followup_candidates.csv)
adds 48 pending rows for fixed parameters and the second interpolator's
disabled internal tail generator. Each has the native report locator,
source hash and applicable elaboration condition. Approvals have not been recorded for these candidates. The original batch
is ready for review in the [independent waiver packet](verification/data/dsm-v14-coverage/waiver-review/README.md).
The longer configuration-block Formal attempt leaves COMMIT L333 tuple
`0,1,1` and its request/pending invariant inconclusive.

## Bounded-storage counter soak

The soak uses one Python oracle packet regardless of run length. It checks
each accepted post-DPD/Cubic backend input word against its packed I/Q
oracle, checks the first 55 words on all four PA planes, checks the total
PA word count and legal protocol during the stream, and checks exact
modulo-32-bit totals for both counters on all 16 lanes. A common public
reset clears the counters after the checked drain. Backend recurrence is
continuous, so the single-packet PA values are used for the initial
window only. No DUT state is deposited, forced or initialized beyond
public reset.

The independent generator computes per-lane saturation counts on one
frame including the interpolator tail. A sample lane advances 57 times
per packet. For the original extreme waveform, the slowest saturation
lane advanced 28 times per packet. Both SKUs passed the sample and
saturation bit-15 cases at 1,200 packets and 67,200 backend words each.
Their standalone native URG reports confirm both directions in every
lane for both counters. The negative-control oracle mutation was detected
at backend input word zero.

The later constant-rail saturation case raises the slowest lane to
56 qualifying increments per packet. The identity sample case uses zero
input. Four 160-packet benchmarks passed with independently checked lane
totals. Bit 31 now requires 37,675,152 sample packets or 38,347,923
saturation packets, approximately 2.11 and 2.15 billion backend words per
SKU. Extrapolating the 160-packet benchmarks gives about 70 and 78 CPU
days on EF1, and 11 and 17 CPU days on MASH, for sample and saturation
respectively. These are planning estimates, sensitive to sustained
throughput and host load.

## Bit 17–18 and directed Cubic trace replay

Bit 17 hit both directions of both counters on all 16 lanes in both
SKUs. Each SKU-local merge added 92 directions. MASH used one
4,682-packet saturation stream to hit both counters at bit 18, adding
64 directions in its merged result. Following the product owner's
resource decision, the EF1 bit-18 and MASH bit-19 simulations were
stopped before validation. Their partial VDBs are outside the merge.
Further natural high-bit runs are deferred. Reachable high-bit
directions remain in scope and OPEN.
The saturation runner now requires standalone and merged URG evidence
for both counters, so the two long runs per SKU can be combined into
one. The MASH bit-18 run checked 262,192 backend words in 186.05 CPU
seconds. Extrapolation gives about 18 CPU days for MASH bit 31 at
this measured throughput.

The two-SKU Cubic chain Formal model instantiates the real frontend,
both metadata FIFOs, one-tap DPD and the architecture-specific backend.
It uses continuous enable, legal short-packet markers (one DSP start
per seven core words), zero payload, identity coefficients and arbitrary
legal input stalls and PA readiness. It covers both single-entry
replacement events for each SKU. Replaying the saved inputs in VCS,
without modifying internal state, reproduced all four events at
frontend edges 68/34 (EF1) and 68/38 (MASH), counting from zero after
reset. Both queued-tail safety assertions are inconclusive. The
[replayed inputs](verification/data/dsm-v14-coverage/cubic_chain_witnesses.json)
bind the traces and source fingerprints.

The separate Product Top replay with the same frame-marker spacing
passed all 28 four-plane bit-true tests. Its SKU-local URG reports
added zero code hits. Transfer the reproduced events to the public
AXIS/PA schedule using the actual gearbox and RUN/prefill constraints
before crediting Cubic code coverage. The integrated EF1 Product Top
Formal pilot used public AXIS, AXI-Lite RUN after 16 accepted beats, and
arbitrary PA readiness. RUN/prefill covered at depth 48. Both exact
Cubic replacement covers were inconclusive at depth 99. The CDC source-gap run covered a
mid-packet input bubble and legal end during drain. Its L151 result
remains inconclusive with source gaps after the initial and two
composed passes. The separate assertion audit found zero DUT failures
in the 121 EF1 and 123 MASH legal cases. The two expected failures
per SKU came from the isolated illegal-frame case. The two Cubic
`q1_tail` assertions per SKU had zero legal attempts.

## Reproduction

Build the two product elaborations using the parameter combinations in
the [Round 6 report](dsm_v13_round6_execution_report.md#reproduction).
The COMMIT/counter pilot runner takes the build directory and the prior
V1.4 frame replacement run directory.

```bash
python3 dv/uvm/sim/run_dsm_v14_commit_counter.py \
  --build runs/v14_build \
  --baseline runs/v14_frame_replacement_01 \
  --out runs/v14_commit_counter_refresh \
  --urg /opt/Synopsys/vcs/V-2023.12-SP1/bin/urg
python3 dv/uvm/sim/run_dsm_v14_counter_soak.py \
  --sku ef1_axil --saturation --bit 15 \
  --simv runs/v14_build/ef1_axil/simv \
  --baseline-vdb runs/v14_commit_counter_refresh/v14_commit_counter_ef1_axil.vdb \
  --out runs/v14_ef1_saturation_bit15 \
  --urg /opt/Synopsys/vcs/V-2023.12-SP1/bin/urg
THERMO5_FORMAL_REPO="$PWD" \
THERMO5_FORMAL_OUT="$PWD/runs/v14_cdc_stall" \
THERMO5_CDC_VARIABLE_CORE_CONTROL=1 \
vcf -batch -fmode FPV -f dv/uvm/formal/run_thermo5_cdc_end_remaining_fpv.tcl \
  -out_dir "$PWD/runs/v14_cdc_stall/session"
```

CPU estimates should be based on target-host throughput. Product-code
coverage remains split by SKU and independent from FSM, mandatory groups
and crosses, and critical assertions. The final gate also requires the
sign-off evidence for those obligations.

## EF1 and MASH 1-1 Product Top closure — 2026-11-27

Each SKU is measured independently from its AXI-Lite Product Top through the
complete product hierarchy. EF1 uses order 1 and step 7168. MASH 1-1 uses
step 5120. Both use Centered Cubic, Generic FIFO and one DPD tap.

The product owner selected sticky-error recovery for early TLAST. The
wrapper retains the accepted payload and source phase, and only forwards
legal 32-beat-boundary TLAST markers to the CDC. Each SKU passed five recovery
cases covering early beat 11/12/13/14, a second packet, graceful STOP, PA
backpressure, all four bit-true planes and sticky-reset recovery. Each
misaligned-frame-start case produced one expected CDC assertion and recovered.
The assertion-clean replay reports have zero DUT failures. The Cubic
`q1_tail` assertions remain unattempted in that view.

The scalar `dpd_memory_poly` still exposes its status counter interface. The
packed vector instantiates `dpd_memory_poly_core` directly, so the
unconnected 32-bit diagnostics disappear from the product lane instances.
The UVM and XSim observers count the same accepted samples and accepted
saturated outputs, with the original lane reset. The 12-configuration
scalar/vector VCS miter checked 3,999,960 comparisons against the original
DPD RTL across tap counts 1–4, with no mismatch in ready, valid, data,
metadata or scalar counters. The product Generic-FIFO VCS regression and
the parallel EF1 and AXI-Lite EF1 XSim checks passed. The two AXI-Lite
product VCS regressions used fresh elaborations and VDBs.

The beat-32, 11-source-cycle gap replay passed the original bit-true checks
and hit the two Cubic single-entry replacements on both products. Before the
RTL changes, merging the directed schedules added 14 Line, 2 Branch and
1 Condition raw hit per SKU on an unchanged bin universe. The current RTL
replays also cover that witness and the COMMIT tuple `1,0,1`. Returning from
the rejected high AXI-Lite write address to the low address exercised both
missing falling address transitions in each wrapper.

| Current scope | EF1 AXI-Lite | MASH 1-1 AXI-Lite |
|---|---:|---:|
| Assertion-clean VDBs plus audited malformed-start VDB | 174 + 1 | 176 + 1 |
| Direct wrapper gaps | 23 | 22 |
| Full hierarchy Raw gaps | 8,728 | 8,760 |
| Full hierarchy gaps after rechecking the earlier proof/configuration rules | 509 | 547 |
| Projected hierarchy gaps if the 144 new fixed-tap candidates are also approved | 365 | 403 |
| New approved or applied exclusions | 0 | 0 |

The direct wrapper gaps split as Line/Branch/Condition/Toggle = 1/3/7/12
and 1/3/6/12, respectively. The accounting projection is arithmetic on
exact native bin counts. Its main component is 8,192 second-pair
accumulator directions per SKU. Current-source VC Formal proved
`a_second_pair_zero` at one tap and reached ready/bubble, valid and stalled
contexts. The combined projection also lists the pre-existing exact
configuration/evidence rules. Each projected exclusion still needs its
approval recorded against the new report. Candidate dispositions do not
change the Raw URG result.

The fixed-tap review batch maps 144 additional Toggle directions per SKU.
At MAX_TAPS=1, the AXI-Lite config-block proof with arbitrary transfers and
boundary input proved the mailbox, pending bank, active bank and output tap
fields constant after reset. The 35:16 AXI-Lite/core clock model reached a
COMMIT at depth 5 and an invalid shadow tap value at depth 4, with zero black
boxes. The AXI-Lite wrapper, frontend and vector-lane wiring bind the same
three-bit constant to all 16 lanes. The pending ledger records each direction,
the exact observed SKU instance and the associated source and proof hashes.

The logs and evidence are in `runs/v14_product_top_closure_20261127/`.
Within `counterfree/`, `qualified_final/` holds the native reports,
`closure_checkpoint.json` binds the source and key report hashes, and
`review_projection/` holds `pending_projection_candidates.csv`,
`current_bin_review.csv`, `direct_top_open.csv` and
`pending_single_tap_bus_candidates.csv`. The current review
ledger still needs some old candidate IDs rebuilt because their source or
native locator changed. No pre-change VDB was carried into the current
score. The remaining product-control targets include outstanding count
guards, drain timing and COMMIT `0,1,1`. Full 100% signoff remains open.

Hardware Python tooling reported 46 passes and one pre-existing legacy EF2
fixed-parameter-chain check failure. The same error reproduces using the
unmodified Git HEAD source files.
