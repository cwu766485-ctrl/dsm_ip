# XCZU15EG Gate 2 half-rate SoC

Both SKUs use the frozen product filelists, Gate 1B Generic FIFO and the
200 MHz board reference. The local 875 MHz MMCM produces 62.5 MHz AXIS and
109.375 MHz Core. The PS uses the board memory-test preset, including PS DDR4
and roughly 100 MHz PL0. The PS HPM0 control port uses 32-bit transactions.
SmartConnect maps the PS master onto the DSM, Board
Status and DMA. Two AXI4-Lite Clock Converters transfer the DSM and Board Status
transactions to Core. DMA MM2S reads low PS DDR through HP0 and transfers
64-byte beats through an independent AXIS Clock Converter.

## Board Status and DMA contract

All MMIO accesses are 32 bits. The frozen DSM registers are at 0xA0000000,
Board Status is at 0xA0010000, and AXI DMA is at 0xA0020000. Only low PS DDR
is assigned in the DMA master map.

| Board offset | Software interface |
| --- | --- |
| 0x00 | Integration ID 0x47415432 |
| 0x04 | Fault bits 0 DSM underflow, 1 DSM protocol, 3 malformed DMA packet, 4 DMA error interrupt |
| 0x08 | Software reset epoch, increments once for each reset request |
| 0x0c | Total DMA input beats accepted by DSM, synchronized Gray counter |
| 0x10 | Total four-plane PA transfers |
| 0x14 | Bits 0 ready, 1 staged descriptor, 2 malformed descriptor, 3 MASH11 SKU, 4 transmitter active, 5 capture full with subsequent transfers |
| 0x18 | Bits 0 release/ROM play, 1 select ROM, 2 repeat ROM, 3 stall PA |
| 0x1c | Write bit 0 to start a common datapath reset |
| 0x20, 0x24 | Number of captured four-plane words, capture read index |
| 0x40–0x5c | Eight little-endian 32-bit slices of the selected captured word, PA0 first |

Each full 64-byte DMA beat carries 14 signed 16-bit I samples at bytes 0–27,
then 14 Q samples at bytes 28–55, with increasing lane number from the low
address. Bytes 56–57 are the Q2.14 gain, byte 58 bit 0 is Frame Start, and the
remaining bits are zero. TKEEP is all ones, and the DMA descriptor's TLAST is
the packet boundary. Frame Start and descriptor length must align to groups of
four beats so each boundary is on an eight-sample Core vector. One descriptor
occupies up to 4,096 beats. Any malformed beat discards the descriptor and
requires recovery. Check staged status before setting release and writing
DSM RUN. Deassert release before scheduling the next descriptor and change
ROM mode while idle with an empty DMA stage.

A software reset starts a common datapath epoch and deasserts it locally in
each data domain. The Board Status AXI interface can complete its reset
write. Serialize the reset request against DSM accesses and reset MM2S
first to abort its transaction. The status epoch is local to a PS/clock-lock
session. Outstanding PS transactions across clock loss need board validation.

## Repeat the offline runs

Run from the repository root using a fresh output directory for each action.
The local design_1.bd comes from the vendor 1.mem_test example. The script
extracts the settings at runtime and stores them below the output directory.

```powershell
$run = './fpga/zu15eg/gate2/run.ps1'
& $run -Sku ef1    -Action sim    -Output runs/g2/ef1-bfm
& $run -Sku mash11 -Action sim    -Output runs/g2/mash11-bfm
& $run -Sku ef1    -Action socsim -Output runs/g2/ef1-vip -BoardDesign $vendorBd
& $run -Sku mash11 -Action socsim -Output runs/g2/mash11-vip -BoardDesign $vendorBd
& $run -Sku ef1    -Action build -Output runs/g2/ef1 -BoardDesign $vendorBd
& $run -Sku mash11 -Action build -Output runs/g2/mash11 -BoardDesign $vendorBd
& ./fpga/zu15eg/gate2/run_xsim_dpi.ps1 -Sku ef1 -Output runs/g2/ef1-dpi
& ./fpga/zu15eg/gate2/run_xsim_dpi.ps1 -Sku mash11 -Output runs/g2/mash11-dpi
```

