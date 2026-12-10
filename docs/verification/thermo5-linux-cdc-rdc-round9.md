# Thermo5 CDC/RDC Round 9 — FPGA and ASIC Dual-Target Closure

Date: 2026-11-24. Status terms are literal: **PASS**, **FAIL**, **OPEN**, and
**NOT RUN**. A completed tool invocation is not equivalent to path closure.

## Baseline and product configuration

- Worktree: `/home/ray/workspace/dsm_ip_cdc_rdc`, branch
  `work/thermo5-linux-cdc-rdc`, HEAD
  `336c1ce2a2f4a780cc586eb77173240c141b9bbd` (Round 7 local commit).
- Round 8 changes and evidence were present as uncommitted work and were
  retained. Round 9 adds verification, audit, report, and manifest files only.
  No Product RTL was changed; `git diff 2901ccd -- rtl` is empty.
- Product settings remained W16, `DPD_MAX_TAPS=1`, EF1 `DSM_ARCH=0`, MASH
  1-1 `DSM_ARCH=2`, XPM FPGA FIFO 466 bits × 16 entries. The ASIC baseline
  explicitly uses `THERMO5_CTIME_XPM=0` and Generic AFIFO 466 bits × 16.
- No merge, waiver disposition, rule suppression, black-box request, global
  false path, clock-group cut, quasi-static reset assumption, or reset freeze
  was added. No Product RTL ECO was propagated.

## Status summary

| Work item | Status | Evidence-backed result |
|---|---|---|
| Product reset/replay UVM, XPM EF1/MASH | **PASS** | Both real compile-time product architectures pass two abort/restart epochs and the independent 56-word PA Golden replay; the XPM reset/busy monitor also passes. |
| Product reset/replay UVM, Generic EF1/MASH | **PASS** | Same product scoreboard and replay pass against Generic 466×16 AFIFO. |
| Standalone Generic AFIFO 466×16 VCS | **PASS** | Full-width scoreboard passes full/reset, blocked write, stalls, eight write wraps, seven read wraps, 112 ordered current-epoch words, and restart flush. |
| Generic AFIFO 466-bit runtime Formal | **OPEN** | Runtime reset is free. Setup reports three reset groups; only 4/7 assertions proved and 7/7 covers are inconclusive at the 3-minute effort limit. No assumptions were added. |
| ASIC EF1/MASH CDC and RDC SpyGlass execution | **PASS** | Four native V-2023.12-SP1 runs exited 0; no native message was waived. Their reported CDC/RDC findings remain **OPEN**. |
| DPD block shared-enable isolation candidate | **FAIL** | Candidate made no reduction: 60/60 `Ar_resetcross01` paths remain. It was not promoted. |
| FPGA EF1 routed XPM Gray closure | **FAIL** | The routed checkpoint is fully routed, but only 3 groups / 13 first-stage D endpoints remain; read-extended width-5 group is missing. |
| FPGA MASH routed XPM Gray closure | **FAIL** | Routed DCP and reports exist; the same final audit finds only 3 groups / 13 of 18 first-stage D endpoints. The 5-bit read-extended group is absent. |
| VCU118 parent-board integration | **OPEN** | These OOC runs do not include parent clocks, board I/O budgets, clock routing, or system-level CDC/RDC signoff. |

## Task A — FPGA physical closure

### EF1

The existing EF1 `routed.dcp` is 54,652,542 bytes (SHA-256
`3609d6a9256d83574c62d4888aa6cffb49e0b38e44708624ca2e4cebd520fb9a`) and
Vivado reports the design state as fully routed. `route_design` completed with
no unrouted, partial, or failed nets in the preserved log. The earlier wrapper
crashed after route while creating reports, so its original final exit code was
not captured. The Round 9 read-only audit did finish and exited 1 by design:
`ROUND9_READ_ONLY_ROUTED_AUDIT_COMPLETE endpoint_count=13 groups=3`, followed by
`ROUND9_GRAY_ENDPOINT_AUDIT_FAIL expected_groups=4 ... expected_endpoints=18`.

