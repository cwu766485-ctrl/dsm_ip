# Thermo5 ASIC flow

[Current RTL Product Metrics](../docs/evidence/PRODUCT_METRICS.md) links the
qualified implementation evidence to its selected Post-DFT candidates.

The [GLS workspace](gls/README.md) and [release index](release/README.md)
contain the dual-SKU tools, final evidence and reproduction guide.

- `constraints/thermo5_asic_tx_top.sdc`: Shared pure-SDC 2.1 constraints for
  both V1.5 SKUs (`ef1` and `mash11`) on `thermo5_asic_tx_top` (100 MHz
  AXI-Lite, 125 MHz AXI-Stream, 218.75 MHz core/RF).
- `synthesis/run_dc_thermo5_asic.tcl`, `synthesis/run_dc_r8_closure.tcl`, and
  `synthesis/run_dc_r8p1_ef1_reset_eco.tcl`: Design Compiler baseline synthesis,
  Round 8 margin-aware closure, and Round 8.1 EF1 reset-removal ECO evaluation
  scripts parameterized by `DSM_ASIC_SKU=ef1|mash11`.
- `sta/run_pt_thermo5_asic.tcl` and `sta/run_pt_multicorner.py`: PrimeTime
  single- and multi-corner STA flow with configurable OCV derating.
- `synthesis/run_dc_v16p1_clock_gating.tcl`: V1.6.1 automatic fine-grained
  clock gating with functional-mode ICGs, reset/CDC sync exclusions, and
  Round 8 closure margins.
- `sta/run_pt_v16p1_clock_gating.py`: V1.6.1 five-corner STA with functional
  ICG enable checks and explicit accounting for constant-disabled test arcs.
- `lec/run_fm_thermo5_asic.tcl` and `lec/run_fm_dual_sku.py`: V1.6 / V1.6.1
  Formality RTL-to-Netlist LEC flow (supports ordered V1.5 SVF chain or
  single-pass CG SVF) and `set_rtl_to_gate_name` map export.
- `power/tb_thermo5_asic_power.sv`, `power/run_vcs_activity.sh`,
  `power/run_pwr_thermo5_asic.tcl`, and `power/run_power_dual_sku.py`: V1.6 /
  V1.6.1 VCS FSDB (`+mda`) -> `fsdb2saif` activity capture (`active_256qam`,
  `duty_50`, `duty_10`, `idle_muted`) and PrimeTime PX (`pt_shell`) power
  analysis.
- [dft/](dft/README.md): Dedicated scan insertion, qualification and TestMAX ATPG.
- `legacy_frozen/`: Inherited frozen ASIC flow retained with a compatibility
  link at `syn/asic` (historical evidence only; does not sign off V1.5 SKUs).

V1.5 Status: **`CONDITIONAL_RELEASE`** (frozen baseline).
V1.6 Status: **COMPLETE** (Baseline LEC + Activity-Based Power).
V1.6.1 Status: **`APPROVED_FOR_DFT_HANDOFF`** for both ASIC SKUs.
The [release manifest](../docs/asic/data/thermo5-v16p1-release-manifest.json)
selects the four clock-gated implementation inputs per SKU and binds them
to their archived SHA-256 values.

```bash
python3 asic/release_inputs.py --sku ef1
python3 asic/release_inputs.py --sku mash11
```

Formality and PrimePower default to the promoted mapping. PrimePower uses
the audited SAIF windows unless given `--activity-dir`. The V1.6.1 STA
driver resolves the promoted netlist and its exported SDC when called
without `--netlist`. Use `--mode baseline` for the original Formality
and PrimePower mappings. With an explicit experimental run root, the
reproduction commands below retain their isolated output layout.

## V1.8 ASIC release

`make v18-gls-inputs` resolves both selected Post-DFT candidate input
sets. `make v18-baseline-audit` checks inherited local artifacts and
the matching cell model. `make v18-gls` runs the focused UVM regression
on both SKUs. The final academic freeze retains
`DFT_QUALIFICATION_COMPLETE_OPEN`.

- [ASIC implementation report](release/signoff_summary/THERMO5_V18_ASIC_FLOW_SUMMARY.md)
- [Reproducibility guide](release/signoff_summary/THERMO5_V18_REPRODUCIBILITY_GUIDE.md)
- [Historical evidence index](../docs/asic/archive/README.md)

The `dc`, `pt` and `fm` directory links preserve historical flow and
manifest paths. Active synthesis, STA and LEC sources live in
`synthesis/`, `sta/` and `lec/`. Run artifacts keep their original
`runs/` paths.

## Reproduce the V1.6.1 experiment

Use a fresh run root and a configured Synopsys tool environment.
`TSMC28_STD_NLDM` supplies the same 0.9 V library set as the frozen Baseline.
The activity runs below share one RTL SAIF per SKU and workload across the
Baseline and CG netlists.

```bash
mkdir -p runs
cg_dir=$(mktemp -d "$PWD/runs/v16p1_cg.XXXXXX")
for sku in ef1 mash11; do
  INCLUDE_DUTY_CYCLES=1 bash asic/power/run_vcs_activity.sh "$sku" "$cg_dir/activity/$sku"
  dc_dir="$cg_dir/dc/$sku"
  mkdir -p "$dc_dir"
  (
    export DSM_ASIC_SKU="$sku" DSM_ASIC_RUN_DIR="$dc_dir"
    export DSM_ASIC_STDCELL_DB="$TSMC28_STD_NLDM/tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db"
    export DSM_ASIC_MIN_STDCELL_DB="$TSMC28_STD_NLDM/tcbn28hpcplusbwp7t40p140ffg0p99vm40c.db"
    dc_script="$PWD/asic/synthesis/run_dc_v16p1_clock_gating.tcl"
    cd "$dc_dir"
    dc_shell -f "$dc_script" > dc.log 2>&1
  )
  python3 asic/sta/run_pt_v16p1_clock_gating.py --sku "$sku" \
    --netlist "$dc_dir/netlist/thermo5_asic_${sku}_cg_syn.v" --out-dir "$cg_dir/sta/$sku"
done
python3 asic/lec/run_fm_dual_sku.py --mode cg --cg-dir "$cg_dir"
python3 asic/power/run_power_dual_sku.py --mode baseline \
  --activity-dir "$cg_dir/activity" --out-dir "$cg_dir/baseline_power"
for mode in baseline_duty cg; do
  python3 asic/power/run_power_dual_sku.py --mode "$mode" --cg-dir "$cg_dir" \
    --activity-dir "$cg_dir/activity"
done
```

The Baseline comparisons use the frozen Round 8 netlists and the
V1.6 Formality maps under `runs/v16_fm`. Check each command's final marker
and summary before using its outputs.

The [V1.6.1 final audit](../docs/asic/THERMO5_V16_1_FINAL_AUDIT.md) records
the corrected capture windows and effective RF payload energy. Calculate
the typical-corner power of a workload with its full, 50%, 10%, and idle
time weights.

```bash
python3 asic/power/report_workload_power.py --sku ef1 --weights 25 25 25 25
```

For the mapped CDC/RDC block-level screen, point `DSM_SG_LIBERTY` to the
standard-cell Liberty file and `DSM_SG_NETLIST` to the mapped netlist. In a
fresh output directory, run `sg_shell -tcl` with the absolute path to
`verification/uvm/sim/run_thermo5_asic_structural.tcl`. Review the emitted
CDC and RDC reports against the Baseline using the same SGDC. The SGDC models
the three block clock and reset ports.
