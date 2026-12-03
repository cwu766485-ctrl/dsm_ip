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
- `fm/run_fm_thermo5_asic.tcl` and `fm/run_fm_dual_sku.py`: V1.6 Formality
  RTL-to-Netlist LEC flow using the ordered V1.5 SVF chain (`r7 -> r8_incr`)
  and exporting `set_rtl_to_gate_name` maps for PrimePower.
- `power/tb_thermo5_asic_power.sv`, `power/run_vcs_activity.sh`,
  `power/run_pwr_thermo5_asic.tcl`, and `power/run_power_dual_sku.py`: V1.6
  VCS FSDB (`+mda`) -> `fsdb2saif` activity capture (`active_256qam`,
  `idle_muted`) and PrimeTime PX (`pt_shell`) multi-corner power analysis.
- `legacy_frozen/`: Inherited frozen ASIC flow retained with a compatibility
  link at `syn/asic` (historical evidence only; does not sign off V1.5 SKUs).

V1.5 Status: **`CONDITIONAL_RELEASE`** (frozen baseline).
V1.6 Status: **COMPLETE** (EF1 & MASH11 Formality LEC PASS + Activity-Based Power
Analysis complete; DFT/ATPG/BIST/GLS out of scope). See
`docs/asic/THERMO5_V16_LEC_AND_POWER_REPORT.md` and
`docs/asic/data/thermo5-v16-lec-power-manifest.json`.
