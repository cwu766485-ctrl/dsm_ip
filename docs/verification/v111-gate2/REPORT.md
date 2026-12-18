# V1.11 Gate 2 offline SoC integration

## Scope

Gate 2 starts from 8e53119a and uses the product release 2c81f4b. Gate 1B
diagnostic artifacts, source and evidence remain available for rollback.
All 114 indexed Gate 1B artifact hashes matched their manifest.
The selected SKUs are EF1 and Pipelined MASH11 with the Generic FIFO, AXIS
62.5 MHz and Core 109.375 MHz. The integration and reproduction procedures
are in [Gate 2 README](../../../fpga/zu15eg/gate2/README.md), and verification
requirements are indexed in the [SoC VPlan](../../../fpga/zu15eg/gate2/VPLAN.md).

## System architecture and bandwidth budget

The local memory-test example supplies PS DDR4 configuration and the PL
DDR4 controller configuration. Gate 2 adds HPM0, a 32-bit control path with
two AXI-Lite transaction clock converters, SmartConnect, HP0 and an MM2S
simple-mode DMA with 512-bit memory and stream interfaces. The PS data and
control fabric uses PL0 at approximately 100 MHz. A dedicated AXIS clock
converter connects the DMA to the 62.5 MHz DSM input domain. The Gate 1B
MMCM maintains the 7:4 AXIS-to-Core ratio.

| Interface | Configured width/rate | Theoretical peak |
| --- | --- | ---: |
| PS DDR4 controller | 64-bit, board DDR4-2400P preset | 19.2 GB/s at 2400 MT/s |
| HP0 PS port | 128-bit / 100 MHz | 1.6 GB/s |
| DMA transport into DSM | 512-bit / 62.5 MHz | 4.0 GB/s |
| DSM I/Q payload | 448-bit / 62.5 MHz | 3.5 GB/s |
| Four PA planes | 4 × 64-bit / 109.375 MHz | 3.5 GB/s |
| Separate PL DDR4 | 32-bit, 750 ps DDR clock period | 10.67 GB/s |

These are arithmetic upper bounds, subject to memory timing, bus turnarounds,
protocol overhead, CPU traffic and the fitted memory. The single HP0 interface
has insufficient peak bandwidth for a continuously fed half-rate DSM.
The staging buffer holds up to 4,096 DMA beats (256 KiB). Its complete-packet
policy lets the staged burst sustain the requested half-rate clock once RUN
starts. A maximal descriptor needs at least 163.84 us to load over HP0 and
65.536 us to transmit, implying at most 1.143 GB/s application transport
throughput when filling and transmitting serially. No bus bandwidth has been
measured on the board. Continuous data movement needs a higher-throughput
multi-port or PL DDR buffer architecture.

The independent PL DDR4 example uses 32-bit memory and a 256-bit AXI user
interface. The generated XSim example reports successful initialization
and 100 writes followed by 100 reads. Its future ring-buffer interface is
the controller's AXI user port. It is a separate IP simulation.

## Verification progress

The dual-SKU Gate 2 AXI BFM regression passed four numeric scenarios and
compared 280 four-plane PA words per SKU. It tested malformed TKEEP, a DMA
fault indication, deliberate Underflow, software reset and asynchronous
PS reset during descriptor execution. The exact frozen Python model
supplies the expected PA words, including runtime DPD COMMIT and frame gain.
Flipping one PA bit in the first captured word was rejected by the Python
checker for both SKUs.
The separate frozen `THERMO5_I2_D1_AXIS_BITTRUE_PASS` directed XSim smoke
passed with the existing 56-word vectors and seed 5.

The frozen V1.9 DPI-C regression ran from a Linux checkout at 2c81f4b and
passed 160 scenarios. The source-equivalent host quality suite passed
39,359 unit checks and 40/40 mutations. Both Gate 2 VCS C-driver runs
passed 224 four-plane words per SKU using the actual wrapper registers.
A fresh VCS license probe reports an unreachable license server. Repeating
the same C-driven test through XSim after the PS reset qualification change
passed 224 four-plane words for each SKU.

