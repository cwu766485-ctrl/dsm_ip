# Design and verification index

The current two-SKU UVM, coverage and formal record is in
[Product Metrics](../evidence/PRODUCT_METRICS.md). The historical campaigns
below apply to their reported configurations.

## Thermo5 DV consolidation

The active dual-SKU entry points and test inventory are under
[verification/regression](../../verification/regression/README.md).
The [verification overview](../../verification/README.md) locates the
UVM roles, Formal proof sources and historical campaign launchers.


## V1.8 ASIC verification

- Product config and source selection: `configs/sku/` and `filelists/`.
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

This index separates design, verification, flow, and protected boundaries so an agent can choose the correct evidence.

Sections between `GENERATED` markers are rebuilt from tracked files by
`tools/dv/build_ai_native_docs.py`; edit only the text outside them.

## Design

<!-- BEGIN GENERATED: design -->
| SKU | Config | Architecture | FPGA top | ASIC top | Filelists |
| --- | --- | --- | --- | --- | --- |
| Thermo5-EF1 | `configs/sku/ef1.yaml` | EF1 | `tid32_thermo5_axis_frontend_tx` | `thermo5_asic_tx_top` | fpga_parallel: filelists/ef1_fpga.f, asic: filelists/ef1_asic.f |
| Thermo5-MASH11 | `configs/sku/mash11.yaml` | MASH 1-1 | `tid32_thermo5_axis_frontend_tx` | `thermo5_asic_tx_top` | fpga_parallel: filelists/mash11_fpga.f, asic: filelists/mash11_asic.f |

Filelists: `filelists/common.f`, `filelists/ef1_asic.f`, `filelists/ef1_backend.f`, `filelists/ef1_fpga.f`, `filelists/mash11_asic.f`, `filelists/mash11_backend.f`, `filelists/mash11_fpga.f`, `verification/uvm/sim/thermo5_sku_filelist.f`.
<!-- END GENERATED: design -->

## Verification

<!-- BEGIN GENERATED: verification -->
Regression entry points (`verification/regression/`):

- `verification/regression/audit_v18_regression_logs.py`: Recount unexpected diagnostics from manifest-bound Thermo5 simulator logs.
- `verification/regression/compare_product_runs.py`: Compare the four native product regression populations after a DV refactor.
- `verification/regression/merge_product_scenarios.py`: Report four product URG populations from the base and accepted expansions.
- `verification/regression/merge_v18_candidate_coverage.py`: Extend four native V1.8 coverage populations with accepted scoped cases.
- `verification/regression/merge_v18_product_functional.py`: Refresh the frozen portfolio groups with accepted consolidation coverage.
- `verification/regression/report_v18_code_closure.py`: Compare four raw URG populations and qualify exact, unapproved code waivers.
- `verification/regression/report_v18_product_functional_coverage.py`: Compare the frozen and refreshed native product covergroups without exclusions.
- `verification/regression/run_product_scenarios.py`: Run the five Thermo5 randomized scenario families with separate native URG evidence.
- `verification/regression/run_stimulus_integrity_qualification.py`: Qualify the stimulus checker with real sequencers, drivers, and pins.
- `verification/regression/run_supplementary_cases.py`: Run product tests that sit outside the 78-case base suite.
- `verification/regression/run_v18_candidate_targets.py`: Replay scoped code-coverage targets and a separate negative control.
- `verification/regression/run_v18_cov100_targets.py`: Run targeted legal VCS/UVM scenarios to close remaining reachable code bins.
- `verification/regression/run_v18_dpd_gap_targets.py`: Fill the named AXI-Lite DPD arithmetic cross holes on the two product SKUs.
- `verification/regression/run_v18_gate3.py`: Run independently seeded AXI-Lite product workloads with the frozen bit-true oracle.
- `verification/regression/run_v18_pa_sample_qualification.py`: Qualify the pin-sample-to-scoreboard path on both frozen product SKUs.
- `verification/regression/run_v18_product_refresh.py`: Build and measure independent current EF1 and pipelined MASH11 simulations.
- `verification/regression/run_v18_stateful_lifecycle.py`: Run the dual-SKU, multi-epoch software lifecycle against bit-true vectors.
- `verification/regression/run_v19_sw_driver.py`: Run the V1.9 C reference-driver suite on both product SKUs.

- UVM: 53 test classes in `verification/inventory/DV_TEST_INVENTORY.csv`; sources in `verification/uvm/sim/thermo5_sku_filelist.f`.
- Formal: 66 harness files and 56 runners under `verification/formal/`.
- Directed: 23 testbenches under `verification/directed/`.
- Gate level: `asic/gls/` (testbench, tests, scripts).
- Software: `sw/thermo5_driver/` (host checks and DPI-C regression via `make dv-sw`).
<!-- END GENERATED: verification -->

## Constraints and flow

<!-- BEGIN GENERATED: flow -->
Constraints:

- `asic/constraints/thermo5_asic_tx_top.sdc`
- `asic/legacy_frozen/thermo5_frozen.sdc`
- `asic/legacy_frozen/thermo_frontend_dc.sdc`
- `fpga/thermo5_lp/constraints.xdc`
- `fpga/zu15eg/constraints/thermo5_qsfp_gt14_parent.xdc`

Flow scripts by area: `Makefile` 1, `asic` 1, `asic/constraints` 1, `asic/dft` 9, `asic/gls` 4, `asic/integration` 1, `asic/lec` 2, `asic/legacy_frozen` 6, `asic/power` 4, `asic/sta` 6, `asic/synthesis` 4, `filelists` 7, `fpga/thermo5_lp` 2, `fpga/zu15eg` 1, `sw/thermo5_driver` 1, `syn` 31.
<!-- END GENERATED: flow -->

## Heuristic HDL tops

<!-- BEGIN GENERATED: tops -->
Modules defined under `rtl/` and instantiated nowhere else in `rtl/`. The product tops come from the SKU table above; confirm others against the filelists before compiling.

- `dpd_memory_poly`, `dpd_poly`, `dpd_vector_elastic_buffer`, `dsm_core_mash11`, `thermo5_asic_tx_top`, `thermo5_qsfp_gt14_parent`, `tid32_thermo5_axis_frontend_tx`
<!-- END GENERATED: tops -->
