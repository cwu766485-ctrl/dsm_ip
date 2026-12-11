# Repository map

The current two-SKU source/configuration and evidence binding is in
[Product Metrics](../evidence/PRODUCT_METRICS.md).

## Thermo5 DV consolidation

The active dual-SKU entry points and test inventory are under
[verification/regression](../../verification/regression/README.md).
The [verification overview](../../verification/README.md) locates the
UVM roles, Formal proof sources and historical campaign launchers.


## V1.8 ASIC map

- Product config and source selection: `configs/sku/` and `filelists/`.
- ASIC implementation: `asic/synthesis/`, `asic/sta/`, `asic/lec/`, `asic/power/`, and `asic/dft/`.
- Gate-level regression and audit drivers: `asic/gls/scripts/`.
- ASIC boundary testbench and UVM scenarios: `asic/gls/tb/` and `asic/gls/tests/`.
- Candidate identities, historical evidence and remaining gates:
  [V1.8 release manifest](../../asic/release/manifest/thermo5-v18-release-manifest.json).

## V1.5 operational entry

- Official SKU configuration lives in `configs/sku/{ef1,mash11}.yaml`.
- ASIC Top is `rtl/top/asic/thermo5_asic_tx_top.sv`. Canonical sources enter
  through `filelists/{ef1,mash11}_{asic,fpga}.f`.
- The RF contract is `docs/interface/THERMO5_DIGITAL_RF_INTERFACE_SPEC.md`.
- Run `make v15-infrastructure`, `make v15-core-regression`, or
  `make v15-asic-smoke` from the project root.
- Formal and directed verification live under `verification/`. V1.4
  evidence retains its revision-bound identifiers.

Sections between `GENERATED` markers are rebuilt from tracked files by
`tools/dv/build_ai_native_docs.py`; edit only the text outside them.

## Top-level layout

<!-- BEGIN GENERATED: layout -->
| Path | Tracked files | Role |
| --- | --- | --- |
| `.github/` | 5 | CI workflows (DV syntax/compile checks, repository hygiene) |
| `asic/` | 69 | ASIC flows: synthesis, STA, LEC, power, DFT, GLS and the V1.8 release package |
| `configs/` | 2 | Product SKU configurations (EF1, MASH11) |
| `data/` | 1 | Policy placeholder for small redistributable regression inputs |
| `docs/` | 748 | Specifications, plans, evidence reports and this map |
| `dv/` | link to `verification/` | Link to verification/ kept for recorded evidence paths |
| `filelists/` | 7 | Canonical RTL source lists per SKU and target (ASIC, FPGA, backend) |
| `fpga/` | 16 | ZU15EG board integration and FPGA support flows |
| `integration/` | 4 | ASIC-top smoke test and RF serializer stub |
| `matlab/` | link to `models/` | Link to models/ kept for recorded evidence paths |
| `models/` | 27 | MATLAB fixed-point and bit-true reference models and vector generators |
| `rtl/` | 41 | Canonical synthesizable RTL |
| `sw/` | 18 | V1.9 C reference driver and its host checks |
| `syn/` | 50 | FPGA OOC synthesis/implementation scripts, constraints and cited reports |
| `tests/` | 1 | Repository infrastructure tests (make v15-infrastructure) |
| `tools/` | 52 | DV, hardware-evidence and EDA automation scripts |
| `verification/` | 394 | DV platform: UVM, formal, directed, regression, inventory |

Top-level files: `.gitattributes`, `.gitignore`, `AGENTS.md`, `CHANGELOG.md`, `CODE_OF_CONDUCT.md`, `CONTRIBUTING.md`, `LICENSE`, `Makefile`, `README.md`, `SECURITY.md`.