Checkpoint inventory found these XPM Gray groups after synthesis: read regular
4, read extended 5, write regular 4, and write extended 5 bits (18 expected
stage-zero D pins). In the placed and routed checkpoints, read-extended
`rd_pntr_cdc_dc_inst` disappears; only 3 groups and 13 stage-zero D pins remain.
This is a physical endpoint coverage **FAIL**, even though the remaining paths
have timing reports. No cause is inferred from the disappearance alone.

The routed timing summary has positive setup/hold slack and zero timing
violations. The routed CDC report records 128 safe and zero unsafe/unknown
cross-domain endpoints. Those aggregate results do not close the missing
5-bit Gray group. Routed bus-skew contains only the three surviving XPM groups;
its recorded requirements and actual skews are in the preserved native report.

### MASH

The MASH run uses native Windows Vivado 2026.1 build 6511674, the same device,
the same timing XDC, and the same fail-closed audit policy. Its routed DCP is
49,022,710 bytes (SHA-256
`49c75935f1217efec54a6fe2683952ce1b0309af1097d90c02e7b6a0cc131a11`). The
route worker completed `route_design`, then the original wrapper hit Windows
access violation `-1073741819` while closing reports. The later read-only audit
completed and exited 1 on the same 13/18 endpoint result as EF1. These are
routed artifacts and a physical-closure **FAIL**, not a clean wrapper exit.
EF1 loaded Tcl SHA
`f8be452a852767350760b8531a988a49f725278669cc461879e77b607329f2a6`; MASH
loaded Tcl SHA `40fd0960fc80609b91d8ee016c8dd4cdad71693c50e23ba1123472a933c4d41a`.
The Round 8 execution record attributes the intentional Tcl delta to the
implementation-thread override (EF1 1, MASH 8); the XDC hash is identical.
The same Round 9 audit Tcl was used on both routed checkpoints. The effective
`report_exceptions` and `report_bus_skew` results match in group coverage and
requirements: all three surviving groups retain their datapath-only max-delay
and bus-skew constraints; the read-extended group is unmatched in both. The
earlier EF1 PPA Tcl bytes are not present in the staging snapshot, so the
historical byte-for-byte Tcl diff is **OPEN**. The final audit Tcl SHA-256 is
`38c28e667a9229b3a7035a3c14e360e2e9fbf44edd33966e07f7aa339feb24fb`.

### Constraint, reset, and methodology review

The PPA Tcl contains no `set_clock_groups`. Its false paths are endpoint-scoped
to asynchronous reset CLR pins and specifically selected single-bit
synchronizer first-stage pins. Gray pointer buses use datapath-only max delay
and bus-skew constraints and are not globally false-pathed. `report_exceptions`
is retained to verify which exception actually wins at each endpoint.

Both routed methodology reports completed: each has 851 warnings, 320
`SYNTH-10` wide multipliers (DPD products decomposed into DSP blocks), and 531
`XDCH-2` same-min/max OOC I/O delay checks. These are not waived. The OOC I/O
warning reflects the explicit 0.2 ns pin budget and does not establish board
I/O timing. Both reports also state that not all connectivity-based DRCs run
for an out-of-context design.

Routed timing summaries show EF1 WNS/WHS +0.025/+0.026 ns and MASH
+0.108/+0.015 ns, with zero setup/hold failing endpoints. The MASH routed
summary also reports positive worst leaf reset-release recovery/removal slack
(+0.280/+0.143 ns). EF1 reset summary values and final report hashes are
**OPEN** because WSL lost I/O access to the Windows D: drvfs mount immediately
after the audit process exited. Both audits did write their recovery/removal
reports; direct asynchronous CLR endpoints on the reset synchronizer cells are
explicitly false-pathed, while leaf reset-release checks remain in the routed
timing summary. The final audit's endpoint, bus-skew, exception, CDC,
methodology, and recovery/removal report bundle remains on the native Windows
snapshot path listed in the execution manifest. Positive OOC WNS does not equal
VCU118 parent-board signoff.

