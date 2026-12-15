# DSM V1.11 FPGA architecture and Gate 0

V1.11 starts from release commit `2c81f4b`, which contains the V1.10
pre-layout ASIC release closeout. V1.10 RTL and signoff inputs are frozen.
Gate 0 adds board specifications and implementation constraints. The
[resource map](../../fpga/zu15eg/ZU15EG_BOARD_RESOURCE_MAP.md),
[clock specification](../../fpga/zu15eg/ZU15EG_CLOCK_TREE_SPEC.md) and
[pin mapping](../../fpga/zu15eg/ZU15EG_PIN_MAPPING.xdc) define the board
integration boundary. Source the pin mapping from the board build Tcl after
opening the elaborated design so a partial GT port group stops the build.

## SoC design

```text
PS A53 application and reference driver
  -> PS AXI master -> AXI-Lite control and readable board fault/status
  -> PS DDR staging -> DMA MM2S -> 512-bit adapter -> Thermo5 AXI-Stream
                          ^                          |
  optional PL DDR4 + UI/AXI bridge + preloaded buffer |
                                                     v
                14:8 async gearbox -> fixed-point DSM (EF1 or MASH11)
                -> 4 x 64-bit synchronous PA words -> continuous GT boundary
                -> four GTH channels -> QSFP1 or a dedicated loopback setup
```

- **PS and firmware.** Use the release AXI-Lite ABI and HAL. Check IP ID,
  configure identity DPD, commit, start, drain, stop and recover. Expose
  underflow, protocol, stream fault and GT health in a board status block
  for firmware and ILA. Freeze the hardware/software address map with the
  generated XSA. Clean DMA input buffers or use a proven coherent path.
- **Memory and DMA.** Validate PS DDR and PL DDR4 separately. Use PS DDR
  for short deterministic transactions first and add an independently
  tested PL DDR4 staging path for sustained replay. DDR4 UI, DMA memory
  AXI and source AXIS crossings need explicit clock/reset assignments.
  At 125 MHz, a 512-bit beat consumes 8 GB/s of padded traffic with
  continuous handshakes. Qualify the chosen memory port, buffering and
  sustainable service with counters before promoting this path.
- **Address and DMA interfaces.** The proposed PS control egress is an HPM
  port. An HP/HPC port admits DMA memory traffic into PS DDR. Assign separate
  bases for DMA control, Thermo5 CSR and board status in the Vivado address
  editor, then generate the software headers from XSA.
- **Adapter contract.** Each DMA beat carries 14 interleaved signed
  little-endian Q1.15 I/Q sample pairs (448 bits), plus eight reserved
  bytes. The adapter splits I and Q into 224-bit lane vectors, checks full
  beat qualification, and emits first-beat frame start/gain and TLAST.
  Stage frame gain per descriptor. Hold payload and metadata until
  `TVALID && TREADY`. Require frame lengths aligned to the existing
  gearbox packet contract. A 32-beat baseline frame is 2,048 padded bytes,
  448 complex samples and 56 four-plane output words.
- **Core and GT.** Use the existing EF1/MASH11 release SKU filelists and
  fixed-point oracle. For serial service, drive all lanes from the common
  TX word cadence, emit deterministic idle outside payload, check bit-0-first
  and capture fault/relock. Keep the PA gate inactive until link health and
  common frame alignment are proven. A matching nominal GT PLL frequency
  supports implementation, and lane alignment requires separate validation.
- **Observation.** Observe AXIS handshakes, frame boundaries, CDC status and
  all PA words. Capture GT TX/RX words in their own clock domains. Record
  source/sink counts, underflows, retry counts and elapsed time. Use an
  explicit PRBS or known-data receiver/loopback for a physical serial check.
  Use the actual PA, combiner and observation receiver for RF EVM/SNDR/ACLR.

## Gate 0 acceptance and current status

| Check | Status | Evidence to close |
| --- | --- | --- |
| V1.10 release parent and product RTL | Frozen | New branch starts at the released source anchor. |
| Device/package data and project pin allocation | Offline checked | The local examples and Vivado package functions agree for selected PL clock and GT pins. Record PCB revision and read the installed part marking. |
| Power and JTAG | Open | Verify board power-good per the repair record and stable JTAG enumeration after cold start. Record the identified device and repeat after power cycle. A read-only Vivado probe on 2026-12-15 found zero JTAG targets. |
| Si5341B control and reference | Schematic route checked | Read bus/mux/device status, obtain or generate the correct volatile board image, and verify bank 128 reference frequency and lock. |
| PS, PS DDR and PL DDR4 | Open | Run PS-controlled register read and separate memory integrity/calibration checks. |
| DMA, DSM, ILA and GT | Future gates | Progress through deterministic PL replay, PS register/DMA integration, then physical serial loopback and sustained operation. |

The Gate 0 files can be reviewed and the constraints checked offline.
Hardware Gate 0 closes after the physical checks yield evidence. Start
with the existing two image bring-up kit on the repaired board. EF1
diagnostic replay is the first hardware checkpoint, followed by MASH11.
