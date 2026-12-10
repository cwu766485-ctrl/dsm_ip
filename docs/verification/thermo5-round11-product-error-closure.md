# Thermo5 Round 11 — Product Top Error Closure

**Status: OPEN.** Product Top analysis ran with the Round 10 DPD E4 candidate and
the canonical Generic AFIFO. The exact native reports and logs are retained
under `runs/thermo5_round11/`; the [machine-readable evidence manifest](thermo5-round11-evidence-manifest.json)
and native path matrices accompany this report.

## Scope and configuration

- Worktree: `/home/ray/workspace/dsm_ip_cdc_rdc_round10`
- Branch/HEAD: `work/thermo5-round10-eco` / `336c1ce2a2f4a780cc586eb77173240c141b9bbd`
- SpyGlass: Synopsys V-2023.12-SP1; VCS: Synopsys V-2023.12-SP1,
  `VCS_ARCH_OVERRIDE=linux`.
- Product top: `tid32_thermo5_compiletime_tx`; W=16, GAIN_W=16,
  DPD_MAX_TAPS=1, INTERP_TAPS=2, FPGA_USE_XPM_FIFO=0. The elaborated source
  has 16 DPD lanes. EF1 used DSM_ARCH=0; MASH 1-1 used DSM_ARCH=2.
- SpyGlass reads the exact Product Top filelist, substitutes only
  `dpd_memory_poly.v` with the DPD E4 research candidate, and retains
  `rtl/axis/dsm_async_fifo.sv`. Its actual parameters are recorded in the
  per-run `moresimple.rpt` files.
- No waiver, rule suppression, black box, reset freeze, quasi-static
  assumption, or global false path was used. The DPD reset synchronizer is
  identified with the narrowly scoped `sync_cell -rdc` declaration in the
  Round 11 SGDC.

## Product Top Error comparison

The Round 9 counts are native ASIC Generic AFIFO Product Top runs. Round 11
first integrates DPD E4 with the original remaining logic, then applies the
separate compile-time `runtime_idle` cone ECO.

| Architecture | Round 9 CDC Errors | E4-only CDC Errors | Round 11 CDC Errors | Round 9 RDC Errors | Round 11 RDC Errors | Result |
|---|---:|---:|---:|---:|---:|---|
| EF1 | 1 | 1 | **0** | 4,379 | **2,979** | CDC error count closed; warnings and RDC remain OPEN |
| MASH 1-1 | 1 | 1 | **0** | 5,087 | **3,687** | CDC error count closed; warnings and RDC remain OPEN |

RDC is unchanged between the initial DPD E4 run and the final static-idle run.
The initial DPD E4 native count therefore isolates the DPD candidate’s net
contribution: **−1,400 errors per architecture**. Native destination-family
counts show 3,640→2,304 DPD memory-lane errors (−1,336) and 154→90
DPD-to-interpolator elastic errors (−64). The other families are unchanged.
These are error-count deltas; they do not disposition any of the remaining or
new native paths.

The native-ID closure matrix pairs every Round 9 path with the Round 11 path
by exact normalized source, destination, reason, and qualifier. For each
architecture, 2,046 Round 9 native paths disappeared, 646 paths are newly
reported, and 2,333 EF1 / 3,041 MASH paths are retained. All residual
`Ar_resetcross01` errors have reason `Qualifier not found`; all remain OPEN.
The complete source/destination/reset/clock/native-ID rows are in
[`thermo5-round11-product-rdc-native-closure.csv`](thermo5-round11-product-rdc-native-closure.csv)
and its JSON companion.

## CDC convergence ECO

The Round 9 `Ac_conv02` Error is on
`u_product.runtime_idle`. Its source cone includes the five bits of the
Generic AFIFO synchronized write Gray pointer and `source_error_c1`; SpyGlass
reports the Gray encoding check as FAILED at this convergence gate. The
compile-time Product Top elaborates with `ENABLE_RUNTIME_DSM=0`, so no runtime
architecture switching consumes this gate. The ECO makes this a generate-time
constant only in that static configuration; the original runtime-idle
expression is retained when `ENABLE_RUNTIME_DSM=1`. This removed the gate and
its two architecture-specific errors without constraining reset behavior.

