# Thermo5 Datapath and Ingress Buffering

## Current modulation default

The main thermo5 path now defaults to centered-cubic x2 interpolation and the
fixed-point second-order EF2 TIDSM with `STEP=5120`. Each interpolation stage
uses `[-1, 9, 9, -1]/16` at the half-sample phase; stage 1 provides a tagged
synthetic lookahead vector to flush frame tails while preserving one output
word per input word. The causal polyphase interpolator remains selectable
with `INTERP_CENTERED_CUBIC=0`. EF2 preserves sample chronology but is
implemented as a 32-sample combinational chain. Its generic-FIFO, AXI-Lite,
long-frame, clamp/recovery, and behavioral serializer VCS checks pass; FPGA
timing and resource use have not been measured. See
`docs/verification/thermo5-ef2-stability.md` for the proof scope and
qualification limits.

## Ingress, asynchronous FIFO, and gearbox

The source AXI-Stream interface carries 14 complex I/Q samples per accepted
beat at 125 MHz. The core interface consumes 8 complex samples per accepted
word at 218.75 MHz. Their nominal payload rates match:

```text
14 samples/beat × 125 MHz = 8 samples/word × 218.75 MHz
                           = 1.75 Gcomplex samples/s
```

`dsm_axis14_to_core8_cdc.sv` contains both clock domains. The selected
asynchronous FIFO stores a complete source beat and its frame-start/gain
metadata; FIFO pointer/control logic crosses domains. The generic implementation
is the project's RTL (`dsm_async_fifo.sv`). The thermo5 FPGA top defaults to
the AMD `xpm_fifo_async` implementation through `dsm_xpm_async_fifo.sv`.
Simulation and implementation can select either, but ZU15EG FPGA synthesis
uses XPM by default.

The gearbox is **not** another clock-domain crossing. Its residual-sample
buffer, output register, and 14-to-8 repacking state all run on `core_clk`.
It reads FIFO entries as needed, emits eight consecutive samples, and retains
the leftover samples for the next output word. The residual lane count cycles
through `0, 6, 12, 4, 10, 2, 8`; after seven core words the sequence returns to
zero. Thus four 14-lane source beats (56 samples) become seven 8-lane core
words, without changing sample order or numerical values.

## Current FIFO sizing

The current default is `FIFO_ADDR_W=4`, which gives 16 complete source-beat
entries. The product W=16 configuration stores
`2 × 14 × 16 + 1 frame-start bit + 1 TLAST bit + 16 gain bits = 466 bits`
per entry. The array holds 7,456 bits (932 bytes), excluding pointers and
control logic.

Both sides have equal nominal sample throughput. The FIFO absorbs temporary
imbalances between accepted writes and reads. At 125 MHz, 16 entries hold
128 ns of input beats from empty while the FIFO stops reading. The physical
free space is `16 - current_occupancy` beats. The source can see backpressure
before that space is exhausted when the registered full flag still uses an
older synchronized read pointer. The source holds its beat stable while
`TREADY` is low.

The product ASIC AXI-Lite path has a two-beat startup threshold. The optional
standalone low-power controller defaults to four beats (one 56-sample
superframe). Accepting a full 32-beat frame while the FIFO makes no reads
requires at least 32 free entries at the start of the frame.

### Depth comparison

The 2026-12-14 study elaborated the same Generic FIFO and 14:8 gearbox RTL
from `ac5bc79` with address widths 3, 4 and 5. Icarus Verilog 12.0 checked
I/Q ordering, frame start, TLAST and gain while sending four 32-beat
frames per run. The sweep uses the exact nominal 4:7 source/core period
ratio, 32 relative clock phases, and a testbench model of the synchronized
prefill threshold.

| Depth (source beats) | FIFO storage bits | Gearbox + FIFO sequential cell area (µm²) |
| ---: | ---: | ---: |
| 8 | 3,728 | 7,518.070 |
| 16 | 7,456 | 13,743.814 |
| 32 | 14,912 | 26,180.406 |

The area column is the sequential subtotal from Yosys 0.71 `dfflibmap`
against the same TSMC 28 nm HPC+ RVT slow-corner Liberty for all depths.
It excludes combinational logic, clock gating and physical implementation.

All depths streamed without backpressure or output bubbles with a
continuous source and two-beat prefill threshold. With matched prefill,
all three depths had the same startup sensitivity to source gaps.
A larger FIFO provides more startup reserve only if the source actually
preloads more beats. For example, the common eight-beat threshold tolerated
six idle source cycles across the tested relative phases without a core
bubble. The product ASIC uses the two-beat threshold.

The downstream-stall sweep covered 0–64 core cycles at all seven gearbox
positions and all 32 sampled clock phases. The table gives the longest
contiguous range from zero in which the source saw no `TREADY` deassertion
on a valid beat, including during recovery.

| Depth | Two-beat prefill | Four-beat prefill |
| ---: | ---: | ---: |
| 8 | 4 core cycles (18.3 ns) | 0 core cycles |
| 16 | 18 core cycles (82.3 ns) | 14 core cycles (64.0 ns) |
| 32 | 46 core cycles (210.3 ns) | 42 core cycles (192.0 ns) |

All 87,360 stall cases transferred every beat and word in order, with
zero underflows and zero output bubbles when the consumer was ready.
The complete matrix has 91,136 cases, including intentional source-gap
cases that find the startup failure boundary. At a two-beat threshold,
a single injected idle source cycle already caused output bubbles at
some sampled phases for every depth.

