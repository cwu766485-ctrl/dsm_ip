# Thermo5 Linux CDC/RDC Round 7 — 2026-11-23

Status words in this report are literal: **PASS**, **FAIL**, **OPEN**, and
**NOT RUN**. A source review or a prepared test is not a tool result.

## Baseline, configuration, and constraints

- Worktree: `work/thermo5-linux-cdc-rdc`, `/home/ray/workspace/dsm_ip_cdc_rdc`.
  HEAD is `0c8719098351d37b038ff62272f281e203a3644d`, the Round 6 evidence
  commit; its parent and product RTL baseline are
  `2901ccd493f259fe2627f985703074d81b5d9ab4`. The worktree was clean at the
  start of this round.
- The actual SGDC read by the Round 6 EF1/MASH CDC and RDC runs is
  `research/vcu118_arch/compiletime_product.sgdc`, SHA-256
  `84bfa1507572d5ee0c0f83f12021e4e76bbf02a39886587b534573ac8b399c2d`.
  The raw logs name that file. The separate
  `runs/linux_cdc_rdc_round6/xpm_syncmodel.sgdc` (SHA-256
  `14ff915cf913fdf749b1eb45119c8f2ae8a0d6fea707a1f4e0dc36ed7257bd73`)
  was an experimental model input and is not signoff evidence.
- EF1 uses `DSM_ARCH=0`; MASH 1-1 uses `DSM_ARCH=2`. Both retain W16,
  `DPD_MAX_TAPS=1`, centered cubic interpolation, XPM FIFO, 466-bit width,
  depth 16, two CDC stages, FWFT, latency 0, and `USE_ADV_FEATURES=0400`.
- Round 7 made no product RTL, SGDC, or timing-XDC change. It changed only
  formal/test collateral and the PPA audit Tcl. No merge, waiver, rule
  suppression, `set_clock_groups`, global false path, quasi-static assumption,
  or permanent dynamic-reset constraint was added.
- Final Formal setup leaves `epoch_n` unconstrained. An earlier experiment
  declared it as a Formal reset; the report then showed `epoch_n==1` and reset
  abort/restart covers were unreachable. That experiment is rejected and is
  not counted as a pass.

Round 6 evidence remains bound to its baseline manifest
(`docs/verification/data/thermo5-linux-cdc-rdc-round6-20261123/evidence_manifest.json`,
SHA-256 `46989af240e2aea59800bed9fa2f2a4f4fbc8d51d1c635b17ac6a3f5217f0d1b`).
All Round 7 source and tool hashes are consolidated in the evidence ledger below.

## P0 — Local DPD epoch Formal

| Check | Status | Result |
|---|---|---|
| VC Formal setup with free `epoch_n` | **FAIL** | One reset violation; all other reported setup counters are zero. |
| Assertions in the free-`epoch_n` run | **PASS** | 7/7 proven; all six assertions checked for vacuity were non-vacuous. |
| Abort/restart and payload covers in the free-`epoch_n` run | **PASS** | 4/4 covered: abort in flight depth 3, restart output depth 13, payload after abort depth 16, stall depth 13. |
| Assumption audit | **PASS** | One Formal constraint holds `por_n` inactive after initialization. `epoch_n`, inputs, coefficients, and `out_ready` are unconstrained. |
| P0 closure | **OPEN** | All properties/covers pass, but the requested clean setup result remains unresolved. |

The single setup violation groups the ghost valid/payload/epoch registers and
the DUT `valid_pipe`, `tap_enable_s0..s7`, and final sum/term registers. They
are asynchronously reset by `por_n && epoch_n`; because `epoch_n` is free to
assert during the proof, VC Formal reports that reset as not always inactive.
VC Formal's local V-2023.12-SP2 guide classifies unspecified asynchronous
resets as setup warnings when random reset behavior is intentional. Declaring
`epoch_n` with `create_reset` would force it inactive for the proof, so that
would remove the runtime abort/restart behavior. The Tcl retains the complete
setup check and report, leaves this violation visible as **FAIL**, then runs
properties so their results remain separately reviewable. The raw run,
`setup.txt`, and `properties.txt` are identified in the embedded raw-log SHA-256 ledger.

The harness adds ghost input/coeff payload and epoch tags through the 11-stage
DPD pipeline, stage payload comparisons, an output-current-epoch assertion,
and abort/restart/nonzero-payload covers. In the final free-reset run all
seven assertions proved, including `a_output_current_epoch`; the four covers
hit with dynamic abort and restart. Thus the checked output valid/epoch
provenance is non-vacuous, while the independent setup violation still keeps
P0 open. In the rejected
`epoch_n==1` experiment, four local payload-stage comparisons and
`a_epoch_valid` were proven, while `a_output_current_epoch` was falsified at
depth 12, `a_reset_clears` was vacuous, and the abort/restart/payload-after-
abort covers were uncoverable. The only hit cover was an unrelated output
stall. Those results do not establish runtime epoch provenance.

The consolidated Formal ledger records setup, assertion, cover, and assumption
statuses separately, including the rejected experiments. P0 remains **OPEN** because
the requested clean setup result has not been achieved, despite the passing
properties and covers. No property is reported as closed on the strength of a
constrained-reset run.

## P1 — Compile-time product reset-under-traffic test

The new `thermo5_compiletime_reset_epoch_test` runs the real
`tid32_thermo5_compiletime_tx` top for EF1 and MASH with the XPM FIFO and the
Round 6 independent PA Golden vectors. It mutates the old-epoch input payload,
requires source backpressure and a blocked valid PA output with work active,
asserts common reset, checks 12 reset-release cycles for stale PA valid, then
restores the input and replays all 56 words. The existing independent
scoreboard checks bit-true PA data, architecture, mask, weighted contract,
config ID and frame markers, followed by graceful STOP/drain. The PA monitor
checks payload and metadata stability while stalled; a source AXI assertion
checks VALID/payload stability until acceptance and terminates on failure.

| Run | Status | Result |
|---|---|---|
| EF1 compile/simulation | **NOT RUN** | VCS tool startup failed before compilation. |
| MASH compile/simulation | **NOT RUN** | Same VCS platform rejection before compilation. |
| P1 closure | **OPEN** | No UVM simulation or scoreboard result exists for Round 7. |

The attempted runner is
`runs/linux_cdc_rdc_round7/compiletime_reset_epoch_vcs_attempt2/`. VCS
V-2023.12-SP1 reports that Linux kernel
`6.6.87.2-microsoft-standard-WSL2` is unsupported. Thus the testbench did not
compile and neither architecture ran; the runner manifest correctly records
compile and simulation as **NOT RUN** and tool startup as **FAIL**. The Windows
XSim path is unavailable here as well (`cmd.exe`/PowerShell interop is absent,
and the installed Linux Vivado launcher lacks
`bin/unwrapped/lnx64.o/prodversion`).

The machine-readable attempt manifest is
[compiletime_reset_epoch_vcs_attempt2/run_manifest.json](../../runs/linux_cdc_rdc_round7/compiletime_reset_epoch_vcs_attempt2/run_manifest.json).

## P2 — Routed XPM Gray-pointer timing audit

