# V2.4 DPD active power

The experimental branch `dsm_v2.4_dpd_active_power` starts from frozen
V2.2 `f1960da1`. The G8 EF1 comparison fixes STEP at 7168 and keeps DPD
idle hold enabled. The product ASIC top defaults to A0, with idle hold and
all three V2.4 options disabled. The three options are elaboration
parameters. The experiment covers RTL and pre-layout ASIC evidence.

**Identity bypass and repaired zero-coefficient isolation pass the
tested pre-layout G8 ASIC gates as opt-in options.** The original
zero-coefficient isolation map failed the electrical gate. The passing
follow-up uses a mapped buffer repair. History-tap hold applies to
multi-tap front ends.

## Independent RTL options

| Mask | Option | Datapath behavior |
| --- | --- | --- |
| 1 | Identity bypass | Detects exact representable Q14 unity on the current real tap, zero on its other components and zero coefficients on all enabled history taps. Carries the decision alongside accepted data. Reuses the sample pipeline, isolates the square and complex multiplier inputs, and uses the sign-extended current I/Q at S8. |
| 2 | Zero-coefficient operand isolation | Uses the sample-aligned real and imaginary coefficient components to gate the corresponding C3 and C5 multiplier operands. Gates the magnitude path when both nonlinear degrees are unused. Gates the final multiplier sample operands when the corresponding computed gain component is zero. |
| 4 | Inactive history-tap hold | Keeps S0 through S7 data registers stable when their stage-specific tap enable is false. Tap-zero, S8/S9 reductions, protocol state, reset and the word history retain their original update behavior. |

Config detection consumes the coefficients presented on a DPD acceptance
edge. These are the effective committed image at the normal frontend entry
point. Each tap-enable and identity decision advances with the existing
pipeline clock enable, so an in-flight word retains its configuration
during a commit or backpressure. Word history continues to capture input
on every accepted word. Identity bypass uses the existing output saturation
path. For the supported width domain, unity multiplication shifts to the
same signed input and the saturation flag stays clear.

## Workloads and RTL evidence

The top bench exercises G8 and all four RF planes, independently predicted
by the unmodified fixed-point model. It writes and reads back six Q14
coefficients, checks commit acknowledgment at the effective frame boundary,
and checks every parallel word and each serialized position in the
reference serializer. The live update starts in identity and applies the
archived dense image at the second frame boundary. The same staged sources
are usable for zero-delay mapped activity. All 20 XSim cases passed for
the original archived input shape and all 20 passed for the active-region
shape at independent masks 0, 1, 2 and 4. The active-region live-update
window checked 480 payload words at the same clock edges in each mask.
The second image was programmed at external beat count 73 and acknowledged
at count 185 in every case. Combined mask 7 also passed all five active
profiles with identical capture and configuration markers.

| Workload | Active taps | Nonzero Q14 components | Coefficient provenance |
| --- | ---: | ---: | --- |
| Identity 256-QAM | 1 | 1 of 6 | Exact `[16384, 0, 0, 0, 0, 0]` control |
| Sparse nonidentity 256-QAM | 1 | 2 of 6 | Generated control `[16017, 0, 8060, 0, 0, 0]` |
| Dense nonidentity 256-QAM | 1 | 6 of 6 | Archived memoryless fit `[16017, 423, 8060, -2996, 19006, -13806]` |
| Live update 256-QAM | 1 | 1 → 6 of 6 | Identity followed by archived dense |
| Dense nonidentity high PAPR | 1 | 6 of 6 | Archived memoryless fit on the V2.2 synthetic high-PAPR stress input |

Coefficient order is C1 real, C1 imaginary, C3 real, C3 imaginary, C5 real,
C5 imaginary. The archived coefficient file is
[`memory_poly_q214_20260715.csv`](../evidence/dpd/memory_poly_q214_20260715.csv).
Its four-tap memory polynomial has 23 nonzero components in 24 slots.
These quantized modeled fits establish a real nonidentity calculation in the
digital chain. There is no measured prevalence of coefficient or tap
profiles in operating traffic, so the report gives scenario-level results.