Final CDC Error count is zero for both architectures. Each has 20 warning rows
in the CDC goal, all OPEN: 1 `Ac_cdc01a`, 3 `Ac_conv01`, 1 `Ac_conv02`, 2
`Ac_conv03`, 8 `Ac_datahold01a`, and 5 `Reset_sync04`. They include the
five-bit `fifo_rd_count[4]` convergence with Gray check
**Partially-Proved**, other synchronizer convergence warnings, bundled-data
warnings, and multiple-reset-synchronizer warnings. The Generic AFIFO
`wr_full_next` Gray convergence is reported as PASSED. No warning was hidden
or suppressed. The full SpyGlass run summaries separately report 32 EF1 and
34 MASH warnings across design read, SGDC checks, and the policy goal; these
are not the CDC-goal warning-row counts above.

## DPD E4 Product integration

The DPD E4 candidate is elaborated across the actual 16 product lanes. SGDC
names the implemented reset synchronizer module with the exact
`sync_cell -name dpd_reset_request_sync -to_clk core_clk -rdc` declaration;
the SGDC parser reports no error. That declaration is not treated as path
closure. The native RDC result improves substantially, but Product Top reports
2,304 errors to DPD memory-lane destinations and 90 to the DPD-to-interpolator
elastic stage. All remain OPEN. The DPD block-only E4 result (60→0) and the
separate Generic AFIFO block result (32→0) are not used to close Product Top
paths.

The elaborated DPD vector has 16 `dpd_memory_poly` instances, each with a local
reset synchronizer: one asynchronously asserted request-capture flop followed
by two `ASYNC_REG` core-clock stages. The final stage resets the synchronous
valid/control/history state. The combinational isolation output includes the
external reset, capture stage, and both synchronizer stages; in each lane it
gates ready/valid and I/Q output masking, rather than the large payload CE.
The vector uses lane 0 ready as its shared word-level backpressure, so the
independent lane reset release still needs an explicit lockstep/current-epoch
proof. The native Product Top RDC CSVs retain 230 `reset_request_capture`
source Errors per architecture: 160 target DPD memory lanes and 70 target the
DPD-to-interpolator elastic stage. They include paths to valid/control and
payload storage. Therefore the parsed
`sync_cell` declaration does not close those path groups; all remain OPEN.

The compile-time EF1/MASH UVM runs use the real `tid32_thermo5_compiletime_tx`
top, Generic AFIFO, and an independent Golden Scoreboard:

| Run | Outcome | Evidence |
|---|---|---|
| EF1 normal stream | PASS, 56 words bit-true; mask `f`, unweighted; zero UVM warnings/errors/fatals | `compiletime_product/ef1/simulation_bittrue_final.log` |
| EF1 reset-under-PA-stall | PASS; abort after 20 accepted beats, PA stall 8 cycles, reset flush, ordered 56-word replay; stall stability and frame/config metadata checked; zero UVM errors/fatals | `compiletime_product/ef1/simulation_reset_candidate_final3.log` |
| MASH normal stream | PASS, 56 words bit-true; mask `3`, weighted; zero UVM warnings/errors/fatals | `compiletime_product/mash/simulation_bittrue.log` |
| MASH reset-under-PA-stall | PASS; abort after 20 accepted beats, PA stall 3 cycles, reset flush, ordered 56-word replay; stall stability and frame/config metadata checked; zero UVM errors/fatals | `compiletime_product/mash/simulation_reset.log` |

The reset test now waits for its PA-stall witness, stops its old-epoch source
driver before reset, preserves the background PA-ready driver, and clears the
per-replay sent counter. These changes correct stimulus races found while
running the actual Product Top; no product RTL was changed for the testbench
issues.

Additional AXI-Lite wrapper runs with DPD E4 passed configuration transport,
coefficient transport, graceful STOP/restart, reset sweep, and stalled reset.
They are useful supplemental evidence, not replacements for the compile-time
top runs above. The aggregate legacy negative suite is **FAIL** because its
post-simulation checker expected a `centered_cubic_stage2_frame_tail` event
that is absent on both the candidate and original-DPD baseline. A separate
pending-configuration reset scenario is also **FAIL** (`lane=0 samples=59,
expected=57`) on both baseline and E4; its reset witness and replay execute,
but the count mismatch prevents calling the scenario a pass. Both are
recorded in the evidence manifest.

## Remaining native RDC roots

Counts below are destination-family `Ar_resetcross01` errors after Product Top
DPD E4 integration. EF1 and MASH share all front-end family counts; the MASH
backend has 708 additional native paths.

| Destination family | EF1 | MASH 1-1 | Status |
|---|---:|---:|---|
| DPD memory lanes | 2,304 | 2,304 | OPEN |
| DPD-to-interpolator elastic | 90 | 90 | OPEN |
| Frame Gain | 217 | 217 | OPEN |
| Generic AFIFO / ingress gearbox | 96 | 96 | OPEN |
| Frontend metadata FIFO | 76 | 76 | OPEN |
| Interpolator-to-DPD elastic | 62 | 62 | OPEN |
| Interpolator-to-DSM FIFO | 62 | 62 | OPEN |
| DSM backend | 72 | 780 | OPEN |
| **Total** | **2,979** | **3,687** | **OPEN** |