The PPA Tcl now expects four XPM pointer groups: write/read regular pointers
of width 4 and write/read FWFT extended pointers of width 5. It applies
`set_max_delay -datapath_only` and `set_bus_skew` from each source Gray
register Q group to the matched first-stage destination D group, using that
source clock period. Empty groups, unmatched groups, width/count mismatches,
missing launch clocks, or a routed endpoint without exactly one timing path
raise an error. The route path writes a row for every expected stage-zero D
endpoint (18 total), per-group `report_timing` and `report_bus_skew`, plus
`report_cdc`, `report_exceptions`, and global timing reports.

| Check | Status | Result |
|---|---|---|
| Static XDC/Tcl source audit | **PASS** | XDC has only the three clocks; no clock-group cut or Gray-data false path is present. Tcl syntax is complete. |
| Routed group matching and timing paths | **NOT RUN** | Vivado implementation did not start. |
| Routed exception priority | **NOT RUN** | No routed `report_exceptions` or measured Gray timing paths exist. |
| Routed bus skew / CDC / endpoint reports | **NOT RUN** | No Round 7 routed reports were generated. |
| P2 closure | **OPEN** | Static constraints are not routed evidence. |

The existing PPA Tcl false paths are limited to selected reset CLR pins,
single-bit synchronizer first-stage D pins, and reset-stage pins. Static review
found no `set_clock_groups` and no global false path. The Gray Q-to-D data
groups are not among those static exception targets. Actual exception
precedence still requires the missing routed exception and timing reports.
The audit plan and all four expected group widths are in
the consolidated P2 endpoint ledger; every actual group-match status remains
**NOT RUN**.

## P3 — Seven RDC root-cause families

The Round 6 native inventory contains 9,542 `Ar_resetcross01` paths: 4,417
EF1 paths across 93 source-line groups and 5,125 MASH paths across 94 groups.
Every native row remains **OPEN**. The table gives native source/destination flop examples, reset domains, and
the RTL qualifier identified in source review. The Round 6 exact inventory
retains every native path message. Every Round 7 disposition remains **OPEN**.
The per-ID status was uniform, so its 9,542-row Round 7 matrix was summarized
by architecture and family below, then removed after consolidation.

| Family | Native paths EF1 / MASH | Native source → destination example | Reset domains / qualifier | Proof, ECO, unresolved items |
|---|---:|---|---|---|
| DPD pipelined data/coefficient history | 3,640 / 3,640 | `u_dpd.valid_pipe[10]` → `u_dpd.i_s0[0][15:0]` | `common_aresetn` → destination `NULL`, `core_clk`; `valid_pipe[10:0]`, `tap_enable_s0..s7` mask unreset payload/history. | **OPEN**. The free-`epoch_n` local run proved 7/7 assertions and hit 4/4 covers, including current-epoch output provenance; one setup violation remains and the proof does not close every full-chain RDC path. No ECO is established; add a narrow valid/epoch guard only if a counterexample justifies it. |
| Frame-gain elastic stage | 183 / 183 | `core_tx_active_q` → `u_frame_gain.out_valid` | `common_aresetn` → destination `NULL`, `core_clk`; `s0_valid`, `s1_valid`, `out_valid`. | **OPEN**. No reset-under-stall full-chain proof. No ECO is established; prove valid/payload alignment through elastic holds. |
| Frontend metadata FIFO | 318 / 318 | `u_cdc_to_frame_gain_fifo.count_q[1:0]` → `data_i_mem[0][127:0]` | `common_aresetn` → destination `NULL`, `core_clk`; `count_q`, pointers, `out_valid`, and context count qualify unreset memories. | **OPEN**. No old-epoch discard/restart run. If a counterexample escapes, add only a local occupancy/valid guard. |
| Compile-time backend metadata FIFO (EF1) | 72 / — | `g_ef1.count[3]` → `g_ef1.meta[0][1:0]` | `common_aresetn` → destination `NULL`, `core_clk`; reset rd/wr/count, `pa_valid` gated by reset/count/core-valid. | **OPEN**. No EF1 reset replay. Prove queued metadata discard and PA atomicity; no ECO is established. |
| MASH backend payload/metadata FIFO | — / 780 | `u_core.pa_valid_reg` → `s1_mem[0][63:0]` | `common_aresetn` → destination `NULL`, `core_clk`; `meta_valid_pipe`, FIFO count/credits, encoder valid. | **OPEN**. No MASH reset replay or credit proof. If needed, derive a local FIFO/encoder valid guard from a counterexample. |
| Vendor XPM FIFO reset qualifier | 110 / 110 | `core_tx_active_q` → XPM `ram_empty_i` (destination is extracted from the native path message) | `common_aresetn` → destination `NULL`, `core_clk` or `s_axis_aclk`; XPM busy/full/empty and wrapper ready/valid guards. | **OPEN**. Round 6 wrapper-only 466×16 phase test passed 16/16, but no full product reset proof. Exact vendor reset/busy behavior and route evidence remain unresolved. |
| Vendor XPM memory reset qualifier | 94 / 94 | `u_axis_reset_sync.sync_q[1]` → XPM `mem[0][465:0]` | `common_aresetn` → destination `NULL`, `s_axis_aclk`; unreset RAM/DOUT hidden by occupancy, empty/read-valid, reset-busy and wrapper guards. | **OPEN**. Prove all memory/DOUT paths stay masked across reset. No ECO is established. |

The two vendor families preserve the native findings; no vendor-IP exemption
or guessed destination flop was substituted. For XPM FIFO paths whose structured
destination field is blank, the complete Round 6 native report message
supplies `ram_empty_i`; the original source inventory remains available. There
is no approved ECO for any family because no Round 7 counterexample or complete
safety proof has established the need or sufficiency of a specific change.

All 16 Round 6 CDC native IDs are listed in the consolidated CDC-ID table and
remain **OPEN**. Twelve Gray-related IDs map to the four expected pointer
groups in the prior SpyGlass paths; actual routed group matching is **NOT RUN**.
The other four IDs are XPM reset-level/reset-release findings and remain open.

## Consolidated evidence ledger

This is the sole Round 7 report artifact. It consolidates the earlier report, formal result manifest, P2 endpoint manifest, raw-log hash list, CDC matrix, and both RDC matrices. The separate Round 7 data files were removed after consolidation. Raw run logs remain under `runs/linux_cdc_rdc_round7/`; Round 6 baseline reports and inventory remain under their original paths.

### Status manifest

```json
{
  "overall_status": "OPEN",
  "P0": {
    "setup": "FAIL",
    "assertions": "PASS (7/7 proven)",
    "covers": "PASS (4/4 covered)",
    "assumptions": "PASS (one POR initialization constraint; epoch_n free)",
    "closure": "OPEN"
  },
  "P1": {
    "tool_startup": "FAIL",
    "compile": "NOT RUN",
    "simulation": "NOT RUN",
    "closure": "OPEN"
  },
  "P2": {
    "static_source_audit": "PASS",
    "routed_endpoint_audit": "NOT RUN",
    "exception_precedence": "NOT RUN",
    "closure": "OPEN"
  },
  "P3": {
    "rdc_paths": 9542,
    "cdc_native_ids": 16,
    "status": "OPEN",
    "root_cause_family_types": 7
  },
  "product_configuration": {
    "architectures": {
      "EF1": {
        "DSM_ARCH": 0
      },
      "MASH_1_1": {
        "DSM_ARCH": 2
      }
    },
    "W": 16,
    "GAIN_W": 16,
    "DPD_MAX_TAPS": 1,
    "INTERP_TAPS": 2,
    "INTERP_CENTERED_CUBIC": true,
    "BYPASS_DPD": false,
    "FPGA_USE_XPM_FIFO": true,
    "FIFO_WIDTH_BITS": 466,
    "FIFO_ADDR_W": 4,
    "FIFO_DEPTH": 16,
    "CDC_SYNC_STAGES": 2,
    "READ_MODE": "fwft",
    "FIFO_READ_LATENCY": 0,
    "USE_ADV_FEATURES": "0400",
    "reset": "common async assertion with per-domain synchronized release"
  }
}
```