The active-region workload omits the leading/trailing zero padding present
in the prior V2.2 input files. It starts at archived source word 320 for
the 560-word 256-QAM frames and word 56 for the 1,064-word high-PAPR frame.
The source sample PAPRs are 7.88 dB and 22.82 dB respectively.
The selected source lengths obey the original AXI alignment. The DPD
activity bench reuses the first 256 16-lane words from the unmodified
Frame Gain and x2 interpolation model for each selected active region.

The standalone differential uses all eight masks at one and four taps. It
compares ready, valid, metadata, I/Q and the per-lane saturation flags on
every post-reset cycle, including invalid cycles. Directed cases put a
nonzero value into each independent near-identity coefficient position,
toggle the last active history tap with nonzero history, exercise both
neighbors of Q14 unity, and include a zero-active-tap condition. Seeded
traffic adds source gaps, output stalls, signed extrema and reset of an
occupied pipeline. XSim and Icarus both ran the test.

The four-tap XSim test observed 935, 1,083 and 1,245 S7 hold opportunities
on history taps 1, 2 and 3 out of 1,416 baseline S7 data-enable cycles
per tap. This is a schedule-level indication of suppressed register
updates. Evaluating clock-gate insertion and power requires mapped
analysis. The one-tap ASIC produced identical RTL activity counts with
history-tap hold enabled and disabled.

| Continuous DPD profile | V2.2 idle hold | Identity bypass | Zero isolation | Tap hold |
| --- | ---: | ---: | ---: | ---: |
| Identity 256-QAM | 455,571 | 67,391 (−85.2%) | 278,434 (−38.9%) | 455,571 |
| Sparse 256-QAM | 552,241 | 552,241 | 546,950 (−0.96%) | 552,241 |
| Archived dense 256-QAM | 999,066 | 999,066 | 999,066 | 999,066 |
| Archived dense high PAPR | 876,236 | 876,236 | 876,236 | 876,236 |

The counts are sampled bit flips on a common set of DPD arithmetic
registers and square operands across 16 lanes. They exclude clock-tree
power, added controls, additional bypass flops, glitches and the
rest of the ASIC top. The dense counts agree across these variants.
Mapped analysis is needed to quantify mux overhead and top-level energy.

## V2.2 short-burst controls

The matched direct-DPD sweep accepts the same ordered 256-word dense
nonidentity payload for every pattern. It compares idle hold off and on at
burst lengths 1, 4, 16, 64 and 256 words with gaps of 1× and 9× the burst.
Single-word bursts also sweep gaps of 0–16 and 32 cycles. The bench checks
the independent Python DPD output for every word and every mode. The first
word exits 11 cycles after acceptance and the tail word exits 11 cycles
after its acceptance. Empty cycles are measured with no incoming word and
a zero valid pipeline at the sampling edge. On this schedule a gap of
11 cycles or shorter contains no eligible empty cycle. The sweep uses the
DPD boundary, where exact per-word gaps can be controlled independently of
the ASIC input gearbox. It establishes data-enable behavior and accepted
word rate, with ASIC top burst energy still open.

| Burst words | Gap at 1× | Accepted/cycle | Empty cycles | Gap at 9× | Accepted/cycle | Empty cycles |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 1 | 49.04% | 0 | 9 | 9.99% | 0 |
| 4 | 4 | 49.33% | 0 | 36 | 10.00% | 1,600 |
| 16 | 16 | 50.00% | 80 | 144 | 10.00% | 2,128 |
| 64 | 64 | 50.00% | 212 | 576 | 10.00% | 2,260 |
| 256 | 256 | 50.00% | 245 | 2,304 | 10.00% | 2,293 |

The window includes the pipeline drain and the final scheduled gap.
At gap 11 there were zero empty cycles. At gaps 12, 16 and 32 there
were 256, 1,280 and 5,376 empty cycles, respectively. Measured S0–S7
update opportunities removed by idle hold equal the empty-cycle count
in every schedule. Cross-schedule comparisons use cycles and enables
because retained invalid data can differ at the start of a subsequent
schedule.

## Native front-end evidence and ASIC gates

The original VCS compile and the standalone, DC, PrimeTime and
Formality startup attempts encountered license checkout failures.
The licensed VCS V-2023.12-SP1 rerun passed all seven default UVM cases
and the standalone eight-mask differential at one and four taps.
The native G8 matrix passed 16 cases each at masks 0, 1, 2, 4 and 7,
for 80 cases with zero UVM errors or fatals. All 640 pairs of common
trace files matched the V2.2 G8 idle-hold reference byte-for-byte.
The cases include stop/restart and graceful stop with a live commit.

