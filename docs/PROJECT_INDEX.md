# DSM project index

Current branch: `dsm_v1.11_fpga_prototyping_software_validation`.
See the [release matrix](RELEASE_MATRIX.md), [board validation report](../fpga/zu15eg/gate3_closure/REPORT.md)
and [execution frontier](exec-plans/active/execution-frontier.md).

| Area | Canonical source or command | Status / role |
| --- | --- | --- |
| Requirements | [SPEC](SPEC.md), [VPLAN](VPLAN.md) | Frozen product contract |
| RTL / SKU selection | [EF1](../configs/sku/ef1.yaml), [MASH11](../configs/sku/mash11.yaml), [filelists](../filelists), [rtl](../rtl) | EF1 arch 1, pipelined MASH11 arch 3; Generic FIFO; EF2 experimental |
| ASIC | [ASIC entry](../asic/README.md), [release inputs](../asic/release_inputs.py), [release](../asic/release/README.md) | V1.10 pre-layout signoff; `thermo5_asic_tx_top` |
| UVM / DV | [regression](../verification/regression/README.md), [inventory](../verification/regression/TEST_INVENTORY.csv), [UVM](../verification/uvm/README.md), [compile list](../verification/uvm/sim/thermo5_sku_filelist.f) | `make dv-help`, `make dv-regression`, `make dv-random`, `make dv-checker` |
| Directed tests | [directed](../verification/directed/README.md), [subsystem](../verification/directed/subsystem/README.md) | XSim and directed subsystem/block checks |
| Formal | [formal](../verification/formal/README.md) | `make dv-formal`; scoped VC Formal |
| GLS | [GLS](../asic/gls/README.md) | `make v18-gls`, `make v18-gls-sdf`; licensed local cell model and pre-layout SDF |
| Software | [driver](../sw/thermo5_driver), [example](../sw/thermo5_driver/examples/tx_basic.c), [V1.9 evidence](verification/v19-sw/REPORT.md) | `make dv-sw`; 160-run frozen VCS/DPI regression |
| MATLAB | [models](../models/README.md), [frontend vector generator](../models/tx_bandpass_if/gen_tid32_thermo5_frontend_bittrue_vectors.m) | Fixed-point/reference and historical algorithm experiments |
| Python reference | [UVM reference](../verification/uvm/refmodel/python/README.md), [Gate 1A golden](../fpga/zu15eg/gate1a/golden.py), [Gate 3 oracle](../fpga/zu15eg/gate3/oracle.py) | Independent bit-true comparisons |
| CI / infrastructure | [Makefile](../Makefile), [CI](../.github/workflows/thermo5-dv.yml), [hygiene](../.github/workflows/repo-hygiene.yml), [tests](../tests/infrastructure) | `make dv-check`, `make v15-infrastructure`; mixed static and licensed flows |
| FPGA Gate 0/1 | [clock plan](../fpga/zu15eg/ZU15EG_CLOCK_TREE_SPEC.md), [Gate 1A](../fpga/zu15eg/gate1a/README.md), [Gate 1B](../fpga/zu15eg/gate1b/README.md) | Shared constraints, diagnostic implementation/golden dependencies |
| FPGA Gate 2 | [SoC build](../fpga/zu15eg/gate2/README.md), [evidence](verification/v111-gate2/REPORT.md) | Signed dual half-rate SoC images; separate offline MIG example |
| FPGA Gate 3 closure | [deployment entry](../fpga/zu15eg/README.md), [board report](../fpga/zu15eg/gate3_closure/REPORT.md) | Dual-SKU half-rate board and A53 bare-metal validation complete. Repaired-image cold power-on remains NOT_RUN |
| FPGA Gate 3 pre-board baseline | [manual](../fpga/zu15eg/gate3/BRINGUP.md), [VPlan](../fpga/zu15eg/gate3/VPLAN.md), [evidence](verification/v111-gate3-ready/evidence.json) | Frozen v1.0 deployment kit and pre-board audit evidence |

The POSIX compatibility entries `dv` and `matlab` point to current paths;
Windows checkouts may represent them as link-text files. Preserve the
compatibility links, historical snapshots and experiments needed to reproduce
older results. The full pre-2026-12 multi-SKU tree lives on
`dsm_multi_sku_main`. Older ASIC/DV documentation retains its release scope.
Use the [cleanup audit](REPOSITORY_CLEANUP_AUDIT.md) before retiring anything.
