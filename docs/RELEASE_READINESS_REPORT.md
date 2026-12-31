# DSM V1.11 pre-board readiness audit

The [release matrix](RELEASE_MATRIX.md) and [board validation report](../fpga/zu15eg/gate3_closure/REPORT.md)
record the current status. EF1 and Pipelined MASH11 half-rate board and
A53 bare-metal validation are complete at `0236fbf1`. Independent cold
power-on with each repaired BIT/ELF pair remains NOT_RUN. The audit below
records the Gate 3 v1.0 pre-board baseline as of December 19, 2026.

## Recorded pre-board decision

**Decision: READY FOR BOARD BRING-UP.** Offline final audit based on
`ea07b489`, 2026-12-19. The original archive and all signed sources remain
frozen. Hardware access was entirely offline during this audit.

| Boundary | Final status |
| --- | --- |
| ASIC RELEASE | FROZEN ? `2c81f4b` pre-layout scope |
| RTL PRODUCT | FROZEN |
| DV RELEASE | FROZEN |
| SOFTWARE RELEASE | FROZEN |
| FPGA HALF-RATE | OFFLINE PASS ? Gate 2 `8cd311de` |
| DEPLOYMENT | READY FOR BOARD BRING-UP |
| BOARD VALIDATION | BLOCKED / NOT_RUN |

## Deployment package audit

The original local release is
`runs/g3/ZU15EG_Gate3_deployment_v1.0.zip` (10,460,134 bytes).
SHA256 is `6e223253bfed8526bb7dce14708ef659c35bf04a578aa729d308c78a817c789b`.
The independent backup is
`D:/DSM_release_backup/ea07b489/ZU15EG_Gate3_deployment_v1.0.zip`,
with identical SHA256 and copied sidecar. The manifest SHA256 is
`0344fd6e0b2525aeba09b27f44a8fbae1e96ed4ee494e650a4e6245deffd39a5`.
The external sidecar, CRC, exact member set (30 indexed files plus manifest),
all internal SHA256s and [Gate 3 evidence](verification/v111-gate3-ready/evidence.json)
agree. The archive and backup bytes are unchanged.

| Check | EF1 | MASH11 |
| --- | --- | --- |
| BIT/LTX/XSA, original and board-test AArch64 ELF hashes | PASS | PASS |
| Embedded BIT and psu_init.tcl byte identity | PASS | PASS |
| Original and probe firmware source/ELF/XSA binding | PASS | PASS |
| Freshly regenerated independent golden.json byte identity | PASS | PASS |
| Dry run (Gate 2, board-test, probe; no execute) | 3/3 PASS | 3/3 PASS |
| Gate 3 offline_checks.py | 14 cases, 928 PA words; PASS | 14 cases, 928 PA words; PASS |
| ILA runtime COMMIT fixture | 96 exact expected words; PASS | 96 exact expected words; PASS |

The full offline checker also passed mock JTAG sequencing, negative
target/SKU/DDR cases, UART mutations and split/packed ILA fixture checks.
A fresh `prepare.py` run regenerated both SKU identities using the local
signed Gate 2 archive and vendor preset. It produced identical board
audit JSON and required binary/golden artifacts. The original ZIP was
never rewritten. A separate exact-byte repack under different ZIP metadata
passed CRC and all member checks but had a different outer SHA256.
Changing LF/CRLF on 20 text members one at a time was rejected by the
existing verifier; the original bytes were restored on the temporary
copy. Use binary-safe extraction/copy, and verify the original SHA256
before relying on a package. ZIP repack or line-ending normalization
requires a new package identity and manifest as appropriate.

Local tools confirmed by version output: Vivado 2026.1 SW Build 6511674
at `D:/AMDDesignTools/2026.1/Vivado/bin/vivado.bat`; Vitis 2026.1 at
`D:/AMDDesignTools/2026.1/Vitis/bin/vitis.bat`; XSDB 2026.1 at
`D:/AMDDesignTools/2026.1/Vitis/bin/xsdb.bat` (version command only),
Python 3.12.10 at `%LOCALAPPDATA%/Programs/Python/Python312/python.exe`.
Vitis uses `-v`. No hardware server connection, target scan, device
programming or UART open occurred.

## Board configuration audit

Local schematic sheets 1, 3, 4, 5, 25, 26, vendor memory-test BD preset,
Gate 0 XDC, both routed images and XSA HWH were checked again with the
frozen `prepare.py`. The drawing and vendor preset hashes match the
original Gate 3 evidence.

