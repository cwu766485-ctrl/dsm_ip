# Thermo5 Round 10 — RTL Root-Cause ECO and CDC/RDC Error Closure

**Date:** 2026-11-24 (Asia/Singapore)  
**Worktree:** `/home/ray/workspace/dsm_ip_cdc_rdc_round10`  
**Branch / HEAD:** `work/thermo5-round10-eco` / `336c1ce2a2f4a780cc586eb77173240c141b9bbd`  
**Disposition:** DPD E4 has a block-level native RDC/CDC result of zero Errors and passing directed simulations. ECO acceptance remains **OPEN** because runtime Formal setup reports one reset group and no synthesis/PPA tool is available. Product RTL is unchanged.

## Status summary

| Area | Status | Evidence |
|---|---|---|
| DPD E2 synchronous reset | **FAIL** | RDC 60 → 75 Errors; 0 waivers |
| DPD E3 synchronous reset + process split | **FAIL** | RDC 60 → 11 Errors; 0 waivers |
| DPD E4 reset controller and isolation | **PASS — block native CDC/RDC only** | RDC 60 → 0 Errors; CDC 0 Errors; one informational synchronized-reset path |
| DPD E4 directed reset/replay, counters, random protocol | **PASS** | Baseline and E4 simulations compare equal payload/order/counts |
| DPD POR Formal | **PASS — POR task only** | Setup reset violations 0; 7/7 assertions and 2/2 covers |
| DPD runtime reset Formal | **OPEN** | 8/8 assertions and 4/4 covers; one expected but unresolved dynamic-reset setup group |
| DPD ghost mutation negative control | **PASS — sensitivity check** | Three payload-provenance assertions falsified by injected mutation |
| Generic AFIFO E4 block ECO | **OPEN** | Native block RDC 32 → 0; CDC has one bundled-data Warning; functional runs pass, Formal has inconclusive task(s) and reset setup violations |
| FPGA missing 5-bit Gray group | **OPEN / NOT RUN** | Routed DCP is not accessible in this WSL worktree; Vivado is absent |
| DPD PPA and product-top promotion | **NOT RUN** | `dc_shell`, Vivado, and Yosys are unavailable in this environment |

## Source and change boundary

The canonical `rtl/dpd/dpd_memory_poly.v` SHA-256 is
`5818119d0b1f5c9fc43574c069319c3e6bd89282f932e4a08842d7a7f2c06156` and is
unchanged; canonical `rtl/axis/dsm_async_fifo.sv` is also unchanged. No changes
were made to Product RTL, XPM configuration, product constraints, or the Round
9 worktree. DPD E2/E3/E4 and Generic AFIFO E4 are isolated research candidates
under `research/vcu118_arch/round10_dpd_candidates/` and
`research/vcu118_arch/round10_generic_afifo/`; none is promoted into `rtl/`.

SpyGlass was V-2023.12-SP1, VCS was V-2023.12-SP1 (`VCS_ARCH_OVERRIDE=linux`),
and VC Formal was V-2023.12-SP2. No waiver, rule suppression, black box, global
false path, or quasi-static constraint was used. The final E4 CDC run used the
unmodified block SGDC, and reported zero inferred quasi-static constraints.
The E4 RDC run used one exact `sync_cell -rdc` declaration for the implemented
`dpd_reset_request_sync` module. SpyGlass reports that crossing as a native
synchronized-reset informational path; it is not waived or removed from the
analysis.

## DPD block ECO experiment

The baseline is the Round 9 block report, reproduced from the preserved
`dpd_memory_poly.v` source and the same W16 / COEFF_W16 / COEFF_FRAC14 /
MAX_TAPS1 / USE_EXTERNAL_TAPS1 SpyGlass elaboration. It reports 60
`Ar_resetcross01` Errors and one signed-expression Warning. The 60 paths are
resettable `valid_pipe[10]` Q→EN crossings into unreset payload/history
registers.