The exact 36-row, per-bit EF1/MASH endpoint matrix, including missing expected
endpoints, actual launch/destination clocks, ASYNC_REG attributes, timing path
matches, max-delay and bus-skew status, is in
[`data/thermo5-linux-cdc-rdc-round9/fpga/fpga_xpm_gray_endpoint_closure_matrix.csv`](data/thermo5-linux-cdc-rdc-round9/fpga/fpga_xpm_gray_endpoint_closure_matrix.csv)
with summary
[`fpga_xpm_gray_audit_summary.json`](data/thermo5-linux-cdc-rdc-round9/fpga/fpga_xpm_gray_audit_summary.json).

| XPM Gray group | Width | Max delay `-datapath_only` | Bus-skew limit | EF1 actual skew | MASH actual skew |
|---|---:|---|---:|---:|---:|
| `rd_pntr_cdc_dc_inst` (read extended) | 5 | **FAIL**: group unmatched | **FAIL**: no endpoints | — | — |
| `rd_pntr_cdc_inst` (read regular) | 4 | PASS | 4.571 ns | 0.762 ns | 0.370 ns |
| `wr_pntr_cdc_dc_inst` (write extended) | 5 | PASS | 8.000 ns | 0.332 ns | 0.506 ns |
| `wr_pntr_cdc_inst` (write regular) | 4 | PASS | 8.000 ns | 0.563 ns | 0.431 ns |

## Task B — SpyGlass waiver and analysis-path audit

The actual ASIC SGDC is `research/vcu118_arch/compiletime_product.sgdc`,
SHA-256 `84bfa1507572d5ee0c0f83f12021e4e76bbf02a39886587b534573ac8b399c2d`.
It declares AXI-Lite 10 ns, source 8 ns, core 4.571428571 ns, and one common
asynchronous `common_aresetn`. It contains no false path or waiver.

SpyGlass V-2023.12-SP1 generated and read one
`spg_autogenerated_waivers.sgdc` file per run. Each file's own comment says it
handles diagnostics from explicitly stopped modules and their sub-hierarchies;
the generated command contains 12 `-file_lineblock` source ranges, a single
`waive` command, the six parser/synthesis rule families `VhInfo`, `VhParse`,
`VhSynth`, `VeInfo`, `VeParse`, and `VeSynth`, `--for_parse_rules`,
`-except 68801`, and `-ignore`. The exact 48 file ranges across the four runs,
source line bounds, and each generated file hash are recorded in
[`asic/spg_autogenerated_waiver_audit.json`](data/thermo5-linux-cdc-rdc-round9/asic/spg_autogenerated_waiver_audit.json).

The run Tcl requests no user waiver file and no stop or black-box option. It
sets `prohibit_waiver` for all six generated rule families before analysis.
The installed V-2023.12-SP1 man page says this option prohibits waiving those
rules. The native tool logs confirm that SpyGlass read its generated files, so
they are not hidden or misreported as absent; all four native reports show
`Number of Waived Messages: 0`. The generated files contain no CDC/RDC rule
families, and no CDC/RDC findings were suppressed in these runs.

No stop or black-box option was requested. The actual elaborated top is
`tid32_thermo5_compiletime_tx`; the selected architecture and FIFO parameters
are confirmed in native elaboration reports. In the ASIC run XPM source files
are not read and no XPM/vendor primitive is elaborated. Generic AFIFO is present
as `g_generic_fifo.u_async_fifo`, DATA_W=466, ADDR_W=4, PTR_W=5. The generated
waiver file and unused-source behavior are retained for audit rather than
deleted or treated as an invisible pass.

## Task C — ASIC Generic AFIFO native baseline