Run the two implementation jobs in sequence. The preimplementation XSA
supports BSP compilation. The `image.ps1` runner checks the route and
matching BFM and PS VIP results. Run its `bit` phase before its `xsa` phase. Set
`GATE2_XSA` to the selected XSA and `GATE2_VITIS_OUT` to a fresh workspace, then
run `vitis -s fpga/zu15eg/gate2/fw/build.py`. The script builds Cortex-A53
standalone firmware with the reference driver and `tx_basic`.
[AMD Vitis Platform API](https://docs.amd.com/r/2026.1-English/ug1400-vitis-embedded/Platform)
[AMD Vitis Application API](https://docs.amd.com/r/2026.1-English/ug1400-vitis-embedded/Application)

For the independent PL DDR4 example, generate board_preset.tcl into a fresh
directory using `board_preset.py`, then source `mig.tcl` with the directory as its
only Tcl argument. The future ring buffer attaches to the MIG AXI user port.
Keep its storage and data mover ownership independent of the PS DDR MM2S
diagnostic until ring-pointer and cache-coherency verification is added.

## Board bring-up after JTAG recovery

1. Confirm the XCZU15EG and the 200 MHz board clock, then load the SKU-matched
   qualified image and ILA probe file over JTAG.
2. Initialize PS clocks and DDR from the matching XSA before downloading the
   Cortex-A53 ELF. Check Board Status and the DSM ID before programming DMA.
3. Check clean DMA and DSM status, software-reset epoch increment, and low DDR
   buffer placement. Flush the transmit cache range before the length write.
4. Wait for staged status, enable release and request RUN. Poll commit and
   drain, check input/output counters and compare the captured PA words.
5. Collect UART output, ILA traces, status and DMA responses as board evidence.
   Reinitialize DMA and DSM together after a fault.

For a qualified package, use Vitis XSDB to connect and list targets, select
the discovered PL and PSU targets, and initialize with the `psu_init.tcl`
extracted from the matching XSA. Both release XSAs include this script with `psu_init`,
`psu_post_config`, `psu_ps_pl_isolation_removal` and `psu_ps_pl_reset_config`.
Follow the MPSoC initialization sequence and use the actual target IDs shown
by `targets`; the IDs depend on the JTAG session. Download `gate2_tx.elf` to
`Cortex-A53 #0` after PS/DDR initialization and PL programming. See the
[XSDB target setup guide](https://docs.amd.com/r/en-US/ug1209-embedded-design-tutorial/Setting-Up-the-Target)
and [MPSoC debugging guide](https://docs.amd.com/r/en-US/ug1725-xsdb-reference-guide/Debugging-Applications-on-Zynq-UltraScale-MPSoC).

With the A53 halted after the diagnostic packet and the PL clocks running,
read status using individual 32-bit memory accesses:

```tcl
mrd 0xa0010000
mrd 0xa0010004
mrd 0xa0010008
mrd 0xa001000c
mrd 0xa0010010
mrd 0xa0010014
mrd 0xa0020004
```

The firmware expects 1,024 input beats and 1,792 PA words for each packet.
The capture stores the first 128 words after common reset and indicates
overflow when more words arrive. For each captured index, write it to
0xa0010024, then read 0xa0010040 through 0xa001005c in 4-byte steps. Combine
the eight 32-bit values in little-endian order to form the 256-bit word
used by `compare.py`. The short 32-beat PS VIP descriptor produces 56 PA
words, fitting in the capture buffer. For an exact board replay, use the
same `stimulus.mem`, descriptor metadata, configuration and COMMIT order as
the PS VIP fixture; compare the corresponding capture to its golden file.

Board access is currently BLOCKED. Board programming, DDR training, A53
execution and physical ILA capture are all NOT_RUN.
