# Thermo5 Verification

- [Product regression](regression/README.md) runs EF1 and Pipelined MASH11
  in separate Parallel and AXI-Lite builds.
- [UVM](uvm/README.md) provides agents, sequences, RAL, monitors, scoreboards,
  reference models and test families.
- [Directed tests](directed/RUN_REGRESSION.md) cover block and subsystem
  interfaces outside the UVM product campaign.
- [Formal](uvm/formal/README.md) documents FPV, miters and reachability.
  The top-level formal directory is a POSIX navigation link. Resolve Tcl
  paths using realpath for commands that derive the repo root from the
  script location.
- [Legacy](legacy/README.md) indexes V1.3/V1.4 campaigns and EF2 history.
- [ASIC GLS](../asic/gls/README.md) runs the frozen Post-DFT netlists.
  [System integration](../integration/) contains digital/RF boundary tests.

Use the published DV tag for exact historical source paths, hashes and
waiver namespaces.
[thermo5-v1.8-dv-final](https://github.com/cwu766485-ctrl/dsm_ip/tree/thermo5-v1.8-dv-final/docs/evidence)