The fresh XSim runs passed the standalone differential, 56-word default
smoke, and all 25 G8 active-region cases. The 150 activity comparisons
and G8 capture/configuration windows reproduced both original summary
files byte-for-byte.

The licensed V2.4 matched run used masks 0, 1 and 2 at the G8 single-tap
ASIC top with STEP 7168 and V2.2 idle hold enabled. All three Design
Compiler maps and RTL-to-map Formality checks passed. PrimeTime completed
all 15 project-SDC corner analyses with positive setup and hold slack.
The area gate permits up to 2% growth against mask 0. Formality matched
63,431, 64,071 and 62,950 compare points for masks 0, 1 and 2,
respectively.

| ASIC mask | Mapped cell area (µm²) | Area change | Worst setup (ns) | Worst hold (ns) | PrimeTime electrical report entries across all five project-SDC corners |
| --- | ---: | ---: | ---: | ---: | ---: |
| 0, idle-hold control | 307,130.53 | — | +0.095226 | +0.023261 | 0 |
| 1, identity bypass | 307,980.48 | +0.27674% | +0.094857 | +0.023954 | 0 |
| 2, zero-coefficient isolation | 295,644.73 | −3.73971% | +0.094965 | +0.023954 | 3,582 |

Mask 2 has 96 max-fanout violations in each corner at actual fanout 34
against a limit of 32. The `ssg0p81vm40c` corner also reports 3,102
max-transition violations. The 3,582 total counts report entries across
corners, including repeated findings. The post-repair Design Compiler
reports also retain 30 `core_clk` minimum-delay/hold rows in each mask
under the synthesis profile's 0.080 ns hold uncertainty. The table uses
the project-SDC PrimeTime results for the timing and electrical gates.

All 15 zero-delay mapped VCS/SAIF/PrimePower windows passed their output
oracle and activity checks. PrimePower annotated 100% of nets, with 99.97%
leaf annotation for masks 0 and 1 and 99.91% for mask 2. Each power pair
uses the same source vector bytes, clock window and consumed word count.
The ramp-warning audit found zero file toggles on the reported pins
across all 15 windows. The run uses the prior G8 constraints and the
TT activity-power corner.
Energy is `top average mW × window ns / (64 × consumed payload words)`
in pJ per four-plane position.

| Active-region workload | Consumed words | Mask 0 top (mW) | Mask 1 top (mW) | Mask 1 energy change | Mask 2 top (mW) | Mask 2 energy change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Identity 256-QAM | 480 | 86.8 | 71.7 | −17.40% | 73.2 | −15.67% |
| Sparse nonidentity 256-QAM | 480 | 87.9 | 87.9 | 0.00% | 77.1 | −12.29% |
| Dense nonidentity 256-QAM | 480 | 91.7 | 91.6 | −0.11% | 82.9 | −9.60% |
| Live update 256-QAM | 480 | 89.5 | 83.1 | −7.15% | 78.7 | −12.07% |
| Dense nonidentity high PAPR | 984 | 85.4 | 85.4 | 0.00% | 77.6 | −9.13% |

Identity bypass clears the 5% energy-reduction gate in the identity and
live-update windows. Its sparse, dense and high-PAPR power results meet
the 1% maximum power-increase threshold. Zero-coefficient isolation
clears the energy gate in its sparse workload. The original mask 2
map fails ASIC admission on electrical violations. The repair results
below use the same project constraints.

| Gate | Status |
| --- | --- |
| RTL protocol, payload, metadata and saturation differences | Zero in completed VCS, XSim and Icarus differential tests |
| Default-path XSim and FPGA synthesis-only smoke | PASS, 56 words and native Vivado checkpoint |
| Native VCS UVM and trace campaign | PASS, 7 default cases, 80 G8 cases, 640 matched traces |
| Native ASIC synthesis and area delta ≤2% | PASS, maps 0/1/2 and area gate on masks 1 and 2 |
| Native ASIC RTL-to-map Formality and five-corner setup/hold timing | PASS, 3 Formality and 15 timing reports |
| PrimeTime project-SDC electrical constraints | PASS mask 1 and repaired mask 2. Original mask 2 failed. |
| Top unit-position energy reduction ≥5% in targeted workloads | PASS, masks 1 and 2 |
| Top power regression ≤1% across other critical workloads | PASS, masks 1 and 2 |
| Tested pre-layout ASIC admission | PASS mask 1 and repaired mask 2 as opt-in options. Original mask 2 failed. |

