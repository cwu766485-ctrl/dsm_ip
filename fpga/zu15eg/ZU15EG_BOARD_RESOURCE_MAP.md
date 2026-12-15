# XCZU15EG board resource map

V1.11 Gate 0 uses `xczu15eg-ffvb1156-2-i` as the Vivado target. The local
memory and QSFP example projects use that target. The schematic device
symbol and legacy package collateral use the XCZU9EG FFVB1156 designation.
UG1075 lists the two devices as footprint compatible and calls for checking
functions at the chosen part and package. Physical package marking and speed
grade remain open. A JTAG ID can establish the device family/die, and the
marking or manufacturing record establishes the complete orderable part.
[AMD UG1075](https://docs.amd.com/r/en-US/ug1075-zynq-ultrascale-pkg-pinout) ?
[AMD migration guidance](https://docs.amd.com/r/en-US/ug583-ultrascale-pcb-design/1.-Footprint-Compatibility-between-Packages)

## Bank inventory

These are all bank IDs returned by Vivado 2026.1 for the target. Board roles
come from the local drawing, memory/QSFP/SFP examples and targeted pin queries.
Reserved resources require their own pin and voltage audit before use.

| Banks | Board role and V1.11 allocation |
| --- | --- |
| 0 | Dedicated configuration resources. Use the board JTAG connection for bring-up. |
| 44 | HD I/O used by board control including Si5341 reset/lock and the SFP TX-disable signals in the SFP demo. Reserve in the first PL diagnostic. |
| 47, 48, 49, 50 | HD board/FMC I/O. Reserve the group. The legacy schematic notes alternate FMC routing. Confirm assembly and VCCO before assigning any of these pins. |
| 64, 65 | PL DDR4 address/control and data banks. Bank 64 contains the 200 MHz `AL6/AL5` input. The memory demo configures a 32-bit PL DDR4 data interface and 5 ns reference period. Use the validated DDR4 IP pin/byte-lane/preset configuration for this interface. |
| 66, 67 | FMC LA fabric I/O, reserved. |
| 128 | Four QSFP1 RX/TX lanes. Target MGTREFCLK0 uses `R27/R28`. |
| 129, 130 | FMC transceiver resources. The schematic assigns the bank-130 reference to MGTREFCLK1, `E27/E28`. Reserve both quads. |
| 228, 229 | Remaining FMC transceiver resources, reserved. |
| 230 | SFP0 and SFP1 use channels 0 and 1. The bank-230 reference uses `C8/C7`. Reserve the other lanes. |
| 500, 501, 502 | PS MIO banks. The Si5341 management route uses MIO24/25 in bank 500. Use the PS configuration for MIO assignments. |
| 503 | PS dedicated reference, reset and JTAG/configuration pins. |
| 504 | PS DDR4 SODIMM via the dedicated PS memory interface. The memory-demo PS preset selects a 64-bit DDR4 interface at a 600 MHz memory clock. Capacity and live training depend on the fitted memory. |
| 505 | PS GTR reference and lane resources for board peripherals. Independent of the PL GTH serializer. |

## Serializer lane allocation

The ball pairs below are in P/N order. Their direction, polarity and
transceiver site matched the XCZU15EG FFVB1156 package database.

| Board lane | GTH channel | TX balls | RX balls | V1.11 use |
| --- | --- | --- | --- | --- |
| QSFP1 lane 1 | X0Y4 | T29/T30 | T33/T34 | PA0 |
| QSFP1 lane 2 | X0Y5 | R31/R32 | P33/P34 | PA1 |
| QSFP1 lane 3 | X0Y6 | P29/P30 | N31/N32 | PA2 |
| QSFP1 lane 4 | X0Y7 | M29/M30 | M33/M34 | PA3 |
| SFP0 | X1Y12 | E4/E3 | D2/D1 | Spare validation path |
| SFP1 | X1Y13 | D6/D5 | C4/C3 | Spare validation path |

The first PL diagnostic uses only the 200 MHz input. AXI buses are internal
fabric connections. The dedicated PS DDR interface and PL DDR4 IP own
their memory pins. The local schematic and vendor project stay outside Git.
See the [clock tree](ZU15EG_CLOCK_TREE_SPEC.md) and
[pin mapping](ZU15EG_PIN_MAPPING.xdc).