### Round 7 native CDC-ID disposition

| Architecture | Native ID | Rule / category | Expected group | Width | Group match | Route | Status |
|---|---|---|---|---:|---|---|---|
| EF1 | 392B | Ac_cdc01a / XPM_GRAY_POINTER_DATA_HOLD | rd_pntr_cdc_inst | 4 | NOT RUN | NOT RUN | OPEN |
| EF1 | 392C | Ac_cdc01a / XPM_GRAY_POINTER_DATA_HOLD | rd_pntr_cdc_dc_inst | 5 | NOT RUN | NOT RUN | OPEN |
| EF1 | 392A | Ac_cdc01a / XPM_FIFO_RESET_LEVEL_CROSSING | — | — | NOT RUN | NOT RUN | OPEN |
| EF1 | 391B | Ac_conv02 / XPM_GRAY_TO_BINARY_RECONVERGENCE | rd_pntr_cdc_dc_inst | 5 | NOT RUN | NOT RUN | OPEN |
| EF1 | 391D | Ac_conv02 / XPM_GRAY_TO_BINARY_RECONVERGENCE | rd_pntr_cdc_inst | 4 | NOT RUN | NOT RUN | OPEN |
| EF1 | 391F | Ac_conv02 / XPM_GRAY_TO_BINARY_RECONVERGENCE | wr_pntr_cdc_inst | 4 | NOT RUN | NOT RUN | OPEN |
| EF1 | 3926 | Ac_conv04 / XPM_FWFT_EXTENDED_GRAY_POINTER | wr_pntr_cdc_dc_inst | 5 | NOT RUN | NOT RUN | OPEN |
| EF1 | 119B | Reset_sync02 / XPM_RESET_RELEASE_CROSSING | — | — | NOT RUN | NOT RUN | OPEN |
| MASH | 2131 | Ac_cdc01a / XPM_GRAY_POINTER_DATA_HOLD | rd_pntr_cdc_inst | 4 | NOT RUN | NOT RUN | OPEN |
| MASH | 2132 | Ac_cdc01a / XPM_GRAY_POINTER_DATA_HOLD | rd_pntr_cdc_dc_inst | 5 | NOT RUN | NOT RUN | OPEN |
| MASH | 2130 | Ac_cdc01a / XPM_FIFO_RESET_LEVEL_CROSSING | — | — | NOT RUN | NOT RUN | OPEN |
| MASH | 2121 | Ac_conv02 / XPM_GRAY_TO_BINARY_RECONVERGENCE | rd_pntr_cdc_dc_inst | 5 | NOT RUN | NOT RUN | OPEN |
| MASH | 2123 | Ac_conv02 / XPM_GRAY_TO_BINARY_RECONVERGENCE | rd_pntr_cdc_inst | 4 | NOT RUN | NOT RUN | OPEN |
| MASH | 2125 | Ac_conv02 / XPM_GRAY_TO_BINARY_RECONVERGENCE | wr_pntr_cdc_inst | 4 | NOT RUN | NOT RUN | OPEN |
| MASH | 212C | Ac_conv04 / XPM_FWFT_EXTENDED_GRAY_POINTER | wr_pntr_cdc_dc_inst | 5 | NOT RUN | NOT RUN | OPEN |
| MASH | A0B | Reset_sync02 / XPM_RESET_RELEASE_CROSSING | — | — | NOT RUN | NOT RUN | OPEN |

All 16 IDs remain OPEN. Twelve are Gray/data-hold, Gray conversion, or FWFT extended-pointer findings associated with four expected groups; four are reset-level/reset-release findings. No native rule was waived or suppressed.

### Architecture-specific RDC family matrix

#### EF1 — Compiletime Backend Metadata Fifo

- Native paths / IDs: 72 / 72; unique source flops: 9; unique destination flops: 8.
- Native source → destination flop examples: tid32_thermo5_compiletime_tx.u_product.\g_compiletime_dsm.u_backend .\g_ef1.count [3] -> tid32_thermo5_compiletime_tx.u_product.\g_compiletime_dsm.u_backend .\g_ef1.meta [0][1:0]; tid32_thermo5_compiletime_tx.u_product.\g_compiletime_dsm.u_backend .\g_ef1.u_core .\g_branch[3].g_order1.u_tid .u_raw_boundary.u_bridge.gt_valid -> tid32_thermo5_compiletime_tx.u_product.\g_compiletime_dsm.u_backend .\g_ef1.meta [0][1:0].
- Reset domains: source `tid32_thermo5_compiletime_tx.common_aresetn`; destination `<blank>; NULL`; full path source `tid32_thermo5_compiletime_tx.common_aresetn`; full path destination `NULL`; destination clock `tid32_thermo5_compiletime_tx.core_clk`.
- Valid mask / qualifier: EF1 rd/wr/count reset; pa_valid=(rst_n && count!=0) ? core_valid : 0; current_meta zero when count==0; meta array unreset.
- Safety proof: **OPEN** — no Round 7 EF1 reset-abort full-chain replay.
- ECO item: No ECO is established; if count/valid alignment fails, gate exact PA payload/metadata with resettable count/core_valid or local epoch.
- Unresolved: Queued metadata discard, PA atomicity, config_id/frame marker alignment on restart.

#### EF1 — Dpd Pipelined Data Coefficient History

- Native paths / IDs: 3640 / 3640; unique source flops: 35; unique destination flops: 1008.
- Native source → destination flop examples: tid32_thermo5_compiletime_tx.u_product.u_frontend.\g_memory_dpd.u_memory_dpd .\g_lane[0].u_dpd .valid_pipe[10] -> tid32_thermo5_compiletime_tx.u_product.u_frontend.\g_memory_dpd.u_memory_dpd .\g_lane[0].u_dpd .i_s0[0][15:0]; tid32_thermo5_compiletime_tx.u_product.u_frontend.u_dpd_to_interp_elastic.count_q[1:0] -> tid32_thermo5_compiletime_tx.u_product.u_frontend.\g_memory_dpd.u_memory_dpd .\g_lane[0].u_dpd .i_s0[0][15:0].
- Reset domains: source `<blank>; tid32_thermo5_compiletime_tx.common_aresetn`; destination `<blank>; NULL`; full path source `NULL; tid32_thermo5_compiletime_tx.common_aresetn`; full path destination `NULL`; destination clock `tid32_thermo5_compiletime_tx.core_clk`.
- Valid mask / qualifier: dpd_memory_poly.valid_pipe[10:0] + tap_enable_s0..s7; async reset clears qualifiers, not all data payload/history.
- Safety proof: **OPEN** — the free-epoch run proved 7/7 assertions and hit 4/4 covers, but one setup reset violation remains and full-family RDC closure is unproved.
- ECO item: No ECO is established; if required, add only the smallest stage-valid/epoch guard justified by a counterexample.
- Unresolved: Per-stage valid/payload correspondence across run-time abort, stale-token rejection, restart provenance, non-vacuous reset/restart covers.

