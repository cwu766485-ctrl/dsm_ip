# UVM Simulation Flow

Start dual-SKU workloads from [Product regression](../../regression/README.md).
V1.3/V1.4 campaign launchers were retired in V1.9 (tag `thermo5-v1.9-sw-driver`).

## One-command graduate-DV package

Current 2026-10-08 frozen-SKU status and exact remaining bins are maintained
in [`docs/verification/thermo5-reachability-closure-20261008.md`](../../../docs/verification/thermo5-reachability-closure-20261008.md)
and [`docs/verification/thermo5-frozen-sku-signoff-plan.md`](../../../docs/verification/thermo5-frozen-sku-signoff-plan.md).
The local current-source package passed at source digest
`0e1d0d9040bb4f7aba2905295cf7f117d432a2fdf1b2ebfe38300674ca1089f8`;
hosted CI for that dirty worktree and full raw code-coverage closure remain
open. Generic and real-XPM bit22 long streams have since passed 4,194,309
four-plane words; raw URG is 87.16%/80.12%, with bit23-and-higher and other
listed bins still open. Older dated score tables below describe their named
historical runs, not the latest bit22 report.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File dv/uvm/sim/run_thermo5_dv_package_wsl.ps1
```

The entry creates a unique `runs/` directory and executes fresh generic/XPM
baselines, exact interpolation and TID/counter coverage follow-ups, scoped
VC Formal with zero black boxes, and two historical commit-bug negative
controls. It emits a raw coverage summary, complete per-bit direction delta,
source/vector/binary hashes, seeds, VDB paths and unified checker/assertion
diagnostics. `-DryRun` plans commands without claiming a pass. Generate/stage
the baseline, payload-seed, endpoint and 2072-word plateau oracle sets first;
see `docs/verification/thermo5-dv-portfolio.md` for scope and prerequisites.

This directory is the Linux VCS/Verdi entry point for system-level verification.
Windows XSim scripts under `dv/verif/scripts/` are retained for local smoke runs;
they are not the signoff flow.

### Thermo5 packet-level constrained-random smoke

`make thermo5-tx-system-random` generates seeded Python bit-true vectors, then
runs the frozen AXI-Lite product configuration through the virtual packet
sequence. The initial qualification uses 100 56-word packet seeds plus 10
112-word streams (two 32-beat packets each). Each run has bounded 0–2-cycle
source gaps, randomized four-plane PA READY masks, a 16-beat prefill before
RUN, graceful STOP/drain, an accepted-transaction JSONL trace, and an
independent Python monitor-trace oracle check. Identity DPD remains the reset
image; this base suite does not randomize DPD coefficients, commits, or resets.
The trace oracle checks the accepted CDC samples against AXIS input, predicts
the 32-lane EF2 input from source data and the modeled frame configuration,
then checks the four-plane PA output. It reports the first divergent stage.

The runner stores seed parameters, accepted AXIS/AXI-Lite/PA trace hashes,
commands, per-seed logs, VCS databases, and an observed-event matrix under the
ignored `runs/thermo5_tx_system_random_phase_c/` directory. It stops on the
first unexpected underflow, bit mismatch, transaction-count error, predictor
mismatch, UVM error, or missing drain status. Its event matrix is supplementary
system-level evidence, not a substitute for URG Functional Coverage or the
separate DUT-only Code Coverage signoff.

The minimum campaign passed 100 56-word packet seeds plus 10 112-word streams
(110/110 VCS UVM and 110/110 Python trace-oracle replays). URG merged all
per-seed VDBs, but the reported percentages include mixed hierarchy and are
not DUT-only Raw/Adjusted signoff. Separate directed and randomized campaigns
cover legal one-tap DPD/gain/profile settings, COMMIT boundary timing, and
reset with a pending COMMIT. Their combined stage-replay and coverage status,
including the still-open long-frame STOP/backpressure pairing, is recorded in
the [`final integration closure report`](../../../docs/verification/thermo5-tx-final-integration-20261104.md).
The base campaign's
[`Phase C evidence report`](../../../docs/verification/thermo5-tx-phase-c-evidence.md)
retains its exact observed bins, commands, and SHA manifest.

Use smaller counts for a smoke run:

```sh
python3.12 dv/uvm/sim/run_thermo5_system_random.py --random-seeds 2 --long-seeds 1 --out runs/thermo5_tx_system_random_smoke
```

## Main Files

- `Makefile`: compile, run, coverage merge, and Verdi targets.
- `run_regression.py`: testcase/seed matrix, log checks, and CSV summaries.
- `run_ip_coverage_linux.sh`: short system-coverage regression.
- `run_ip_extended_regression_linux.sh`: 300-run stress regression.
- `run_ip_extended_coverage_linux.sh`: merge passing stress-run VDBs.
- `coverage/`: reviewed frozen-SKU coverage triage scripts and waivers.
- `thermo5_sku_filelist.f`: separate two-clock thermo5 subsystem target.
- `uvm_filelist.f`: original AXI-IP target. Each filelist selects only its
  own `env/`, `sequences/`, and `tests/` include directories; reusable
  protocol agents remain under `agent/`.

The AXI-IP flow writes generated output under `out/`; thermo5 writes under
`runs/uvm_thermo5_i2_d1/`. Both are ignored by Git.

## Thermo5 fault-injection controls

In the licensed Rocky/Linux shell, the isolated VCS-UVM mutation experiment
uses the staged MATLAB base vectors, compiles a clean baseline and three
one-fault full-chain variants, and stores source hashes/logs below a new
`runs/` directory. It does not modify canonical RTL:

```bash
python3.12 dv/uvm/sim/run_thermo5_fault_detection_vcs.py \
  --out-dir runs/thermo5_vcs_fault_injection_<unique-id>
