# V2.2 empty-pipeline DPD hold

The V2.2 branch starts at `e470bad01000c4dbb4340f4fbad98820c42a692e`
with the verified V2.1 worktree changes copied as an uncommitted snapshot.
The snapshot manifest is in `runs/v22_frontend/v21_source_snapshot.json`.
The experiment pairs native EF1 G8 builds at STEP 7168 and a 218.75 MHz core
clock with `DPD_IDLE_HOLD=0` and `DPD_IDLE_HOLD=1`. Both builds use the same
TI-DUC, DPD arithmetic, synthesis script, project SDC and cell libraries.

## RTL boundary

When enabled, the wide stage 0 through 7 registers update only when the existing
pipeline advance is permitted and a new or in-flight DPD word exists. On an
empty pipeline the first incoming word wakes the datapath on its acceptance
edge. The existing advance continues through the last accepted word. Valid,
metadata, tap enables, the stage 8 and 9 output reduction, history, and
configuration follow their original update conditions. All existing reset
branches and fixed-point arithmetic are preserved. The compile-time option
defaults to zero at the product wrappers.

`dpd_memory_poly_core.v` implements the data enable. The vector DPD and
Thermo5 core, AXI-Stream, AXI-Lite, and ASIC-top wrappers propagate the
compile-time selection. The UVM and ASIC integration benches expose the
selection to the simulator. The synthesis and LEC drivers record and apply the
same setting to the mapped and reference designs.

## Reproduction

Use the project Synopsys environment. The comparison invokes DC, PrimeTime,
Formality and VCS, with no placement, routing or extraction.

```bash
reference=/home/ray/workspace/dsm_ip_v21_integration/runs/v21_integration
out=$PWD/runs/v22_frontend
matrix=$reference/uvm/G8.jnifkw1i
bash tools/v22/run_rtl.sh "$reference" "$out/rtl_repro"
make -C verification/uvm/sim thermo5-vcs-regression \
  THERMO5_OUT="$out/uvm_standard_repro" THERMO5_VECTORS="$matrix/R01/vectors" \
  THERMO5_TIDSM_ORDER=1 THERMO5_STEP=7168 \
  THERMO5_TOP_ARGS='-pvalue+thermo5_sku_uvm_tb.EF1_IMPL=1 -pvalue+thermo5_sku_uvm_tb.DPD_IDLE_HOLD=1'
python3.12 tools/v22/run_uvm_matrix.py "$out/uvm_repro" "$matrix"
bash tools/v22/run_comparison.sh "$reference" "$out/comparison_repro"
python3.12 tools/v22/summarize_comparison.py "$out/comparison_repro"
```

The power comparison requires matching input vector hashes, exact observation
window endpoints and matching payload counts. DPD hierarchical power is a subset
of total power. The zero-delay mapped gate simulation checks payload against the
golden vectors and supplies SAIF to the existing TT activity-power flow. The
toggle-rate sum covers file-annotated DPD clock-gate outputs. Energy per position
divides the power integrated over the observation window by 64 positions per
checked payload word. The idle window has no payload. Full activity files stay
in the run directory.

