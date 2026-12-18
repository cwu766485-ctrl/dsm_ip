# Gate 2 SoC verification plan

## Acceptance and traceability

Verify EF1 (ARCH 1, ORDER 1, STEP 7168) and Pipelined MASH11 (ARCH 3,
ORDER 2, STEP 5120) using the Generic FIFO at AXIS 62.5 MHz and Core
109.375 MHz. The source baseline is 8e53119a and the product baseline is
2c81f4b. Gate 1B diagnostics remain the rollback images.

| Testpoint | Stimulus and check | Evidence level |
| --- | --- | --- |
| G2-01 | Board ID, DSM ID, independent AW/W order, register read/write responses | AXI BFM and PS VIP |
| G2-02 | DMA reads a low-DDR packet through HP0, preserves all lane bits and metadata | PS VIP with actual DMA, SmartConnect and AXIS clock converter |
| G2-03 | Full packet is staged before RUN, input and PA counts are exact, STOP/DRAIN and restart complete | BFM and PS VIP |
| G2-04 | PA backpressure, normal and random stimuli, frame gain and runtime DPD COMMIT | BFM with independent numeric oracle |
| G2-05 | The unchanged C driver and tx_basic execute against actual wrapper registers | VCS and XSim DPI-C with independent numeric oracle |
| G2-06 | Malformed TKEEP, DMA error, Underflow, reset epochs and recovery | BFM fault input and PS VIP DMA response |
| G2-07 | PS reset during streaming, common asynchronous assertion and synchronized release | BFM |
| G2-08 | PL DDR4 controller configuration and generated memory-model read/write test | Independent MIG example |
| G2-09 | V1.9 host quality checks and dual-SKU DPI regression | Frozen software baseline |
| G2-10 | Dual-SKU routed timing, CDC, DRC, utilization and valid exported image | Vivado implementation and static checks |
| G2-11 | XSA-derived Cortex-A53 ELF, ABI and link identity | Vitis compile/link |
| G2-12 | Physical DDR initialization, DMA transfer, UART, ILA and board stability | BLOCKED / NOT_RUN |

Track a testpoint as PASS only with its matching SKU transcript and an
explicit checker completion marker. PS VIP represents software transactions
and a functional DDR memory model. DPI executes host-compiled C through RTL
tasks. Firmware compilation and FPGA implementation contribute their own
evidence. CPU scheduling, external-abort handling, board electrical behavior
and sustained DMA throughput require later validation.
