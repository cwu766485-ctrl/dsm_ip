# Command index

For the current EF1 and Pipelined MASH11 evidence refresh, use the
[reproduction commands](../evidence/PRODUCT_EVIDENCE_AUDIT.md#reproduction).
The recipes below retain their original stage and configuration scopes.

## Thermo5 DV consolidation

The active dual-SKU entry points and test inventory are under
[verification/regression](../../verification/regression/README.md).
The [verification overview](../../verification/README.md) locates the
UVM roles, Formal proof sources and historical campaign launchers.


## V1.8 ASIC release entry

Use `make v18-gls` for both final Post-DFT candidates. The
[reproducibility guide](../../asic/release/signoff_summary/THERMO5_V18_REPRODUCIBILITY_GUIDE.md)
has the local model, portable handoff, input audit and package commands.

## V1.5 operational entry

- Official SKU configuration lives in `configs/sku/{ef1,mash11}.yaml`.
- ASIC Top is `rtl/top/asic/thermo5_asic_tx_top.sv`. Canonical sources enter
  through `filelists/{ef1,mash11}_{asic,fpga}.f`.
- The RF contract is `docs/interface/THERMO5_DIGITAL_RF_INTERFACE_SPEC.md`.
- Run `make v15-infrastructure`, `make v15-core-regression`, or
  `make v15-asic-smoke` from the project root.
- Formal and directed verification live under `verification/`. V1.4
  evidence retains its revision-bound identifiers.

Only commands evidenced by repository text are listed. Validate environment and source revision before execution.

## Thermo5 EF2 current-source Linux signoff

On a licensed Synopsys Linux host, use a fresh ignored `runs/` directory for
each source revision. The current signoff covers the centered-cubic, EF2
configuration (`ORDER=2`, `STEP=5120`) and keeps Generic FIFO, AXI-Lite
STOP/restart, long-frame qualification, pair-look-ahead experiment, and
formal outputs in separate subdirectories. The licensed GitHub Actions job
uses the same flows and uploads their manifests, logs, selected URG reports,
and vectors as a commit-named artifact.

```bash
python3.12 verification/uvm/refmodel/python/generate_thermo5_frontend_vectors.py \
  --output-dir runs/thermo5_ef2_signoff_REVISION/vectors/generic \
  --words 56 --seed 610216 --interp-mode centered_cubic \
  --tidsm-order 2 --step 5120 \
  --frame-start-words 1,15,36 --frame-gains 16384,14336,12288
make -C verification/uvm/sim thermo5-vcs-regression PYTHON=python3.12 \
  THERMO5_CENTERED_CUBIC=1 THERMO5_TIDSM_ORDER=2 THERMO5_STEP=5120 \
  THERMO5_FIFO_IMPL=generic \
  THERMO5_VECTORS="$PWD/runs/thermo5_ef2_signoff_REVISION/vectors/generic" \
  THERMO5_OUT="$PWD/runs/thermo5_ef2_signoff_REVISION/generic_vcs"
make -C verification/uvm/sim thermo5-coverage-merge \
  THERMO5_OUT="$PWD/runs/thermo5_ef2_signoff_REVISION/generic_vcs"
make -C verification/uvm/sim thermo5-axil-stop-restart-vcs-run PYTHON=python3.12 \
  THERMO5_STOP_RESTART_TIDSM_ORDER=2 THERMO5_STOP_RESTART_STEP=5120 \
  THERMO5_STOP_RESTART_VECTORS="$PWD/runs/thermo5_ef2_signoff_REVISION/vectors/stop_restart" \
  THERMO5_OUT="$PWD/runs/thermo5_ef2_signoff_REVISION/stop_restart_vcs"
make -C verification/uvm/sim thermo5-ef2-qualification PYTHON=python3.12 \
  THERMO5_OUT="$PWD/runs/thermo5_ef2_signoff_REVISION/qualification_vcs" \
  THERMO5_EF2_SUSTAINED_VECTORS="$PWD/runs/thermo5_ef2_signoff_REVISION/vectors/qualification/sustained" \
  THERMO5_EF2_RANDOM_VECTORS="$PWD/runs/thermo5_ef2_signoff_REVISION/vectors/qualification/random" \
  THERMO5_EF2_EXTREME_VECTORS="$PWD/runs/thermo5_ef2_signoff_REVISION/vectors/qualification/extreme"
make -C verification/uvm/sim thermo5-ef2-pair-vcs \
  THERMO5_EF2_PAIR_OUT="$PWD/runs/thermo5_ef2_signoff_REVISION/pair_lookahead_vcs"
make -C verification/uvm/sim thermo5-ef2-serdes-vcs PYTHON=python3.12 \
  THERMO5_EF2_SERDES_DIR="$PWD/runs/thermo5_ef2_signoff_REVISION/serdes_vcs"
make -C verification/uvm/sim thermo5-gt-parent-link-fault-vcs \
  GT_PARENT_FAULT_OUT="$PWD/runs/thermo5_ef2_signoff_REVISION/gt_parent_fault_vcs"
PATH=/opt/Synopsys/vc_formal/V-2023.12-SP2/bin:$PATH \
  python3.12 verification/uvm/formal/run_thermo5_scoped_formal.py \
  --jobs ef2 ef2_pair --out-dir runs/thermo5_ef2_signoff_REVISION/formal
PATH=/opt/Synopsys/vc_formal/V-2023.12-SP2/bin:$PATH \
  python3.12 verification/uvm/formal/run_thermo5_cdc_default_branch_fpv.py \
  runs/thermo5_cdc_default_branch_review
```

`package_thermo5_linux_signoff.py` cross-checks that the current Git SHA,
Generic and qualification manifests, and formal report all agree, verifies
required log markers and functional crosses, and hashes the reviewable
evidence, including all generated regression vector sets. It also requires the EF2 four-PA serializer loopback and the
vendor-neutral GT-parent link-loss/recovery test. The parent test uses a
controllable GT simulation replacement; it is not a GT Wizard model run. This
signoff does not close XPM/GT Wizard, FPGA routed timing/PPA, complete code
coverage, behavioral-model calibration, or physical QAM256 BER.

## Thermo5 Linux reference and interpolation benchmark

From `verification/uvm/refmodel/python/`, Python 3 can generate the frozen thermo5
four-plane vectors without MATLAB and run the interpolation and link screens:

```bash
python3 -m unittest discover -s tests -v
python3 generate_thermo5_frontend_vectors.py --output-dir ../../../../runs/thermo5_python_vectors --interp-mode centered_cubic --interp-taps 2 --tidsm-order 2 --step 5120
python3 benchmark_thermo5_interp.py --symbols 64 --seed 20261022
python3 benchmark_thermo5_gt.py --words 56 --seed 20261023 --ber 1e-3
python3 benchmark_thermo5_link.py --symbols 64 --seed 20261023 --json ../../../../runs/thermo5_link_benchmark/summary.json
python3 benchmark_thermo5_architecture.py --symbols-per-seed 8 --development-seed-count 2 --seeds 20261024,20261025,20261026,20261027,20261028 --json ../../../../runs/thermo5_architecture_ab_20261024/summary.json --psd-csv ../../../../runs/thermo5_architecture_ab_20261024/psd.csv
python3 ../../../../asic/legacy_frozen/check_thermo5_frozen_config.py
```

From the repository root, run the raw four-plane TID to OFDM receiver
benchmark (this is Python waveform analysis, not FPGA PPA or timing):

```bash
for seed in 101 307 503; do
  PYTHONPATH=verification/uvm/refmodel/python python3 verification/uvm/refmodel/python/benchmark_thermo5_tid_receiver.py \
    --seed "$seed" --symbols 8 --rms-drive 0.10 \
    --candidates rtl2,centered_cubic \
    --json "runs/thermo5_tid_receiver_20261024/seed${seed}.json"
done
```

## Thermo5 TX final Phase 0/1 Linux closure studies

The final closure A/B uses a common QAM256 waveform, 4 development seeds,
4 disjoint held-out seeds, 12 symbols per seed, RMS 0.10, a 4097-tap receiver,
and matched digital/nominal/stress measurement. The four primary architecture
cells use STEP 5120; first-order STEP 7168 is a separate sensitivity point.
The study emits per-seed JSON/CSV, PSD data, and a held-out constellation.
Fitted DPD candidates are trained only on development seeds, then evaluated on
the same four held-out seeds; they are not product defaults.

```bash
mkdir -p runs/thermo5_tx_final_ablation
(cd verification/uvm/refmodel/python && python3.12 -m unittest discover -s tests -v)
python3.12 verification/uvm/refmodel/python/benchmark_thermo5_arch_ablation.py \
  --development-seeds 271001,271003,271005,271007 \
  --heldout-seeds 281001,281003,281005,281007 \
  --symbols 12 --rms-drive 0.10 --rx-fir-taps 4097 \
  --first-order-steps 5120,7168 --jobs 4 \
  --json runs/thermo5_tx_final_ablation/summary.json \
  --summary-csv runs/thermo5_tx_final_ablation/summary.csv \
  --psd-csv runs/thermo5_tx_final_ablation/psd.csv \
  --constellation-svg runs/thermo5_tx_final_ablation/constellation.svg
python3.12 verification/uvm/refmodel/python/fit_thermo5_dpd_ila.py \
  --seeds 271001,271003,271005,271007 --symbols 12 --rms-drive 0.10 \
  --json runs/thermo5_tx_final_ablation/dpd_ila_fit.json
python3.12 verification/uvm/refmodel/python/benchmark_thermo5_tx_dpd_ab.py \
  --seeds 281001,281003,281005,281007 --symbols 9 --rms-drive 0.10 \
  --step 5120 --fir-taps 4097 --jobs 4 \
  --candidate-json runs/thermo5_tx_final_ablation/dpd_ila_fit.json \
  --json runs/thermo5_tx_final_ablation/dpd_heldout.json \
  > runs/thermo5_tx_final_ablation/dpd_heldout.log 2>&1
python3.12 verification/uvm/refmodel/python/generate_thermo5_dpd_bittrue_vectors.py \
  --candidate-json runs/thermo5_tx_final_ablation/dpd_ila_fit.json \
  --candidate ila_nominal_2tap --output-dir runs/thermo5_tx_final_ablation/dpd_vectors_2tap
make -C verification/uvm/sim thermo5-dpd-bittrue-vcs \
  THERMO5_DPD_VECTORS=$PWD/runs/thermo5_tx_final_ablation/dpd_vectors_2tap \
  THERMO5_DPD_BITTRUE_OUT=$PWD/runs/thermo5_tx_final_ablation/vcs_dpd_2tap
python3.12 verification/uvm/refmodel/python/generate_thermo5_dpd_bittrue_vectors.py \
  --candidate-json runs/thermo5_tx_final_ablation/dpd_ila_fit.json \
  --candidate ila_nominal_4tap --output-dir runs/thermo5_tx_final_ablation/dpd_vectors_4tap
make -C verification/uvm/sim thermo5-dpd-bittrue-vcs \
  THERMO5_DPD_VECTORS=$PWD/runs/thermo5_tx_final_ablation/dpd_vectors_4tap \
  THERMO5_DPD_BITTRUE_OUT=$PWD/runs/thermo5_tx_final_ablation/vcs_dpd_4tap
make -C verification/uvm/sim thermo5-ef2-pair-vcs \
  THERMO5_EF2_PAIR_OUT=$PWD/runs/thermo5_tx_final_ablation/pair_lookahead_vcs
python3.12 verification/uvm/refmodel/python/package_thermo5_tx_final_ablation.py \
  --run-dir runs/thermo5_tx_final_ablation \
  --output-dir docs/verification/data \
  --pair-log runs/thermo5_tx_final_ablation/pair_lookahead_vcs/sim.log
```

The pair look-ahead experiment checks chronological bit/state equivalence,
including exact quantizer ties, clamps, stalls, bubbles, and a drained reset
epoch. It does not provide synthesized timing or PPA. The DPD vectors and VCS
runs are candidate-only and must not be merged into product coverage. The
packager writes compact review data plus a SHA-256 evidence manifest; full VCS
logs and large vector files remain in ignored `runs/`.

The 0.10 common RMS keeps all three Python-native waveforms below the 0.35
peak-drive limit. The benchmark refuses a waveform that exceeds that limit.
It verifies the scalar EFM timing before accepting EVM/SNDR, then evaluates
digital-only, nominal DPA/output/noise, and stress DPA/output/noise cases.

From the repository root, run the generic-FIFO regression with those vectors:

```bash
make -C verification/uvm/sim thermo5-vcs-regression PYTHON=python3 \
  THERMO5_VECTORS="$PWD/runs/thermo5_python_vectors" \
  THERMO5_OUT="$PWD/runs/thermo5_python_vcs"
```

The default Linux/UVM configuration is centered-cubic interpolation with EF2
at STEP=5120. The causal interpolation fallback is selected with
`THERMO5_CENTERED_CUBIC=0`; use
`make -C verification/uvm/sim thermo5-centered-cubic-vcs` for the focused centered-FIR
test and set `THERMO5_VECTORS` plus `THERMO5_OUT` as above.

The focused centered-cubic checks generate their own nonlinear Python vectors
and run the short packet, two consecutive packets, and low-power STOP case:

```bash
make -C verification/uvm/sim thermo5-axil-centered-nonlinear-bittrue-vcs PYTHON=python3 \
  THERMO5_OUT="$PWD/runs/thermo5_centered_nonlinear_vcs"
make -C verification/uvm/sim thermo5-centered-cubic-low-power-vcs PYTHON=python3 \
  THERMO5_OUT="$PWD/runs/thermo5_centered_low_power_vcs"
```

From `verification/uvm/refmodel/python/`, run the STEP and NTF/order communications
screens. The first two commands are short architecture sweeps; the third is
the 8-symbol, three-seed finalist confirmation. Add
`--analog-profiles nominal,stress` to include the illustrative output chain.

```bash
python3 benchmark_thermo5_step_ntf.py --symbols 2 \
  --steps 0,1024,2048,3072,4096,5120,6144,7168,8192 \
  --modes rtl_first_order \
  --json ../../../../runs/thermo5_step_ntf_sweep_20261024/step_sweep_2sym.json
python3 benchmark_thermo5_step_ntf.py --symbols 2 \
  --steps 5120,6144,7168,8192 \
  --modes rtl_first_order,ef_order1,ef_order2,ef_order3 \
  --json ../../../../runs/thermo5_step_ntf_sweep_20261024/ntf_order_sweep_2sym.json
python3 benchmark_thermo5_step_ntf.py --symbols 8 --seeds 101,307,503 \
  --steps 5120,6144,7168 --modes rtl_first_order,ef_order2 \
  --json ../../../../runs/thermo5_step_ntf_sweep_20261024/ntf_finalists_8sym.json
python3 benchmark_thermo5_step_ntf.py --symbols 8 --seeds 101,307,503 \
  --steps 5120 --modes ef_order2_fixed --analog-profiles nominal,stress \
  --json ../../../../runs/thermo5_step_ntf_sweep_20261024/ef2_step5120_fixed_analog_8sym.json
```

The first-order mode is checked against the scalar RTL recurrence. The
floating EF modes are architecture studies; `ef_order2_fixed` uses the
integer Q1.15/Q4.15 recurrence used by the main-chain `TIDSM_ORDER=2` RTL
default. The selected main STEP is 5120; first-order comparison uses explicit
`TIDSM_ORDER=1` and STEP=7168.
EVM/SNDR and hard decisions are measured after four-plane reconstruction and
the declared OFDM receiver; natural-binary BER is a screen, not a Gray-coded
BER or production-link guarantee. Nominal/stress DPA, output FIR and kTB/NF
settings are illustrative, not calibrated board data.

To run the longer EF2 STEP/input-level, state-width, and joint PAPR/backoff
study with disjoint development and held-out seeds:

```bash
python3 benchmark_thermo5_ef2_robust.py --symbols 12 --jobs 3 \
  --json ../../../../runs/thermo5_ef2_robust/summary.json
```

The default development grid is STEP 4864..5376 in 128-unit increments and
RMS input drive 0.06/0.08/0.10. State widths 18/19/20 are screened with the
same signed Q1.15 input, sign quantizer, and EF2 feedback coefficients. The
joint sweep tests 0/3/6 dB power backoff with no/7/9 dB radial PAPR clipping;
clipping is applied to source-rate samples before interpolation and EF2.
Backoff scales amplitude by `10^(-dB/20)`. Development winners are confirmed
on separate seeds. Natural-binary uncoded QAM256 BER is the primary ranking
metric; the report also includes per-seed BER, EVM, SNDR, input/state
saturation, and nominal/stress output-chain BER. Zero-error BER bounds use
the approximate `3/N` 95% rule and assume independent bit errors.

The state-width result is workload evidence, not a universal proof that a
narrow state never saturates. Width sweeps do not alter RTL. EF2 state still
advances in chronological sample order; parallel low-rate loops would be a
different NTF and are outside this equivalence study. DPA/output-power/noise
profiles remain sensitivity assumptions until calibrated to the target chain.

The default thermo5 RTL and Python vector generator now select EF2 at
STEP=5120. To reproduce the main generic-FIFO and AXI-Lite regressions, first
generate matching Python vectors, then run on a licensed VCS host:

```bash
python3 verification/uvm/refmodel/python/generate_thermo5_frontend_vectors.py \
  --output-dir runs/thermo5_ef2_centered_vectors --words 56 --seed 271031 \
  --interp-mode centered_cubic --interp-taps 2 --tidsm-order 2 --step 5120 \
  --frame-start-words 1,15,36 --frame-gains 16384,14336,12288
make -C verification/uvm/sim thermo5-vcs-regression PYTHON=python3 \
  THERMO5_VECTORS="$PWD/runs/thermo5_ef2_centered_vectors" \
  THERMO5_OUT="$PWD/runs/thermo5_main_vcs"
make -C verification/uvm/sim thermo5-axil-vcs-regression PYTHON=python3 \
  THERMO5_VECTORS="$PWD/runs/thermo5_ef2_centered_vectors" \
  THERMO5_OUT="$PWD/runs/thermo5_axil_main_vcs"
make -C verification/uvm/sim thermo5-ef2-qualification PYTHON=python3 \
  THERMO5_OUT="$PWD/runs/thermo5_ef2_qualification/vcs"
make -C verification/uvm/sim thermo5-ef2-serdes-vcs PYTHON=python3.12 \
  THERMO5_EF2_SERDES_DIR="$PWD/runs/thermo5_ef2_serdes"
make -C verification/uvm/sim thermo5-gt-parent-link-fault-vcs \
  GT_PARENT_FAULT_OUT="$PWD/runs/thermo5_gt_parent_fault_vcs"
```

The targets cover the primary centered-cubic EF2 configuration, the AXI-Lite
STOP/configuration cases, and an additional centered-cubic EF2 qualification
with long streaming, saturation, backpressure, reset, and replay. The
serializer target checks all four PA planes across the behavioral user/serial
boundary (56 words / 3,584 bits per path). The AXI-Lite STOP/restart test
checks two packets and waits for two fresh FIFO beats before restarting the
gearbox after a completed drain. The qualification target also writes a
SHA256-backed manifest. The GT-parent fault target uses a controllable GT
substitute and generic FIFO to test active-packet health loss, immediate PA
blanking, sticky fault reporting, and reset recovery; it does not replace a
GT Wizard or XPM simulation. The
boundedness argument and run limitations are in
`docs/verification/thermo5-ef2-stability.md`. The first-order fallback can be
regressed by passing `THERMO5_TIDSM_ORDER=1 THERMO5_STEP=7168` and vectors
generated with `--tidsm-order 1 --step 7168`.

The benchmarks' adjacent-band metric is not standard ACLR. Python-native
random vectors do not reproduce MATLAB's random sequence; reuse MATLAB source
`.mem` files with `--input-dir` for direct oracle comparisons. The GT bit-error
screen applies errors to the four 64-bit TID planes but does not model GT
electrical timing/CDR. The link screen uses behavioral DPA/output-network
models and kTB thermal noise scaled by declared observation-plane power; those
parameters are illustrative until replaced by measured values. Digital
quantization/interpolation error is reported separately from random analog
noise. Centered cubic is the current lowest-EVM candidate and the integrated
streaming RTL default. Its FPGA resource and timing evaluation remains open.
The centered-cubic EF2 main-chain default has passed generic and AXI-Lite VCS
functional regressions and the scoped VC Formal EF2 arithmetic-safety proof.
Formal equivalence to the Python oracle, XPM coverage, GT Wizard/TXP, XSim, and
FPGA timing/PPA remain open.
The architecture A/B sweep evaluates FIR and input drive/PAPR only. It uses a
complex-baseband DPA/output-network/noise surrogate with two development and
three held-out seeds; the actual TID-plane waveform is not decoded for those
EVM/SNDR numbers, and no FPGA PPA/timing is implied. The Python STEP and
DSM-order screens are now available for algorithm selection. A bounded
fixed-point EF2 model is integrated as the thermo5 main-chain default and has
passed full generic and AXI-Lite VCS functional regressions. Centered cubic is
also the main interpolation default; causal FIR remains selectable. FPGA
resource/timing, formal equivalence, XPM, and GT/board integration remain open.

Sections between `GENERATED` markers are rebuilt from tracked files by
`tools/dv/build_ai_native_docs.py`; edit only the text outside them.

## Make targets

<!-- BEGIN GENERATED: make -->
Targets parsed from each tracked Makefile. Descriptions come from its `help` text where present.

### `Makefile`

- `v15-asic-smoke`
- `v15-ef1-asic-smoke`
- `v15-mash11-asic-smoke`
- `v15-core-regression`
- `v15-infrastructure`
- `v18-gls-inputs`
- `v18-gls`
- `v18-baseline-audit`
- `v18-gls-sdf`
- `v18-signoff-spyglass`
- `v18-soc-reset-ref`
- `v19-sw-unit`
- `v19-sw-quality`
- `v19-sw-regression`
- `dv-help`
- `dv-check`: Static gates: DV inventory, ai-native maps, V1.8 traceability, V1.9 testpoints, unit tests
- `dv-regression`: 78-case dual-SKU product base plus supplementary cases (VCS, URG)
- `dv-random`: Five-family product campaign on the dv-regression builds (DV_SEEDS per family)
- `dv-sw`: V1.9 C-driver host checks and 160-run DPI-C regression
- `dv-formal`: Scoped production-RTL formal proofs (VC Formal)
- `dv-stimulus`: Stimulus integrity qualification on real UVM drivers and pin monitors
- `dv-checker`: Checker qualification: stimulus and scoreboard mutation, fault injection, PA sampling
- `dv-coverage`: Approved V1.8 exclusions in strict URG mode on a dv-regression run
- `dv-equivalence`: Refactor gate against DV_BASELINE for DV_REV
- `dv-signoff`: dv-check, dv-regression, dv-coverage, dv-sw and dv-checker

### `sw/thermo5_driver/Makefile`

- `test`
- `example`
- `portability`
- `strict`
- `coverage`
- `memcheck`
- `mutation`
- `quality`
- `clean`

### `verification/uvm/sim/Makefile`

- `help`
- `check-tools`
- `vcs`: Compile once with VCS
- `vcs-run`: Compile and run one test/seed
- `thermo5-vcs`
- `thermo5-vcs-run`: Compile/run two-clock thermo5/2-tap/DPD1 subsystem
- `thermo5-axil-config-vcs-run`: Run AXI-Lite config/CDC plus bit-true test
- `thermo5-axil-graceful-stop-vcs-run`: Run AXI-Lite mid-frame graceful-stop test
- `thermo5-axil-long-frame-vcs-run`: Run 64-beat/two-quantum TLAST and drain test
- `thermo5-axil-register-access-vcs-run`: Run AXI-Lite register/protocol-only test
- `thermo5-axil-coeff-transport-vcs-run`: Run coefficient mailbox transport case
- `thermo5-axil-nonlinear-dpd-vcs-run`: Run nonlinear DPD coefficient case
- `thermo5-axil-tap4-identity-vcs-run`: Run legal four-tap identity case
- `thermo5-axil-boundary-phase-vcs-run`: Run commit/frame-boundary phase case
- `thermo5-tx-product-axil-reset-sweep`
- `thermo5-tx-agent-vseq-smoke`
- `thermo5-unified-scoreboard-mutation-vcs`
- `thermo5-tx-system-random`: Run replayable packet and long-stream random tests
- `thermo5-tx-random-dpd-matrix`: Run product 1-tap DPD/gain/profile bit-true matrix
- `thermo5-tx-commit-boundary-stall`: Verify COMMIT timing x frame boundary x PA stall
- `thermo5-tx-reset-pending-commit`: Verify reset aborts pending product COMMIT
- `thermo5-tx-product-axil-reset-release-source`
- `thermo5-tx-product-axil-coeff-transport`
- `thermo5-vcs-run-only`
- `dsm-v13-mash11-source`
- `dsm-v13-mash11-core-vcs`
- `dsm-v13-mash11-core-run`
- `dsm-v13-mash11-core-regression`: Run separate scalar MASH wrapper/core test
- `dsm-v13-mash11-vcs`
- `dsm-v13-mash11-run`
- `dsm-v13-mash11-regression`
- `dsm-v13-mash11-product-vectors`
- `dsm-v13-mash11-product-vcs`
- `dsm-v13-mash11-product-run`
- `dsm-v13-mash11-product-regression`: Run MASH Product bit-true/PA-stall test
- `dsm-v13-mash11-product-reset`
- `dsm-v13-mash11-axil-config`
- `dsm-v13-mash11-axil-random-packet`
- `dsm-v13-mash11-axil-stop-restart`
- `dsm-v13-mash11-axil-graceful-stop`
- `dsm-v13-mash11-random-smoke`: Run ten seeded MASH block/core streams
- `dsm-v13-ef1-regression`: Run one Thermo5 Product SKU through the selector
- `dsm-v13-ef2-regression`
- `dsm-v13-ef1-axil-config`
- `dsm-v13-ef1-axil-graceful-stop`
- `dsm-v13-ef2-axil-config`
- `dsm-v13-ef2-axil-graceful-stop`
- `dsm-v13-multi-sku-regression`: Run EF1, EF2, MASH 1-1 and AXI-Lite selector regressions
- `dsm-v13-round3-formal`: Prove MASH Product output-level reachability
- `thermo5-vcs-negative`
- `thermo5-axil-vcs-negative`
- `thermo5-axil-vcs-mailbox-negative`
- `thermo5-axil-vcs-parameter-guard`
- `thermo5-axil-cfg-unit-vcs`
- `thermo5-axil-vcs-regression`: Run focused AXI-Lite tests, integration tests and URG merge
- `thermo5-axil-product-vcs-regression`: Run the frozen one-tap AXI-Lite product suite
- `thermo5-axil-frame-tail-vcs-run`: Run two-frame centered-cubic tail/metadata check
- `thermo5-axil-stop-restart-vcs-run`: Run centered-cubic two-packet STOP/drain/restart test
- `thermo5-vcs-regression`: Run bittrue/reset/FIFO/negative-frame suite
- `thermo5-centered-cubic-vcs`
- `thermo5-centered-cubic-ef2-vcs-regression`
- `thermo5-ef2-qualification`: Run fixed-seed long-frame EF2 qualification and hash manifest
- `thermo5-axil-ef2-qualification`
- `thermo5-ef2-pair-vcs`: Compare exact pair-look-ahead core with scalar EF2 baseline
- `thermo5-dpd-bittrue-vcs`
- `thermo5-ef2-serdes-vcs`: Compare EF2 four-plane words through serializer loopback
- `thermo5-gt-parent-link-fault-vcs`: Verify active-packet GT loss, PA blanking and reset recovery
- `thermo5-centered-cubic-low-power-vcs`
- `thermo5-axil-centered-nonlinear-bittrue-vcs`
- `thermo5-axil-centered-nonlinear-tap4-bittrue-vcs`
- `thermo5-vcs-multiseed`: Run ten seeds each of PA stalls and FIFO boundary
- `thermo5-coverage-merge`: Merge passing thermo5 VCS VDBs with URG
- `vcs-run-only`
- `regression`: Run Python test/seed matrix
- `coverage-merge`: Merge selected VCS coverage databases with URG
- `verdi`: Open an FSDB generated with FSDB=1
- `questa`
- `questa-run`
- `questa-run-only`
- `run`
- `clean`
- `clean-generated`
<!-- END GENERATED: make -->

## CI commands

<!-- BEGIN GENERATED: ci -->
Commands run by the CI workflows, in order.

### `.github/workflows/repo-hygiene.yml`

```
$required = @(
"README.md",
"LICENSE",
"CONTRIBUTING.md",
"SECURITY.md",
"AGENTS.md",
"docs/SPEC.md",
"docs/VPLAN.md",
"docs/CRITICAL_PATH_REPORT.md",
"docs/README.md",
"docs/UPDATE_LOG.md",
"verification/uvm/sim/thermo5_sku_filelist.f"
)
foreach ($p in $required) {
if (!(Test-Path $p)) {
throw "Missing required file: $p"
}
}
$patterns = @(
"password\s*[:=]",
"passwd\s*[:=]",
"secret\s*[:=]",
"api[_-]?key\s*[:=]",
"private[_-]?key",
"license[_-]?server\s*[:=]",
"vnc[_-]?server\s*[:=]"
)
$files = git ls-files |
Where-Object {
$_ -notmatch '^syn/reports/' -and
$_ -notmatch '^ip/ip_repo/'
}
foreach ($pat in $patterns) {
$hit = $files | Select-String -Pattern $pat -CaseSensitive:$false
if ($hit) {
$hit | Select-Object -First 20
throw "Forbidden marker found: $pat"
}
}
$exts = @(".m", ".py", ".sv", ".svh", ".v", ".vh", ".tcl", ".ps1", ".cmd", ".f", ".xdc", ".yml", ".yaml")
$files = git ls-files |
Where-Object {
$exts -contains [System.IO.Path]::GetExtension($_) -and
$_ -notmatch '^syn/reports/' -and
$_ -notmatch '^ip/ip_repo/'
}
$hit = $files | Select-String -Pattern '\p{IsCJKUnifiedIdeographs}'
if ($hit) {
$hit | Select-Object -First 20
throw "Non-English CJK text found in source or automation files"
}
$files = git ls-files
$bad = $files | Select-String -Pattern '(^|/)(\.Xil|xsim\.dir|__pycache__|cksum_dir|\.matlab_pref|\.matlab_prefs)(/|$)|\.jou$|\.log$|\.backup\.(jou|log)$|\.mr$|-verilog\.(pvl|syn)$|ucli\.key$|^ip/build/|^verification/directed/out_xsim_ip_smoke/'
if ($bad) {
$bad
throw "Generated temp files should not be tracked"
}
```

### `.github/workflows/thermo5-dv.yml`

```
python -m py_compile verification/uvm/sim/run_thermo5_dv_package.py verification/uvm/sim/run_thermo5_gap_closure.py verification/uvm/sim/run_thermo5_fault_detection_vcs.py verification/uvm/sim/package_thermo5_ef2_qualification.py verification/uvm/sim/package_thermo5_linux_signoff.py verification/formal/run_thermo5_scoped_formal.py tools/hw/thermo5_audit_reports.py tools/hw/thermo5_coverage_denominator.py tools/hw/thermo5_long_counter_delta.py
git diff --check
PYTHONPATH=verification/uvm/refmodel/python python -m unittest discover -s verification/uvm/refmodel/python/tests -v
make dv-check PYTHON=python
test -n "$THERMO5_VECTOR_ROOT"
mkdir -p runs/uvm_thermo5_i2_d1 runs/uvm_thermo5_payload_20261003 runs/uvm_thermo5_extreme_20261003
cp -R "$THERMO5_VECTOR_ROOT/base" runs/uvm_thermo5_i2_d1/vectors
for seed in 101 202 303; do
cp -R "$THERMO5_VECTOR_ROOT/vectors_seed$seed" "runs/uvm_thermo5_payload_20261003/vectors_seed$seed"
done
cp "$THERMO5_VECTOR_ROOT/endpoint/"*.mem runs/uvm_thermo5_extreme_20261003/
source "$HOME/.bashrc"
python3.12 verification/uvm/sim/run_thermo5_dv_package.py --xpm-root "$THERMO5_XPM_ROOT" --range-vectors "$THERMO5_RANGE_VECTORS" --range-words 16387 --gain-vectors "$THERMO5_GAIN_VECTORS" --gain-toggle-vectors "$THERMO5_GAIN_TOGGLE_VECTORS" --unbounded-counter --residual-only --out-dir "runs/ci_${GITHUB_RUN_ID}_${GITHUB_RUN_ATTEMPT}"
source "$HOME/.bashrc"
export THERMO5_LINT_RUN="$PWD/runs/ci_${GITHUB_RUN_ID}_${GITHUB_RUN_ATTEMPT}/lint"
mkdir -p "$THERMO5_LINT_RUN"
sg_shell -tcl verification/uvm/sim/run_thermo5_spyglass.tcl > "$THERMO5_LINT_RUN/spyglass.log" 2>&1
python3.12 tools/hw/thermo5_lint_summary.py "$THERMO5_LINT_RUN/moresimple.rpt"
source "$HOME/.bashrc"
ef2_root="$PWD/runs/ci_${GITHUB_RUN_ID}_${GITHUB_RUN_ATTEMPT}/ef2"
generic_vectors="$ef2_root/vectors/generic"
mkdir -p "$ef2_root"
python3.12 verification/uvm/refmodel/python/generate_thermo5_frontend_vectors.py \
--output-dir "$generic_vectors" --words 56 --seed 610216 \
--interp-mode centered_cubic --tidsm-order 2 --step 5120 \
--frame-start-words 1,15,36 --frame-gains 16384,14336,12288
make -C verification/uvm/sim thermo5-vcs-regression PYTHON=python3.12 \
THERMO5_CENTERED_CUBIC=1 THERMO5_TIDSM_ORDER=2 THERMO5_STEP=5120 \
THERMO5_FIFO_IMPL=generic THERMO5_VECTORS="$generic_vectors" \
THERMO5_OUT="$ef2_root/generic_vcs"
make -C verification/uvm/sim thermo5-coverage-merge PYTHON=python3.12 \
THERMO5_CENTERED_CUBIC=1 THERMO5_TIDSM_ORDER=2 THERMO5_STEP=5120 \
THERMO5_FIFO_IMPL=generic THERMO5_VECTORS="$generic_vectors" \
THERMO5_OUT="$ef2_root/generic_vcs"
make -C verification/uvm/sim thermo5-axil-stop-restart-vcs-run PYTHON=python3.12 \
THERMO5_STOP_RESTART_TIDSM_ORDER=2 THERMO5_STOP_RESTART_STEP=5120 \
THERMO5_STOP_RESTART_VECTORS="$ef2_root/vectors/stop_restart" \
THERMO5_OUT="$ef2_root/stop_restart_vcs"
make -C verification/uvm/sim thermo5-ef2-qualification PYTHON=python3.12 \
THERMO5_OUT="$ef2_root/qualification_vcs" \
THERMO5_EF2_SUSTAINED_VECTORS="$ef2_root/vectors/qualification/sustained" \
THERMO5_EF2_RANDOM_VECTORS="$ef2_root/vectors/qualification/random" \
THERMO5_EF2_EXTREME_VECTORS="$ef2_root/vectors/qualification/extreme"
make -C verification/uvm/sim thermo5-ef2-pair-vcs PYTHON=python3.12 \
THERMO5_EF2_PAIR_OUT="$ef2_root/pair_lookahead_vcs"
make -C verification/uvm/sim thermo5-ef2-serdes-vcs PYTHON=python3.12 \
THERMO5_EF2_SERDES_DIR="$ef2_root/serdes_vcs"
make -C verification/uvm/sim thermo5-gt-parent-link-fault-vcs \
GT_PARENT_FAULT_OUT="$ef2_root/gt_parent_fault_vcs"
PATH="/opt/Synopsys/vc_formal/V-2023.12-SP2/bin:$PATH" \
python3.12 verification/formal/run_thermo5_scoped_formal.py \
--jobs ef2 ef2_pair --out-dir "$ef2_root/formal"
python3.12 verification/uvm/sim/package_thermo5_linux_signoff.py \
--repo-root "$PWD" \
--generic-regression-dir "$ef2_root/generic_vcs" \
--generic-vectors "$generic_vectors" \
--stop-restart-dir "$ef2_root/stop_restart_vcs" \
--stop-restart-vectors "$ef2_root/vectors/stop_restart" \
--pair-lookahead-dir "$ef2_root/pair_lookahead_vcs" \
--serdes-dir "$ef2_root/serdes_vcs" \
--gt-parent-dir "$ef2_root/gt_parent_fault_vcs" \
--qualification-manifest "$ef2_root/qualification_vcs/qualification_manifest.json" \
--formal-summary "$ef2_root/formal/formal_summary.json" \
--output "$ef2_root/signoff_manifest.json"
```
<!-- END GENERATED: ci -->

## Execution rule

Use the existing canonical flow. Start with a dry-run or smoke check; capture tool versions, configuration, seed, command, exit status, and log path under the project's established run convention.
## Thermo5 TX coverage root-cause inventory

The latest audit uses a licensed VCS/URG refresh from
`runs/thermo5_tx_final_vcs_resume_20261030_41691/`. The compact run manifest at
`docs/verification/data/thermo5-tx-final-vcs-refresh.json` records exact
compile/test commands, tool versions, log hashes, report hashes and the 29-test
VDB merge (2 fresh, 27 reused). The full regression was not rerun.

Rebuild the source-linked gap and Functional Coverage audit from that exact
Raw report. The script audits report data only; it does not alter URG, the Raw
denominator, or product RTL.

    python3.12 -m py_compile tools/hw/thermo5_tx_coverage_rootcause.py tools/hw/thermo5_tx_functional_bin_detail.py
    python3.12 tools/hw/thermo5_tx_coverage_rootcause.py \
      --ledger runs/thermo5_tx_product_axil_reset_cov_20261030/gap_ledger_after_source_gap_current_20261030/thermo5-tx-gate3-coverage-ledger.csv \
      --raw-report runs/thermo5_tx_final_vcs_resume_20261030_41691/product_raw_after_register_access \
      --branch-arms runs/thermo5_tx_final_vcs_resume_20261030_41691/raw_summary_after_register_access/branch_arms.csv \
      --negative-report runs/thermo5_tx_product_axil_register_access_20261030/negative_expected_assertions/report \
      --evidence docs/verification/thermo5-tx-linux-coverage-closure-evidence.json \
      --refresh-evidence docs/verification/data/thermo5-tx-final-vcs-refresh.json \
      --output-dir runs/thermo5_tx_coverage_rootcause_audit

To apply only the reviewed exact `PROVEN_UNREACHABLE` Formal dispositions to
the audit ledger, pass the generated ledger/task/summary/manifest/report files
and `docs/verification/thermo5-tx-formal-bin-dispositions.json` to
`tools/hw/thermo5_tx_formal_dispositions.py`. For a fresh product report, add
`--refresh-evidence docs/verification/data/thermo5-tx-final-vcs-refresh.json`;
the updater checks that the source SHA, URG Group Report, Raw summary, and
fail-closed gate are the same evidence set before modifying the audit files.

The script verifies source-file SHA-256 values, maps every missing Condition to
the Raw URG expression/subexpression, maps compound Branch targets to exact RTL
source lines, preserves each source ledger row, and fails if metric totals,
branch signatures or semantic IDs do not reconcile. It also exports every
scoreable Group/coverpoint/cross/bin record from the complete URG HTML, retaining
type and instance views and the URG page SHA. The current fixed-source report
contains 226 rows: 214 scoreable records (210 hit, four negative-only misses)
and 12 pre-existing model Illegal/Excluded rows. This corrects the earlier
170/174 tally, which omitted 40 generated EF2 cross-bin records; no URG database
or denominator was changed. The tracked audit artifacts are under
docs/verification/data/thermo5-tx-coverage-root-cause/.

The latest current-source partial refresh is recorded in
`docs/verification/data/thermo5-tx-final-vcs-refresh.json`; it is evidence for
two focused tests and an URG merge, not a full regression. For a new source
revision, rerun the exact command strings in that JSON into a new ignored
`runs/` directory, then regenerate Raw URG, the denominator summary and the
fail-closed gate before invoking this audit.

### Centered-Cubic two-frame pop/push Branch review

This reproducible product test sends two 32-beat packets with no source gaps,
checks all 112 four-plane output words, and observes the exact queue event in
both centered-cubic stages. Keep the seed fixed and vary only legal control
phases. The recorded sweep has nine source-start phases and seventeen RUN-start
phases. Every run passed the bit-true stream checker, but neither stage accepted
a replacement input on a single-entry pop edge; both Raw Branch bins remain
OPEN. See
`docs/verification/data/thermo5-tx-frame-replacement-coverage-review.json` for
source hashes and run/report hashes.

```bash
python3.12 verification/uvm/refmodel/python/generate_thermo5_frontend_vectors.py \
  --output-dir runs/thermo5_tx_frame_replace/vectors --words 112 --seed 610901 \
  --interp-mode centered_cubic --tidsm-order 2 --step 5120 \
  --frame-start-words 1,57 --frame-gains 16384,16384
make -C verification/uvm/sim thermo5-vcs PYTHON=python3.12 \
  VCS_HOME=/opt/Synopsys/vcs/V-2023.12-SP1 \
  THERMO5_USE_AXIL=1 THERMO5_DPD_MAX_TAPS=1 THERMO5_CENTERED_CUBIC=1 \
  THERMO5_TIDSM_ORDER=2 THERMO5_STEP=5120 THERMO5_FIFO_IMPL=generic \
  THERMO5_VECTORS="$PWD/runs/thermo5_tx_frame_replace/vectors" \
  THERMO5_OUT="$PWD/runs/thermo5_tx_frame_replace" \
  THERMO5_COV_HIER="$PWD/verification/uvm/sim/thermo5_tx_product_coverage.hier"
for phase in $(seq 0 8); do
  runs/thermo5_tx_frame_replace/simv \
    +UVM_TESTNAME=thermo5_sku_axil_frame_replacement_test \
    +VEC_DIR="$PWD/runs/thermo5_tx_frame_replace/vectors" \
    +ntb_random_seed=610901 -cm line+cond+fsm+tgl+branch+assert \
    -cm_dir "runs/thermo5_tx_frame_replace/source_phase_${phase}.vdb" \
    -l "runs/thermo5_tx_frame_replace/source_phase_${phase}.log" \
    +CORE_WORDS=112 +PACKET_BEATS=32 \
    +THERMO5_SOURCE_START_DELAY_CYCLES="$phase"
done
for phase in $(seq 0 16); do
  runs/thermo5_tx_frame_replace/simv \
    +UVM_TESTNAME=thermo5_sku_axil_frame_replacement_test \
    +VEC_DIR="$PWD/runs/thermo5_tx_frame_replace/vectors" \
    +ntb_random_seed=610901 -cm line+cond+fsm+tgl+branch+assert \
    -cm_dir "runs/thermo5_tx_frame_replace/run_phase_${phase}.vdb" \
    -l "runs/thermo5_tx_frame_replace/run_phase_${phase}.log" \
    +CORE_WORDS=112 +PACKET_BEATS=32 \
    +THERMO5_RUN_PHASE_CYCLES="$phase"
done
```

## Thermo5 TX product Raw gate and compile-source audit

Derive a product-scoped manifest from the saved VCS transcript, then run the
fail-closed Raw gate against the fixed product URG report. This verifies the
parsed source set, filelist, and coverage hierarchy without conflating
uncompiled Formal-only sources with product VDB inputs. A zero-waiver result
reports Raw and Adjusted identically; it does not create an adjusted URG DB.

    python3.12 tools/hw/thermo5_tx_product_compile_manifest.py \
      --compile-log runs/thermo5_tx_product_axil_reset_cov_20261030/compile.log \
      --source-manifest runs/thermo5_tx_product_axil_reset_cov_20261030/source_manifest_after_current_sha.json \
      --product-filelist verification/uvm/sim/thermo5_sku_filelist.f \
      --coverage-hierarchy verification/uvm/sim/thermo5_tx_product_coverage.hier \
      --output docs/verification/data/thermo5-tx-product-compile-manifest.json
    python3.12 tools/hw/thermo5_tx_coverage_gate.py \
      --raw-summary runs/thermo5_tx_product_axil_reset_cov_20261030/raw_code_coverage_after_source_gap_current_20261030/summary.json \
      --groups-html runs/thermo5_tx_product_axil_reset_cov_20261030/product_raw_after_source_gap_current_20261030/groups.html \
      --waivers-csv docs/verification/thermo5_tx_waivers.csv \
      --el-file verification/uvm/sim/thermo5_tx_main.el \
      --source-manifest docs/verification/data/thermo5-tx-product-compile-manifest.json \
      --output runs/thermo5_tx_product_axil_reset_cov_20261030/coverage_gate_final_audit.json

The source audit fails when a compiled file, compile profile, filelist, or
coverage hierarchy differs. A valid audit can still return `RAW_100_OPEN`.