#### EF1 — Frame Gain Elastic Stage

- Native paths / IDs: 183 / 183; unique source flops: 12; unique destination flops: 17.
- Native source → destination flop examples: tid32_thermo5_compiletime_tx.u_product.core_tx_active_q -> tid32_thermo5_compiletime_tx.u_product.u_frontend.u_frame_gain.out_valid; tid32_thermo5_compiletime_tx.u_product.core_prefill_seen_q -> tid32_thermo5_compiletime_tx.u_product.u_frontend.u_frame_gain.out_valid.
- Reset domains: source `tid32_thermo5_compiletime_tx.common_aresetn`; destination `<blank>; NULL`; full path source `tid32_thermo5_compiletime_tx.common_aresetn`; full path destination `NULL`; destination clock `tid32_thermo5_compiletime_tx.core_clk`.
- Valid mask / qualifier: dsm_frame_gain_vector.s0_valid/s1_valid/out_valid reset low and qualify the elastic payload stages; enable also clears valid state.
- Safety proof: **OPEN** — no Round 7 reset-under-stall full-product replay executed.
- ECO item: No ECO is established; if a reset counterexample escapes, qualify the exact affected stage with its resettable valid bit.
- Unresolved: Reset during elastic hold; valid/data alignment and frame metadata after restart.

#### EF1 — Frontend Metadata Fifo

- Native paths / IDs: 318 / 318; unique source flops: 95; unique destination flops: 168.
- Native source → destination flop examples: tid32_thermo5_compiletime_tx.u_product.u_frontend.u_cdc_to_frame_gain_fifo.count_q[1:0] -> tid32_thermo5_compiletime_tx.u_product.u_frontend.u_cdc_to_frame_gain_fifo.data_i_mem[0][127:0]; tid32_thermo5_compiletime_tx.u_product.u_frontend.ctx_count[3] -> tid32_thermo5_compiletime_tx.u_product.u_frontend.u_cdc_to_frame_gain_fifo.data_i_mem[0][127:0].
- Reset domains: source `tid32_thermo5_compiletime_tx.common_aresetn`; destination `<blank>; NULL`; full path source `tid32_thermo5_compiletime_tx.common_aresetn`; full path destination `NULL`; destination clock `tid32_thermo5_compiletime_tx.core_clk`.
- Valid mask / qualifier: thermo5_vector_registered_ready_fifo.count_q, rd_ptr_q/wr_ptr_q, out_valid=(count_q!=0); context uses ctx_count/ctx pointers. Payload memories are unreset.
- Safety proof: **OPEN** — Round 6 Golden replay is not a reset-abort proof; Round 7 product simulation did not run.
- ECO item: No ECO is established; if stale metadata is visible, add local occupancy/valid qualification at the affected consumer.
- Unresolved: Reset of queued ingress data/metadata, count recovery, context alignment, valid gating through interpolation/DPD.

#### EF1 — Vendor Xpm Fifo Reset Qualifier

- Native paths / IDs: 110 / 110; unique source flops: 14; unique destination flops: 14.
- Native source → destination flop examples: tid32_thermo5_compiletime_tx.u_product.core_tx_active_q -> tid32_thermo5_compiletime_tx.u_product.u_cdc.\g_xpm_fifo.u_async_fifo .u_xpm_fifo_async.\gnuram_async_fifo.xpm_fifo_base_inst .ram_empty_i; tid32_thermo5_compiletime_tx.u_product.core_prefill_seen_q -> tid32_thermo5_compiletime_tx.u_product.u_cdc.\g_xpm_fifo.u_async_fifo .u_xpm_fifo_async.\gnuram_async_fifo.xpm_fifo_base_inst .ram_empty_i.
- Reset domains: source `tid32_thermo5_compiletime_tx.common_aresetn`; destination `<blank>`; full path source `tid32_thermo5_compiletime_tx.common_aresetn`; full path destination `NULL`; destination clock `tid32_thermo5_compiletime_tx.core_clk; tid32_thermo5_compiletime_tx.s_axis_aclk`.
- Valid mask / qualifier: XPM full/empty, wr_rst_busy/rd_rst_busy and wrapper wr_ready/rd_valid; common epoch also gates with local resets and wr_reset_in_rd[1].
- Safety proof: **OPEN** — Round 6 wrapper-only 466x16 phase test passed 16/16; full Round 7 product and formal reset proof absent.
- ECO item: No ECO is established; if XPM busy/occupancy fails to mask a word, change only the demonstrated wrapper guard/reset boundary.
- Unresolved: Native sink is ram_empty_i in full native path text; XPM reset/busy/occupancy interaction under both clocks; full product discard/restart.

#### EF1 — Vendor Xpm Memory Reset Qualifier

- Native paths / IDs: 94 / 94; unique source flops: 14; unique destination flops: 19.
- Native source → destination flop examples: tid32_thermo5_compiletime_tx.u_axis_reset_sync.sync_q[1] -> tid32_thermo5_compiletime_tx.u_product.u_cdc.\g_xpm_fifo.u_async_fifo .u_xpm_fifo_async.\gnuram_async_fifo.xpm_fifo_base_inst .\gen_sdpram.xpm_memory_base_inst .mem[0][465:0]; tid32_thermo5_compiletime_tx.u_product.source_frame_open_q -> tid32_thermo5_compiletime_tx.u_product.u_cdc.\g_xpm_fifo.u_async_fifo .u_xpm_fifo_async.\gnuram_async_fifo.xpm_fifo_base_inst .\gen_sdpram.xpm_memory_base_inst .mem[0][465:0].
- Reset domains: source `tid32_thermo5_compiletime_tx.common_aresetn`; destination `<blank>; NULL`; full path source `tid32_thermo5_compiletime_tx.common_aresetn`; full path destination `NULL`; destination clock `tid32_thermo5_compiletime_tx.core_clk; tid32_thermo5_compiletime_tx.s_axis_aclk`.
- Valid mask / qualifier: XPM RAM/DOUT storage unreset; visible only under XPM occupancy/empty/read-valid, reset-busy and wrapper reset guards.
- Safety proof: **OPEN** — wrapper phase behavior is scoped; it does not close native memory/DOUT paths at PA.
- ECO item: No ECO is established; if DOUT is visible before occupancy qualification, add the smallest read-boundary valid mask proven necessary.
- Unresolved: Every unreset memory/DOUT path masked through reset; routed Gray/reset endpoints and full product scoreboard.

#### MASH — Dpd Pipelined Data Coefficient History

