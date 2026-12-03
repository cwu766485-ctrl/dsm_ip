# Thermo5 ASIC flow

- `constraints/thermo5_asic_tx_top.sdc`: Shared pure-SDC 2.1 constraints for
  both V1.5 SKUs (`ef1` and `mash11`) on `thermo5_asic_tx_top` (100 MHz
  AXI-Lite, 125 MHz AXI-Stream, 218.75 MHz core/RF).
- `dc/run_dc_thermo5_asic.tcl`, `dc/run_dc_r8_closure.tcl`, and
  `dc/run_dc_r8p1_ef1_reset_eco.tcl`: Design Compiler baseline synthesis,
  Round 8 margin-aware closure, and Round 8.1 EF1 reset-removal ECO evaluation
  scripts parameterized by `DSM_ASIC_SKU=ef1|mash11`.
- `pt/run_pt_thermo5_asic.tcl` and `pt/run_pt_multicorner.py`: PrimeTime
  single- and multi-corner STA flow with configurable OCV derating.
- `legacy_frozen/`: Inherited frozen ASIC flow retained with a compatibility
  link at `syn/asic` (historical evidence only; does not sign off V1.5 SKUs).

V1.5 Status: **`CONDITIONAL_RELEASE`** (frozen for V1.6 Formality LEC + Power
Analysis). See `docs/asic/THERMO5_V15_ROUND8_FINAL_CLOSURE_REPORT.md`,
`docs/asic/THERMO5_V15_ROUND8_1_FINAL_HANDOFF_AUDIT.md`, and
`docs/asic/data/thermo5-v15-final-handoff-manifest.json`.
