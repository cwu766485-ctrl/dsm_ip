# V1.11 Gate 1B FPGA timing and CDC acceptance

## Scope and provenance

Gate 1B builds on `86923d9d`. The frozen product and ASIC reference is
`2c81f4b`. The integration wrapper and testbenches are under
`fpga/zu15eg/gate1b/`. SHA-256 verification matched the 60 recorded
Gate 1A implementation artifacts, including four routed checkpoints.
Gate 1A source, evidence and original run directories are preserved.

The delivery target is 62.5 MHz AXIS and 109.375 MHz core for both SKUs.
MASH11 at 31.25/54.6875 MHz is an independent diagnostic fallback.
The 125/218.75 MHz profiles use clean source synthesis for analysis.
Hardware access remains BLOCKED from the recorded JTAG target count of
zero. Programming, ILA capture and board software are NOT_RUN.

## Clock, reset and FIFO

Gate 1A used an independent 100 MHz JTAG AXI-Lite clock. Its mailbox and
status paths saw 0.286 ns edge spacing against the core. Gate 1B clocks
the JTAG master and frozen configuration slave with the core BUFG at
1:1. The product handshake holds the mailbox while COMMIT waits for
a DPD frame boundary and ACK. The regression reads BUSY before the frame,
overwrites the shadow coefficient while BUSY, verifies readback, then
compares the original committed coefficient bit for bit and reads DONE.

The VIO release command is sampled by a register on core_clk. MMCM lock
asynchronously asserts a common epoch and release is qualified locally.
The BRAM replay and AXI-Lite host consume the same epoch. The bench
exercises loss of lock off-edge during a partial AXIS frame and after controlled starvation,
checks asynchronous assertion, then verifies bit-true replay after reset.

The Generic FIFO remains the diagnostic candidate. Payload and write
Gray pointer launch together. The receiver waits for two pointer
synchronizer stages, registered empty, and a data capture edge.
A one-core-period datapath-only bound applies solely from the memory
storage registers to the gearbox payload/metadata capture registers.
The return pointer prevents a slot from being overwritten during read.
Other crossings, including pointer synchronizers, retain their timing
checks.

The existing XPM FIFO is selectable using the frozen product parameter.
Its block-level gearbox test and the Gate 1B FIFO fill, wrap and reset
stress both pass. Both strict SKU regressions reproduce a sticky
Underflow at the second RUN after completed STOP/DRAIN. The trace shows
accepted=35, capture=56, prefill=1 and rem=0 at the first empty observation.
The two-beat product prefill permits progress before the XPM FWFT read
side becomes visible on that restart, while the prior run has already
set the gearbox's sticky stream-start history. Holding the first restart beat valid before RUN reproduces the same observation
for both half-rate SKUs. The full frame still
drains to 112 total captured words. This XPM configuration is ineligible
for a diagnostic image. Compatibility work needs a read-domain startup
qualification that is correct for both FIFO read latencies and preserves
drain, frame boundaries and backpressure. The reference remains bit-true.

The future PS AXI-Lite integration should bridge AXI transactions across
the independent 100 MHz clock at the wrapper boundary, including
reset/flush semantics and one outstanding request. Any direct asynchronous
mailbox integration must prove bundled-data hold across req/ack, bound
delay and skew and review every RUN/status crossing separately. See the
[operation and reproduction guide](../../../fpga/zu15eg/gate1b/README.md).

## Verification

- Gate 1A baseline XSim and Python golden replay passed again for the two
  low-rate SKUs.
- Gate 1B Generic passed 336 exact PA words per profile for EF1 half-rate,
  MASH11 quarter-rate, and MASH11 half-rate. Each includes backpressure,
  COMMIT, RUN/STOP/DRAIN, restart, intentional underflow and recovery.
- Generic and XPM FIFO stress separately passed full and empty, continuous
  transfers and wraparound, FWFT stability under stall, and reset with
  queued writes. The XPM test also observed both busy signals and checked
  their respective handshakes were blocked.
- The frozen VCS baseline and both SKU AXI-Lite configuration regressions
  passed. The EF1 checker rejected
  an intentionally corrupted PA word.

The frozen EF1 directed AXIS XSim baseline passed with its canonical
56-word vectors. See `runs/g1b/directed-baseline.runner.log`.

The standalone `syn/run_ooc_thermo5_axil_control.ps1` run produced a routed
checkpoint, timing and CDC reports. The native Vivado log records route
completion and timing PASS (+0.139 ns setup, +0.027 ns hold). The PowerShell
runner exited with code 1 after a Vivado `fpga_compiler` feature-load
diagnostic. The OOC CDC report includes critical findings for the
independent-clock legacy wrapper.

## Implementation

EF1 half-rate completed standard project synthesis and route. Its setup WNS
improved by 1.494 ns from Gate 1A. The limiting path is now the normally
timed source-domain prefill Gray state to its first core synchronizer stage.
The same-clock core WNS is +0.727 ns. The scoped held-payload bound
covers 6,304 FIFO storage registers and 564 receiving cells at 9.143 ns.
The common epoch to source reset synchronizer has +0.497 ns recovery and
+0.271 ns removal slack. The CDC report has no critical findings, and
its four CDC-15 warnings remain within the generated debug hub.