| Candidate | Change | RDC result | CDC result | Native path delta | Disposition |
|---|---|---:|---:|---|---|
| Baseline | Product RTL | 60 Errors, 1 Warning | — | 60 baseline paths | OPEN baseline |
| E2 | Synchronous functional reset for control and payload in one process | 75 Errors, 1 Warning | 0 Errors, 1 Warning | 60 removed; 75 new reset-release-to-register paths | FAIL |
| E3 | Synchronous control reset; control and unreset payload processes split | 11 Errors, 1 Warning | 0 Errors, 1 Warning | 60 removed; 11 residual paths, all from reset-release sync to valid/tap/history controls | FAIL |
| E4 | Asynchronous request capture, two-stage synchronization, synchronous functional control reset, and immediate external interface isolation | 0 Errors, 1 Warning | 0 Errors, 1 Warning | 60 removed; 0 new Error paths; 1 native synchronized-reset Info path | PASS — block native analysis |

E2 and E3 did not close the control-to-payload reset root cause: E2 made
`reset_release_sync[1]` the new source for many unreset payload enables; E3
reduced that cone but retained 11 valid/tap/history paths. E4 captures even a
short asynchronous assertion in `reset_request_capture`, holds `in_ready`,
`out_valid`, and output data isolated while the request traverses two
clocked stages, then clears functional control state synchronously. It leaves
the arithmetic payload registers unreset. The exact path-by-path report and
native IDs are in
[`thermo5-round10-dpd-native-closure.csv`](thermo5-round10-dpd-native-closure.csv);
the paired JSON summary is
[`thermo5-round10-dpd-native-closure.json`](thermo5-round10-dpd-native-closure.json).

The final E4 reports contain one existing `WRN_1024` warning about the signed
argument `r4_full_s2[tap_data]` passed to `$signed`. The initial E4 CDC attempt
also had an unused `sync_cell -reset` warning; that run is retained as an
exploratory failure and is not the final result. The clean E4 CDC rerun uses
the base block SGDC and contains only the signed-expression warning.

## Functional and reset evidence

Baseline and E4 were each run with a VCS scoreboard. The reset/replay test fills
the DPD pipeline while the sink is stalled, holds upstream traffic during
backpressure, applies a 2 ns asynchronous reset pulse while work is in flight,
checks immediate public-output isolation, then restarts and replays 56 words.
Both versions accepted and returned all 56 words in order with matching data;
each saw 25 full stalls and 25 output stalls. The E4 test also checks that
input acceptance stays disabled until its reset request has synchronized.

The counter contract test passed on both versions with
`samples=16`, `saturation=8`, 31 carry-boundary checks, stall hold, asynchronous
counter clear, and wrap checks. The existing random ready/valid protocol test
also passed for both versions with 173 ordered samples; baseline observed 73
output stalls and E4 observed 71, while both observed 60 full stalls. The
random test's existing VCS compile warning about omitted optional tap-vector
ports is retained in its compile log; it did not affect the unit-tap run.

These simulations establish block-level data ordering, stall stability,
short-pulse abort, and replay for the tested configurations. They do not
establish Product Top propagation, ASIC memory implementation, or physical
timing. The arithmetic pipeline remains the original 11 stages. Reset release
is deliberately held until local control state is cleared; a numeric
post-reset latency/PPA comparison remains OPEN because this environment has no
synthesis tool.

## Formal: POR, runtime reset, and mutation are separate

The POR-only proof has reset setup violations 0, 7/7 assertions proven, and
2/2 covers hit. The seven assertions cover valid alignment, current-epoch
output, payload provenance at stages 0/2/3/6, and output isolation. The POR
run has one POR initialization constraint and is not used as runtime-reset
evidence.

The runtime proof leaves `epoch_n` unconstrained after the reset-state
checkpoint. Its only reported constraint is the POR initialization
(`por_n==1`); the Tcl explicitly removes the formal constant on `epoch_n`
before `check_fv`. It proves 8/8 assertions, with all seven vacuity-checked
assertions non-vacuous, and hits all four covers: abort in flight, restart
output, payload after abort, and output stall. No runtime reset or traffic
assumptions are added.

However, `check_fv_setup` still reports one reset-violation group because the
actual asynchronous reset expression can reassert at runtime. The group lists
the ghost payload/valid registers and the DUT reset-request capture flop. A
trial that initialized `epoch_n` as a reset and then removed its constant
produced the same finding. Dynamic reset was not frozen to eliminate it.
Therefore runtime Formal is **OPEN**, despite the assertion and cover results.