## Zero-coefficient isolation electrical repair

PrimeTime resolved the original mask 2 violations to two disjoint sets of
DPD lane nets. In every corner, 96 NOR drivers served 34 leaf loads against
a limit of 32. In the slow cold corner, 94 other nets accounted for 3,102
transition entries, comprising one output and 32 leaf inputs per net.
Their INR drivers exceeded the 0.250000000 ns transition limit by
0.915–0.952 ps. The native topology and nine-digit report are
`pt/net_loads.tsv` and `pt/constraints_precise.rpt` in the repair run.

PrimeTime's physical-free automatic ECO probe on a standalone fanout case
required the unavailable PrimeTime SI/ECO feature. The repair uses the
existing deterministic buffer-split flow with the exact native driver and
sink counts. One library BUFFD2 drives 17 or 16 selected loads on each of
the 190 target nets. The structural audit checked all 1,922 module
definitions and confirmed 190 added buffers and 3,136 moved combinational
input pins in 16 DPD modules. The other 1,906 module bodies are identical.
All 3,059 mapped SDC commands match as a multiset, and each PrimeTime corner
used the original project SDC. All 1,844 instantiated clock-gate paths,
cell types and connections match. The relinked DC report emitted `PWR-947`
because the session had no pre-existing clock-gate inference metadata.
The clock-gate structure comes from the independent netlist audit.

The repaired map occupies 295,719.21 µm². The buffers add 74.48 µm²
(0.0252%) to unrepaired mask 2, and the result is 3.71546% smaller than
mask 0. All five project-SDC corners have zero electrical violations.
Worst setup and hold are +0.094965 and +0.023954 ns. Native
RTL-to-repaired-map Formality passed.

| Matched workload | Mask 0 top (mW) | Unrepaired mask 2 top (mW) | Repaired mask 2 top (mW) | Repaired top energy change vs mask 0 |
| --- | ---: | ---: | ---: | ---: |
| Identity 256-QAM | 86.8 | 73.2 | 73.2 | −15.67% |
| Sparse nonidentity 256-QAM | 87.9 | 77.1 | 77.1 | −12.29% |
| Dense nonidentity 256-QAM | 91.7 | 82.9 | 82.9 | −9.60% |
| Live update 256-QAM | 89.5 | 78.7 | 78.7 | −12.07% |
| Dense nonidentity high PAPR | 85.4 | 77.6 | 77.6 | −9.13% |

All five fresh zero-delay VCS gate simulations passed the payload oracle.
Vector hashes, window edges and consumed counts align across mask 0 and
both mask 2 maps. The live-update request and acknowledgment retained
their matched accepted-beat markers. PrimePower annotated 100% of nets
and 99.91% of leaf cells on the repaired map. Sparse energy is 5.5071 pJ
per four-plane position versus 6.2786 pJ for mask 0, clearing the 5%
savings gate. The four other measured workloads clear the 1% maximum
power-increase gate. Unrepaired and repaired power reports agree at their
displayed precision. The repaired map passes the tested pre-layout G8
gates. Placement, CTS, routed timing and combined-option power remain open.

The original maps are local under
`runs/v24_frontend/native_mapped_recheck_eRS1EaIr/`.
The follow-up artifacts are under `runs/v24_frontend/mode2_electrical_YGDHYl8U/`.
`buffer_split/synthesis/top/G8_eco/eco_manifest.json` lists each moved pin.
`structural_check.json` captures the checked structure.
`matched_eco_comparison/admission.json` records the gate outcomes,
`power_comparison.csv` and `original_to_repaired_power.csv` give paired
results, and `provenance.json` binds the source, SDC, topology, structural
and workload evidence.
The canonical design JSON also retains the raw DC relink inference
counters. The local `structural_check.json` records the mapped ICG instance count. The repaired inferred gated-register
count is unavailable with `PWR-947`.

