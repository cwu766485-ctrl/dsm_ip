# Thermo5 gate-level simulation

| Path | Role |
| --- | --- |
| [scripts/](scripts/) | VCS regression, baseline hash audit and frozen package builder |
| [tb/](tb/) | ASIC boundary testbench, port bindings, clocks and waveform capture |
| [tests/](tests/) | UVM configuration, starvation, in-flight reset, scan-switch, FIFO back-pressure and gated wake-up scenarios |
| [config/rdc_destinations.txt](config/rdc_destinations.txt) | RDC-01 to RDC-05 destination registers (from the accepted parent SpyGlass waivers) for the timed-GLS classifier |
| [config/ef1/](config/ef1/) and [config/mash11/](config/mash11/) | Links to the product SKU configurations |
| [reports/zero_delay/](reports/zero_delay/) | VCS zero-delay evidence and report index |
| [reports/sdf_max/](reports/sdf_max/) and [reports/sdf_min/](reports/sdf_min/) | Timing GLS status and prerequisites |

Run `make v18-gls` from the repository root with `GLS_CELL_MODEL` set
to the licensed model. Set `GLS_OUT` to a fresh directory under `runs/`.
The candidate netlists and scan controls resolve through the frozen
[V1.7 handoff](../../docs/asic/THERMO5_V18_GLS_HANDOFF.md).
The [reproduction guide](../release/signoff_summary/THERMO5_V18_REPRODUCIBILITY_GUIDE.md)
covers the portable handoff and exact commands.