PS VIP initially expanded narrow reads on the 128-bit control interface
into accesses to adjacent registers. Switching HPM0 to 32 bits corrected
the transaction width. An EF1 VIP run completed one actual DMA descriptor
from the DDR memory model and compared all 56 PA words through Board Status
MMIO. The simulator subsequently terminated with a kernel exception during
the second descriptor's control polling. The revised PS VIP test uses bounded
polling, an independent ILA-equivalent PA monitor, and MMIO readback at the
first and last capture addresses. It passed for both SKUs with 168 exact
four-plane words per SKU across the first descriptor, restart and reset recovery.
The actual DMA reported status 0x00005021 after an invalid HP0 address.
Board Status reported fault bits 0x00000018. DMA and common datapath reset
cleared the faults before successful recovery.

The configured A53 firmware for each SKU has been linked using Vitis 2026.1.
The preimplementation XSA builds validated the BSP and HAL early. The
release ELF headers identify little-endian 64-bit AArch64 executables, and
the release firmware manifests match their distinct final XSA and source
hashes.

## Implementation and routed signoff

The first EF1 SoC run completed source synthesis. The implementation hook
stopped when the Gray-counter cell pattern also matched combinational
helper cells. A netlist query proved the 32 source and 32 destination
registers. The first fixed binding produced 32 path-segmentation warnings
when the max-delay startpoint used the Q pins. The corrected constraint
selects sequential instances and preserves clock-to-Q and setup arcs.
It bounds the paths with a one-Core-period max delay and bus-skew requirement.
This finite bound
covers the registered Gray count; the pointer synchronizer protocol allows
skipped values while preventing incoherent count snapshots. The product
FIFO held-payload constraint is reused from Gate 1B.