The negative control flips the ghost input payload while leaving DUT behavior
unchanged. The stage 0, 3, and 6 payload provenance assertions are falsified;
the other five assertions remain proven and all four covers hit. This confirms
that the ghost payload model can detect a provenance mismatch.

## Generic AFIFO ASIC baseline — independent CDC and RDC counts

The Round 9 EF1/MASH Generic AFIFO reports were read from their native
SpyGlass summaries. The ASIC configuration uses
`THERMO5_CTIME_XPM=0`; the elaborated product top is
`tid32_thermo5_compiletime_tx`, with the 466-bit × 16 Generic AFIFO in the
hierarchy. These are baseline results, not Round 10 reruns:

| Architecture | CDC Errors / Warnings | RDC Errors / Warnings | Error rule and source |
|---|---:|---:|---|
| EF1 | 1 / 29 | 4,379 / 11 | CDC `Ac_conv02` Gray convergence at `runtime_idle`; RDC `Ar_resetcross01` reset paths into Generic FIFO memory write enables |
| MASH | 1 / 32 | 5,087 / 13 | Same independent CDC root; RDC `Ar_resetcross01` reset paths into Generic FIFO memory write enables |

The 2 CDC Errors are not combined with the 9,466 RDC Errors. The FIFO uses
registered Gray pointers and 5-bit pointers at depth 16. Internal push/pop
match the external valid/ready handshakes, but the synchronizer registers lack
`ASYNC_REG` attributes, and the native reports flag resettable write control
to unreset memory Q→EN paths. Its asynchronous read is bundled with pointer
control and still needs a held-data proof and ASIC memory-mapping check. No
Round 10 product-top run has been performed; these Round 9 counts remain the
product-level baseline and must not be treated as candidate counts. See
[`thermo5-round10-generic-afifo-baseline.json`](thermo5-round10-generic-afifo-baseline.json).

## Generic AFIFO E4 block ECO — native, functional, and Formal evidence

A separate candidate was created at
`research/vcu118_arch/round10_generic_afifo/dsm_async_fifo_e4.sv`; canonical
Product RTL `rtl/axis/dsm_async_fifo.sv` remains unchanged. Both SpyGlass
elaborations used `DATA_W=466`, `ADDR_W=4`. The candidate registers Gray source
pointers, marks synchronizer stages with `ASYNC_REG`, uses a two-stage pointer
synchronizer in each direction, captures asynchronous reset requests before
locally synchronous control clear, waits for the peer reset-complete handshake,
isolates public ready/valid during flush, and defines internal push/pop from
the external handshake. Payload RAM remains unreset. A registered read output
was added; this changes read latency by one cycle and needs product-level
latency/PPA qualification.

The preserved Round 9 block baseline had 32 RDC `Ar_resetcross01` Errors on
resettable write-control Q→EN paths into unreset RAM. The candidate's native
block `moresimple` report has 0 RDC Errors, 0 Warnings, and 19 Info rows overall
(12 Info rows in the RDC goal, including four synchronized-reset crossings);
the 32 native Error paths are absent and no new RDC Error paths appear.
Candidate CDC has 0 Errors and one Warning: native ID 43, `Ac_datahold01a`, from `mem[15:0][465:0]`
on `wr_clk` to `rd_data_q[465:0]` on `rd_clk`; SpyGlass reports the data-enable
sequence as partially proved. This is an unresolved bundled-data crossing,
not a closure. Four reset-domain synchronizer crossings remain reported as
Info. The exact native IDs and source/destination matrix are in
[`thermo5-round10-generic-afifo-native-closure.csv`](thermo5-round10-generic-afifo-native-closure.csv)
and its JSON summary.

