# Restart unbounded proof report

**Engineering status: OPEN.** VC Formal V-2023.12-SP2 ran the same
AXI-Lite verification architecture on EF1 (`DSM_ARCH=1`, STEP 7168)
and Pipelined MASH11 (`DSM_ARCH=3`, STEP 5120). Both used the
16-entry Generic FIFO, one DPD tap and centered-cubic interpolation.
The matrix records the per-SKU RTL identity, tools, properties and evidence.

| Target | EF1 | Pipelined MASH11 |
| --- | --- | --- |
| Prior focused read-empty endpoint on concrete RTL | Inconclusive, depth 99 | Inconclusive, depth 96 |
| Prior concrete pointer equality plus gearbox endpoint | Inconclusive, depth 123 | Inconclusive, depth 120 |
| Current concrete wrapper batch, read-empty endpoint | Inconclusive, depth 25 | Inconclusive, depth 24 |
| Composed read-empty endpoint with arbitrary frontend feedback | Inconclusive, depth 164, non-vacuous | Inconclusive, depth 156, non-vacuous |
| Accepted RUN with read-empty in the free-feedback model | Covered, depth 40 | Covered, depth 40 |
| Concrete nonempty STOP, idle STATUS and accepted RUN | Covered, depth 108 | Covered, depth 108 |

## Proof cone and local results

`restart_request` is the driver state and request. Acceptance is the
same-cycle CSR `write_fire`, with address zero, asserted RUN data bit,
byte-zero strobe and OKAY decode. An accepted write updates the
RUN request register. Core enable crosses separately, and datapath
startup waits for prefill. AXI aw/w pending slots, outstanding core
words and the Mailbox's configuration pending state have distinct
roles. The 12 target bins refer to FIFO state at accepted RUN and
its cross with reset-image or applied-COMMIT epochs.

The endpoint cone includes the AXI write channels and poll FSM. It
extends through latched STATUS, synchronized active/draining, ingress
closure, FIFO pointer observations, gearbox residual and the core/PA
transaction counters. The concrete endpoint checks the registered
read-side empty flag. The broader end-to-end claim also requires
actual pointer equality and core storage empty. The raw scoreboard
and coverage monitor retain their original sampling definitions.

Eight local assertions proved in each concrete wrapper batch. The
read-pointer step, synchronized empty equation, both pointer reset
states, ingress blocking and the outstanding-counter hold check
were non-vacuous. The drain deactivation and drain inventory assertions
proved with vacuity analyses still inconclusive in that batch. None
entered the concrete endpoint as an assumption. The standalone
shared-epoch FIFO also proved no pop at raw empty, both reset states,
and the read-side empty equation. Full and read wrap reached depths
33 and 102 respectively. The full equation, global occupancy
bounds, no push at raw full and the remaining pointer properties
retain the status in the matrix.

Both free-feedback jobs independently proved and then promoted four
non-vacuous guarantees. They tie accepted RUN to consumed idle STATUS
and legal CONTROL decode, retain ingress closure while the RUN pipeline
is low, and require zero local inventory at drain completion. No
promoted guarantee references the endpoint or another promoted
guarantee as an assumption in its independent proof.

## Abstraction and remaining obligations

The checked-in cut generator replaces the arithmetic frontend with
arbitrary `core_ready`, four PA valid bits and `dpd_config_boundary`.
It retains the real CSR, RUN state, CDC, drain and gearbox RTL.
Discarded PA payload has no control consumer in the harness. Giving
these feedback inputs arbitrary values preserves the concrete signal
traces at the interface, including feedback that would be illegal for
an actual frontend. A counterexample in this model would require
concrete replay. The tool's multiplier and instance selection
experiments found no matching abstraction points. Their diagnostic
runs kept the concrete RTL.

The composed check reached its time limit with native b6 bounded
progress. The results do not establish whether a longer run would
converge. The missing cross-domain bridge is the age of the
synchronized write pointer at drain, the freshness of idle STATUS
relative to that same drain, and retention of empty inventory from
that observation through accepted RUN. Prove those three obligations
separately with clocked event witnesses. Then connect them to actual
pointer/residual safety and the coverage monitor's FIFO and epoch
predicates. Extend AXI timing and configuration traffic only after
validating the base proof boundary. The existing clocks, reset
model and serialized software policy bound the current results.

No concrete Restart counterexample was reported in these jobs.
The existing independent AXI-Lite reset counterexample remains
reproducible and has its own integration disposition. All 12 Restart
occupancy bins remain open.

[Assumptions](FORMAL_ASSUMPTION_AUDIT.md) ·
[Native results and per-property metadata](RESTART_INVARIANT_MATRIX.csv) ·
[Witness and UVM mapping](FORMAL_WITNESS_TO_UVM_MATRIX.csv) ·
[Bin closure ledger](COVERAGE_BIN_CLOSURE_LEDGER.csv)

## Reproduction

In a new local results directory, run the project-supported
`vc_static_shell -f <absolute-path-to-runner>` with
`THERMO5_RESTART_DSM_ARCH=1` or `3`. For
`run_thermo5_v18_final_formal.tcl`, set
`THERMO5_FINAL_FORMAL_MODE` to `invariants`, `free_feedback`,
`witness` or `fifo_unit`. The standalone FIFO is shared by both SKUs.
Each configuration writes its native reports in the working directory.
Run in a separate directory for each job. The evidence manifest
references site-local reports and waveforms by path and SHA-256.