```

The expected result is a clean bit-true baseline PASS and each mutant caught
by the UVM `BITTRUE` checker. A license or compile failure is an incomplete
experiment, not a detected fault. XSim controls are separate evidence and do
not substitute for this VCS-UVM run.

## Prerequisites

Use a Linux shell with VCS, URG, and Python 3.12 available. Tool licensing and
environment setup are site-specific and are intentionally not stored here.

## Common Commands

For the thermo5/2-tap/DPD1 subsystem, first generate MATLAB vectors using
`generate_thermo5_sku_vectors.ps1` on Windows, then in licensed Linux VCS:

```bash
make -C dv/uvm/sim thermo5-vcs-run UVM_SEED=1
make -C dv/uvm/sim thermo5-vcs-run UVM_SEED=2 THERMO5_EXTRA_ARGS=+STRESS_PA_READY
make -C dv/uvm/sim thermo5-vcs-regression
make -C dv/uvm/sim thermo5-vcs-multiseed
make -C dv/uvm/sim thermo5-coverage-merge
```

The thermo5 regression runs seven independent cases: normal four-plane
bit-true with PA stalls, a directed AXI valid-gap plus heavy PA-backpressure
case (interpolator stage holds, output holds, and empty-blocked observations),
FIFO full/backpressure and recovery, FIFO starvation
with expected sticky underflow, midstream reset and clean replay, a sweep of
five more CDC residual states at reset, and an illegal frame-start negative
assertion. The functional coverage component
reports event counts plus source/core covergroup percentages; tests require
their own event bins to be hit. The URG target requires all seven VDBs and
rejects an URG process that returns zero while reporting design-load errors.
The 2026-10-01 licensed six-case run merged the reports:
functional groups 100%, overall 86.59%, DUT hierarchy 85.94%, FSM 100%.
This is not full RTL coverage closure. A finite source has no end-of-stream
flag in this SKU; a sticky underflow after all source beats have arrived can
occur during downstream drain. Normal tests reject underflow before the final
source beat; the starvation test deliberately exercises the sticky error.

On 2026-10-03 the final seven-case generic and real-XPM regressions passed.
Their separate URG scores are 86.97% and 80.14% overall, respectively;
condition coverage is 78.72% and 69.83%. XPM includes vendor hierarchy.
Generate independent payloads with
`generate_thermo5_sku_vectors.ps1 -Seed <seed> -OutDir <runs/...>`; after
generating seeds 101/202/303 under
`runs/uvm_thermo5_payload_20261003/vectors_seed<seed>/`, run
`bash dv/uvm/sim/run_thermo5_payload_matrix.sh` in the licensed Linux
environment. It recompiles both FIFO targets and checks all three MATLAB
payloads against their own four-plane golden vectors. See the coverage record
for exact open instance/bin dispositions.

`thermo5-vcs-multiseed` additionally runs PA-stall bit-true and FIFO-boundary
tests for seeds 11 through 20 (20 passing simulations). The directed full-chain
XSim launcher supports `-XpmFifo`; seeds 7/8/9 passed with the vendor FIFO
model and ready stalls. To compile and run the same seven UVM scenarios with the
real vendor XPM simulation model (not the portable FIFO fallback), use:

```bash
make -C dv/uvm/sim thermo5-vcs-regression \
  THERMO5_FIFO_IMPL=xpm THERMO5_XPM_ROOT=<Vivado-install-root>
make -C dv/uvm/sim thermo5-coverage-merge \
  THERMO5_FIFO_IMPL=xpm THERMO5_XPM_ROOT=<Vivado-install-root>