All four runs completed under SpyGlass V-2023.12-SP1 with exit status 0, zero
waived messages, and no black-box request:

| Run | Architecture / goal | Errors | Warnings | Info | Result |
|---|---|---:|---:|---:|---|
| ASIC-01 | EF1 CDC | 1 | 29 | 4,415 | Run **PASS**, findings **OPEN** |
| ASIC-02 | EF1 RDC | 4,379 | 11 | 4,368 | Run **PASS**, findings **OPEN** |
| ASIC-03 | MASH CDC | 1 | 32 | 2,475 | Run **PASS**, findings **OPEN** |
| ASIC-04 | MASH RDC | 5,087 | 13 | 2,429 | Run **PASS**, findings **OPEN** |

The CDC error in each architecture is `Ac_conv02` at the `runtime_idle`
convergence. SpyGlass reports `wr_gray_rd_sync1_q[4:0]` and
`source_error_c1` converging at a combinational gate with Gray encoding check
`FAILED`. It remains **OPEN** pending a path-specific review.

There are 9,466 RDC errors and 24 warnings across the two distinct Generic ASIC
elaborations. The 9,542 FPGA/XPM Round 6 count is not reused. The full native
Error/Warning message rows are in
[`asic_native_message_matrix.csv.gz`](data/thermo5-linux-cdc-rdc-round9/asic/asic_native_message_matrix.csv.gz);
the per-path closure matrix is in
[`asic_path_closure_matrix.csv.gz`](data/thermo5-linux-cdc-rdc-round9/asic/asic_path_closure_matrix.csv.gz);
the grouped roots are in
[`asic_root_cause_groups.csv.gz`](data/thermo5-linux-cdc-rdc-round9/asic/asic_root_cause_groups.csv.gz).
Source hashes, run logs/reports, tool identity, and native elaboration evidence
are in [`round9_asic_spyglass_manifest.json`](data/thermo5-linux-cdc-rdc-round9/asic/round9_asic_spyglass_manifest.json).

SpyGlass elaboration does not establish ASIC SRAM mapping. The Generic AFIFO
uses an asynchronous-read RTL memory and Gray pointers; no memory compiler or
ASIC synthesis/mapping result was run. Bundled-data timing and memory mapping
remain **OPEN**.

### ASIC native root-cause families

The per-path matrix retains every source/destination/reset/qualifier tuple. The
table below groups the current Generic product errors; a listed mask or
simulation result is not treated as a path disposition.

| Root family | EF1 / MASH native Error + Warning rows | Representative source → destination; reset domains | Mask/qualifier and evidence | Disposition |
|---|---:|---|---|---|
| DPD pipeline and coefficient/history | 3,640 errors + 1 warning / 3,640 + 1 | `cfg_pending_core[*]` → DPD `c1_re_s0[*][*]`; `common_aresetn` → `NULL`, core clock. The block-local common enable root is `valid_pipe[10]` → unreset payload Q→EN. | `valid_pipe`, tap-enable and pipeline CE; local DPD Formal from Round 8 has proven assertions/covers but setup finding remains. Block candidate retained all 60 paths. | **OPEN** |
| Frame-gain elastic state | 217 errors + 2 warnings / 217 + 2 | `core_tx_active_q` → `u_frame_gain.out_valid`; `common_aresetn` → `NULL`, core clock. | `out_valid`, elastic occupancy and ready; full-product UVM checks stall stability/replay but does not bind proofs to all native paths. | **OPEN** |
| Generic AFIFO pointer/memory/control | 96 errors / 96 | `wr_full_q` → `mem[*][*]`; `common_aresetn` → `NULL`; write/read clocks are asynchronous. | Gray pointers, synchronizer stages, full/empty, occupancy and read-valid; 466-bit VCS scoreboard passes, Formal is partial and has reset setup findings. | **OPEN** |
| Reset synchronization/release | 344 errors / 272 errors | Example: DPD `sum_i_s9[*]` → interpolation `data_i_mem[*][*]`; `common_aresetn` → `NULL`, core clock. | Local reset synchronizers and destination-valid qualification; no path-by-path recovery/removal or metastability-containment proof. | **OPEN** |
| Frontend metadata FIFO | 82 errors / 82 errors | `u_cdc.out_frame_start_q` → `u_cdc_to_frame_gain_fifo.meta_mem[*][*]`; `common_aresetn` → `NULL`, core clock. | FIFO occupancy/read-valid and frame metadata; full-product scoreboard confirms output markers/config but not internal reset atomicity for every path. | **OPEN** |
| MASH backend FIFO/control | — / 780 errors + 3 warnings | `u_core.pa_valid_reg` → `s1_mem[*][*]`; `common_aresetn` → `NULL`, core clock. | FIFO count, credit/pending and encoder valid; MASH product reset/replay observes credit 65 and ordered output, but no path-bound Formal proof. | **OPEN** |
| Other selected product controls/datapath | 8 warnings / 7 warnings | Native tuples are preserved in the matrix; no common destination mask was established for the group. | No path-specific safety proof or supported narrow disposition. | **OPEN** |