The checked-in replay drivers take the prior native map directories and
the workload manifest as inputs. They regenerate the native topology
from the hash-checked original timing reports. Set `maps` to a
completed `run_mapped.py` directory containing `mode0` and `mode2`,
and `workloads` to the corresponding hash-bound active vectors.
Use the licensed native tools and point `V21_PDK_ROOT` to the local
TSMC28 RVT library root.

```bash
maps=/path/to/native_mapped
workloads=/path/to/workloads_active
export V21_PDK_ROOT=/path/to/standard_cell_rvt
mkdir -p "$PWD/runs/v24_frontend"
repair=$(mktemp -d "$PWD/runs/v24_frontend/mode2_eco_repro_XXXXXXXX")
python3.12 tools/v24/repair_buffer_split.py "$repair" "$maps/mode0" "$maps/mode2" "$workloads"
python3.12 tools/v24/verify_gate_structure.py "$repair"
python3.12 tools/v24/full_eco_verify.py "$repair"
python3.12 tools/v24/audit_eco_comparison.py "$repair"
```

## Repaired mask 2 sparse bursts

The mapped sparse 256-QAM burst check paired original mask 0 with the
repaired mask 2 across two burst sizes and two idle schedules. Each
zero-delay ASIC power window starts at the first RF payload and includes
terminal drain and the programmed post-drain idle. The 1× and 9× idle
intervals are in core cycles relative to burst length. Measured payload
slot occupancy includes the drain and idle time.

| Burst words | Programmed idle | Measured occupancy | Mask 0 top energy (pJ/position) | Repaired mask 2 top energy (pJ/position) | Energy change |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 112 | 1× | 47.558% | 6.6385 | 5.9326 | −10.63% |
| 112 | 9× | 9.898% | 12.0511 | 11.3294 | −5.99% |
| 560 | 1× | 49.492% | 6.9564 | 6.1915 | −11.00% |
| 560 | 9× | 9.980% | 12.3825 | 11.5952 | −6.36% |

All eight gate simulations passed the oracle and the matched vector
and exact-window checks. PrimePower annotated 100% of nets, with
99.97% baseline and 99.91% repaired leaf-cell annotation. One FSDB
conversion startup timeout recovered on retry. The run retains both
attempts. The results apply to the tested sparse, pre-layout schedules.

The local burst evidence directory `runs/v24_frontend/burst_mode2_FiDGmUjR/`
contains `power_comparison.csv`, `inputs.json` and `ramp_audit_summary.json`.
Replay the burst matrix with the paired mapped VCS executables created
by the baseline and repaired activity runs above.

```bash
mkdir -p "$PWD/runs/v24_frontend"
burst=$(mktemp -d "$PWD/runs/v24_frontend/mode2_burst_repro_XXXXXXXX")
python3.12 tools/v24/run_burst.py campaign "$burst" "$workloads" \
  "$maps/mode0" "$repair/eco_recheck"
```

## Reproduction and evidence

In the isolated V2.4 worktree, set `v22` to the previous worktree's native
idle-hold run. Commands below create fresh directories under `runs`.
The default UVM testbench and its FIFO-empty oracle use centered-cubic
interpolation. The separate default XSim smoke uses causal interpolation.

```bash
v22=../wt_v22_dpd_idle_hold/runs/v22_frontend/comparison_native/hold
out=$(mktemp -d "$PWD/runs/v24_frontend_repro_XXXXXXXX")
export VCS_HOME=/opt/Synopsys/vcs/V-2023.12-SP1
export PATH="$VCS_HOME/bin:$PATH"
python3.12 tools/v24/workloads.py "$out/workloads_repro" \
  "$v22/rf/vectors/qam" "$v22/activity/high_papr"
bash verification/v24/run_dpd_active_power_vcs.sh "$out/block_vcs_repro"
python3.12 verification/uvm/refmodel/python/generate_thermo5_frontend_vectors.py \
  --output-dir "$out/default_vectors_repro" --words 56 --seed 20260930 \
  --tidsm-order 1 --step 7168 --interp-mode centered_cubic
make -C verification/uvm/sim thermo5-vcs-regression \
  PYTHON=python3.12 THERMO5_OUT="$out/default_uvm_repro" \
  THERMO5_VECTORS="$out/default_vectors_repro" \
  THERMO5_CENTERED_CUBIC=1 THERMO5_TIDSM_ORDER=1 THERMO5_STEP=7168
reference=../wt_v22_dpd_idle_hold/runs/v22_frontend/uvm_matrix/uvm/G8.ls7qk9_9
for mask in 0 1 2 4 7; do
  python3.12 tools/v22/run_uvm_matrix.py "$out/uvm_mask${mask}_repro" "$reference" "$mask"
done
python3.12 tools/v24/run_mapped.py "$out/mapped_repro" "$out/workloads_repro" --masks 0 1 2
```

