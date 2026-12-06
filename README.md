# thermo5 Digital Transmitter IP

## V1.8 ASIC Academic/Portfolio Release

The Thermo5 digital ASIC products are EF1 and MASH11. The V1.8
implementation pair is Round 1 EF1 Post-DFT and sized MASH11 Post-DFT.
DFT remains `DFT_QUALIFICATION_COMPLETE_OPEN`. Run `make v18-gls` with
the licensed cell model and the hash-checked candidate artifacts, as
described in the [reproducibility guide](asic/release/signoff_summary/THERMO5_V18_REPRODUCIBILITY_GUIDE.md).

- [Release manifest](asic/release/manifest/thermo5-v18-release-manifest.json)
- [Dual-SKU GLS report](asic/release/signoff_summary/THERMO5_V18_DUAL_SKU_GLS_FINAL_REPORT.md)
- [PPA comparison](asic/release/signoff_summary/THERMO5_V18_FINAL_PPA.md)
- [Verification summary](asic/release/signoff_summary/THERMO5_V18_FINAL_VERIFICATION_SUMMARY.md)
- [ASIC implementation report](asic/release/signoff_summary/THERMO5_V18_ASIC_FLOW_SUMMARY.md)
- [Open issue register](asic/release/known_issues/THERMO5_V18_OPEN_ISSUE_REGISTER.md)

### R0 engineering follow-up

The R0 audit binds EF1 and MASH11 evidence to their exact Post-DFT
netlists. PrimeTime exported a slow- and fast-corner pre-layout SDF per
SKU. VCS SDF annotation, Min/Max timing GLS, and direct Golden RTL to
Post-DFT LEC remain open. The issue register tracks the Generic AFIFO
CDC/RDC review and FIFO electrical closure.
[R0 signoff matrix](asic/release/signoff_summary/FRONTEND_SIGNOFF_MATRIX.md)
[R0 open issues](asic/release/known_issues/OPEN_ISSUES_REGISTER.csv)
[Release and GitHub status](asic/release/README.md#github-publication-snapshot)

## V1.6.1 ASIC handoff

EF1 and MASH11 use the audited clock-gated Verilog, DDC, SDC and SVF
by default. This pre-layout release is **APPROVED_FOR_DFT_HANDOFF**.
The original V1.6 implementation remains the PPA reference under
`thermo5-v1.6-original-baseline`. See the [ASIC flow](asic/README.md)
and the [release manifest](docs/asic/data/thermo5-v16p1-release-manifest.json).

## V1.7 lightweight DFT

Both products have pre-layout scan candidates. The
[DFT Lite final report](docs/asic/THERMO5_V17_DFT_LITE_FINAL_REPORT.md) and
[Round 2 release manifest](docs/asic/data/thermo5-v17-dft-lite-release-manifest.json)
record the qualification results, open checks, and candidate hashes.
The [V1.8 GLS handoff](docs/asic/THERMO5_V18_GLS_HANDOFF.md) describes
the netlists, mode constraints and representative tester files.

## V1.5 ASIC integration

EF1 and four-plane MASH11 use a shared AXI-Lite digital core and separate
compile-time ASIC filelists. EF2 remains available for experiments.

| Location | Role |
| --- | --- |
| `rtl/core/`, `rtl/datapath/` | Shared and SKU-specific synthesizable RTL |
| `rtl/top/asic/`, `rtl/top/fpga/` | ASIC raw RF boundary and FPGA parent |
| `configs/sku/`, `filelists/` | EF1/MASH11 parameters and source sets |
| `models/`, `verification/` | MATLAB models and existing UVM, Formal and directed tests |
| `integration/rf_stub/`, `integration/tests/` | Ideal serializer and ASIC bit-true smoke |
| `asic/legacy_frozen/`, `syn/` | Historical ASIC flow and FPGA implementation |

Run from the repository root with VCS available and Python 3.12.

```sh
make v15-infrastructure
make v15-core-regression V15_OUT="$PWD/runs/v15_core"
make -j2 v15-asic-smoke V15_OUT="$PWD/runs/v15_asic"
```

The [Digital/RF contract](docs/interface/THERMO5_DIGITAL_RF_INTERFACE_SPEC.md)
defines output packing, weight profiles, word clocks, safe output, and
Round 2 timing inputs. The [Round 1 report](docs/asic/THERMO5_V15_ROUND1_REPORT.md)
lists current validation and historical evidence limits. Existing `dv`,
`matlab`, `syn/asic` and selected RTL aliases preserve POSIX entry paths.

This branch contains the thermo5 digital transmitter RTL, its verification
environment, and the scripts/evidence needed to reproduce its digital checks.
The full multi-SKU repository remains on `main`; this branch intentionally
excludes unrelated transmitter architectures and board applications.

## Frozen verification target

- Device target for FPGA OOC: `xczu15eg-ffvb1156-2-i`.
- AXI-Stream source clock: 125 MHz; core clock: 218.75 MHz.
- Input: 14 complex samples per AXI beat, packed into signed 16-bit I/Q lanes.
- Gearbox: 14:8 asynchronous FIFO/gearbox, preserving sample order and frame
  alignment while crossing into the core clock domain.
- Datapath: frame gain -> two x2 polyphase interpolation stages -> configurable
  memory-polynomial DPD wrapper (frozen regression SKU uses identity DPD) ->
  32-lane Cartesian TIDSM -> four synchronous 64-bit PA-code planes.
- Frozen SKU: `INTERP_TAPS=2`, `DPD_MAX_TAPS=1`, identity coefficient, XPM FIFO
  for the prospective GT parent; generic and XPM FIFO are both verified.

## Verification entry points

Generate the 56-word independent MATLAB reference vectors:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\dv\uvm\sim\generate_thermo5_sku_vectors.ps1 `
  -OutDir .\runs\uvm_thermo5_i2_d1\vectors -Words 56
```

Run the directed XSim full-chain bit-true test:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\dv\verif\scripts\run_xsim_thermo5_i2_d1_axis.ps1 `
  -VectorDir .\runs\uvm_thermo5_i2_d1\vectors
```

The VCS/UVM regression, AXI-Lite configuration tests, coverage merge, and
scoped formal scripts are under `dv/uvm/sim/` and `dv/uvm/formal/`. For XPM
simulation, set `THERMO5_XPM_ROOT` to the local Vivado installation. Licensed
tool installations and generated vectors/logs are intentionally not committed.

For Rocky WSL with the licensed VCS installation, run the frozen regression
from an interactive login shell so its license environment is loaded:

```powershell
wsl -d Rocky-8.10 -- bash -ilc 'export VCS_HOME=/opt/Synopsys/vcs/V-2023.12-SP1; make -C dv/uvm/sim thermo5-vcs-regression THERMO5_OUT=/mnt/e/workspace/chip/dsm_ip/runs/thermo5_verify_<unique>'
```

Add `THERMO5_FIFO_IMPL=xpm THERMO5_XPM_ROOT=/mnt/d/Xilinx/Vivado/2024.1` for
the XPM implementation. Choose a new output directory for each run.

## Timing evidence boundary

The latest thermo5 AXI-Lite OOC route on ZU15EG reported
WNS/TNS/WHS/THS = `+0.198/0.000/+0.018/0.000 ns` at 218.75 MHz under the
modeled OOC constraints. This is not parent-level I/O, board, GT CDC/RDC, or
measured RF-output signoff. See `docs/exec-plans/active/execution-frontier.md`
and `docs/UPDATE_LOG.md` for the exact reports and remaining limitations.