Links inside the tree: `asic/dc` -> `synthesis`, `asic/fm` -> `lec`, `asic/gls/audit_baseline.py` -> `scripts/audit_baseline.py`, `asic/gls/build_release.py` -> `scripts/build_release.py`, `asic/gls/config/ef1/product.yaml` -> `../../../../configs/sku/ef1.yaml`, `asic/gls/config/mash11/product.yaml` -> `../../../../configs/sku/mash11.yaml`, `asic/gls/run_gls.py` -> `scripts/run_gls.py`, `asic/pt` -> `sta`, `docs/asic/THERMO5_V18_ASIC_FLOW_SUMMARY.md` -> `../../asic/release/signoff_summary/THERMO5_V18_ASIC_FLOW_SUMMARY.md`, `docs/asic/THERMO5_V18_DUAL_SKU_GLS_FINAL_REPORT.md` -> `../../asic/release/signoff_summary/THERMO5_V18_DUAL_SKU_GLS_FINAL_REPORT.md`, `docs/asic/THERMO5_V18_FINAL_PPA.md` -> `../../asic/release/signoff_summary/THERMO5_V18_FINAL_PPA.md`, `docs/asic/THERMO5_V18_OPEN_ISSUE_REGISTER.md` -> `../../asic/release/known_issues/THERMO5_V18_OPEN_ISSUE_REGISTER.md`, `docs/asic/THERMO5_V18_REPRODUCIBILITY_GUIDE.md` -> `../../asic/release/signoff_summary/THERMO5_V18_REPRODUCIBILITY_GUIDE.md`, `docs/asic/data/thermo5-v18-release-manifest.json` -> `../../../asic/release/manifest/thermo5-v18-release-manifest.json`, `docs/verification/THERMO5_V18_FINAL_VERIFICATION_SUMMARY.md` -> `../../asic/release/signoff_summary/THERMO5_V18_FINAL_VERIFICATION_SUMMARY.md`, `fpga/zu15eg/rtl/thermo5_qsfp_gt14_parent.sv` -> `../../../rtl/top/fpga/thermo5_qsfp_gt14_parent.sv`, `rtl/axis/dsm_async_fifo.sv` -> `../common/fifo/dsm_async_fifo.sv`, `rtl/axis/dsm_axis14_to_core8_cdc.sv` -> `../datapath/gearbox/dsm_axis14_to_core8_cdc.sv`, `rtl/axis/dsm_frame_power_ctrl.sv` -> `../control/dsm_frame_power_ctrl.sv`, `rtl/axis/dsm_reset_sync.sv` -> `../common/reset/dsm_reset_sync.sv`, `rtl/axis/dsm_xpm_async_fifo.sv` -> `../top/fpga/dsm_xpm_async_fifo.sv`, `rtl/dpd/dpd_memory_poly.v` -> `../datapath/dpd/dpd_memory_poly.v`, `rtl/dpd/dpd_memory_poly_core.v` -> `../datapath/dpd/dpd_memory_poly_core.v`, `rtl/dpd/dpd_poly.v` -> `../datapath/dpd/dpd_poly.v`, `rtl/dpd/dpd_vector16_memory_poly.sv` -> `../datapath/dpd/dpd_vector16_memory_poly.sv`, `rtl/dpd/dpd_vector_elastic_buffer.sv` -> `../datapath/dpd/dpd_vector_elastic_buffer.sv`, `rtl/dsm/singlebit/dsm_core_mash11.sv` -> `../../datapath/dsm/mash11/dsm_core_mash11.sv`, `rtl/frontend/dsm_frame_gain_vector.sv` -> `../datapath/dsm_frame_gain_vector.sv`, `rtl/gt/gt_tx_raw64_boundary.sv` -> `../rf_interface/gt_tx_raw64_boundary.sv`, `rtl/gt/gt_tx_user_bridge.sv` -> `../rf_interface/gt_tx_user_bridge.sv`, `rtl/gt/thermo5_raw64_continuous_tx.sv` -> `../rf_interface/thermo5_raw64_continuous_tx.sv`, `rtl/interp/dsm_interp_x2_centered_cubic_vector.sv` -> `../datapath/interpolation/dsm_interp_x2_centered_cubic_vector.sv`, `rtl/interp/dsm_interp_x2_polyphase_vector.sv` -> `../datapath/interpolation/dsm_interp_x2_polyphase_vector.sv`, `rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv` -> `../interface/axi_lite/thermo5_dpd_axi_lite_cfg.sv`, `rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv` -> `../datapath/dsm/experimental/ef2/tid32_cartesian_ef2_fs4_gt_tx.sv`, `rtl/tx_bandpass_if/tid32_cartesian_fs4_gt_tx.sv` -> `../datapath/dsm/ef1/tid32_cartesian_fs4_gt_tx.sv`, `rtl/tx_bandpass_if/tid32_mash11_weighted_pa_tx.sv` -> `../datapath/dsm/mash11/tid32_mash11_weighted_pa_tx.sv`, `rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv` -> `../core/tid32_thermo5_axi_lite_axis_frontend_tx.sv`, `rtl/tx_bandpass_if/tid32_thermo5_axis_frontend_tx.sv` -> `../interface/axis/tid32_thermo5_axis_frontend_tx.sv`, `rtl/tx_bandpass_if/tid32_thermo5_frontend_tx.sv` -> `../core/tid32_thermo5_frontend_tx.sv`, `rtl/tx_bandpass_if/tid32_thermo5_fs4_multipa_tx.sv` -> `../datapath/ti_duc/tid32_thermo5_fs4_multipa_tx.sv`, `syn/asic` -> `../asic/legacy_frozen`, `verification/uvm/formal` -> `../formal`, `verification/uvm/gls` -> `../../asic/gls/tb`, `verification/verif` -> `directed`.
<!-- END GENERATED: layout -->