- Native paths / IDs: 3640 / 3640; unique source flops: 35; unique destination flops: 1008.
- Native source → destination flop examples: tid32_thermo5_compiletime_tx.u_product.u_frontend.\g_memory_dpd.u_memory_dpd .\g_lane[0].u_dpd .valid_pipe[10] -> tid32_thermo5_compiletime_tx.u_product.u_frontend.\g_memory_dpd.u_memory_dpd .\g_lane[0].u_dpd .i_s0[0][15:0]; tid32_thermo5_compiletime_tx.u_product.u_frontend.u_dpd_to_interp_elastic.count_q[1:0] -> tid32_thermo5_compiletime_tx.u_product.u_frontend.\g_memory_dpd.u_memory_dpd .\g_lane[0].u_dpd .i_s0[0][15:0].
- Reset domains: source `<blank>; tid32_thermo5_compiletime_tx.common_aresetn`; destination `<blank>; NULL`; full path source `NULL; tid32_thermo5_compiletime_tx.common_aresetn`; full path destination `NULL`; destination clock `tid32_thermo5_compiletime_tx.core_clk`.
- Valid mask / qualifier: dpd_memory_poly.valid_pipe[10:0] + tap_enable_s0..s7; async reset clears qualifiers, not all data payload/history.
- Safety proof: **OPEN** — the free-epoch run proved 7/7 assertions and hit 4/4 covers, but one setup reset violation remains and full-family RDC closure is unproved.
- ECO item: No ECO is established; if required, add only the smallest stage-valid/epoch guard justified by a counterexample.
- Unresolved: Per-stage valid/payload correspondence across run-time abort, stale-token rejection, restart provenance, non-vacuous reset/restart covers.

#### MASH — Frame Gain Elastic Stage

- Native paths / IDs: 183 / 183; unique source flops: 12; unique destination flops: 17.
- Native source → destination flop examples: tid32_thermo5_compiletime_tx.u_product.core_tx_active_q -> tid32_thermo5_compiletime_tx.u_product.u_frontend.u_frame_gain.out_valid; tid32_thermo5_compiletime_tx.u_product.core_prefill_seen_q -> tid32_thermo5_compiletime_tx.u_product.u_frontend.u_frame_gain.out_valid.
- Reset domains: source `tid32_thermo5_compiletime_tx.common_aresetn`; destination `<blank>; NULL`; full path source `tid32_thermo5_compiletime_tx.common_aresetn`; full path destination `NULL`; destination clock `tid32_thermo5_compiletime_tx.core_clk`.
- Valid mask / qualifier: dsm_frame_gain_vector.s0_valid/s1_valid/out_valid reset low and qualify the elastic payload stages; enable also clears valid state.
- Safety proof: **OPEN** — no Round 7 reset-under-stall full-product replay executed.
- ECO item: No ECO is established; if a reset counterexample escapes, qualify the exact affected stage with its resettable valid bit.
- Unresolved: Reset during elastic hold; valid/data alignment and frame metadata after restart.

#### MASH — Frontend Metadata Fifo

- Native paths / IDs: 318 / 318; unique source flops: 95; unique destination flops: 168.
- Native source → destination flop examples: tid32_thermo5_compiletime_tx.u_product.u_frontend.u_cdc_to_frame_gain_fifo.count_q[1:0] -> tid32_thermo5_compiletime_tx.u_product.u_frontend.u_cdc_to_frame_gain_fifo.data_i_mem[0][127:0]; tid32_thermo5_compiletime_tx.u_product.u_frontend.ctx_count[3] -> tid32_thermo5_compiletime_tx.u_product.u_frontend.u_cdc_to_frame_gain_fifo.data_i_mem[0][127:0].
- Reset domains: source `tid32_thermo5_compiletime_tx.common_aresetn`; destination `<blank>; NULL`; full path source `tid32_thermo5_compiletime_tx.common_aresetn`; full path destination `NULL`; destination clock `tid32_thermo5_compiletime_tx.core_clk`.
- Valid mask / qualifier: thermo5_vector_registered_ready_fifo.count_q, rd_ptr_q/wr_ptr_q, out_valid=(count_q!=0); context uses ctx_count/ctx pointers. Payload memories are unreset.
- Safety proof: **OPEN** — Round 6 Golden replay is not a reset-abort proof; Round 7 product simulation did not run.
- ECO item: No ECO is established; if stale metadata is visible, add local occupancy/valid qualification at the affected consumer.
- Unresolved: Reset of queued ingress data/metadata, count recovery, context alignment, valid gating through interpolation/DPD.

#### MASH — Mash Backend Payload Metadata Fifo

- Native paths / IDs: 780 / 780; unique source flops: 9; unique destination flops: 130.
- Native source → destination flop examples: tid32_thermo5_compiletime_tx.u_product.\g_compiletime_dsm.u_backend .\g_mash11.u_core .u_core.pa_valid_reg -> tid32_thermo5_compiletime_tx.u_product.\g_compiletime_dsm.u_backend .\g_mash11.u_core .s1_mem[0][63:0]; tid32_thermo5_compiletime_tx.u_product.\g_compiletime_dsm.u_backend .\g_mash11.u_core .u_weighted_encoder.valid_q -> tid32_thermo5_compiletime_tx.u_product.\g_compiletime_dsm.u_backend .\g_mash11.u_core .s1_mem[0][63:0].
- Reset domains: source `tid32_thermo5_compiletime_tx.common_aresetn`; destination `<blank>; NULL`; full path source `tid32_thermo5_compiletime_tx.common_aresetn`; full path destination `NULL`; destination clock `tid32_thermo5_compiletime_tx.core_clk`.
- Valid mask / qualifier: MASH meta_valid_pipe, fifo_count, credit_count, core_pending_count and encoder valid; reset clears controls while FIFO payload/metadata arrays are unreset.
- Safety proof: **OPEN** — no Round 7 MASH reset-under-stall 56-word replay.
- ECO item: No ECO is established; if a stale output reaches PA, derive a local FIFO/encoder valid guard from the counterexample.
- Unresolved: In-flight core/credit conservation through reset; old payload/metadata discard and weighted PA order.

#### MASH — Vendor Xpm Fifo Reset Qualifier

- Native paths / IDs: 110 / 110; unique source flops: 14; unique destination flops: 14.
- Native source → destination flop examples: tid32_thermo5_compiletime_tx.u_product.core_tx_active_q -> tid32_thermo5_compiletime_tx.u_product.u_cdc.\g_xpm_fifo.u_async_fifo .u_xpm_fifo_async.\gnuram_async_fifo.xpm_fifo_base_inst .ram_empty_i; tid32_thermo5_compiletime_tx.u_product.core_prefill_seen_q -> tid32_thermo5_compiletime_tx.u_product.u_cdc.\g_xpm_fifo.u_async_fifo .u_xpm_fifo_async.\gnuram_async_fifo.xpm_fifo_base_inst .ram_empty_i.
- Reset domains: source `tid32_thermo5_compiletime_tx.common_aresetn`; destination `<blank>`; full path source `tid32_thermo5_compiletime_tx.common_aresetn`; full path destination `NULL`; destination clock `tid32_thermo5_compiletime_tx.core_clk; tid32_thermo5_compiletime_tx.s_axis_aclk`.
- Valid mask / qualifier: XPM full/empty, wr_rst_busy/rd_rst_busy and wrapper wr_ready/rd_valid; common epoch also gates with local resets and wr_reset_in_rd[1].
- Safety proof: **OPEN** — Round 6 wrapper-only 466x16 phase test passed 16/16; full Round 7 product and formal reset proof absent.
- ECO item: No ECO is established; if XPM busy/occupancy fails to mask a word, change only the demonstrated wrapper guard/reset boundary.
- Unresolved: Native sink is ram_empty_i in full native path text; XPM reset/busy/occupancy interaction under both clocks; full product discard/restart.

