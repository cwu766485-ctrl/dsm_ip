# V1.11 Gate 1A dual-SKU FPGA offline acceptance

## Source audit

V1.11 starts from Gate 0 `5b49ff66`. The V1.10 ASIC release and its existing
evidence stay at `2c81f4b`. This work adds a separate FPGA integration and
verification harness. It preserves the frozen RTL, product parameters,
filelists, Python reference, and ASIC constraints.

| Item | EF1 | Pipelined MASH11 |
| --- | --- | --- |
| Product SKU | [ef1.yaml](../../../configs/sku/ef1.yaml) | [mash11.yaml](../../../configs/sku/mash11.yaml) |
| Product RTL selection | `DSM_ARCH=1`, first-order TIDSM, `STEP=7168` | `DSM_ARCH=3`, MASH accumulator width 18, input shift 0, saturation enabled. Order 2 and step 5120 are inactive compatibility parameters. |
| Backend RTL | `tid32_cartesian_fs4_gt_tx` through `tid32_thermo5_fs4_multipa_tx` | `thermo5_mash11_core` and `thermo5_mash_fourplane_encoder` through `tid32_mash11_weighted_pa_tx` |
| Backend filelist | [ef1_backend.f](../../../filelists/ef1_backend.f) | [mash11_backend.f](../../../filelists/mash11_backend.f) |
| FPGA filelist | [ef1_fpga.f](../../../filelists/ef1_fpga.f) | [mash11_fpga.f](../../../filelists/mash11_fpga.f) |
| ASIC filelist | [ef1_asic.f](../../../filelists/ef1_asic.f) | [mash11_asic.f](../../../filelists/mash11_asic.f) with `THERMO5_ASIC_MASH11` |
| Frozen golden mode | `run_centered_cubic_frontend`, `tidsm_order=1`, `step=7168` | `run_centered_cubic_frontend`, `dsm_mode=mash11` |
| Reference qualification entry point | `dsm-v13-ef1-axil-config` | `dsm-v13-mash11-axil-config` |

The FPGA filelists share the [frozen AXI-Lite top](../../../rtl/core/tid32_thermo5_axi_lite_axis_frontend_tx.sv)
and both use one-tap DPD, centered cubic 2x/2x interpolation, and the generic
AXIS gearbox FIFO. The ASIC top uses its own integration shell and signed-off
constraints. The implementation Tcl requires an explicit SKU, and the
integration harness rejects unsupported parameter combinations.

The earlier local diagnostic project supplied the 200 MHz to 875 MHz MMCM
topology, the independent ingress/core ILAs, the 32-beat packet framing, the
short-path Windows build layout, and the 7:4 ingress/core clock dividers.
Gate 1A rebuilds these resources for each SKU against the Gate 0 XDC and
adds independent AXI-Lite host control, selectable AXIS source, and BRAM
capture. Earlier routed, programmed, and OOC results retain their original
scope.

## Acceptance

See the [build and operation guide](../../../fpga/zu15eg/gate1a/README.md)
and [evidence manifest](evidence.json).

XSim passed the protocol and independent Python comparison for both SKUs
at both clock profiles. Each profile checked 336 captured 256-bit words
across six data scenarios. The data scenarios cover BRAM input, seeded
external AXIS input, an eight-core-cycle PA stall, a nonidentity C1 commit,
a new RUN after STOP and drain, and replay after reset. The seventh control
scenario intentionally starves the running datapath and checks underflow
and recovery. The checker rejected a deliberately corrupted PA word.

The frozen source regression ran the causal EF1 directed XSim test,
`thermo5-vcs-regression`, and both SKU AXI-Lite configuration targets in
VCS. These are baseline checks on `2c81f4b`. The separate Gate 1A simulation
exercises the new integration harness. The supplemental legacy OOC rerun was
stopped when Windows ran low on committed memory during board implementation.
Its existing release evidence is unchanged.

### Low-rate implementation