```

On 2026-10-03 both commands passed using VCS V-2023.12-SP1 and Vivado
2024.1 XPM sources. XPM artifacts live in `runs/uvm_thermo5_i2_d1_xpm/`;
generic artifacts remain separate. XPM URG functional groups are 100%;
vendor-internal coverage makes its overall score incomparable with generic.
The current eight-VDB merge also includes the independent extreme-input
seed-404 bit-true test. Run it against the matching compiled FIFO variant,
then pass its VDB with
`THERMO5_URG_EXTRA_VDBS=<runs/.../cov_thermo5_sku_bittrue_test_seed404.vdb>`
to `thermo5-coverage-merge`. Generic overall/condition/toggle coverage is
87.20/79.79/84.20%; XPM is 80.16/69.68/81.56% including vendor hierarchy.
The XSim vendor test also passed seed 10 with
14 PA stalls. This is still simulation evidence, not hardware GT/PA signoff.

## Optional AXI-Lite configuration wrapper

  The software-controlled wrapper uses a separate UVM build from the frozen
  parallel-configuration top. The AXI-Lite regression runs the positive
  register/mailbox/bit-true test, expected illegal-frame and mailbox-corruption
  assertion tests, and a separate elaboration-time parameter-guard test. The
  positive test also probes the coefficient-read helper default arm and covers
  response-ready-before-valid, zero-strobe writes, and AR backpressure behind
  an outstanding R response. Run it for each FIFO model:

```bash
make -C dv/uvm/sim thermo5-axil-vcs-regression \
  THERMO5_FIFO_IMPL=generic \
  THERMO5_OUT=./runs/<unique-generic-run>
make -C dv/uvm/sim thermo5-axil-vcs-regression \
  THERMO5_FIFO_IMPL=xpm THERMO5_XPM_ROOT=/mnt/d/Xilinx/Vivado/2024.1 \
  THERMO5_OUT=./runs/<unique-xpm-run>
```

  On 2026-10-12 the current three-VDB AXI-Lite integration merge passed for
  generic and XPM. Both merged functional covergroups are 100%. The AXI-Lite
  config module measured line99.38%, condition95.95%, toggle33.50%, and
  branch97.50%; a separate negative elaboration test hit `MAX_TAPS=0` and `5`.
  This does not establish 100% RTL code coverage. The full-hierarchy aggregate
  is a targeted three-test view, not the full thermo5 SKU regression, and the
  XPM view includes vendor hierarchy. Keep functional, code, assertion/fault
  injection, and system-signoff claims distinct. Test classes are under
  `verification/uvm/tests/thermo5/` (base, datapath, flow_control, reset); exact evidence
  and remaining bins are in
  `docs/verification/thermo5-axil-code-coverage-closure-20261012.md`.

  The Vivado UVM replay also supports a legal coefficient-payload CDC case
  (inactive taps vary while tap0 remains identity), with exact mailbox/pending/
  active image checks and reset restoration:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\dv\uvm\sim\run_thermo5_axil_xsim.ps1 -CoefficientTransport
powershell -NoProfile -ExecutionPolicy Bypass -File .\dv\uvm\sim\run_thermo5_axil_xsim.ps1 -XpmFifo -CoefficientTransport
```

  This is a functional UVM test in XSim; it is not VCS/URG code-toggle
  closure. Re-run in licensed VCS and merge the resulting VDB before claiming
  coefficient transport toggle bins closed.

The original AXI-IP regression remains a different DUT top:

From the repository root:

```bash
make -C dv/uvm/sim check-tools
make -C dv/uvm/sim vcs PYTHON=python3.12 COVERAGE=1
make -C dv/uvm/sim vcs-run-only \
  UVM_TESTNAME=dsm_system_closure_test UVM_SEED=1 COVERAGE=1
```

Run the short closure suite:

```bash
bash dv/uvm/sim/run_ip_coverage_linux.sh
```

Run and merge the extended suite:

```bash
bash dv/uvm/sim/run_ip_extended_regression_linux.sh
bash dv/uvm/sim/run_ip_extended_coverage_linux.sh
```

## Optional Windows-to-Linux Bridge

The `*_bridge.ps1` scripts only copy a Linux command into a user-managed shared
folder. They never implement verification logic. Pass the folder explicitly:

```powershell
.\dv\uvm\sim\run_ip_extended_regression_bridge.ps1 `
  -BridgeRoot 'D:\shared\dsm_uvm_bridge'
```

The Linux-side bridge is local infrastructure and must not be committed.

## Focused runners

These runners have no Make target. Each one qualifies a single behavior:

| Runner | Purpose |
| --- | --- |
| `run_thermo5_axil_starvation.py` | Expected-underflow qualification on the AXI-Lite product |
| `run_thermo5_xpm_fwft_edge_sweep.sh SIMV VECTORS OUT_DIR` | XPM FWFT FIFO edge sweep on an existing build |
| `run_thermo5_round22_directed.py` | EF2 (experimental) public-interface phase cases |
| `run_thermo5_interp1_empty_blocked.sh` | Generic-FIFO interp1 empty/blocked bin (also in `tools/rocky-bridge.tasks.json`) |

## Pass Criteria

A run is accepted only when all of the following hold:

1. The simulator exits with status zero.
2. `UVM_ERROR` and `UVM_FATAL` are zero.
3. The test completion marker is present.
4. Bit-true tests drain all expected transactions.

The regression parser rejects a run that satisfies only the process exit-code
check.
