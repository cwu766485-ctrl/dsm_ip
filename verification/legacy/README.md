# Historical Thermo5 Verification

- The sim directory contains V1.3/V1.4 campaign launchers, audits and the
  V1.8 historical COMMIT replay launcher. The existing V1.3 Make targets
  call the archived launchers directly.
- [AXI-Lite notes](test-notes/axil.md) and [Parallel notes](test-notes/parallel.md)
  describe historical test conditions. The [test families](../uvm/tests/README.md)
  index contains the current source locations.
- Simulator setup, Make targets, shared coverage helpers and older EF2
  drivers are indexed in [UVM simulation](../uvm/sim/README.md).
- Formal Tcl and SystemVerilog stay in [UVM Formal](../uvm/formal/README.md)
  to preserve published proof and source paths.

Use each report's Git revision to reproduce its source hashes and results.