#### MASH — Vendor Xpm Memory Reset Qualifier

- Native paths / IDs: 94 / 94; unique source flops: 14; unique destination flops: 19.
- Native source → destination flop examples: tid32_thermo5_compiletime_tx.u_axis_reset_sync.sync_q[1] -> tid32_thermo5_compiletime_tx.u_product.u_cdc.\g_xpm_fifo.u_async_fifo .u_xpm_fifo_async.\gnuram_async_fifo.xpm_fifo_base_inst .\gen_sdpram.xpm_memory_base_inst .mem[0][465:0]; tid32_thermo5_compiletime_tx.u_product.source_frame_open_q -> tid32_thermo5_compiletime_tx.u_product.u_cdc.\g_xpm_fifo.u_async_fifo .u_xpm_fifo_async.\gnuram_async_fifo.xpm_fifo_base_inst .\gen_sdpram.xpm_memory_base_inst .mem[0][465:0].
- Reset domains: source `tid32_thermo5_compiletime_tx.common_aresetn`; destination `<blank>; NULL`; full path source `tid32_thermo5_compiletime_tx.common_aresetn`; full path destination `NULL`; destination clock `tid32_thermo5_compiletime_tx.core_clk; tid32_thermo5_compiletime_tx.s_axis_aclk`.
- Valid mask / qualifier: XPM RAM/DOUT storage unreset; visible only under XPM occupancy/empty/read-valid, reset-busy and wrapper reset guards.
- Safety proof: **OPEN** — wrapper phase behavior is scoped; it does not close native memory/DOUT paths at PA.
- ECO item: No ECO is established; if DOUT is visible before occupancy qualification, add the smallest read-boundary valid mask proven necessary.
- Unresolved: Every unreset memory/DOUT path masked through reset; routed Gray/reset endpoints and full product scoreboard.

### Source SHA-256 ledger

| Source | SHA-256 |
|---|---|
| `research/vcu118_arch/compiletime_product.sgdc` | `84bfa1507572d5ee0c0f83f12021e4e76bbf02a39886587b534573ac8b399c2d` |
| `research/vcu118_arch/compiletime_timing_budget.xdc` | `3108ee723cc0549428573234399ffec3d4e5588d03b0ae2ef8a5933b17df05ee` |
| `research/vcu118_arch/run_compiletime_spyglass.tcl` | `988ddb6e88597039832e8125c734da0f1406f81c8d35788bdb5327c9f56989a8` |
| `research/vcu118_arch/run_compiletime_ppa.tcl` | `4656370afb5534bfd85d4f441d9454cc2565ef502c88fc74583f768534ac846e` |
| `research/vcu118_arch/formal_dpd_reset_epoch.sv` | `6a3c803e5587c97dcc7206465ddbffd1eb603a1aa52793e8c076f0e607881f05` |
| `research/vcu118_arch/formal_dpd_reset_epoch.tcl` | `ffbf4df1bacf1df38f52e4805288ccb79784c572179d1b75ca76d22f7895b6ff` |
| `rtl/axis/dsm_xpm_async_fifo.sv` | `6c264382fd971eecd7b8aaec912cb9758d65c3c869c5920efddcdf36d37badf6` |
| `rtl/axis/dsm_reset_sync.sv` | `106db4f838c8cc4274718c326c4637f149f41f473389b34bb034c58fe9b36e1f` |
| `rtl/axis/dsm_axis14_to_core8_cdc.sv` | `dc6a1943eb338e0bafaf23a97f752e886406ddb533ab251760f999983a6d85b4` |
| `rtl/frontend/dsm_frame_gain_vector.sv` | `ccb1219c14d87b9b52c21a731a952aad068b2f9e701e1268863d0931f9351cd7` |
| `rtl/dpd/dpd_memory_poly.v` | `5818119d0b1f5c9fc43574c069319c3e6bd89282f932e4a08842d7a7f2c06156` |
| `rtl/tx_bandpass_if/tid32_thermo5_compiletime_tx.sv` | `610b3c9fa4f3820c985342ac77fdf6fecab0962809ea43311f7e6d9765997f3f` |
| `rtl/tx_bandpass_if/tid32_thermo5_frontend_tx.sv` | `fca4fe4778f1f6233a177092080765050324eae5a0671f9dfff9b2913cf4782a` |
| `rtl/tx_bandpass_if/thermo5_compiletime_dsm_backend.sv` | `cfe702880ccd6dcde984447f8787754bc79d1b09b39ae818a7874fed3a42ac07` |
| `rtl/tx_bandpass_if/thermo5_mash_backend.sv` | `665bf332e6edfc7bfbc411fd8d960a869d5249d68b30ed0f4d4c18d3713edb42` |
| `dv/uvm/agent/interfaces/thermo5_runtime_if.sv` | `f2f7d422610f087582faa67cbef2fea07fc4994b46e79e27d9caf169518b826b` |
| `dv/uvm/env/thermo5_runtime/thermo5_runtime_uvm_pkg.sv` | `e61dc6341df18fcede7be4ad3e195b715379b00e32ff19a60cb2c8b36640dd72` |
| `dv/uvm/tb/thermo5_compiletime_uvm_tb.sv` | `79220f1fa04299c5bb2b2368dda90fe556c56cddb65a64924a1dc528fa65d65d` |
| `dv/uvm/tests/thermo5_runtime/thermo5_compiletime_bittrue_test.svh` | `c3ee6729c36e7e2107395ff20e61d3d4f0e9c9cefb10cdf18b9743ff8f92a539` |
| `dv/uvm/tests/thermo5_runtime/thermo5_compiletime_reset_epoch_test.svh` | `c684c7838e0490c48095a098da5e5a818e41c0ecc86eb70712a1daa0e6bcdc4b` |
| `dv/uvm/sim/run_thermo5_compiletime_reset_epoch_vcs.py` | `fa4c38ebdf626a121405ece9de26e5f3a90c1363c0fa7d2f8e34f1c184b7ed15` |
| `tools/hw/thermo5_compiletime_vcs_filelist.py` | `04450beae558aa7077666033da49fc903f5597400f389bfe8457b444f5866032` |
| `dv/uvm/sim/thermo5_sku_filelist.f` | `80f2ee7c876336595079df1a62ee45e072cdd416fdb461005cd0e5821c0016b7` |
| `XPM/xpm_cdc` | `27592359d8363d7e6575298f9d0faa7c9f9258ea77f19c9a38946fbaf3783f09` |
| `XPM/xpm_fifo` | `6cca60982fce0a6315dcc4c2f41082603efe40dbd77f52a5aebdbcb975aeaeb1` |
| `XPM/xpm_memory` | `2ffcfc104eae061b7fefc3bda9d123d466c12df6363748284c1ca349b00cf75a` |
| `XPM/vivado_glbl` | `6270251cf35e1fce3119fc79f8fb968912f7983027e43cf030409ba68f048936` |
| `runs/linux_cdc_rdc_round6/xpm_syncmodel.sgdc` | `14ff915cf913fdf749b1eb45119c8f2ae8a0d6fea707a1f4e0dc36ed7257bd73` |
| `runs/linux_cdc_rdc_round6/product_vectors/arch0_pa0.mem` | `be247103765e462bcf7127ffacd8fe47a243f405c1be075ddeeaf92ff7b1acb5` |
| `runs/linux_cdc_rdc_round6/product_vectors/arch0_pa1.mem` | `860860a7d24447f09d7908b7ad7815efaa164f6d90cf81e5a00bd25f0a64344b` |
| `runs/linux_cdc_rdc_round6/product_vectors/arch0_pa2.mem` | `9b2b128ad7a17e845bd8c38c5343294d79ff61d8c5c3c0d3159a8b660f5ee675` |
| `runs/linux_cdc_rdc_round6/product_vectors/arch0_pa3.mem` | `36a7e739cfc261d88d333aa2ea3bea305235368ae520d46e7080dab3e8ac0009` |
| `runs/linux_cdc_rdc_round6/product_vectors/arch1_pa0.mem` | `4294306b08c6e2dbcf8dfbad98227ad63de989ca491950cc3dfab84f7892307e` |
| `runs/linux_cdc_rdc_round6/product_vectors/arch1_pa1.mem` | `143ff925cd43700b3810484ef333a0f81f61a6dcd52fac87facf1f6e32d7d34a` |
| `runs/linux_cdc_rdc_round6/product_vectors/arch1_pa2.mem` | `b91632ce9a84757f738f02ba68735760a916e18dcc794b0a5b7f4a740f8f0571` |
| `runs/linux_cdc_rdc_round6/product_vectors/arch1_pa3.mem` | `73df59baf013766044fb8fe6c461d396de453b34e298695185b77fb62c6d92ef` |
| `runs/linux_cdc_rdc_round6/product_vectors/arch2_pa0.mem` | `dde84812793b997252041788208f8453ddf26b879ff151bcdbd1805e08ed49fd` |
| `runs/linux_cdc_rdc_round6/product_vectors/arch2_pa1.mem` | `02d88bde067a0634c573ff6213ef402e6d437f140568862be329a9fcbe2a1df0` |
| `runs/linux_cdc_rdc_round6/product_vectors/axis_i_samples.mem` | `04807357807b472e637175b2f01c919da31cdbc55ea3b2098ffcf9de7a65eeff` |
| `runs/linux_cdc_rdc_round6/product_vectors/axis_q_samples.mem` | `76df24b7817740fce55fd7072681590e39c5269103f6f041454e34802c6cc08a` |