All are native `Qualifier not found` Errors. No proposed qualifier, waiver, or
exception is used to reduce these counts. The canonical AFIFO remains
unchanged in the DPD-only Product Top baseline. After the block experiment,
E4.1 was substituted for SpyGlass-only Product Top runs; simulation, formal,
and PPA were not run for this candidate.

## Generic AFIFO E4.1 Product Top experiment

The candidate replaces only `rtl/axis/dsm_async_fifo.sv` for this experiment;
DPD E4 and the compile-time `runtime_idle` cone remain the same as the Round 11
baseline. The elaborated ingress FIFO is 466 bits × 16 entries. The first
candidate run used four AFIFO `sync_cell -rdc` declarations that SpyGlass
reported as unused in the Product Top. Those four declarations are not used as
evidence. All results below come from a clean rerun using only the already
matched DPD E4 declaration, with zero waived messages.

| Architecture | Round 11 CDC errors | E4.1 CDC errors | E4.1 partially proved CDC checks | Round 11 RDC errors | E4.1 RDC errors | RDC paths removed / new / retained |
|---|---:|---:|---|---:|---:|---:|
| EF1 | 0 | **0** | 4: 2 `Ac_conv02`, 1 `Ac_cdc01a`, 1 `Ac_datahold01a` | 2,979 | **2,982** | 118 / 121 / 2,861 |
| MASH 1-1 | 0 | **0** | 4: 2 `Ac_conv02`, 1 `Ac_cdc01a`, 1 `Ac_datahold01a` | 3,687 | **3,690** | 118 / 121 / 3,569 |

The candidate preserves zero CDC Errors, but its data-hold proof for the
466-bit asynchronous memory-to-`rd_data_q` crossing is only partially proved.
The two Gray/flush-ack convergence checks are also partially proved. RDC gets
three Errors worse per architecture. The exact native comparison matches
source/reset/clock, destination/reset/clock, reason, and qualifier; each
architecture adds 121 and removes 118 Error paths. Of the 121 new paths, 41
originate at the E4.1 reset-request capture flops and 80 originate at other
control sources. All added, removed, and retained native rows remain OPEN;
the detailed matrix is in
[`thermo5-round11-afifo-e4_1-product-rdc-native-delta.csv`](thermo5-round11-afifo-e4_1-product-rdc-native-delta.csv)
and [`thermo5-round11-afifo-e4_1-product-rdc-native-delta.json`](thermo5-round11-afifo-e4_1-product-rdc-native-delta.json).

At block level, the final E4.1 candidate run has zero RDC Error rows and zero
structural CDC crossings, but `Ac_datahold01a` remains partially proved at
depth 59/200 for `mem[15:0][465:0]` to `rd_data_q[465:0]`. The candidate also
allows speculative pointer or memory movement during reset isolation; the
local flush and peer acknowledgments must be shown to discard it before either
public interface reopens. The attempt to run the existing VCS 466×16
scoreboards stopped at tool startup: with `VCS_ARCH_OVERRIDE=linux`, VCS
cannot find `linux/bin/vcs1` in the installed V-2023.12-SP1 tree. Therefore no
E4.1 simulation, dynamic-reset proof, old-epoch exclusion proof, or product
scoreboard result is claimed. Keep this candidate OPEN and research-only.

## Other status

- **PASS:** Round 11 EF1/MASH compile-time Product Top bit-true and
  reset-under-stall/replay tests; Round 11 CDC Error count is zero after the
  narrow static-top ECO.
- **OPEN:** EF1/MASH Product Top RDC (2,979 / 3,687 for the DPD-only baseline;
  2,982 / 3,690 for the E4.1 static experiment), Product Top CDC warnings and
  partially proved E4.1 checks, E4.1 bundled-data/abort-window proof, and
  runtime-reset Formal setup diagnostics carried from Round 10.
- **FAIL:** legacy aggregate negative event check and pending-config reset DPD
  sample-count check; both reproduce on the original-DPD baseline.
- **NOT RUN:** E4.1 VCS simulation and Product Top scoreboard, full-width
  watched-transaction Formal, Round 11 runtime-reset Formal rerun, DC/PPA
  comparison, and Windows-native Vivado routed closure.

No commit, merge, or promotion was performed. The working branch remains
isolated from `thermo5`.
