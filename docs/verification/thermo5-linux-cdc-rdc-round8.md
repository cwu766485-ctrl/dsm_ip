# Thermo5 Linux CDC/RDC Round 8 — Execution and Evidence Closure

**Report date:** 2026-11-24 (Asia/Singapore)  
**Overall status:** **OPEN**

Status labels are literal: **PASS**, **FAIL**, **OPEN**, and **NOT RUN**. A
running tool command has no result status until its reports and exit status are
available.

## Baseline and worktree

- Worktree: `/home/ray/workspace/dsm_ip_cdc_rdc`; branch
  `work/thermo5-linux-cdc-rdc`; HEAD
  `336c1ce2a2f4a780cc586eb77173240c141b9bbd` (Round 7 evidence commit).
  Round 7 was preserved locally as that commit; it has not been merged into
  `thermo5`.
- Round 6 evidence HEAD: `0c8719098351d37b038ff62272f281e203a3644d`.
  Product RTL source baseline: `2901ccd493f259fe2627f985703074d81b5d9ab4`.
  `git diff 2901ccd -- rtl` is empty. No Product RTL was changed.
- Round 8 changes are uncommitted verification, formal, PPA audit, and
  documentation changes. The exact file and tool hashes are in
  [`tool_environment.json`](data/thermo5-linux-cdc-rdc-round8/tool_environment.json).
- Product configuration remains W16, GAIN_W16, DPD_MAX_TAPS=1,
  INTERP_TAPS=2, centered cubic interpolation, `FPGA_USE_XPM_FIFO=1`,
  `DSM_ARCH=0` EF1 and `DSM_ARCH=2` MASH 1-1, XPM FIFO width 466 bits, depth
  16, FWFT, read latency 0, two CDC stages, and `USE_ADV_FEATURES=0400`.
- Actual Round 6 SpyGlass CDC/RDC logs read
  `research/vcu118_arch/compiletime_product.sgdc`, SHA-256
  `84bfa1507572d5ee0c0f83f12021e4e76bbf02a39886587b534573ac8b399c2d`.
  Round 8 did not run a SpyGlass goal, so there is no claim that Round 8
  re-read this SGDC. Its hash and Round 8 `NOT RUN` status are recorded in the
  machine-readable environment manifest. The timing XDC SHA-256 is
  `3108ee723cc0549428573234399ffec3d4e5588d03b0ae2ef8a5933b17df05ee`.

## A — EDA tool startup

| Check | Status | Evidence and limit |
|---|---|---|
| Round 7 VCS startup | **FAIL** | Saved probe recorded `VCS_ARCH_OVERRIDE=linux64`; VCS V-2023.12-SP1 rejected WSL2 kernel `6.6.87.2-microsoft-standard-WSL2` before compile. |
| Round 8 VCS minimal probe | **PASS** | `VCS_ARCH_OVERRIDE=linux`; compile and simulation exit codes are zero. VCS executable and kernel hashes/versions are recorded in the environment manifest. |
| Round 8 EF1/MASH VCS UVM | **PASS** | Both compile and simulation passed under WSL2; this is experimental evidence, not a qualified Synopsys Linux host result. |
| Qualified Linux host VCS rerun | **OPEN** | No qualified Synopsys Linux host was available in this execution environment. The successful WSL run cannot substitute for that rerun. |
| Native Windows Vivado launch/license | **PASS** | Vivado 2026.1 build 6511674 starts in Windows batch mode and reports an active GOLD license. |
| Linux Vivado launch | **FAIL** | Installed Linux launcher is incomplete and lacks `lnx64.o/prodversion`; no synthetic file was added. |

The saved Round 6 product VCS results passed, but the original run did not
retain a complete environment snapshot. Round 8 explicitly reproduced the
`linux` compatibility setting and separately preserved the Round 7 `linux64`
startup rejection. No license-server environment values are included in the
tracked manifest.

## B — Full product reset simulation

The compile-time product top is `tid32_thermo5_compiletime_tx`, with the real
XPM FIFO hierarchy and the independent PA Golden scoreboard. The new directed
scenario checks two abort/restart epochs, source and PA valid/payload stability
while stalled, no old-epoch output after reset, metadata/config/frame-marker
association, full drain, and exact ordered replay of all 56 Golden words.