The primary SGDC actually read by the Round 6 EF1/MASH CDC/RDC runs is `research/vcu118_arch/compiletime_product.sgdc`, SHA-256 `84bfa1507572d5ee0c0f83f12021e4e76bbf02a39886587b534573ac8b399c2d`. Experimental, not signoff SGDC: `runs/linux_cdc_rdc_round6/xpm_syncmodel.sgdc`, SHA-256 `14ff915cf913fdf749b1eb45119c8f2ae8a0d6fea707a1f4e0dc36ed7257bd73`.

### Tool SHA-256 ledger

| Tool / component | Path | SHA-256 / availability |
|---|---|---|
| vc_static_shell | `/opt/Synopsys/vc_formal/V-2023.12-SP2/bin/vc_static_shell` | `0a767e2cb00e912fa3dd348bab7ab2d2488dbbf927a47c18035f130501eb8eaf` |
| vc_static_shell1 | `/opt/Synopsys/vc_formal/V-2023.12-SP2/linux64/vcst/bin/vc_static_shell1` | `db777d43fceff62b4ae0a6d60551de3216c8948ecab7f86e402615af68d02fad` |
| vcst_svi | `/opt/Synopsys/vc_formal/V-2023.12-SP2/linux64/vcst/bin/svi` | `a4f4ee3b57522619ea6bfc525821bd05bc5ae2ddcaded6b8b780784db4ce9675` |
| vcs_launcher | `/opt/Synopsys/vcs/V-2023.12-SP1/bin/vcs` | `0735e4b82ff98dd957d5839ea15dc9fcfd9466b84e6f4ccc30d76bc2c1b96287` |
| vcs_compiler | `/opt/Synopsys/vcs/V-2023.12-SP1/linux64/bin/vcs1` | `a0c4f7e268246c7fd26ec7f19e621dc1d833bd43cf672b34e4f08a394f97124e` |
| spyglass_launcher | `/opt/Synopsys/spyglass/V-2023.12-SP1/SPYGLASS_HOME/bin/spyglass` | `08f51ea9b2bc992e6385aeac4d716fb1019b7b97c37a0998ae890e5d18966d30` |
| sg_shell | `/opt/Synopsys/spyglass/V-2023.12-SP1/SPYGLASS_HOME/bin/sg_shell` | `20cd705b00a6b8295e823f060c3df635bb201ee76c728b9981fee1a22c2132a6` |
| spyglass_main | `/opt/Synopsys/spyglass/V-2023.12-SP1/SPYGLASS_HOME/bin/spyglass_main` | `d20b3236c0d5dcba6b931cf5ef85974b9917638f49648ab75e495ea04708519d` |
| vivado_launcher | `/mnt/d/AMDDesignTools/2026.1/Vivado/bin/vivado` | `121b8c468f96f7ee750fc8f7d2386c54d047b204a5b8b7a5dada85f04997302d` |
| vivado_loader | `/mnt/d/AMDDesignTools/2026.1/Vivado/bin/loader` | `90202af74dfe03c8344779fc6067a207bb0c84fdc13e45d030ac4eddb6edf15b` |
| vivado_required_prodversion | `/mnt/d/AMDDesignTools/2026.1/Vivado/bin/unwrapped/lnx64.o/prodversion` | `MISSING — file absent` |

Tool versions: VCS V-2023.12-SP1, SpyGlass V-2023.12-SP1, VC Formal V-2023.12-SP2, Vivado/XPM source 2026.1. The Vivado launcher could not start because `bin/unwrapped/lnx64.o/prodversion` is missing; VCS rejects the WSL 6.6.87.2 kernel.

### Raw log and report SHA-256 ledger