The FPGA-only XPM roots remain separate from this Generic ASIC count. Round 8
records 110 reset/busy qualifier rows and 94 RAM/DOUT qualifier rows in each
architecture; the Round 9 product monitor adds reset/busy/enable simulation,
but internal XPM reset recovery, metastability containment, and memory/DOUT
path proof remain **OPEN**. No XPM count is added to the ASIC baseline.

## Task D — DPD shared RDC root and candidate

Standalone `dpd_memory_poly` RDC uses W=16, COEFF_W=16, COEFF_FRAC=14,
MAX_TAPS=1, USE_EXTERNAL_TAPS=1, `clk`, and asynchronous active-low `rst_n`.
The corrected block baseline reports 60 `Ar_resetcross01` errors, one warning,
zero waivers. All 60 share source `valid_pipe[10]` (reset `rst_n`) to unreset
payload flops (destination reset `NULL`) through Q→EN on the same `clk`;
SpyGlass gives `Qualifier not found`. This identifies one shared pipeline
enable root, not 60 independent reset inputs.

A temporary candidate introduced `payload_ce = rst_n && pipe_ce` and used it
for the shared payload enables. Native RDC still reports 60/60 paths with the
same root. The machine-readable comparison has all 120 baseline/candidate
native paths in
[`dpd_block_rdc_comparison.csv.gz`](data/thermo5-linux-cdc-rdc-round9/dpd_block_rdc_comparison.csv.gz).

| Candidate | Status | Result |
|---|---|---|
| Shared reset-isolation gate (`rst_n && pipe_ce`) | **FAIL** | This makes reset explicit in the payload CE cone, but SpyGlass still reports all 60 paths. It is not evidence of containment. |
| Local synchronous functional reset | **NOT RUN** | A clocked functional clear could initialize payload state after async abort while the async-reset valid mask blocks output. It may change latency/area and a reset pulse between clocks needs proof; no RTL candidate or bit-true/formal/PPA run was made. |
| Reset sequencing | **NOT RUN** | A local release/acceptance guard could hold `in_ready` low until reset release is synchronized and validity is re-established. It must support arbitrary runtime assertion and restart; no reset stability assumption or cycle-based sequence has been proven. |

No candidate was promoted. Bit-true, dynamic-reset Formal, mutation, CDC/RDC,
and PPA qualification are not complete for an ECO. No payload register was
blindly reset.

## Task E — Generic AFIFO qualification