The generated `spg_autogenerated_waivers.sgdc` in both candidate runs is only
the tool's stop-module template and contains no `waive` command. The runner has
no stop, blackbox, or CDC/RDC rule-suppression directive; it sets
`prohibit_waiver` for `VhInfo/VhParse/VhSynth/VeInfo/VeParse/VeSynth` message
classes. Each generated `DesignWaiver.sgdc` contains the
SpyGlass internal-only `_domainInfo/_domainAnalysis2` deletion record, which
does not name a CDC/RDC violation rule or any path. Both native summaries report
zero waived messages; analysis reports zero inferred quasi-static constraints
and zero unconstrained blackboxes. This records the actual generated files and
their scope rather than treating the template filename as proof of a waiver.

Candidate VCS scoreboards passed at the actual 466×16 geometry: 64 accepted
and 64 returned words, two full stalls, 111 output stalls, reset while full,
and old-epoch drop. A separate startup-skew run passed with 32 words while
write acceptance waited for the read domain. A reset/epoch rerun passed six
release-order epochs, 384 recovered words, six resets pending during full, and
old-epoch exclusion. These are block functional results only.

The candidate-only VC Formal harness uses 466-bit data, depth 16, independent
8 ns / 13 ns clocks, the actual two `dsm_reset_sync` cells, one shared
asynchronous reset assertion, and locally synchronized release. POR is
checkpointed, then `runtime_n` is removed from the formal constant set and
remains dynamically unconstrained. No traffic assumption is added. Setup
reports 3 reset violation groups in each task, so no task is signoff PASS even
where its properties prove:

| Task | Assertions | Covers | Setup | Result |
|---|---:|---:|---:|---|
| F1 pointer control | 4/4 proven, 4 non-vacuous | 1/1 hit | 3 reset groups | OPEN |
| F2 overflow/underflow and handshake | 4/4 proven; safety assertions non-vacuous | 2/2 hit | 3 reset groups | OPEN |
| F3 watched payload provenance | 1/1 non-vacuous, inconclusive at depth 25 | 2/2 hit | 3 reset groups | OPEN |
| F4 runtime reset/flush/isolation | 4/4 proven, 4 non-vacuous | 2/2 hit | 3 reset groups | OPEN |
| F5 composition | 8/9 proven; watched provenance inconclusive at depth 27; all 9 non-vacuous | 2/2 hit | 3 reset groups | OPEN |

Formal reports and console logs are retained under
`runs/thermo5_round10/afifo_formal_round10_shared_F*`. F3 and F5 selected and
returned transaction covers hit, but full-width payload provenance was
inconclusive at depth 25 after the 3-minute property limit and at depth 27
after the 5-minute global effort limit, respectively. The dynamic reset was not frozen; the remaining
reset setup findings are exposed and keep runtime-reset signoff OPEN.
Block SpyGlass closure therefore does not qualify this candidate for Product
Top propagation. Product regression, formal composition closure, memory
mapping, timing constraints, PPA, and end-to-end latency impact are OPEN or NOT
RUN.

## FPGA Gray group and physical closure

Round 9 reported the same missing 5-bit `rd_pntr_cdc_dc_inst` group for EF1
and MASH. The Round 9 routed DCP is not visible from this worktree: `/mnt/d`
is empty, `/mnt/e` returns an I/O error, and a search of the accessible
Round 9/10 paths finds no DCP. No Vivado executable exists on the active
PATH. Therefore no synthesized/optimized/routed netlist comparison or
endpoint-cone inspection was possible. The cause (name change, legal
optimization, constant folding, or real unconstraint) is still **OPEN**;
expected endpoint count was not reduced, and no P&R was restarted.

## Evidence and next actions

[`thermo5-round10-evidence-manifest.json`](thermo5-round10-evidence-manifest.json)
records the tool versions, source SHAs, raw-log hashes, Round 9 report hashes,
and statuses. Raw VCS, SpyGlass, and VC Formal outputs remain under the ignored
`runs/thermo5_round10/` tree.

The candidate is not ready for Product Top propagation. The remaining required
evidence is: resolve Formal setup semantics without constraining dynamic reset;
prove the full-width Generic AFIFO watched-data property; close its bundled-data
CDC Warning and memory mapping; run synthesis/PPA; obtain the Round 9 routed DCP
on an accessible Vivado host and prove the missing endpoint group; then run the
product-top regression and CDC/RDC on the exact candidate sources. No merge was
performed.
