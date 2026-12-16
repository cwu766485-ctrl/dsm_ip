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

## Implementation

EF1 half-rate completed standard project synthesis and route. Its setup WNS
improved by 1.494 ns from Gate 1A. The limiting path is now the normally
timed source-domain prefill Gray state to its first core synchronizer stage.
The same-clock core WNS is +0.727 ns. The scoped held-payload bound
covers 6,304 FIFO storage registers and 564 receiving cells at 9.143 ns.
The common epoch to source reset synchronizer has +0.497 ns recovery and
+0.271 ns removal slack. The CDC report has no critical findings, and
its four CDC-15 warnings remain within the generated debug hub.

| Profile | Setup WNS / TNS (ns) | Hold WHS / THS (ns) | DRC errors | Unconstrained internal | CDC critical |
| --- | --- | --- | ---: | ---: | ---: |
| EF1 half-rate | +0.301 / 0.000 | +0.010 / 0.000 | 0 | 0 | 0 |

Vivado generated the EF1 half-rate .bit and matching .ltx. The image and
probe hashes are in the manifest. The EF1 Vivado process stalled in teardown
after its successful Bitgen message. The bitstream header and matching
probe file were verified before stopping that process. The MASH11 profiles and both full-rate
source syntheses remain pending in the
serial Vivado queue. See the [evidence manifest](evidence.json).

## Gate 1C preparation

Gate 1A showed that both centered-cubic stages can dominate the core
critical path. Recheck the clean full-rate synthesis for logic delay,
DSP packing and high fanout before placing the datapath. Try localized
interpolator/FIFO placement and DSP register packing first. The candidate
structural change splits sample selection and the first arithmetic into
stage 1, adds an elastic boundary, then performs remaining arithmetic,
the original rounding and saturation in stage 2. Preserve a vector per
core cycle, contiguous sample ordering, fixed-point widths and operation
order, reset/flush, and alignment of start, end, tail and valid. Evaluate
added latency and data/control equivalence before considering any change
to frozen product RTL.