| Raw log/report path | SHA-256 |
|---|---|
| `runs/linux_cdc_rdc_round7/compiletime_reset_epoch_vcs/ef1/compile.log` | `c4ae1b3c92555682c4ba706857eca40090a9d419ec69bdb7724d58244c57eb5e` |
| `runs/linux_cdc_rdc_round7/compiletime_reset_epoch_vcs/ef1/filelist.log` | `c493f53b032b79f0a2d4f1ff6f8dcd4c298ec7d57be709257e07b888fb8bfea8` |
| `runs/linux_cdc_rdc_round7/compiletime_reset_epoch_vcs_attempt2/ef1/compile.log` | `a8f6784575bcf777e5776b137e9a3c05117dfacaa5f3e6c43fc02528300e963b` |
| `runs/linux_cdc_rdc_round7/compiletime_reset_epoch_vcs_attempt2/ef1/filelist.log` | `dae5639d34f591021ef5a1ec27bce356bd3eb17290396910b32b722ff9da696b` |
| `runs/linux_cdc_rdc_round7/compiletime_reset_epoch_vcs_attempt2/mash/compile.log` | `e7c057a783588d2b9400db5aeaf796122d4d32362fc27e538cf731f5944ff431` |
| `runs/linux_cdc_rdc_round7/compiletime_reset_epoch_vcs_attempt2/mash/filelist.log` | `cd4cd77aaac67b6baea55a2355eef7c22c6c44b06b5312cd5a720d4b11473a8a` |
| `runs/linux_cdc_rdc_round7/formal_dpd_reset_epoch.log` | `6d86f6f99257414dccad16e041400c1dac190f91cf774371c1545c25447ef7ee` |
| `runs/linux_cdc_rdc_round7/formal_dpd_reset_epoch/properties.txt` | `32e01975d79ab869801a34879af885ffda122052e0558c4ee06fbb45a29a5339` |
| `runs/linux_cdc_rdc_round7/formal_dpd_reset_epoch/setup.txt` | `9bc9ddf949e2517d9a9528b026361f64d8b4aee190a1ad0bf0e6cec21d1c4e65` |
| `runs/linux_cdc_rdc_round7/formal_dpd_reset_epoch_init_assume.log` | `5914e77164ec96410f098924bed144c36f849711ba430cb216abe25fca62e595` |
| `runs/linux_cdc_rdc_round7/formal_dpd_reset_epoch_round7_final.log` | `30eac03c5156b9a34227f68be3b977ab29dcf785e26ef60ee72d6c7bc6008e57` |
| `runs/linux_cdc_rdc_round7/formal_dpd_reset_epoch_round7_final/setup.txt` | `4c5b084318ecbe88b1a2a918320af8b00acd7cfaffb3fa5256104f8710f086f2` |
| `runs/linux_cdc_rdc_round7/formal_dpd_reset_epoch_round7_properties_final.log` | `63668a1218fcc5a1cc404ee915a4aea58ba6f215daede7a2580feddfce2446a8` |
| `runs/linux_cdc_rdc_round7/formal_dpd_reset_epoch_round7_properties_final/properties.txt` | `81e6ebee5dbd960f607f953839f848d68edfdabc27f9194af2a2b24fab7bff7d` |
| `runs/linux_cdc_rdc_round7/formal_dpd_reset_epoch_round7_properties_final/setup.txt` | `4c5b084318ecbe88b1a2a918320af8b00acd7cfaffb3fa5256104f8710f086f2` |
| `runs/linux_cdc_rdc_round7/formal_dpd_reset_epoch_sim_force_init.log` | `9479fc6cc51b02c28ae3764ed54b7d74f65e732f098e2eebf519bd7ca7c73d73` |
| `runs/linux_cdc_rdc_round7/formal_dpd_reset_epoch_sim_force_init/setup.txt` | `4c5b084318ecbe88b1a2a918320af8b00acd7cfaffb3fa5256104f8710f086f2` |
| `runs/linux_cdc_rdc_round7/formal_dpd_reset_epoch_startup_assume.log` | `33d5e9bb8614842db84e0343058ef9adc05354d5e6cb460cdcbd78b4d2477d57` |
| `runs/linux_cdc_rdc_round7/formal_dpd_reset_epoch_startup_assume/setup.txt` | `4c5b084318ecbe88b1a2a918320af8b00acd7cfaffb3fa5256104f8710f086f2` |
| `runs/linux_cdc_rdc_round7/formal_dpd_reset_epoch_sync_tag.log` | `2e771dc1a3278222cdf74951a0df974bf08aba4f20b44267c5cf772de7e680e3` |
| `runs/linux_cdc_rdc_round7/formal_dpd_reset_epoch_sync_tag/properties.txt` | `32e01975d79ab869801a34879af885ffda122052e0558c4ee06fbb45a29a5339` |
| `runs/linux_cdc_rdc_round7/formal_dpd_reset_epoch_sync_tag/setup.txt` | `e77dcfd9635424830a2a3bb59bdb0fdc0924bfe4a4328880a82cd8ac78f0aebc` |
| `runs/linux_cdc_rdc_round7/tool_probes/vcs_runtime_probe.log` | `6fc8e264fcd8c96c958052d48e3a7a9059bb11c6803a8db12c9cc27723fcb566` |
| `runs/linux_cdc_rdc_round7/tool_probes/vivado_runtime_probe.log` | `f83321f5a1aff63d4147bf90842b84b500188867aa90699e93fa392c63f089ef` |

### P1 generated filelists and retired report artifact fingerprints

| Artifact | Path | SHA-256 | Disposition |
|---|---|---|---|
| P1 EF1 compile-time filelist | `runs/linux_cdc_rdc_round7/compiletime_reset_epoch_vcs_attempt2/ef1/compiletime_filelist.f` | `d4debe4faa428f66b2719d0fa818c3986a90a5dd2e375b7032f952e58ca3125f` | Retained under `runs/` |
| P1 MASH compile-time filelist | `runs/linux_cdc_rdc_round7/compiletime_reset_epoch_vcs_attempt2/mash/compiletime_filelist.f` | `d4debe4faa428f66b2719d0fa818c3986a90a5dd2e375b7032f952e58ca3125f` | Retained under `runs/` |
| P1 VCS run manifest | `66bf32f9be456852e3b084c1af48ff204e7e2903b016ed9aff9d8b717fe76f29` | Retained under `runs/` |
| Round 7 evidence manifest | `d52861c78fb2641c534bcecc0fd70bfa7ef8fdc50978d89e0d19f11ebc4446e3` | Consolidated and removed |
| `formal_results.json` | `3f21603f9ab3ae9b9596de2894b0b53a8d72956e656b52fc0f3c577df08ba3d8` | Consolidated and removed |
| `p2_endpoint_audit_manifest.json` | `ca3ac5ae5abcb1c4c88de7a0dbd649523d781377e552a2da7a34cc322ae3ad7a` | Consolidated and removed |
| `raw_log_hashes.json` | `7cd7cc0f330d51fb229abf0168510970a8753144805b69862ae300ad4654e2e4` | Consolidated and removed |
| `rdc_family_closure_matrix.csv` | `b815d8d9a3d4316f2a041337bb943b930b5cb9bb932afffd555c1a010bceb6d8` | Consolidated and removed |
| `rdc_native_id_closure_matrix.csv.gz` | `5c00833ff15b528307aadd98e222965ac082848bf92795d248b3f18fd8cbac3a` | Consolidated and removed |
| `cdc_native_id_closure_matrix.csv` | `d7b19cffda90ae5028e2fe47455ab8a17ddabe639feafeb3f6e026af4cc69df9` | Consolidated and removed |

The compressed native RDC disposition covered all 9,542 Round 6 native rows and marked every row OPEN. Its pre-consolidation SHA-256 is recorded above. The original exact inventory remains in `docs/verification/data/thermo5-linux-cdc-rdc-round6-20261123/rdc_exact_path_inventory.csv.gz`; Round 7 did not close or suppress any row.

## Required next actions

1. Resolve VC Formal setup handling for a free asynchronous `epoch_n` without using `create_reset`, freezing the reset, suppressing setup checks, or weakening properties. P0 remains OPEN until setup is resolved.
2. Run the EF1 and MASH compile-time product test on a VCS-supported host and retain the 56-word independent scoreboard, metadata/config, stall stability, and reset-abort/restart results.
3. Run Vivado routing with a complete installation; require all four XPM pointer groups to match, every expected endpoint group nonempty, and save timing, bus-skew, CDC, and exception reports. Any unmatched group is FAIL.
4. Keep every CDC/RDC finding OPEN until native-ID safety evidence closes it or a narrowly justified ECO is proved and retested.
