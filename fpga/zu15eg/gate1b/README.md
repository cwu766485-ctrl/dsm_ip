# Gate 1B FPGA diagnostic implementation

The deliverable rate is half-rate (62.5 MHz AXIS and 109.375 MHz core).
Pipelined MASH11 also has a quarter-rate (31.25/54.6875 MHz) fallback.
The JTAG AXI-Lite master, slave, and core use the same BUFG output from
the board MMCM. The common-clock relationship is 1:1. The parent clock
and board pins come from the Gate 0 XDC.

The VIO release command is sampled in the core domain. A qualified MMCM
lock drives asynchronous assertion of a registered common reset epoch.
Each destination synchronizes release locally. Lock recovery clears the
previous RUN and DPD state, so software checks the ID and reapplies its
settings before issuing a new RUN. The release command should be held
low through manual reset, with both clocks running.

For a future independent 100 MHz PS AXI-Lite clock, put a verified
asynchronous AXI clock converter before the same-clock control slave.
Preserve independent AW/W and AR channel handshakes plus B/R completion,
and define transaction flush and restart through reset. If the frozen
mailbox is connected across asynchronous clocks directly, prove the
bundled-data stability and req/ack ordering, cover RUN/status synchronizers,
and time the exact mailbox endpoints and skew. The PL-only results exercise
the local synchronous attachment.

## Reproduce

Run Vivado 2026.1 and Python 3.12 from a repository checkout with enough
space for checkpoints. Run the build commands one at a time. The optional
`GATE1B_IP_CACHE` path can point to a compatible read-only debug IP cache.

```powershell
$run = './fpga/zu15eg/gate1b/run.ps1'
& $run -Sku ef1    -Rate half -Fifo generic -Action sim   -Output runs/g1b/ehs
& $run -Sku mash11 -Rate low  -Fifo generic -Action sim   -Output runs/g1b/mqs
& $run -Sku mash11 -Rate half -Fifo generic -Action sim   -Output runs/g1b/mhs
& $run -Sku ef1    -Rate half -Fifo generic -Action build -Output runs/g1b/eh
& $run -Sku mash11 -Rate low  -Fifo generic -Action build -Output runs/g1b/mq
& $run -Sku mash11 -Rate half -Fifo generic -Action build -Output runs/g1b/mh
& $run -Sku ef1    -Rate full -Fifo generic -Action synth -Output runs/g1b/ef
& $run -Sku mash11 -Rate full -Fifo generic -Action synth -Output runs/g1b/mf
```

Use `-Action fifo -Fifo generic` and `-Action fifo -Fifo xpm` in separate run
directories to exercise full/empty, FWFT, cross-clock wraparound, and reset
with queued data. The strict full-wrapper regression uses `-Action sim`.
The XPM configuration is opt-in while the restart-specific Underflow
finding is open. The original Gate 1A Python oracle provides the
bit-true reference for both FIFO options.

The build retains synth, optimized, placed, and routed checkpoints in
the Vivado project. `image.ps1` takes a routed directory and its matching
passing simulation, checks the timing and CDC criteria and then writes the
matching `gate1b.bit` and `gate1b.ltx`. Board operation follows the
[Gate 1A software and ILA guide](../gate1a/README.md), with the new host
clock and reset behavior documented above.

```powershell
& ./fpga/zu15eg/gate1b/image.ps1 -Output runs/g1b/eh -Simulation runs/g1b/ehs
```

Vivado on Windows can stall during teardown after reporting `Bitgen Completed
Successfully`. If it does, run `qualify.py` against the output directory with
`--image` and verify the image pair has finished writing before stopping that
specific Vivado process. The wrapper independently checks the pair and prints
the Vivado exit code after a successful Bitgen.

Generate the JSON manifest and local archive after the tool runs complete.

```powershell
python fpga/zu15eg/gate1b/evidence.py runs/g1b docs/verification/v111-gate1b/evidence.json --archive runs/g1b/gate1b-offline.zip
```
