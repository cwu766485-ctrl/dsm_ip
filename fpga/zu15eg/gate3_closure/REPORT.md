# DSM V1.11 XCZU15EG physical closure

The December 30, 2026 validation covers the half-rate ZU15EG SoC with
62.5 MHz AXIS and 109.375 MHz Core clock settings on EF1 and Pipelined
MASH11. The ASIC release `2c81f4b`, Gate 2 baseline `8cd311de`, and Gate 3
ready baseline `ea07b489` are preserved. The closure uses the existing
Generic FIFO and the same product datapath and fixed-point oracle.

## Faults and corrections

The original EF1 B03 reference ELF timed out on the second DPD COMMIT.
Per-step UART output used part of the 512-beat interval before the next
frame start. The closure reference ELF runs the frozen driver with timed
section logging disabled and prints both packet summaries after drain.
Each SKU passed with 1024 accepted I/Q beats and 1792 PA words per packet,
two packets and a clean final fault status.

The original images failed D01 when the DMA read at `0x90000000` stalled
without status or interrupt. The candidate assigns an explicit AXI4
decode-error responder to `0x80000000` through `0xffffffff` on the
MM2S bus and retains the existing DDR segment. The board observes
`DMASR=0x00005041` and Board Fault `0x00000018` for the invalid address.
Standalone AXI simulation covers bursts up to 256 beats, backpressure,
and reset during a response. Both corrected PS VIP tests passed 168 PA
words of Golden comparison. The original downstream stall remains
unlocalized within the frozen address path.

## Post-route qualification

Vivado 2026.1 independently qualified each candidate routed checkpoint.
TNS and THS are zero. Both checks report zero DRC errors, zero unsafe or
unreviewed critical CDC entries and zero unconstrained endpoints.

| SKU | Gate 2 WNS / WHS (ns) | Closure WNS / WHS (ns) |
| --- | ---: | ---: |
| EF1 | +0.341 / +0.010 | +0.304 / +0.011 |
| Pipelined MASH11 | +0.354 / +0.010 | +0.309 / +0.010 |

The MASH11 incremental placement ceased producing new milestones. The
attempt and optimized checkpoint were preserved. The successful retry
retained the optimized logical netlist and placed and routed it without
incremental physical reuse.

## Candidate hardware results

The lab XCZU15EG ran both candidate images via PS JTAG boot, with UART0
at 115200 baud. In addition to the corrected reference, each image
passed the 14-case Gate 3 UART suite. The suite includes deterministic
random data, output backpressure through STOP, runtime DPD COMMIT, DMA
decode-error recovery, and underflow recovery. The independent Python
oracle matched all 928 captured PA words per SKU. D01 and streaming
reset each replayed 56 exact PA words after recovery. The streaming
reset was issued after 34 accepted input beats on EF1 and 42 on MASH11.
Both advanced the reset epoch from 16 to 17.

| Board result | EF1 | Pipelined MASH11 |
| --- | ---: | ---: |
| Clean 4096-beat packets in 60 seconds | 239,092 | 239,082 |
| DDR-to-staging transport fill (MB/s) | 1579.33 | 1579.69 |
| Staged I/Q burst (MB/s) | 3414.25 | 3414.63 |
| Eight-packet end-to-end I/Q (MB/s) | 908.35 | 908.42 |
| 60-second average I/Q payload (MB/s) | 914.03 | 913.99 |

The 60-second loop checks the beat and PA totals and unexpected faults
for every packet. The first 128 PA words have an additional bit-true
comparison. The DMA and benchmark rates use the A53 timer. The configured
half-rate payload peak is 3500 MB/s for I/Q and 3500 MB/s for the four
combined PA planes.

Both core ILAs captured 1024 samples around the second-frame runtime
COMMIT. Each capture contains 1023 PA transfers, one trigger at position
128, and an exact 96-word second-frame Golden window. MMCM LOCKED and
Core reset release stayed high in all captured samples.

## Power-cycle scope

The operator power-cycled the board separately for each SKU. Each cold
run used the frozen Gate 2 PL image and the corrected reference ELF.
JTAG identity, PS initialization, DDR scratch read/write/restore,
UART and both packet counts passed after each power cycle. Candidate
images have a separate volatile deployment and in-flight reset test.
Candidate cold power-cycle is NOT_RUN. To cover it, power the board off
and on for each SKU, then use that SKU's closure BIT and ELF for the
first JTAG deployment of that power session. Record startup and a clean
reference transfer. This is a cold-start test of the JTAG deployment
flow. The volatile JTAG flow does not configure boot flash. The
half-rate prototype closure uses the completed board evidence above.
Independent reference-clock measurement and RF/GT validation are NOT_RUN.

See the [closure flow](README.md) for the verification entry points. The
local bundle is `runs/g4-closure/ZU15EG_Gate3_closure_20261230.zip`. It
contains the dual-SKU deployment artifacts, raw UART, JTAG, ILA and routing
reports. Its SHA-256 is
`94ca8fdb9d278995a1bb33667f975c51d36490d285795ce209c64fc712cd3af4`.
Archive CRC and all 81 indexed file hashes passed. A fresh extraction
passed six offline plans, the per-SKU XSA/BIT and PS-init matches, and
both archived diagnostic replays and negative PA bit-flip checks. The
original Gate 3 deployment ZIP remains preserved separately.
