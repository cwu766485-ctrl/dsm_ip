# V1.11 Gate 3 pre-board deployment release

## Offline readiness

The deployment preparation based on Gate 2 revision `8cd311de` is ready.
The V1.10 ASIC baseline `2c81f4b`, Gate 1B and Gate 2 integration RTL,
constraints, bitstreams, debug probes, XSAs and original A53 ELFs are
preserved. Both original SKU packages retain the Gate 2 offline PASS.
No physical JTAG command, programming operation, UART connection, DDR
training test or board benchmark was performed for this preparation.
All physical testpoints in the [Gate 3A–3D VPlan](../../../fpga/zu15eg/gate3/VPLAN.md)
are BLOCKED / NOT_RUN.

## Identity and board audit

Both signed Gate 2 BITs match the bitstreams embedded in their final XSAs.
The original LTX, ELF and XSA hashes match the Gate 2 manifest, and the
original firmware manifests match the protected source hashes. The XSA
identifies Vivado 2026.1 and `xczu15eg-ffvb1156-2-i`. Its internal sysdef
mode metadata is Post-Synthesis; the embedded bitstream identity and Gate 2
post-route reports provide the routed release evidence.

The local schematic sheets 1, 3, 4, 5, 25 and 26 were checked against the
vendor memory test, both release XSAs and their placed I/O/clock reports.
The drawing uses a legacy XCZU9EG FFVB1156 symbol, so the installed part
marking and live JTAG ID must be checked after repair. The AL6 positive and
AL5 negative LVDS pins are fixed in bank 64, with a 5 ns reference period.
The 875 MHz MMCM uses its 14 and 8 output dividers for the 62.5 MHz AXIS and
109.375 MHz Core clocks. The PS PL0 clock is independently configured at
100 MHz. PS DDR4 is configured as a 64-bit DDR4-2400P bus with 16-bit devices;
the XSA's configured memory frequency field is 1199.988037 MHz. UART0 is
MIO38/39 at 115200 baud and both new BSPs select stdout at 0xff000000.
The reset supervisor requires PS reset release and MMCM lock and supports
a software-controlled common epoch. These are configuration facts, with
actual DDR training and reference frequency still to be established.

## Deployment software and offline checks

The [bring-up manual](../../../fpga/zu15eg/gate3/BRINGUP.md) describes a
hash-verified default dry run, an explicit read-only target probe, and the
volatile JTAG-boot PL/PS/ELF sequence. The script checks the physical-part
confirmation, uniquely selects PSU/A53 and the XCZU15EG scan device, checks
DDR scratch read/write/restore and both PL register IDs, and records a
session as RUN_ISSUED when XSDB resumes the core. It never declares a board
PASS. UART capture uses the Windows serial API. The independent parser
requires full per-case counters, exact expected captured PA words, fault
and recovery evidence and valid timer records. It treats a synthetic
transcript as OFFLINE_FIXTURE and a matching physical session as a candidate
requiring review. The ILA parser reports configured-clock transfer rates
over contiguous sample windows.

Both additional Gate 3 board-test ELFs compiled and linked using Vitis
2026.1 from the matching final Gate 2 XSAs. They carry the same register
contract and keep the original driver-example ELF intact. The new tests
use full 32-beat short packets, eight independent deterministic random
seeds, runtime COMMIT, deliberate MM2S fault and starvation recovery, and
an eight-packet 4096-beat-per-packet timer measurement. Both new firmware
manifests bind their source hashes and the relevant Gate 2 ELF/XSA identities.
The test ELF has not executed on an A53 target.

| Offline verification | EF1 | MASH11 |
| --- | --- | --- |
| Image and source hash binding | PASS | PASS |
| Gate 3 A53 probe ELF link | PASS | PASS |
| Frozen Gate 2 RTL replay with STOP while PA stalled and underflow/reset | 280 exact PA words, PASS | 280 exact PA words, PASS |
| JTAG Tcl mock sequence, zero/multiple target and DDR mismatch rejection | PASS | PASS |
| Synthetic UART oracle and negative check | 14 cases / 928 words, PASS | 14 cases / 928 words, PASS |
| ILA CSV fixture, invalid sample gap and corrupted COMMIT window | 96 exact golden words, PASS | 96 exact golden words, PASS |

The XSDB 2026.1 interpreter was invoked for its version only. The PowerShell
UART script parsed successfully and the SerialPort object was constructed
without opening a port. The offline BFM checks used temporary testbench
copies and the frozen RTL/Gate 2 wrapper; they verified the changed stall
and STOP ordering and deliberate underflow recovery. The complete Gate 3
firmware, UART captures and timing results still require real hardware.

Both golden files contain a 96-word ILA window spanning output word 3584,
the second-frame boundary in the runtime COMMIT case. Each suggested
256-bit trigger word at that boundary occurs once in its modeled packet.
The ILA parser checks the full window against consecutive PA transfers and
supports both packed and separate probe columns from the signed LTX.

## Frozen deployment package

The local `runs/g3/ZU15EG_Gate3_deployment_v1.0.zip` contains 30 hash-indexed files,
including both original signed releases, two additional diagnostic ELFs,
their XSA-derived PS init Tcl scripts, Golden expectations, deployment and
UART/ILA analysis scripts, the acceptance matrix and bring-up manual. Its
CRC and every indexed file SHA-256 were checked after sealing. The archive's
external checksum is in `ZU15EG_Gate3_deployment_v1.0.sha256`; the full identity
and check record is in [evidence.json](evidence.json). The zip and the
restricted/vendor-derived artifacts stay local, while source and evidence
are tracked in the V1.11 branch.

The throughput budget remains 1.6 GB/s theoretical HP0, 4.0 GB/s AXIS
transport and 3.5 GB/s DSM I/Q payload, and 3.5 GB/s PA aggregate digital
output. The staging buffer permits half-rate bursts. The A53 timer reports
fill, release/RUN/drain and finite eight-packet end-to-end rates, with CPU
polling/cache overhead included in the relevant intervals. A real captured
clock, transfer counts and measured timer ticks are necessary before
reporting physical performance. Continuous gap-free DDR streaming and
physical GT/RF testing remain open.
