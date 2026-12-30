# V1.11 physical fault closure

This directory holds an independent FPGA board candidate. Its base is
the frozen Gate 2 design and Gate 3 deployment package. The ASIC RTL,
product driver, original Gate 2 and Gate 3 source and archived images
remain at their baseline revisions.

## Reference example

`reference.c` reuses the original Gate 2 HAL and `tx_run` with the
per-step logging callback disabled. The 512-beat gap until the second
Frame Start is about 8.192 us. UART and string formatting stay outside
the real-time RUN-to-STOP interval. The two packet summaries print after
drain. The original EF1 reference logged a second-COMMIT timeout; the
replacement passed on both original PL images with 2048 input beats,
3584 PA words and an empty fault word per SKU.

Build with `build_firmware.py`, using the original SKU's Gate 2 Vitis
workspace and XSA for the reference profile. The deployment manifest
identifies the replacement ELF independently of the frozen BIT and LTX.

## MM2S response

Both original PL images left DMASR and Board Fault at zero for the
out-of-window 0x90000000 read. Normal traffic required a debug system
reset to recover in the documented warm retry. The closure candidate
assigns 0x80000000 through 0xffffffff to a dedicated AXI4 read-only
DECERR endpoint on SmartConnect M01; DDR low stays on M00. The endpoint
accepts one burst, supplies zero data with DECERR on all requested beats
and holds valid/last under backpressure. A valid low-memory burst never
selects this endpoint. The underlying physical cause downstream of the
original SmartConnect remains unconfirmed.

The standalone XSim test covers bursts of 1, 2, 4, 8 (interrupted by reset),
16 and 256 beats, throttled reads and post-reset acceptance. Candidate PS
VIP uses the original directed sequence and expects DMASR.DMADecErr.
Vivado 2026.1 must confirm timing, CDC, unconstrained endpoints and DRC
before a candidate bitstream is loaded. Use `run.ps1` with `-Action
socsim`, then `-Action build`, suitable fresh output paths, and the same
local vendor BD preset as Gate 2. Use the existing Gate 2 route/image
checks and bind new ELFs to the candidate XSA before deployment.

## Streaming reset and stress

`diagnostic.c` adds a software reset issued while an acknowledged frame
is active and PA is stalled. It checks an incremented reset epoch and
an exact independent 56-word restart. Stress runs for 60 seconds with
valid 4096-beat DMA descriptors, per-packet count and fault checks, and
an independent 128-word PA prefix compare. This is counted traffic plus
sampled bit-true data. It does not imply full-duration PA capture.

Build profile `streaming` runs only these two added checks against the
signed Gate 2 image and Gate 3 BSP. Build profile `diagnostic` runs the
full released suite, including negative DMA, then the two added checks.
Use `check_closure.py` with each physical deployment session, matching
bundle, UART capture and the selected verification mode. A physical cold
power cycle requires board operator action.

## Board deployment

Use the verified local closure package with XSDB 2026.1 and the board in
PS JTAG boot mode. The package's JTAG script checks the XCZU15EG IDCODE,
then binds the PSU and Cortex-A53 targets to the ARM DAP on the same cable.
It maps the Board Status and DSM AXI-Lite windows for debugger reads after
PS initialization. UART0 uses 115200 baud and appeared as COM6 on the
validation host.

The packaged `deploy.py` defaults to a hash-checked offline plan. Select
`--mode probe` to identify the JTAG chain or `--mode gate2` to run the
corrected reference example. `--mode board_test` runs the recovery suite.
Capture the UART before executing either firmware mode. The procedure
downloads PL configuration and the ELF into volatile memory. Preserve
the deployment session, UART transcript and ILA CSV with the bundle
manifest used for that run.