Both low-rate builds synthesized independently and routed completely against
the Gate 0 XDC. The implementation resumed from each SKU's original
`opt_design` checkpoint after the interrupted attempt. The routed profiles
have zero unconstrained internal endpoints and zero DRC errors.

| SKU | AXIS / core MHz | Setup WNS / TNS (ns) | Setup failing endpoints | Hold WHS (ns) | CLB LUTs / CLB registers | BRAM tiles / DSPs |
| --- | --- | --- | ---: | ---: | --- | --- |
| EF1 | 62.5 / 109.375 | -1.193 / -139.747 | 417 | +0.010 | 51,850 / 64,756 | 20.5 / 668 |
| Pipelined MASH11 | 31.25 / 54.6875 | -1.272 / -121.674 | 108 | +0.005 | 37,537 / 54,358 | 20.5 / 668 |

The worst setup path in both low-rate profiles crosses from AXI-Lite to
the core DPD mailbox. The FPGA clock topology gives these paths a 0.286 ns
edge requirement. The worst paths use zero logic levels and have data
delays of 1.839 ns for EF1 and 1.966 ns for MASH11, more than 95% routing.
Within each core clock domain, setup WNS is +0.614 ns for EF1 and +8.245 ns
for MASH11. Both low-rate profiles fail the overall setup gate.

### Full-rate implementation

The full-rate attempts use the corresponding SKU's unplaced optimized low-rate
checkpoint with revised MMCM dividers. Vivado performs new placement and
timing-driven routing at 125 MHz AXIS and 218.75 MHz core. The route command
uses `RuntimeOptimized` to limit iterations. The source build remains
available for a clean synthesis, optimization and default route.
[AMD Vivado UG835](https://docs.amd.com/r/2026.1-English/ug835-vivado-tcl-commands/route_design)

The full-rate runs started after the two low-rate reports completed. Results
are pending.

### Clock crossings and DRC

The low-rate reports each flag two CDC-10 endpoints on the VIO-to-AXI reset
synchronizers. The combination of VIO reset release and MMCM lock occurs
before the first synchronizer stage. The JTAG-AXI IP also reports one CDC-6
warning and the report contains 135 CDC-15 warnings. Review generated debug IP
warnings separately from the wrapper reset paths and the timed product
mailbox. DSP pipelining advisories dominate the low-rate DRC findings.

### Optimization plan

1. Rework the FPGA wrapper's AXI-Lite clock first. Derive it from the
   same MMCM as the core with an integer relationship, for example
   core/2. Keep the AXIS and core frequency targets. Re-run clock interaction,
   mailbox setup and hold, Gray pointer transfers, and the COMMIT/RUN
   simulations before using the new profile. If AXI-Lite remains asynchronous,
   derive bounded delay and bus-skew constraints from the actual mailbox and
   FIFO protocols, with explicit endpoint coverage and structural CDC checks.
2. Review the VIO/LOCKED reset release in the wrapper. Qualify lock and the
   operator's release command in each destination domain, preserve asynchronous
   assertion where required, and recheck recovery, removal and CDC-10.
3. Once the clock and reset issues are accounted for, optimize the same-clock
   datapath using a placement and physical-optimization comparison, and inspect
   the DSP packing and interpolator-to-FIFO placement. If the remaining path
   requires a pipeline boundary inside frozen product RTL, document the
   latency, valid/ready, frame-boundary and bit-true impacts for release review.

The Gate 1A wrapper adds no project timing exceptions. The reports retain
the scoped timing exceptions provided by the generated debug IP.

## Hardware boundary

| Check | Status | Evidence boundary |
| --- | --- | --- |
| Discover FPGA over JTAG | BLOCKED | Current target count is zero. |
| Program, read ID, capture ILA or BRAM, run board comparison | NOT_RUN | Requires a target and matching bitstream/debug probes. |
| PL DDR, DMA, Linux driver, and physical GT | NOT_RUN | Outside Gate 1A. |

Post-route timing covers the implemented PL-only clock topology. Simulation
covers the wrapper data/control interfaces and software-visible registers.
Physical JTAG, clock, link, and RF validation remain pending.