## HDL inventory

<!-- BEGIN GENERATED: hdl -->
32 modules under `rtl/`; heuristic tops (defined, never instantiated in `rtl/`) are in the design index.

- `rtl/common/fifo/`: `dsm_async_fifo`
- `rtl/common/reset/`: `dsm_reset_sync`
- `rtl/control/`: `dsm_frame_power_ctrl`
- `rtl/core/`: `thermo5_vector_registered_ready_fifo`, `tid32_thermo5_axi_lite_axis_frontend_tx`, `tid32_thermo5_frontend_tx`
- `rtl/datapath/`: `dsm_frame_gain_vector`
- `rtl/datapath/dpd/`: `dpd_memory_poly`, `dpd_memory_poly_core`, `dpd_poly`, `dpd_sat_signed`, `dpd_vector16_memory_poly`, `dpd_vector_elastic_buffer`
- `rtl/datapath/dsm/ef1/`: `tid32_cartesian_fs4_gt_tx`
- `rtl/datapath/dsm/experimental/ef2/`: `tid32_cartesian_ef2_fs4_gt_tx`
- `rtl/datapath/dsm/mash11/`: `dsm_core_mash11`, `thermo5_mash11_core`, `thermo5_mash_cartesian_stage`, `thermo5_mash_fourplane_encoder`, `tid32_mash11_weighted_pa_tx`
- `rtl/datapath/gearbox/`: `dsm_axis14_to_core8_cdc`
- `rtl/datapath/interpolation/`: `dsm_interp_x2_centered_cubic_vector`, `dsm_interp_x2_polyphase_vector`
- `rtl/datapath/ti_duc/`: `tid32_thermo5_fs4_multipa_tx`
- `rtl/interface/axi_lite/`: `thermo5_dpd_axi_lite_cfg`
- `rtl/interface/axis/`: `tid32_thermo5_axis_frontend_tx`
- `rtl/rf_interface/`: `gt_tx_raw64_boundary`, `gt_tx_user_bridge`, `thermo5_raw64_continuous_tx`
- `rtl/top/asic/`: `thermo5_asic_tx_top`
- `rtl/top/fpga/`: `dsm_xpm_async_fifo`, `thermo5_qsfp_gt14_parent`
<!-- END GENERATED: hdl -->

## Role index

<!-- BEGIN GENERATED: roles -->
- **RTL / HDL source** (31): `rtl/datapath` 18, `rtl/rf_interface` 3, `rtl/top` 3, `rtl/common` 2, `rtl/core` 2, `rtl/interface` 2, `rtl/control` 1
- **build / EDA flow input** (77): `syn` 31, `asic/dft` 9, `filelists` 7, `asic/legacy_frozen` 6, `asic/power` 4, `asic/sta` 4, `asic/synthesis` 4, `asic/gls` 3, ...
- **constraints / power intent** (5): `asic/legacy_frozen` 2, `asic/constraints` 1, `fpga/thermo5_lp` 1, `fpga/zu15eg` 1
- **design / verification documentation** (224): `docs/verification` 92, `docs` 30, `verification/directed` 20, `docs/asic` 14, `docs/exec-plans` 12, `verification/uvm` 8, `asic/gls` 7, `fpga/zu15eg` 5, ...
- **evidence and data** (615): `docs/verification` 390, `docs/evidence` 189, `syn/out` 12, `asic/release` 11, `docs/asic` 10, `docs/exec-plans` 2, `docs/ai-native` 1
- **project artifact** (25): `asic/integration` 6, `fpga/zu15eg` 3, `syn/rtl` 3, `verification/inventory` 2, `.gitattributes` 1, `.gitignore` 1, `LICENSE` 1, `asic/constraints` 1, ...
- **project manifest** (4): `.github/workflows` 2, `configs/sku` 2
- **reference model** (27): `models/tx_bandpass_if` 14, `models/cartesian_dsm` 8, `models` 1, `models/bittrue` 1, `models/dpd` 1, `models/models` 1, `models/tx_analog_iq` 1
- **software** (17): `sw/thermo5_driver` 17
- **tool / automation script** (53): `tools/hw` 45, `tools/dv` 5, `tests/infrastructure` 1, `tools` 1, `tools/eda` 1
- **verification source** (367): `verification/uvm` 172, `verification/formal` 124, `verification/directed` 46, `verification/regression` 19, `integration/tests` 3, `asic/gls` 2, `integration/rf_stub` 1
<!-- END GENERATED: roles -->
