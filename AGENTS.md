# AGENTS.md

## Project purpose

V1.11 is the dual-SKU FPGA prototyping and software-validation branch.
EF1 and Pipelined MASH11 are the product SKUs; EF2 is experimental.
V1.10 ASIC release `2c81f4b` is frozen. Gate 2 `8cd311de` is the
offline-qualified half-rate SoC baseline (Generic FIFO, AXIS 62.5 MHz,
Core 109.375 MHz). Both SKUs passed half-rate board and A53 bare-metal
validation at `0236fbf1`. The [board report](fpga/zu15eg/gate3_closure/REPORT.md)
records the evidence and the repaired-image cold power-on check as NOT_RUN.

Read [PROJECT_INDEX](docs/PROJECT_INDEX.md), [RELEASE_MATRIX](docs/RELEASE_MATRIX.md)
and [RELEASE_READINESS_REPORT](docs/RELEASE_READINESS_REPORT.md) before work.
Preserve signed RTL, DV, ASIC constraints/evidence, software and Gate 0?3
build/deployment inputs. Keep local delivery archives and private board
collateral out of Git. Never use blanket cleanup of runs, release or
project source directories. Hardware acceptance requires physical evidence.

Main flows:

- MATLAB fixed-point and bit-true reference modeling
- Synthesizable Verilog/SystemVerilog RTL
- SystemVerilog XSim verification
- Thermo5 ZU15EG OOC synthesis and timing analysis
- OOC synthesis, timing, and resource analysis
- FPGA/RFSoC board-validation support

## Key Paths

- `rtl/`: synthesizable RTL and IP wrappers
- `models/`: fixed-point models, vector generation, and analysis scripts
- `verification/directed/`: simulation testbenches, vectors, and regression scripts
- `syn/`: OOC synthesis scripts and reports
- `fpga/`: board integration notes and local validation support
- `tools/hw/`: thermo5 coverage, report, and closure utilities
- `docs/`: specifications, status, plans, and handoff notes

Read the relevant source files before making changes. Do not infer behavior from file names only.

## Core Rules

- Keep all public project files in English.
- Do not commit passwords, tokens, licenses, server addresses, private account data, or restricted vendor/board collateral.
- Preserve MATLAB/RTL bit-true behavior unless a behavior change is explicitly requested.
- Do not change fixed-point width, signedness, scaling, rounding, truncation, saturation, reset state, update order, vector format, or latency silently.
- Keep RTL synthesizable and interfaces stable.
- Keep changes small, localized, and reviewable.
- Place shared UVM work under `verification/uvm/` and ASIC GLS-specific DV under `asic/gls/`.
- Do not add generated logs, waveform dumps, tool caches, or large temporary artifacts.

## Source Priority

When information conflicts, follow this order:

1. Latest user instruction
2. This file
3. Regression scripts and filelists
4. MATLAB bit-true reference
5. RTL implementation
6. Project documentation
7. Code comments

## Required Checks

After RTL changes:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\verification\directed\subsystem\tx_frontend\run_xsim_thermo5_i2_d1_axis.ps1 -VectorDir .\runs\uvm_thermo5_i2_d1\vectors
wsl -d Rocky-8.10 -- bash -ilc 'export VCS_HOME=/opt/Synopsys/vcs/V-2023.12-SP1; make -C verification/uvm/sim thermo5-vcs-regression THERMO5_OUT=/mnt/e/workspace/chip/dsm_ip/runs/thermo5_verify_<unique>'
```

After MATLAB or algorithm changes, regenerate the thermo5 oracle vectors and
rerun the directed XSim/UVM bit-true tests above.

After synthesis, timing, or resource changes:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\syn\run_ooc_thermo5_axil_control.ps1
```

If a required tool is unavailable, report it clearly. Never claim a check passed unless it was run.

## Documentation

When tracked project behavior, structure, verification evidence, or limitations change, update the relevant docs and `docs/UPDATE_LOG.md`.

Record:

- date and time
- changed files
- reason for change
- checks run
- remaining limitations

