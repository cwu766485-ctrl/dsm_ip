# Gate 3A–3D physical acceptance matrix

All board testpoints below are **BLOCKED / NOT_RUN** for both EF1 and
Pipelined MASH11 at deployment freeze. Gate 2 offline route, simulation,
artifact and software evidence does not change these board statuses.

| Gate | Testpoint | Physical evidence and acceptance condition | EF1 | MASH11 |
| --- | --- | --- | --- | --- |
| 3A | A01 Power/part/JTAG | Confirm physical part, DDR module, JTAG boot and one matching JTAG target; record board ID and scan | BLOCKED | BLOCKED |
| 3A | A02 PL/PS startup | Matching BIT/XSA/ELF hashes, PS initialization, isolation/reset release, DDR scratch read/write/restore, successful download and run | NOT_RUN | NOT_RUN |
| 3A | A03 Clock/reset/UART | PL reference nominal 200 MHz, clock-lock and common reset ready via ILA/status, UART0 115200 8N1 transcript | NOT_RUN | NOT_RUN |
| 3B | B01 AXI-Lite | Exact Board/DSM IDs, SKU bit, reset values, zero unexpected faults, shadow coefficient/commit status/readback | NOT_RUN | NOT_RUN |
| 3B | B02 DMA/staging | Valid DDR descriptors, exact accepted counts, staging before RUN, no DMA error on valid transfer | NOT_RUN | NOT_RUN |
| 3B | B03 Driver example | Two packets via unchanged `tx_basic` ELF, 1024 beats and 1792 PA words each; clean final fault check | NOT_RUN | NOT_RUN |
| 3C | C01 Golden normal/restart | Full 56-word numeric equality for normal and consecutive restart, with exact count, STOP/DRAIN and frame alignment | NOT_RUN | NOT_RUN |
| 3C | C02 Random/backpressure | Eight deterministic seeds, complete 56-word captures with zero mismatch, PA stall through STOP then release | NOT_RUN | NOT_RUN |
| 3C | C03 Runtime DPD | First-frame prefix matches golden; runtime DONE and shadow readback match; 96 consecutive PA words around second frame boundary match independent ILA golden window | NOT_RUN | NOT_RUN |
| 3C | C04 Performance | Eight 4096-beat packets, exact totals 32768 beats and 57344 PA words, first 128 PA words match, positive CPU timer samples; report fill, burst, end-to-end rates separately | NOT_RUN | NOT_RUN |
| 3C | C05 Extended stress | Repeat board-test runs, vary approved seeds in a new hash-bound test ELF if needed, collect session duration, packet counts, zero unexpected faults and ILA sample coverage | NOT_RUN | NOT_RUN |
| 3D | D01 DMA error/recovery | MM2S error and sticky Board DMA fault observed for unmapped address, common epoch increments, clean 56-word recovery capture | NOT_RUN | NOT_RUN |
| 3D | D02 Underflow recovery | Deliberate RUN starvation fault, common reset and restart, clean recovery PA capture and zero post-reset fault bits | NOT_RUN | NOT_RUN |
| 3D | D03 Streaming reset/power cycle | Board-safe common reset during an active stream, reinitialize DMA/control, replay exact known frame. Physical power cycle repeats 3A. | NOT_RUN | NOT_RUN |

The ready-to-run A53 diagnostic covers A/B startup, C01/C02, the captured
prefix and control event in C03, C04, D01/D02. C05 requires repeated sessions
and an agreed duration. D03 and C03's second-frame ILA confirmation use
interactive board evidence; do not infer them from the UART checker. On
failure, capture the session and halt progression to downstream tests until
the fault is understood. A complete successful UART transcript is evidence
for the enumerated checks, not a substitute for the board acceptance review.