| Architecture | Status | Observed coverage and result |
|---|---|---|
| EF1 (`DSM_ARCH=0`) | **PASS** | Two aborts, 37/37 discarded beats, FIFO full, PA stall, DPD pipeline active, partial-frame phase 5/5, gearbox residual 8/8, AXI-Lite config abort with held B response, 56-word replay, 36 replay stalls, metadata/config and drain pass. |
| MASH 1-1 (`DSM_ARCH=2`) | **PASS** | Two aborts, 72/72 discarded beats, FIFO full, PA stall, DPD active, partial-frame phase 8/8, gearbox residual 2/2, MASH credit 65/65 at aborts, AXI-Lite config abort, 56-word replay, 38 replay stalls, metadata/config and drain pass. |
| UVM errors/fatals | **PASS** | Zero errors and zero fatals in both runs; strict runner checked required sentinel fields. |
| Qualified-platform rerun | **OPEN** | These results ran under WSL2 with `VCS_ARCH_OVERRIDE=linux`; the target qualified host was not available. |

Raw compile and simulation logs are retained under
`runs/linux_cdc_rdc_round8/reset_epoch_vcs_linux_override_final/`. The machine
manifest contains the observed scenario counters. The test gives end-to-end
simulation evidence at the PA boundary; it does not independently prove every
native RDC path or internal XPM metastability containment.

## C — XPM Gray pointer routed timing

