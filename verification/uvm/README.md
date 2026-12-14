# Thermo5 UVM Verification

[Product regression](../regression/README.md) ·
[Digital/RF contract](../../docs/interface/THERMO5_DIGITAL_RF_INTERFACE_SPEC.md)

EF1 and Pipelined MASH11 use the same UVM package and four-plane bit-true
scoreboards. Each SKU has separate Parallel and AXI-Lite VCS elaborations.
EF2 is an experimental and historical verification target.

| Directory | Responsibility |
| --- | --- |
| agent | AXIS source, AXI-Lite bus, RF plane handshake, reset/control BFM and interfaces |
| env/thermo5 | Configuration, package, monitors, coverage, event bus, predictors, RAL, scoreboards and trace |
| sequences/thermo5/common | Source and AXI-Lite sequences, scenario inputs and monitored-state helpers |
| sequences/thermo5/virtual | Packet RUN/STOP orchestration and multi-epoch software lifecycle |
| tests/thermo5 | Base, smoke, protocol, datapath, flow control, lifecycle, reset, negative and random families |
| tests/checker_unit | Scoreboard mutation qualification |
| assertions | Product UVM assertions |
| refmodel/python | Fixed-point reference and per-seed oracle generation |
| sim | VCS Makefile, filelist and integration helpers |
| formal | Compatibility link to [../formal](../formal/README.md), kept for published evidence paths |

The product filelist is sim/thermo5_sku_filelist.f. The package owns the
include order. RTL UVM and ASIC GLS share the package. Existing UVM test
factory names remain stable. Scenario inputs describe stimulus. Monitors
and scoreboards check accepted requests, handshake ordering, FIFO state
and bit-true outputs.

## Stimulus integrity

The active AXIS and AXI-Lite agents compare sequencer intent against
independent pin samples. The intent tap takes a packed value snapshot
before handing the item to the driver. Driver retirement is checked
against the observed handshakes after both sides of the clock edge have
been sampled. The existing DUT and RF scoreboards still consume the
monitored stream.

- AXIS checks I/Q, frame marker, gain, TLAST and the requested minimum idle
  gap before launch. A VALID held against backpressure stays outstanding
  until accepted. An in-flight source beat carries across source reset
  under the existing source driver contract.
- AXI-Lite matches AW, W, AR and the retirement handshakes on B/R in
  channel order, including independent AW/W timing and an AR held behind
  an earlier read response. An active request interrupted by bus reset
  is canceled and the next access starts with a fresh plan. The access
  sequence exposes `reset_aborted` for that result.
- Each agent owns its pending ledger. The qualification exercises
  concurrent AXIS and AXI-Lite sequences, legal stalls, reset, and real
  driver mutations for corrupt fields, early launch, missing, duplicate
  and withdrawn offers, and an unfinished request at test end. The
  hand-driven register protocol probe publishes its planned reads to
  the same checker. The standalone counter soak and PA ready policies
  use their own pin-driving and checks.

Run `make dv-stimulus` for this qualification alone. It also runs as part
of `make dv-checker`. The checker covers the fields, handshakes and timing
obligations that these agents expose.

## Historical Make recipes

Use the listed SKU parameters and evidence scope when reproducing these
recipes. The current dual-SKU flow is in [Product regression](../regression/README.md).

Generate vectors on Windows, then run in a licensed Linux VCS environment:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\dv\uvm\sim\generate_thermo5_sku_vectors.ps1
```

```bash
make -C dv/uvm/sim thermo5-vcs-run UVM_SEED=1
make -C dv/uvm/sim thermo5-vcs-run UVM_SEED=2 THERMO5_EXTRA_ARGS=+STRESS_PA_READY
make -C dv/uvm/sim thermo5-vcs-regression
make -C dv/uvm/sim thermo5-vcs-multiseed
make -C dv/uvm/sim thermo5-coverage-merge
```

The default centered-cubic x2 interpolation path has a focused bit-true target.
Generate matching vectors, then run:

```bash
python3 dv/uvm/refmodel/python/generate_thermo5_frontend_vectors.py \
  --output-dir runs/thermo5_centered_cubic_vectors \
  --interp-mode centered_cubic

make -C dv/uvm/sim thermo5-centered-cubic-vcs PYTHON=python3 \
  THERMO5_VECTORS="$PWD/runs/thermo5_centered_cubic_vectors" \
  THERMO5_OUT="$PWD/runs/thermo5_centered_cubic_vcs"
```

This option requires `TLAST` at a complete 56-sample gearbox boundary. The
normal regression keeps the causal interpolation preset.

The six-case VCS regression passed on 2026-10-01 using the running local
Synopsys license service. After the agent/control refactor, URG merged six
tests: functional groups 100%, overall score 86.59%, DUT hierarchy 85.94%,
and FSM 100%. These
numbers are evidence for the tested generic-FIFO SKU, not all RTL/configuration
coverage. The illegal-frame test is intentionally negative: it
must produce the RTL 56-sample alignment assertion and the UVM observation
marker; it is not treated as an ordinary clean simulation. The runnable directed full-chain
XSim test is `dv/verif/subsystem/tx_frontend/run_xsim_thermo5_i2_d1_axis.ps1`. Its
`-XpmFifo` switch selects the vendor XPM FIFO model; the 2026-10-01 XPM
full-chain simulation passed seeds 7/8/9 with PA-ready stalls. On
2026-10-03 the same UVM top gained a separately compiled XPM target using
`THERMO5_FIFO_IMPL=xpm THERMO5_XPM_ROOT=<Vivado root>`; its seven-case VCS
regression and independent URG merge passed after adding a full-chain AXI
valid-gap/empty-pipeline-backpressure test. Three independent MATLAB
payloads also passed in both FIFO configurations. The generic-FIFO target and
coverage database remain separate. See `sim/README.md` for commands and
`docs/verification/thermo5-uvm-coverage.md` for the remaining CDC/coverage
boundary. The old IP-system regression is preserved below.

## Historical Performance SKU (separate legacy AXI-IP design)

Older AXI-IP documents use Memory-Poly5 with four taps, x32 interpolation,
Fs/4 mixing, and BP EFDSM2 at 100 MHz as a performance configuration. It is
not the frozen thermo5 transmitter described above. The active thermo5 frozen
configuration uses two x2 stages with two taps each and one-tap identity DPD.

Key system tests cover deterministic Python-to-RTL RF comparison, memory-DPD
bank programming and rejection, AXI ordering and backpressure, observer
windows, reset, error handling, and directed coverage corners. The current
coverage boundary is documented in `docs/VPLAN.md`.

## Running VCS

From a licensed Linux VCS environment:

```bash
cd <repository-root>
make -C dv/uvm/sim check-tools
make -C dv/uvm/sim vcs PYTHON=python3.12 COVERAGE=1
make -C dv/uvm/sim vcs-run UVM_TESTNAME=dsm_memory_dpd_bittrue_test \
  UVM_SEED=1 COVERAGE=1
```

Use `bash dv/uvm/sim/run_ip_extended_regression_linux.sh` for the guarded
multi-seed system regression. Generated VDBs, logs, and waveforms are ignored.