## Work Flow

For every task:

1. Read `docs/exec-plans/active/execution-frontier.md` and the relevant files.
2. Identify the source of truth.
3. Make the smallest safe change.
4. Run the required checks.
5. Update docs if needed.
6. Report the result with exact checks and remaining risks.

## Execution Frontier

`docs/exec-plans/active/execution-frontier.md` is the concise source of truth
for active execution state. Read it before work. Update it when a failure is
reproduced, a root cause is confirmed, an implementation or verification
milestone materially changes, work is paused/handed off, or the next action
changes. Move completed module plans to `docs/exec-plans/inactive/`; do not
use the frontier as a chat transcript.


## Navigation and current status

This branch is the thermo5-focused code view. The full multi-SKU source tree is
preserved on the `dsm_multi_sku_main` branch (the pre-2026-12 `main`). This branch carries the Thermo5 ASIC and FPGA interface work.

Read `docs/PROJECT_INDEX.md`, `docs/ai-native/repository-map.md`, `docs/ai-native/design-verification-index.md`, `docs/ai-native/commands.md`, and `docs/exec-plans/active/execution-frontier.md` before work.

- ASIC top: `thermo5_asic_tx_top`; SKU manifests: `configs/sku/`; filelists: `filelists/`.
- ASIC flows: `asic/synthesis/`, `asic/sta/`, `asic/lec/`, `asic/power/`, and `asic/dft/`.
- ASIC GLS and release: `asic/gls/README.md` and `asic/release/README.md`; run `make v18-gls` with the matching local cell model.
- Thermo5 DUT top: `tid32_thermo5_axis_frontend_tx`; optional AXI-Lite wrapper: `tid32_thermo5_axi_lite_axis_frontend_tx`.
- Active product DV: `verification/regression/README.md` and
  `verification/regression/TEST_INVENTORY.csv`. V1.3/V1.4 historical
  runners were retired in V1.9; the tag `thermo5-v1.9-sw-driver` keeps them. Formal harnesses and runners live in
  `verification/formal/`; `verification/uvm/formal` is a compatibility
  link for evidence paths.
- Thermo5 verification source of truth: `verification/uvm/sim/thermo5_sku_filelist.f`; directed XSim tests are under `verification/directed/`.
- ZU15EG thermo5 AXI-Lite OOC routed evidence is positive at 218.75 MHz under the modeled OOC constraints. Parent I/O budgets, system CDC/RDC, and physical board output remain outside that signoff.
- The `eda.yaml` and DC top for thermo3 are intentionally absent here; use the `dsm_multi_sku_main` branch for that design.
- `rtl/` is canonical RTL; `verification/directed/` is directed DV; `verification/uvm/` is thermo5 Linux UVM/formal; `syn/` and `fpga/` retain thermo5 integration flows; `models/` retains thermo5 reference models.

Before changes: run `git status`, preserve generated/vendor/PDK content, and update the frontier after each non-trivial flow. Required smoke commands are listed in `docs/ai-native/commands.md`. Never treat unavailable tools or intermediate reports as PASS.

- V1.11 FPGA build: `fpga/zu15eg/gate2/README.md`. Current board deployment
  starts at `fpga/zu15eg/README.md`. Preserve Gate 1A/1B constraints and
  golden-model dependencies used by Gate 2/3.
- Final release status and local-cache audit: `docs/RELEASE_MATRIX.md`
  and `docs/REPOSITORY_CLEANUP_AUDIT.md`.

## Migration status

- Physical migration map: `docs/exec-plans/active/physical-migration-map.json`.
- Canonical RTL DV is under `verification/`. ASIC GLS uses `asic/gls/tb/` and `asic/gls/tests/`. POSIX symlinks preserve legacy paths and the frozen release tag retains its evidence.
- Root commands: `make v15-infrastructure`, `make v15-core-regression`, and `make v15-asic-smoke`. See `docs/interface/THERMO5_DIGITAL_RF_INTERFACE_SPEC.md` for the RF boundary.
<!-- organize-chip-project:generated-end -->