The first routing attempt also identified the independent PS clock to DMA
IRQ synchronizer as a tight setup/hold path. Firmware enables only the DMA
error interrupt, which is held until cleared. A one-Core-period datapath
bound applies from the PS clock to the single first-stage IRQ receiver.
The second synchronizer stage and sticky fault register retain normal
core timing. No clock-wide timing exception is applied.
[AMD AXI DMA MM2S status register](https://docs.amd.com/r/en-US/axi_dma/MM2S_DMASR-MM2S-DMA-Status-Register-Offset-04h)

The first EF1 route completed with WNS -2.279 ns and TNS -2.279 ns
at the IRQ receiver. Its post-route WHS was +0.010 ns, with zero
DRC errors and zero unconstrained internal endpoints. The unwaived CDC
report has zero Critical findings, 34 CDC-3 and two CDC-9 informational
findings. All 581 CDC-15 warnings are inside vendor IP boundaries (577 in
the asynchronous ingress clock converter and four in the debug hub). The
PS VIP regression exercised the stream converter and IRQ recovery.
The initial bus-skew report had no numerical result for the segmented Gray
constraint. Image qualification requires a numeric result for 9.143 ns.
The first route is ineligible for image generation until the corrected
constraint build passes all checks.

The corrected MASH11 routed implementation passed `qualify.py`. Setup WNS
is +0.354 ns, hold WHS is +0.010 ns, pulse-width slack is +0.750 ns, and all
three total negative slacks and failing endpoint counts are zero. The design
is fully routed with zero DRC Errors, zero unwaived CDC Critical and zero
unconstrained endpoints. The Gray-counter bus-skew requirement is 9.143 ns,
actual skew is 0.709 ns and slack is +8.434 ns. The previous PS clock
relationship and segmentation methodology critical warnings are absent.
The 32 remaining TIMING-11 warnings identify the inherited Generic FIFO
held-payload paths to end/protocol flags; that scoped exception and its
protocol proof are recorded in Gate 1B. The MASH11 worst setup path is a
read-pointer Gray synchronizer crossing from Core to AXIS. Utilization is
39,919 LUTs, 58,216 registers, 78 BRAM tiles and 668 DSPs.

The first EF1 reports and implementation directory are archived locally.
The corrected EF1 implementation reused its completed source synthesis and
passed full route qualification. The prior IRQ-related WNS improved by
2.620 ns. The worst new setup path is the Core-domain `system_n` release
to the source reset synchronizer CLR recovery check, with positive slack.
Both SKUs have zero failing setup, hold, and pulse-width endpoints, and
fully routed nets. Both report the same 581 vendor-internal CDC-15 warnings,
with no unwaived CDC Critical findings.

| Metric | EF1 Half-rate | MASH11 Half-rate |
| --- | ---: | ---: |
| WNS (ns) | +0.341 | +0.354 |
| WHS (ns) | +0.010 | +0.010 |
| TNS / THS / TPWS (ns) | 0 / 0 / 0 | 0 / 0 / 0 |
| Pulse-width slack (ns) | +0.750 | +0.750 |
| Gray bus-skew actual (ns) | 0.621 | 0.709 |
| Minimum bus-skew slack (ns) | +8.522 | +8.434 |
| DRC Errors / CDC Critical / unconstrained endpoints | 0 / 0 / 0 | 0 / 0 / 0 |
| CLB LUTs | 54,227 | 39,919 |
| CLB registers | 68,605 | 58,216 |
| BRAM tiles | 78 | 78 |
| DSPs | 668 | 668 |

## Release artifacts

The Gate 2 offline SoC acceptance result is **PASS** for the two half-rate
SKUs. The legacy frozen AXI-Lite OOC smoke is a separate baseline check. Its
original Gate 1B result was PASS at 218.75 MHz Core with the legacy XPM
configuration (+0.139 ns WNS, +0.027 ns WHS). The new rerun completed with PASS (WNS 0.139 ns, WHS 0.027 ns).
Gate 2's release images use the qualified Generic FIFO.

The two complete SoC images passed the route gate and generated the matching
BIT, LTX and XSA. Each XSA contains a byte-identical copy of its BIT, has
valid archive CRCs, and supplies the BSP used by the SKU's final A53 ELF.
The BIT files differ by SKU. Both debug-probe files are byte-identical,
consistent with the shared debug interfaces.

| Artifact | EF1 bytes | MASH11 bytes |
| --- | ---: | ---: |
| gate2.bit | 28,700,962 | 28,700,962 |
| gate2.ltx | 52,547 | 52,547 |
| gate2.xsa | 3,154,383 | 2,590,583 |
| gate2_tx.elf | 397,904 | 398,016 |

Both Vivado bitstream logs report `Bitgen Completed Successfully` and zero
DRC Errors during bit generation. The Windows Vivado process stalled after
writing each image. The completed bitstream was checked for the sync word,
stable length and successful bitgen before the owned process was stopped;
the separate export phase then reopened the signed routed checkpoint and
generated the XSA. The final XSA and ELF identities are verified by the
evidence manifest. No board programming is implied by these tool results.
See [evidence.json](evidence.json) for file identities and test outcomes.

The local handoff archive is `runs/g2/gate2_handoff.zip` and includes the
SKU-matched release files, routed checkpoints, reports, the initial EF1
failure reports, the verification summary and this report. Generated board
artifacts and vendor collateral stay local. The physical JTAG target count
remains zero and all board-level tests are BLOCKED / NOT_RUN.

Gate 1C full-rate interpolation work remains a separate execution stream
based on the Gate 1B synthesis path analysis. The half-rate system builds
use the frozen arithmetic and pipeline latency.

## Remaining verification

The PS/PL reset manager and firmware use a software-controlled common
datapath epoch. PS reset and clock loss start another supervisor session.
Reset with an outstanding external PS transaction and A53 exception handling
remain board-level checks. The HAL uses volatile 32-bit MMIO and reads the
DMA's hardware status and Board Status fault bits. CPU data-abort handling
for an inaccessible MMIO slave and sustained CPU scheduling are open.