The first EF1 synthesis attempt exposed Vivado `Constraints 18-515`: the
`set_max_delay` startpoint used Gray source Q pins, causing path segmentation.
That attempt was stopped before route and its raw log was preserved. The next
source-C-pin run removed `18-515` but its methodology report found `TIMING-18`
for `common_aresetn`: the loop's later `set_input_delay` calls replaced the
prior clock association. That constraint audit failed, so its synthesis DCP was
not used as signoff. The Tcl now adds the reset input delay for all three
clock domains with `-add_delay`. The active EF1 flow reloads the saved
synthesized checkpoint, resets timing, reapplies the corrected XDC and Tcl
constraints, and reruns the full implementation. The source clock pin is the
`set_max_delay -datapath_only` startpoint; `set_bus_skew` uses source and
destination register-cell groups. AMD documents the clock pin as a valid
startpoint and warns that path segmentation can alter other timing constraints
([UG835 `set_max_delay`](https://docs.amd.com/r/2022.1-English/ug835-vivado-tcl-commands/set_max_delay),
[UG903 path segmentation](https://docs.amd.com/r/en-US/ug903-vivado-using-constraints/Path-Segmentation)).

| Check | Status | Evidence and limit |
|---|---|---|
| Source-C-pin synthesis constraint audit | **FAIL** | Removed `18-515`, but `report_methodology` found `TIMING-18` because `common_aresetn` lacked input delay associations for two of its three clocks. This intermediate checkpoint is not accepted as timing evidence. |
| Corrected EF1 timing reapplication | **PASS** | The final route flow reloaded the checkpoint, ran `reset_timing`, and applied the `-add_delay` fix. `check_timing` reports zero no-clock, unconstrained endpoint, missing/partial input delay, and missing/partial output delay checks. Methodology has 851 checks with 320 `SYNTH-10` and 531 `XDCH-2` warnings, and no `TIMING-18`. |
| Four XPM Gray groups | **PASS** | The corrected run matches regular/extended read/write widths 4/5/4/5, verifies every stage-zero `ASYNC_REG`, and reports one non-empty launch/destination group per pointer. |
| Synthesized CDC/exception audit | **PASS** | 128 cross-domain paths are safe (0 unsafe, 0 unknown); seven false-path CDC endpoints are reported as reset/synchronizer crossings. The exception report lists only explicit reset/first-stage targets and the four Gray `max_dpo` entries; no clock groups are used. |
| Routed EF1 endpoint audit | **NOT RUN** | The corrected run has not yet produced a routed DCP, 18-endpoint TSV, timing, bus-skew, routed CDC, methodology, or recovery/removal reports. |
| Routed MASH endpoint audit | **NOT RUN** | MASH Place/Route has not yet started. |
| Constraint priority | **OPEN** | No `set_clock_groups` or global false path is present in the timing XDC/PPA Tcl. Existing false paths target selected reset CLR pins and explicitly checked first-stage synchronizer pins. Routed exception/methodology reports are required to prove priority and non-overlap. |
| Physical CDC closure | **OPEN** | A synthesis group match is not routed timing evidence. All 18 routed first-stage D endpoints must be present; any missing endpoint is a failure. |

The Tcl fail-closes if any expected group, bit, stage-zero D endpoint, or routed
path is missing; it also requires a total of 18 routed endpoint rows. When route
finishes, the retained output set must include the routed DCP, timing and bus
skew reports, CDC reports, exceptions, methodology, recovery/removal timing,
and every endpoint path. The OOC clock ports lack `HD.CLK_SRC`, so this flow
does not establish parent-board clock insertion delay or board-level signoff.
AMD also notes that clock-group or false-path exceptions can override a max
delay CDC constraint, so the final exception/methodology reports remain
required ([UG1387 CDC constraints](https://docs.amd.com/r/2026.1-English/ug1387-acap-hardware-ip-platform-dev-methodology/Defining-Clock-Groups-and-CDC-Constraints)).

## D — Formal and RDC root-cause closure

### DPD Formal

POR initialization and runtime asynchronous reset are separate runs. Runtime
`epoch_n` is unconstrained in the runtime and mutation builds. The only formal
constraint reported is the initialization condition `por_n==1` after
`sim_save_reset`; no quasi-static or runtime-reset freeze assumption is used.
The installed VC Formal V-2023.12-SP2 user guide explains that an async reset
which can assert during the formal phase is reported by setup checks, while
some proofs intentionally leave that reset unspecified. Adding `create_reset`
for `epoch_n` would hold it inactive throughout formal analysis and would
invalidate the required runtime-reset proof, so this run retains the setup
finding as **OPEN** rather than changing or suppressing the reset model.

| Run/check | Status | Result |
|---|---|---|
| POR setup | **PASS** | Zero reset, clock, glitch, loop, or multidriver findings. |
| POR assertions/covers | **PASS** | 6/6 assertions proven and 2/2 covers hit; the payload stage-zero assertion is proven. |
| Runtime assertions | **PASS** | 7/7 assertions proven, including reset clear and current-epoch output provenance. Six vacuity-checked assertions are reported non-vacuous. |
| Runtime covers | **PASS** | 4/4 hit: abort in flight, payload after abort, restart output, and output stall. |
| Runtime setup | **FAIL** | One reset setup finding remains for the asynchronously reset ghost/DUT flops because runtime `epoch_n` is intentionally free. |
| Runtime formal closure | **OPEN** | The dynamic reset behavior is preserved, but the VC Formal setup finding is not cleared or suppressed. This is not a setup PASS. |
| Ghost mutation negative control | **PASS** | Deliberately corrupting the shadow input payload falsifies stage 0, stage 3, and stage 6 provenance assertions; the checker detects the mutation. |

The ghost tracks accepted input operands, coefficient payload, valid, and epoch
through the DPD pipeline. It does not independently recompute DPD arithmetic or
model the full FIFO-to-PA datapath. Therefore its mutation result increases
confidence in the local provenance checker but does not close whole-product RDC
paths. Native property and setup outputs are retained under
`runs/linux_cdc_rdc_round8/formal_dpd_reset_epoch_retry4/` and summarized in
`run_manifest.json` in that directory.

### Seven native RDC families

The native inventory contains 9,542 Round 6 paths: 4,417 EF1 and 5,125 MASH.
Round 8 retains all native IDs and exact source/destination/reset/qualifier
fields in [`native_id_closure_matrix.csv.gz`](data/thermo5-linux-cdc-rdc-round8/native_id_closure_matrix.csv.gz).
No row is closed by simulation-only evidence.

| Family | EF1 / MASH paths | Native path example and reset domains | Candidate valid mask | Round 8 proof, ECO, unresolved item |
|---|---:|---|---|---|
| DPD payload/coefficient/history | 3,640 / 3,640 | `valid_pipe[10]` → `i_s0[0][15:0]`; source `common_aresetn`, destination reset `NULL`, `core_clk`. | `valid_pipe[PIPE_STAGES-1]`, `tap_enable_s0..s7`. | Local provenance assertions PASS, but runtime setup is FAIL and local proof is not bound to each native path. Whole consumer-to-PA provenance remains OPEN; no ECO established. |
| Frame-gain elastic stage | 183 / 183 | `core_tx_active_q` or elastic-stage flops → `u_frame_gain.out_valid/data`; `common_aresetn` to unreset `core_clk` destination fields. | Elastic occupancy and `out_valid`. | No path-specific reset-recovery/stall proof. Product replay is supporting simulation only. OPEN; no ECO established. |
| Frontend metadata FIFO | 318 / 318 | FIFO `count_q`/pointer → unreset metadata RAM; `common_aresetn` to `core_clk` memory fields. | FIFO occupancy/read-valid and `core_valid`. | No proof that metadata pointer/occupancy and payload epoch restart atomically. Product replay is supporting simulation only. OPEN. |
| EF1 compile-time metadata FIFO | 72 / — | `g_ef1.count` → `g_ef1.meta`; `common_aresetn` to unreset `core_clk` metadata RAM. | `rst_n && count!=0 && core_valid`; `push_meta/pop_meta`. | EF1 replay checks output metadata, but no internal native-path proof. OPEN; no ECO established. |
| MASH backend payload/metadata FIFO | — / 780 | `u_core.pa_valid_reg` → `s1_mem`; `common_aresetn` to unreset `core_clk` FIFO storage. | `meta_valid_pipe`, FIFO count/raw-valid, encoder-valid, credit count. | Credit=65 and replay checks are supporting simulation. No proof of complete reset flush/restart across core pending, FIFO, encoder and metadata. OPEN. |
| XPM FIFO reset/busy qualifier | 110 / 110 | Product control/reset synchronizer → XPM reset/empty qualifier; `common_aresetn` source with `core_clk`/`s_axis_aclk` destinations. | `full/empty`, reset-busy, local reset and synchronized opposite-domain reset qualifiers. | No internal XPM reset-recovery/metastability containment proof. No waiver or vendor exemption. OPEN. |
| XPM memory/DOUT reset qualifier | 94 / 94 | Axis reset synchronizer → XPM RAM/DOUT storage; `common_aresetn` source with unreset memory and `s_axis_aclk`/`core_clk` destinations. | FIFO read-valid, empty, reset-busy and synchronized reset qualifiers mask unreset RAM/DOUT. | PA-level simulation checks old-epoch non-leakage, but no proof for every RAM/DOUT path or internal metastability containment. OPEN; no memory-reset ECO established. |

Every native matrix row remains **OPEN**. The Round 8 matrix records `NOT
BOUND` where no path-specific assertion exists, along with the exact qualifier
finding, current evidence, required proof, and ECO condition. The Round 6
16-row CDC native-ID inventory is also retained as
[`cdc_native_id_closure_matrix.csv.gz`](data/thermo5-linux-cdc-rdc-round8/cdc_native_id_closure_matrix.csv.gz);
all 16 remain OPEN pending routed and compliant no-waiver native analysis.

Round 8 did not run a SpyGlass CDC/RDC goal. Inspection of the Round 6 output
found the tool generated and read
`spg_autogenerated_waivers.sgdc` containing `waive -file_lineblock` and parse
rule suppression commands. The Round 8 flow is withheld until a no-waiver
configuration is established. The tracked SGDC itself contains no waiver
command, but no claim is made that the Round 8 native tool loaded it. The
SpyGlass version-only probe is not a CDC/RDC result.

## Evidence and remaining blockers

Machine-readable evidence is stored under
[`data/thermo5-linux-cdc-rdc-round8/`](data/thermo5-linux-cdc-rdc-round8/):

- `tool_environment.json` — branch, baseline, SGDC/source/tool SHA-256 values,
  tool versions, and qualified-platform limits.
- `rdc_family_and_matrix_summary.json` — seven family summaries and the
  9,542-row OPEN/NOT RUN counts.
- `native_id_closure_matrix.csv.gz` — all 9,542 native RDC rows with Round 8
  proof, valid-mask, ECO, and unresolved fields.
- `cdc_native_id_closure_matrix.csv.gz` — all 16 native CDC IDs with Round 8
  status.
- `raw_log_sha256.txt` and `round8_execution_manifest.json` — raw evidence
  hashes and per-task statuses (updated only after each run completes).

Remaining closure blockers are the qualified-host VCS rerun, zero-unexplained
runtime Formal setup, full routed EF1 and MASH endpoint/report sets, a
no-waiver SpyGlass configuration, and path-specific proofs for each native RDC
root-cause row. No merge, waiver, rule suppression, global false path,
set-clock-groups cut, quasi-static assumption, or Product RTL change was made.