Keep 16 as the product default. With two-beat prefill, it is the smallest
tested depth with no source backpressure for stalls of 5–18 core cycles
inclusive across the sampled conditions. For stalls up to 4 cycles, 8
entries can suffice. For 19–46 cycles without source backpressure, the
sweep supports 32 entries. If the source can obey `TREADY` and additional
source stalls are acceptable, all three depths preserved data in the
tested downstream-stall cases. The result is at the gearbox boundary
and uses the nominal clock ratio. DMA, full ASIC-top behavior, clock
drift and routed timing require their own evidence.

### Synopsys reproduction and ASIC RTL behavior

Synopsys VCS V-2023.12-SP1 reproduced the full 91,136-case sweep. Its
per-case CSV is byte-identical to the Icarus CSV.

A separate VCS run used the full EF1 and MASH11 ASIC RTL, the product
filelists, QAM vectors, and the existing source and four-plane RF
scoreboard. Seven scenarios at eight core-clock offsets passed for each
SKU and depth (336/336). The corpus covers steady streaming, full-FIFO
backpressure, two pre-RUN offer windows, active reset, configuration and
expected starvation. Every non-starvation scenario checked the 1,232 RF
words of the complete 704-beat stream, with any reset-aborted epoch
accounted for separately. The starvation cases checked the transmitted
prefix and the expected sticky-underflow/mute response.

The source drove one valid beat per ingress cycle in the two pre-RUN
windows. Both SKUs and all eight offsets gave the following results.
The pre-RUN columns stop before the AXI-Lite RUN write. The whole-case
columns also count any stalls during RUN propagation and streaming.

| Depth | Ordinary stream, whole-case stalls | 12 offered, accepted before RUN write | 12-offer whole-case stalls | 24 offered, accepted before RUN write | 24-offer whole-case stalls |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 8 | 6 | 8 | 13 | 8 | 24 |
| 16 | 0 | 12 | 5 | 16 | 16 |
| 32 | 0 | 12 | 0 | 24 | 0 |

### Clock-gated mapping and activity-based power

Design Compiler V-2023.12-SP1 mapped each FIFO/gearbox depth with the
same TSMC 28 nm HPC+ RVT libraries, clock and I/O budgets, and ICG flow.
The mapped block has an experiment-only scan enable for ICG test
control. The comparison stops before a dedicated hold-repair pass.

| Depth | FIFO + gearbox cell area (µm²) | Gated registers / total | Active power (mW) | Idle power (mW) |
| ---: | ---: | ---: | ---: | ---: |
| 8 | 9,693.180 | 4,394 / 4,430 | 1.291 | 0.07126 |
| 16 | 19,092.948 | 8,122 / 8,166 | 1.809 | 0.1163 |
| 32 | 36,540.672 | 15,578 / 15,630 | 2.557 | 0.2004 |

PrimePower V-2023.12-SP2 used gate-level activity at the nominal
`tt0p9v25c` corner with 100% leaf-cell annotation in all six runs.
Each averaging window was 176 core periods. The active runs used the
same continuous sample ramp, and the idle runs held inputs quiescent
with both clocks running. These estimates apply to the mapped block
and those workloads.

VCS matched the RTL output data, metadata, source stalls, output bubbles
and underflow status in 303 selected zero-delay netlist replays. These
include cases at and immediately beyond each depth's zero-backpressure
limit.

PrimeTime V-2023.12-SP2 ran all five corners per depth with early/late
derates of 0.95/1.05. The separate CDC check applies a 4.571 ns
max-delay constraint in each direction and cuts asynchronous hold.

| Depth | Worst setup WNS (ns) | Worst hold WNS (ns) | Worst constrained CDC slack (ns) |
| ---: | ---: | ---: | ---: |
| 8 | +2.479822 | −0.015805 | +4.191400 |
| 16 | +2.479822 | −0.015805 | +4.093194 |
| 32 | +2.479822 | −0.016431 | +4.058550 |

All 15 setup checks and both CDC directions at each corner had positive
slack. The pre-hold-repair experiment also reports fast-corner hold
violations and hot-slow max-transition violations. Those results remain
local to the standalone gearbox mappings. The V1.10 release STA uses
the separately frozen ASIC netlists and constraints.

Depth 16 cuts mapped block area by 47.75% and active power by 29.25%
relative to 32 in this experiment. It avoids the six source stalls
observed with depth 8 in the ordinary full-ASIC stream. At the modeled
two-beat prefill threshold, it remains the smallest tested depth
covering the 5–18 core-cycle zero-backpressure range.

## Main signal-processing path

```text
AXI-Stream 14-lane / 125 MHz
  -> AFIFO + core-clock 14:8 gearbox
  -> frame gain
  -> centered-cubic x2 interpolation (8 -> 16)
  -> Memory-Polynomial DPD (frozen SKU: identity 1-tap)
  -> centered-cubic x2 interpolation (16 -> 32)
  -> four offset TID32/Fs4 branches
  -> four aligned 64-bit digital PA-code planes
  -> raw GT-user continuous-transmit/idle boundary
```

The AXI-Lite wrapper is optional control-plane logic for DPD tap/coefficient
configuration and run control. It is not part of the base frozen SKU's AXI-
Stream datapath.