| Item | Checked offline | Physical confirmation |
| --- | --- | --- |
| Part | XSA `xczu15eg-ffvb1156-2-i`, Vivado 2026.1 | Chip marking, speed/temperature grade, JTAG ID pending |
| Drawing | Legacy XCZU9EG FFVB1156 symbol | Confirm installed XCZU15EG device and board revision |
| Reference clock | Sheet 25 Si5341B OUT1/OUT1B connects PL DDR4 clock nets, annotated 200 MHz LVDS; sheet 5 PL_DDR4_CLK_P/N routes to AL6/AL5 Bank 64 | Actual Si5341B configuration and frequency pending |
| XDC | AL6/AL5, LVDS, 5.000 ns; placed I/O matches | Signal and clock lock pending |
| MMCM and reset | 200 MHz / 8 ? 35 = 875 MHz; dividers 14 and 8 ? AXIS 62.5 MHz and Core 109.375 MHz; PS PL0 100 MHz; supervisor requires lock and PS reset, common reset epoch | Reset/clock-loss recovery pending |
| UART | PS UART0 MIO38/39; 115200, 8N1; stdout 0xff000000 | USB/UART port and actual logs pending |
| PS DDR | 64-bit DDR4-2400P, x16 devices, 16 row address bits, configured 1199.988037 MHz; generated PS init, isolation and reset procedures | Module/training/readback pending |
| Address map | DSM 0xA0000000?0xA0000FFF; Board 0xA0010000?0xA0010FFF; DMA 0xA0020000?0xA002FFFF; low DDR 0x00000000?0x7FFFFFFF; HPM0 32-bit, HP0 128-bit | Actual MMIO/DMA/DDR behavior pending |

The physical part difference is explicitly open. XSA sysdef mode
metadata says Post-Synthesis; embedded BIT equality and retained routed
reports establish the signed offline artifact provenance.
The clock annotation and configured frequency are design facts; measured
frequency, DDR training and JTAG are all NOT_RUN.

## Protection and checks

- Git differences from `2c81f4b` contain no product RTL, ASIC, filelists,
  configurations, software, models, verification inputs or ASIC evidence
  modifications. Gate 2 build sources, constraints, signed reports and
  evidence from `8cd311de` are unchanged. Gate 3 source and evidence from
  `ea07b489` are preserved. This audit changes documentation only.
- Gate 1B original evidence: 114/114 hashes matched. Gate 2 route evidence:
  55/55 artifact hashes matched, including routed DCPs, independent
  BIT/LTX/XSA and reports. All four Gate 1B ZIPs and the Gate 2 and Gate 3
  ZIPs passed CRC. Gate 2 handoff external SHA256 also matched.
- Fresh Linux checkout at `ea07b489`: VPLAN traceability 46/46 with
  zero errors, V1.9 testpoint manifest PASS (160 historical runs),
  V1.10 manifest PASS (67 frozen inputs, 65 snapshot sources with ten
  known pre-baseline changes). Private ASIC evidence 0/576 available in
  the temporary Linux checkout. Infrastructure tests 2/2 and HW tool
  unit tests 48/48 PASS; Python reference tests 75/75 PASS.
- The aggregate `make dv-check` stops at the baseline-stale
  `verification/inventory/DV_FILE_INVENTORY.csv` on Linux.
  The generated AI-native documents also emit a stale warning.
  These findings predate this audit. Windows-only checks additionally
  encounter link and locale representation mismatches; Linux reproduces
  the frozen-input and traceability checks successfully. Preserve the
  signed DV inventory and use the new project index; no refreshed
  licensed ASIC simulation or signoff was required for documentation
  changes. This is a remaining static-maintenance item, distinct from
  unchanged Gate 2 and Gate 3 offline qualification.
- Local Markdown link-path audit: 174 links in the nine updated or new
  documents, zero broken local targets.
- The [cleanup audit](REPOSITORY_CLEANUP_AUDIT.md) records the complete local
  inventory, duplicate evaluation, candidate and deletion ledgers. Only
  22 ignored Python caches (182,167 bytes) were deleted. No source or
  historical evidence was removed. The local archive/backup and the
  per-file audit outputs remain outside Git.

## Board acceptance boundary

Use the [Gate 3 bring-up manual](../fpga/zu15eg/gate3/BRINGUP.md) and
[Gate 3A?3D VPlan](../fpga/zu15eg/gate3/VPLAN.md) when the board is ready.
The PS HP0 theoretical peak is 1.6 GB/s; a staged 512-bit burst at 62.5 MHz
has a 4.0 GB/s interface ceiling and 3.5 GB/s I/Q payload ceiling.
The aggregate raw PA parallel equivalent is 28 Gb/s. The burst and
continuous end-to-end rates must be measured through the existing
firmware timer and ILA observations. All actual hardware tests, outputs,
performance and fault recovery are BLOCKED / NOT_RUN. No physical PASS
is assigned.

See [release matrix](RELEASE_MATRIX.md) and [project index](PROJECT_INDEX.md).