For the native XSim checks use a Windows shell with the local Vivado
installation. The same commands run from WSL using `/init` and converting
the paths with `wslpath -w`. Point the PowerShell variable `$workloads`
at the `workloads_repro` directory generated above.

```powershell
.\verification\v24\run_dpd_active_power_xsim.ps1 -OutputDir .\runs\v24_block_repro
.\verification\v24\run_dpd_active_power_xsim.ps1 -OutputDir .\runs\v24_activity_repro -WorkloadsDir $workloads
.\verification\v24\run_g8_workloads_xsim.ps1 -OutputDir .\runs\v24_g8_repro -WorkloadsDir $workloads
.\verification\v24\run_g8_workloads_xsim.ps1 -OutputDir .\runs\v24_combined_repro -WorkloadsDir $workloads -Masks 7
```

```bash
python3.12 tools/v24/summarize_rtl.py runs/v24_activity_repro runs/v24_summary_repro \
  --g8 runs/v24_g8_repro --combined runs/v24_combined_repro \
  --workloads "$out/workloads_repro"
```

The FPGA AXI-Lite check used the project
`syn/run_ooc_thermo5_axil_control.tcl` with XCZU15EG, 218.75 MHz core,
100 MHz AXI-Lite, `synth 0 1 7168`. Native Vivado 2026.1 exited zero,
reported `THERMO5_AXIL_SYNTH_STATUS=PASS` and produced the checkpoint,
clock and utilization reports. The console also carries the vendor
`fpga_compiler` feature message from the V2.2 smoke. Native stdout/stderr
capture preserves that message and the exit code.

The original raw evidence is local under `runs/v24_frontend/`. The workload
manifest and all vector hashes are in `workloads_active/workloads.json`.
The original native license probes are in `license_probes/` and the
initial UVM attempt is in `default_uvm_driver.log`. The centered-cubic UVM recipe has
56-word and seven-word FIFO-empty oracle generation logs and a Make dry
run in `uvm_recipe_check/`. The standalone differential reports are in
`block_diff_xsim_counters/` and `block_diff_icarus_counters/`. The original
archived-vector top matrix is in `g8_workloads_xsim_final/`, the matched
active-region cases are in `g8_workloads_xsim_active/`, and the five
combined cases are in `g8_workloads_xsim_mask7/`. Exact activity windows,
configuration markers and the 150 unique comparisons are indexed under
`rtl_summary_final/`. The default 56-word XSim smoke is in
`xsim_smoke_retry_logs/`. Vivado synthesis evidence is in
`ooc_synth_logs/`.

The fresh VCS commands, source hashes, default test markers and rehashed
G8 trace pairs are indexed in
`runs/v24_native_dv_ZPPUybnd/verification_summary.json`. The fresh XSim
commands, input hashes and transcripts are in
`runs/v24_xsim_supplement_8PI3s4hc/`. `make v15-infrastructure` passed
all 50 checks and `git diff --check` passed.

The matched ASIC run is under
`runs/v24_frontend/native_mapped_recheck_eRS1EaIr/`. Its
`orchestration.json` records the independent parallel launches and
the join command. The serial baseline launcher completed every mask 0
stage and then exited 1 at its existing-directory guard for the
independently launched mask 1. Both candidate launchers and the join
exited 0. `matched_comparison/stage_results.json` verifies native stage
exits and binds the source, workloads and activity-window hashes.
`matched_comparison/design_comparison.json` and
`matched_comparison/power_comparison.csv` contain the paired results.