The default FPGA AXI-Lite synthesis smoke uses the project Tcl in `synth`
mode. Use a Windows-local source directory for Vivado.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\syn\run_ooc_thermo5_axil_control.ps1 -Implementation synth
```

## Functional verification

Native VCS single-tap and four-tap differential tests passed. The selected RTL
comparison includes invalid-cycle outputs, stalls, reset flush, varying
coefficients and saturation input extremes. In these two directed and seeded
cases the candidate updated the wide data path on 1,427 of 2,904 and 1,431 of
2,934 baseline enabled cycles respectively. These are RTL enable observations.

G8 directed and QAM RF outputs matched the saved V2.1 frozen reference.
The seven-test Thermo5 UVM target passed (six positive cases and expected
illegal-frame assertion). XSim passed the required default-path 56-word
centered-EF1 check using a Windows-local temporary source directory after the
WSL UNC working-directory attempts failed. Static infrastructure checks passed
50 tests after the source-chain audit was updated to check the new zero default
and explicit parameter propagation.

The 16-case native G8 UVM matrix passed. The eight common traces per case
matched the saved V2.1 G8 references byte-for-byte (128 matches), with exact
vector hashes. This includes the AXI-Lite pending commit, graceful stop,
restart and reset-under-stall cases.

The default FPGA AXI-Lite Vivado synthesis smoke produced a checkpoint on the
first attempt, but PowerShell treated the vendor `fpga_compiler` feature
message on stderr as a terminating `NativeCommandError`. The recovery used
the same project Tcl and arguments with native stdout/stderr capture. Vivado
exited zero, logged `THERMO5_AXIL_SYNTH_STATUS=PASS`, and produced a verified
checkpoint, utilization report and clock report. The feature-load message is
still visible in the recovered console log. Both attempts are retained under
`runs/v22_frontend/ooc_synth_native_logs` and `ooc_synth_retry_logs`.

## Native ASIC front-end results

Both builds completed DC synthesis, PrimeTime at five PVT corners under the
project SDC, and Formality against their own RTL with 63,399 passing compare
points each. The two timing analyses used the same SDC, library and script per
corner. Every matched activity window passed the gate simulation payload or
idle check. All ten power points had 100% net annotation and at least 99.96%
fully annotated leaf cells. The two run manifests and window inputs passed
314 artifact and vector hash checks. These numbers are from this V2.2 run.

| Metric | Baseline | Idle hold |
| --- | ---: | ---: |
| Mapped cell area (µm²) | 306,051.943 | 306,002.453 |
| Minimum setup slack (ns) | +0.095512 | +0.095116 |
| Minimum hold slack (ns) | +0.023261 | +0.023261 |
| Reported constraint violations across five corners | 0 | 0 |
| Integrated clock gates | 1,860 | 1,860 |

| Activity window | Baseline top (mW) | Idle-hold top (mW) | Top change | Baseline DPD (mW) | Idle-hold DPD (mW) |
| --- | ---: | ---: | ---: | ---: | ---: |
| Full-rate 256-QAM | 68.70 | 68.70 | 0.0% | 31.30 | 31.30 |
| 50% duty | 46.90 | 39.10 | −16.6% | 25.80 | 18.00 |
| 10% duty | 29.50 | 15.40 | −47.8% | 21.60 | 7.49 |
| Reset-released idle | 24.40 | 9.21 | −62.3% | 20.00 | 4.82 |
| High PAPR | 81.80 | 81.80 | 0.0% | 38.20 | 38.20 |

The idle window had 801 DPD clock-gate outputs with nonzero toggle rate in
the baseline and 161 with idle hold. The summed toggle rate fell by about
79.9%. The gating cell count is the same in both maps. The mapped area differs
by 0.016% and the worst setup slack differs by 0.396 ps. At the displayed
report precision, continuous traffic and high PAPR have the same power across
both builds. The low-duty windows show a lower energy per checked position.

Keep the option available for G8 front-end evaluation. Product build defaults
are `EF1_IMPL=0` (A0) and `DPD_IDLE_HOLD=0`. The power estimates use zero-delay
mapped switch activity and pre-layout clock loading. Silicon power and
post-route timing are outside the experiment's scope.

## Evidence paths

The paired native run is `runs/v22_frontend/comparison_native/`. Its root
contains `status.csv`, `design_comparison.json`, and `power_comparison.csv`.
Each mode has original DC reports in `synthesis/top/G8/reports`, five
PrimeTime reports in `pt_project_sdc/top/G8`, Formality reports in `fm/top/G8`,
VCS and SAIF output in `activity_gate/G8`, and the matching power, annotation,
clock activity and window manifest in `power/top/G8`. The RF and UVM evidence
is in `runs/v22_frontend/rtl_verified` and `runs/v22_frontend/uvm_matrix`.