| Profile | AXIS/core (MHz) | WNS/TNS (ns) | WHS/THS (ns) | DRC errors | Unconstrained | CDC critical |
| --- | --- | --- | --- | ---: | ---: | ---: |
| EF1 half-rate | 62.5/109.375 | +0.301/0.000 | +0.010/0.000 | 0 | 0 | 0 |
| MASH11 quarter-rate | 31.25/54.6875 | +2.428/0.000 | +0.011/0.000 | 0 | 0 | 0 |
| MASH11 half-rate | 62.5/109.375 | +0.262/0.000 | +0.011/0.000 | 0 | 0 | 0 |

MASH11 quarter-rate improved by 3.700 ns (-1.272 to +2.428 ns).

| Profile | Worst routed setup path | Data delay | LUTs / registers / BRAM tiles / DSPs |
| --- | --- | --- | --- |
| EF1 half-rate | `replay/dut/prefill_gray_s_q_reg[1]/C` to `replay/dut/prefill_gray_c1_reg[1]/D` | 2.221ns  (logic 0.081ns (3.647%)  route 2.140ns (96.353%)) | 51962 / 64759 / 20.5 / 668 |
| MASH11 quarter-rate | `replay/dut/u_cdc/g_generic_fifo.u_async_fifo/rd_gray_q_reg[2]/C` to `replay/dut/u_cdc/g_generic_fifo.u_async_fifo/rd_gray_wr_sync1_q_reg[2]/D` | 1.685ns  (logic 0.080ns (4.748%)  route 1.605ns (95.252%)) | 37578 / 54362 / 20.5 / 668 |
| MASH11 half-rate | `replay/dut/u_cdc/g_generic_fifo.u_async_fifo/wr_gray_q_reg[3]/C` to `replay/dut/u_cdc/g_generic_fifo.u_async_fifo/wr_gray_rd_sync1_q_reg[3]/D` | 1.769ns  (logic 0.079ns (4.466%)  route 1.690ns (95.534%)) | 37576 / 54362 / 20.5 / 668 |

Vivado generated matching bitstreams and debug probes for all three qualified profiles. On Windows some Vivado processes stalled during teardown after Bitgen. The output pair was verified before stopping each stalled process. The [evidence manifest](evidence.json) records each report, checkpoint, image and probe hash.

The MASH11 half-rate same-clock core WNS is +0.733 ns. The limiting core path in both MASH11 profiles spans the second centered-cubic interpolator to its downstream FIFO. The worst core path data delay drops from 10.188 ns at quarter-rate (4.942 ns logic, 5.246 ns routing) to 8.013 ns at half-rate (4.771 ns logic, 3.242 ns routing). The worst endpoints are in different lanes of that path family.

The generated JTAG-AXI IP bus-skew checks passed with minimum margins of
+8.599 ns for EF1 half-rate, +17.716 ns for MASH11 quarter-rate and
+8.634 ns for MASH11 half-rate.

## Gate 1C preparation

Both full-rate profiles completed new Vivado synthesis from the canonical SKU filelists at 125/218.75 MHz. The report step reopened both original synthesis checkpoints and reloaded the same synthesis XDC. The delays are pre-route estimates. The archive also contains hierarchy utilization, clock and fanout reports. Gate 1A remains the routed full-rate reference.

| SKU | Worst same-core-clock synthesized path | Setup slack | Estimated data delay |
| --- | --- | ---: | --- |
| EF1 | `replay/dut/u_frontend/g_interp2_centered.u_interp_2/q0_i_reg[2][15]/C` to `replay/dut/u_frontend/u_interp2_to_tid_fifo/data_i_mem_reg[0][112]/D` | -2.121ns | 6.461ns  (logic 4.672ns (72.311%)  route 1.789ns (27.689%)) |
| MASH11 | `replay/dut/u_frontend/g_interp2_centered.u_interp_2/q0_i_reg[2][15]/C` to `replay/dut/u_frontend/u_interp2_to_tid_fifo/data_i_mem_reg[0][112]/D` | -2.121ns | 6.461ns  (logic 4.672ns (72.311%)  route 1.789ns (27.689%)) |

The stage-2 path has 23 mapped logic levels in the worst path, including DSP48E2 sub-arcs and six CARRY8s. Its 4.672 ns logic estimate alone exceeds the 4.571 ns core period. Fanout reports flag the stage-2 pointer and FIFO enable at 1,024 loads each. MASH11 also has high-fanout pipeline validity (`core_in_valid` at 8,143 loads and `s1_to_s2_valid` at 7,341). Check physical replication and local placement for these nets, then measure the datapath with an elastic arithmetic split.

Gate 1A showed that both centered-cubic stages can dominate the core
critical path. Evaluate DSP register packing and constrain the placement of
the interpolators and their downstream FIFOs. The candidate structural
change splits sample selection and the first arithmetic into
stage 1, adds an elastic boundary, then performs remaining arithmetic,
the original rounding and saturation in stage 2. Preserve a vector per
core cycle, contiguous sample ordering, fixed-point widths and operation
order, reset/flush, and alignment of start, end, tail and valid. Evaluate
added latency and data/control equivalence before considering any change
to frozen product RTL.
