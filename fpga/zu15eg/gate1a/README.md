# Gate 1A offline prototyping

The unified PL-only top targets `xczu15eg-ffvb1156-2-i` with the Gate 0 differential 200 MHz input on AL6/AL5. The physical device marking and JTAG connection are pending. The top attaches the BRAM source to the integration AXIS port and connects a JTAG-to-AXI master to the product configuration registers. The integration harness also accepts an external logic source on the same AXIS interface. That interface is exercised by XSim and is available to a future PL integration.

| Profile | SKU | AXI-Lite MHz | AXIS MHz | Core MHz |
| --- | --- | --- | --- | --- |
| low | EF1 | 100 | 62.5 | 109.375 |
| low | Pipelined MASH11 | 100 | 31.25 | 54.6875 |
| full | EF1 or Pipelined MASH11 | 100 | 125 | 218.75 |

The source presents fourteen signed 16-bit samples each for I and Q. Within each vector, sample 0 is in bits 15:0. Transfer occurs on TVALID and TREADY. Frame start and Q2.14 gain accompany the first beat, and TLAST closes a 32-beat frame. The BRAM has a deterministic ramp-pattern frame and a seeded random frame. The core capture stores the first 128 joint PA handshakes, with lane 0 in bits 63:0 and lane 3 in bits 255:192. A 32-beat input frame yields 56 256-bit PA words. The overflow flag indicates a later PA transfer after the buffer filled. The 1024-entry core ILA observes PA, capture count, and status. The separate source ILA observes valid, ready, TLAST, and accepted count.

## Reproduce the offline checks

From the repository root in Windows PowerShell with 2026.1 and Python 3.12 available, use absolute or fresh relative output directories. Use `-Vivado` to select another installation of 2026.1. Use `-Python` to select a Python executable outside PATH. Set the optional `GATE1A_IP_CACHE` environment variable to share Vivado-managed debug IP synthesis results while keeping each SKU project independent.

```powershell
$runner = '.\fpga\zu15eg\gate1a\run.ps1'
& $runner -Sku ef1    -Rate low  -Action build -Output runs/g1a/el
& $runner -Sku mash11 -Rate low  -Action build -Output runs/g1a/ml
& $runner -Sku ef1    -Rate full -Action build -Output runs/g1a/ef
& $runner -Sku mash11 -Rate full -Action build -Output runs/g1a/mf
foreach ($sku in 'ef1', 'mash11') {
    foreach ($rate in 'low', 'full') {
        & $runner -Sku $sku -Rate $rate -Action sim -Output "runs/g1a/sim-$sku-$rate"
    }
}
```

The Tcl flow uses the canonical FPGA filelist for each SKU and records the routed design plus utilization, timing, max/min paths, CDC, clock interaction, DRC, unconstrained-path checks, and route status. Vivado can complete routing with violations. Inspect the numeric timing summary, DRC, and unconstrained-path checks before marking a profile usable. See the [offline acceptance report](../../../docs/verification/v111-gate1a/REPORT.md).

Python generates stimulus and independent numeric oracle words via the frozen bit-true model. XSim exports accepted words from the BRAM read port for the Python checker to validate all four PA planes. Intentional underflow has a protocol assertion and a subsequent reset/recovery check. All comparisons use actual transfer order.

The full-rate implementation can also reuse the corresponding SKU's low-rate
unplaced optimized checkpoint after the low build completes. The command adjusts
the MMCM dividers, verifies 125 and 218.75 MHz, then runs placement and routing
at those frequencies with the RuntimeOptimized routing directive. Use a fresh
output directory for each SKU. The source
build above also runs synthesis and optimization from scratch.

```powershell
$vivado = 'D:/AMDDesignTools/2026.1/Vivado/bin/vivado.bat'
& $vivado -mode batch -nojournal -nolog -source fpga/zu15eg/gate1a/retarget_full.tcl -tclargs ef1 runs/g1a/el runs/g1a/ef
& $vivado -mode batch -nojournal -nolog -source fpga/zu15eg/gate1a/retarget_full.tcl -tclargs mash11 runs/g1a/ml runs/g1a/mf
```

If implementation was interrupted, resume from the latest completed
checkpoint. This preserves the original synthesis and optimization outputs.

```powershell
& 'D:/AMDDesignTools/2026.1/Vivado/bin/vivado.bat' -mode batch -nojournal -nolog `
  -source fpga/zu15eg/gate1a/resume.tcl -tclargs runs/g1a/el
```

To generate a programming pair from a routed profile after its timing, DRC,
and constraint review, run this from the repository root. The Tcl script
checks setup and hold before generating the image.

```powershell
& 'D:/AMDDesignTools/2026.1/Vivado/bin/vivado.bat' -mode batch -nojournal -nolog `
  -source fpga/zu15eg/gate1a/image.tcl -tclargs runs/g1a/el
```

## Hardware access procedure for a future JTAG session

1. Use the matching `.bit` and `.ltx` from a qualified routed design, and confirm device identity and reference clock. Programming and debug access remain blocked at Gate 1A while the JTAG target count is zero.
2. In VIO, verify the lock indicator in status bit 4. Hold `release_reset` low to clear sticky status and capture counters, then drive it high. Set `repeat_frame=1` before continuous replay. Leave `stall=0` unless testing backpressure.
3. Read register `0x0c` through Hardware Manager's JTAG-to-AXI master. Expect `0x54483501`. For a changed DPD coefficient, write the shadow register `0x10` (low 32 bits of signed C1 real) before writing CONTROL `0x00` with `0x2` while stopped. The other coefficient half and taps retain the product reset values unless written. Confirm the COMMIT handshake using STATUS `0x04`, with BUSY bit 0, DONE bit 1, ERROR bit 2.
4. Arm both ILAs and use the VIO play and repeat controls for continuous BRAM frames. Write CONTROL with `0x1` to request RUN. Write CONTROL with `0x0` to request STOP while leaving play asserted through the drain. Poll STATUS bits 3 and 4 (RUN_ACTIVE and DRAINING) until both are zero, then release play. VIO read address selects the captured 256-bit word on the following core clock. The first two frames are available at addresses 0-55 and 56-111. The saturating capture deliberately retains early words on a long run.
5. The one-shot source terminates after 32 transfers. A host JTAG STOP may arrive too late to prevent starvation in this mode. Use continuous replay for manual STOP/drain. For ILA triggers, use core probe 3 bit 4 for PA transfer, bit 3 for underflow, bit 2 for protocol error, bit 1 for capture overflow, and bit 0 for TX active. Source probe 1 bit 0 is TLAST, bit 1 is ready.

The hardware master connects only address bits 7:0. Use zero-based word-aligned register offsets. AMD documents the JTAG transaction commands in [Vivado UG835](https://docs.amd.com/r/en-US/ug835-vivado-tcl-commands/create_hw_axi_txn).