The real product-top EF1 and MASH Generic runs each pass two reset aborts,
full-FIFO and PA backpressure, active DPD pipeline reset, partial frames,
nonzero 14:8 gearbox residuals, AXI-Lite configuration abort, drain, metadata
and config checks, then all 56 Golden replay words in order. The independent
scoreboard reports zero UVM errors and fatals. MASH also reaches credit 65 at
both aborts. AXI source valid/data/metadata remain stable while backpressured;
the PA monitor asserts valid and all four output data planes remain stable
during stalls. XPM product runs pass the same reset/replay checks. Their
testbench monitors the instantiated XPM's `wr_en`, `rd_en`, `wr_rst_busy`, and
`rd_rst_busy`, checks both enables stay low during reset/busy, and rejects a
repeated runtime reset before both busy flags clear.

The standalone Generic 466×16 VCS scoreboard passes full and blocked-write
behavior, reset while full, reset flush, read stalls, 8 write wraps, 7 read
wraps, 112 ordered current-epoch full-width words, and restart. Logs and hashes
are recorded in the `generic_fifo/` manifest.

The Generic 466-bit Formal harness checks Gray one-bit transitions, local
pointer accounting, FIFO count bound, read tag/order provenance, full and
backpressure, wrap, runtime reset while nonempty, and post-reset restart. The
accepted runtime run leaves `epoch_n` free; it does not declare it as a Formal
reset and contains no `assume` property. VC Formal reports three asynchronous
reset setup groups: ghost/reset synchronizer state, write pointer/full state,
and read pointer/empty state. Its 3-minute effort limit proves 4 of 7
assertions; the current-epoch tag/order and count properties are inconclusive,
and all seven covers are inconclusive. Setup is **FAIL**, assertions are
partially **OPEN**, covers are **OPEN**, and the overall Formal result is
**OPEN**. A prior rejected harness run accidentally declared `epoch_n` with
`create_reset`; its report constrained `epoch_n==1`, so that run is excluded
from runtime evidence.

## Error, warning, and closure classification

- **Error:** 9,468 product ASIC CDC/RDC native errors; all remain **OPEN**.
- **Warning:** 85 product ASIC CDC/RDC native warnings; all remain **OPEN**.
- **Info:** 13,687 native informational messages; the full 23,240-row message
  matrix is retained. These informational rows are not counted as closed
  Error/Warning paths.
- **Fixed:** 0 native CDC/RDC paths.
- **Justified:** 0 native CDC/RDC paths. No waiver or blanket disposition was
  used.
- **OPEN:** Gray endpoint completeness, all unclosed SpyGlass paths, DPD reset
  containment, Generic AFIFO Formal setup/provenance, ASIC memory mapping, and
  parent-board timing/integration.
- **NOT RUN:** DPD local functional-reset and sequencing candidate experiments;
  ASIC SRAM mapping.

## Evidence, tools, and raw logs

The machine-readable execution manifest records source SHA-256, tool builds,
run exit statuses, hashes for 41 Linux-local raw logs/reports, generated waiver
hashes, path matrices, and closure statuses. The EF1 final audit log and
routed-report hashes are explicitly **OPEN**: all WSL drvfs mounts returned
I/O errors after the Vivado process exited, before those files could be read
for hashing; a read-only remount attempt then timed out in WSL
`UtilConnectVsock` on port 50002. The completed report bundle remains on the
native Windows path in the manifest. ASIC, VCS, and Formal logs remain in the
ignored `runs/` tree;
Vivado DCPs and reports remain in the Windows snapshot. No waveform or cache is
added to the tracked report.

The consolidated machine-readable index is
[`data/thermo5-linux-cdc-rdc-round9/round9_execution_manifest.json`](data/thermo5-linux-cdc-rdc-round9/round9_execution_manifest.json).

FPGA evidence is OOC for `xcvu9p-flga2104-2L-e`. It does not certify VCU118
parent-board integration. See [AMD UG974 XPM_FIFO_ASYNC 2026.1](https://docs.amd.com/r/2026.1-English/ug974-vivado-ultrascale-libraries/XPM_FIFO_ASYNC?contentId=jkl4EXiqliP6BlRElMhttQ)
for the reset/busy interface contract checked by the testbench monitor.
