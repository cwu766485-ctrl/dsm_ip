# Thermo5 Round 14 — SpyGlass CDC/RDC Convergence and Waiver Evidence

**Status:** for the Product Top (EF1 and MASH 1-1), SpyGlass RDC and CDC both
report **0 unwaived Errors and 0 unwaived Warnings**.

- RDC reaches this with no waiver for any reset-crossing rule. Its only
  waived messages are two SYNTH_89 synthesis notes (W01).
- CDC uses 22 waiver commands (W01–W22) covering 34 messages per
  architecture. Each waiver is listed below with its evidence.

This work is in the research worktree only. Nothing was committed, merged, or
promoted.

Follows [`thermo5-round13-ratio-free-ordering.md`](thermo5-round13-ratio-free-ordering.md).
Waiver file: [`round14_product_waivers.awl`](../../research/vcu118_arch/round12_cdc_rdc/round14_product_waivers.awl).
Evidence index: [`thermo5-round12-evidence-manifest.json`](thermo5-round12-evidence-manifest.json)
(Rounds 12–14).

## Configuration

- **Tool:** SpyGlass V-2023.12-SP1, GuideWare goals `cdc/cdc_verify` and
  `rdc/rdc_verify_struct`.
- **Top:** `tid32_thermo5_compiletime_tx` with W=16, DPD_MAX_TAPS=1,
  INTERP_TAPS=2, Generic FIFO, `RESET_SEQUENCER=1`, canonical DPD.
- **Constraints:** `round12_product.sgdc` (3 clocks, 3 sequenced resets, 3 RDC
  qualifiers). No `reset_filter_path`, `quasi_static`, black box, false path,
  rule disable, or filter parameter is used.
- **Waivers:** one `waive -rules <rule> -regexp -msg {...}` per message
  family. Each matches the exact objects; none matches on the SpyGlass
  formal-status text, so a status change cannot be hidden by a waiver.

## Results

| Run | RDC Errors / Warnings | CDC Errors / Warnings | Waived |
|---|---|---|---|
| EF1 unwaived (`v13d_ef1_cdc`, `v13_ef1_rdc`) | 0 / 0 | 0 / 34 | 0 |
| MASH unwaived (`v13_mash_cdc`, `v13_mash_rdc`) | 0 / 0 | 0 / 32 (\*) | 0 |
| **EF1 final** (`v14w_ef1_*`) | **0 / 0** | **0 / 0** | RDC 2 (W01), CDC 34 |
| **MASH final** (`v14w_mash_*`) | **0 / 0** | **0 / 0** | RDC 2 (W01), CDC 34 |

(\*) `v13_mash_cdc` ran before the `r_q`/`p_q` declaration values were
restored, so it lacks the two SYNTH_89 lines. The final MASH run waives
32 + 2.

**No over-matching:** comparing the per-rule message counts (Info included)
of the unwaived and waived EF1 runs, only the 34 dispositioned messages
disappear. No Info count changes.

**Cleanups since Round 13:** the following were fixed in RTL, so they need no
waiver.

| Message | Fix |
|---|---|
| SYNTH_12608 ×2 (latches) | The runtime-DSM registers in `thermo5_dpd_axi_lite_cfg` were written only in the reset branch when `ENABLE_RUNTIME_DSM=0`; they now hold their reset values in the clocked branch (bit-identical) |
| SYNTH_5143 ×8, SYNTH_5166 ×1 | Simulation-only parameter checks and one in-process `$error` wrapped in `// synopsys translate_off/on`; simulation behavior is unchanged (the parameter-guard test still sees both expected errors) |
| WRN_1024 ×3 | `$signed()` removed from operands that are already signed (bit-identical) |

## Reset_sync04: the RTL option was tried and measured

You chose Option B: data synchronizers with synchronous instead of
asynchronous reset. It was implemented across all 13 synchronizer groups.

- **Simulation:** passes. Both full regression targets and the compile-time
  EF1/MASH tests pass.
- **SpyGlass handles it worse:**

| Variant | RDC | CDC |
|---|---|---|
| Asynchronous reset (final) | 0 / 0 | `Reset_sync04` ×3 |
| Synchronous reset, default parameters (`v12`) | **11 `Ar_resetcross01` Errors** | Mini bench: `Ac_unsync02` **Error** ("Sync reset used in multi-flop synchronizer") |
| Synchronous reset + `sync_reset yes` (`x14`) | 0 / 0 | `Reset_sync04` gone |

The RDC errors in the default case come from how SpyGlass recognizes
synchronizers. It accepts a "conventional multi-flop synchronizer" only when
the destination flop has a declared reset, and declaring the same reset both
`-async` and `-sync` is rejected (`checkSGDC_nottogether01`).

The `sync_reset yes` variant clears both problems, but it is a tool-mode
change that reclassifies the 13 synchronizers. The Option B RTL is saved, and
can be re-applied if `sync_reset yes` is accepted as the project CDC style.

The final RTL therefore keeps asynchronous-reset synchronizers, now in
separate `always_ff` blocks, and `Reset_sync04` is waived as W22.

## Waivers and evidence

VC Formal V-2023.12-SP2 reruns on the final RTL, all proven, all covers hit:

- F1 (`r14_f1_aw2`): 23/23.
- F2 (`r14_f2`): 4/4.
- F3 (`r14_f3`): 7/7.
- F4 (`r14_f4`): 11/11.

The F1 product-depth (466×16) run is the Round 12b one: 9 proven, 14 bounded
at depth 219–220.

| ID | Rule (count) | Object | Evidence | Why not changed in RTL |
|---|---|---|---|---|
| W01 | SYNTH_89 (2) | `dsm_freeze_handshake.r_q`, `p_q` declaration values | The values give simulation and SpyGlass formal a start state. The handshake converges from any power-up state: F4 explores arbitrary sequencer states and proves ordering from the first complete release | Without the values, SpyGlass formal has no defined handshake start state; synthesis correctly ignores them |
| W02 | Ac_cdc01a | AFIFO `rd_gray_q[4]` → `rd_gray_wr_sync1_q[4]` | Gray pointer: skipped values are allowed by construction. F1 `a_rgray_onehot`, `a_wsync_coherent` (proven), `a_no_overflow` | Standard Gray-pointer AFIFO |
| W03 | Ac_cdc01a | handshake `p_q[1]` → `a1_q[1]` | The echo holds until the request changes. F4 proves reset ordering through this path | Four-phase by design |
| W04 | Ac_cdc01a | `cfg_ack_core` → `cfg_ack_sync1` | F2 `a_ack_hold`: every level is held until it reaches `cfg_ack_sync2`, for any clock ratio | Four-phase by design |
| W05, W06 | Ac_cdc01a | `tx_active_status_c`, `draining_status_c` → AXI-Lite | The core holds each level ≥ 4 core clocks per change (`status_hold_count_q`), and the RTL documents that transient changes may coalesce. In the product they only feed STATUS read data; the runtime-DSM write guard also checks the AXI-Lite-local `run_request_q` | Diagnostic status levels |
| W07 | Ac_cdc01a | `drain_req_c` → `drain_req_s1` | The request is held until acknowledged. F3, ratio-free, proves the drain protocol | Four-phase by design |
| W08 | Ac_conv01 | `cfg_req_sync1`, `run_sync1` → `cfg_pending_valid` | Independent software controls; arrival order only selects which DPD frame boundary applies the configuration. F2 protocol unaffected | Design decision |
| W09 | Ac_conv01 | FIFO pointer sync, `drain_ack_c1` → `drain_complete` | F3 `a_drain_complete_safe`, proven with no ratio assumption | Already fixed in Rounds 12b/13 |
| W10 | Ac_conv01 | FIFO pointer sync, `source_error_c1` → `core_protocol_error` | OR of sticky diagnostic error flags; no coherence requirement | Design decision |
| W11, W12 | Ac_conv02 | Gray pointer syncs → `wr_full_next`, `fifo_rd_count[4]` | F1: Gray one-hot and per-bit metastability coherence (proven), `a_no_overflow`, `a_rd_count_legal` | Standard Gray pointer |
| W13, W14 | Ac_conv02 | 2-bit Gray handshake `c1_q` → `p_q[0]`, `a1_q` → `axil_freeze_ack` | One bit changes per step, and the peer steps one Gray state per clock. F4 uses a per-bit metastability model | Gray by design |
| W15 | Ac_conv03 | `rd_gray_wr_sync1_q`, `run_s1` → `wr_full_next` | RUN only gates whether a push is offered. F1 proves no overflow for unconstrained `wr_valid` | Design decision |
| W16 | Ac_conv03 | `req_n_q[0]`, `a1_q` → `timed_out_q` | The reset request and the acknowledge echo are independent events. F4 `a_axil_reset_core_blocked` and `a_timeout_needs_stopped_core` | Design decision |
| W17 | Ac_conv03 | `run_s1`, `drain_req_s1` → `drain_ack_s` | F3 `a_ack_rise_closed`, `a_snapshot_is_true_count` | Design |
| W18 | Ac_conv03 | FIFO pointer sync, `run_sync1` → `core_datapath_enable` | Both inputs are registered core signals; their order only shifts the start cycle. F1: `rd_count` never exceeds the true occupancy | Design decision |
| W19 | Ac_datahold01a (10) | AFIFO `mem` → gearbox `out_*`, `rem_*`, `end_*`, `core_protocol_error` | Data is consumed only while `fifo_rd_valid` (visible head). F1: the head entry is never written while visible (proven at ADDR_W=2; product depth bounded 219–220) | Standard AFIFO |
| W20 | Ac_datahold01a | `cfg_mailbox_q` → `cfg_pending_core` | F2 `a_mailbox_hold`, `a_capture_needs_sync` | Four-phase bundle |
| W21 | Ac_datahold01a | `drain_snap_s` → `drain_snap_c` | F3 `a_snap_c_matches`. Also bounded in FPGA by per-path `set_max_delay -datapath_only` and `set_bus_skew` of one core period (routed 0.44 ns) | Bundled with acknowledge |
| W22 | Reset_sync04 (3) | AFIFO Gray synchronizers (source, core); `tx_active_sync1` / `cfg_ack_sync1` (AXI-Lite) | These are data synchronizers, not reset synchronizers. Each domain reset is generated exactly once, by `dsm_reset_seq` in that domain's clock. Mini benches show the rule fires for any ≥ 2 async-reset data-synchronizer chains per domain. The tool-checked filter `filter_reset_resync` (same-domain test) removes exactly these 3 (`x_rs04_ef1_cdc`) | Option B measured worse (see above) |

## SpyGlass formal engine: environment limitation

From 2026-11-25 18:14, SpyGlass's built-in CDC formal engine on this host no
longer analyzes properties. All 22 data-hold, Gray, and fast-to-slow checks
report `Not-Analyzed` within seconds, or hang in `Ac_datahold01a`.

This is not caused by the RTL. The untouched git HEAD design, run with
minimal constraints, shows the same hang. The license, disk, memory, CPU
load, and a 300 s `fa_atime` budget were each ruled out.

The structural CDC/RDC results and the waiver matching do not depend on that
engine. The waiver evidence above comes from VC Formal, not from SpyGlass's
formal status. The last good SpyGlass formal statuses are in the Round 13
runs (`v9_ef1_cdc`: 10 Passed, 12 Partially-Proved). Restarting the
WSL/SpyGlass environment is recommended before the next signoff run.

## FPGA timing with per-path CDC constraints (XPM OOC)

`syn/run_ooc_thermo5_axil_control.tcl` no longer uses
`set_clock_groups -asynchronous`. It now applies:

- `set_max_delay -datapath_only` of one destination period from other clocks
  to every ASYNC_REG first stage. This covers the single-bit synchronizers,
  the XPM Gray pointers and reset handshakes, and the cross-domain reset
  synchronizers.
- The existing mailbox bound (10 ns) and the handshake bounds (one core
  period).
- Drain snapshot: max-delay and bus-skew of one core period.
- XPM Gray pointers: bus-skew.
- A fail-closed check: the run aborts if any inter-clock path has no
  exception.

Run: Vivado 2026.1, ZU15EG `-2-i`, 125 / 218.75 / 100 MHz, `full`,
`RESET_SEQUENCER=1`, pre-board OOC (`runs/thermo5_round14_ooc/r14_rs1`).

| Item | Result |
|---|---|
| Routed timing | **PASS**, WNS +0.381 ns, WHS +0.004 ns |
| Inter-clock paths | All "Max Delay Datapath Only"; worst crossing slack +3.84 ns; 0 unconstrained |
| Resources | 44,709 LUT, 48,278 FF, 6.5 BRAM, 496 DSP |
| `report_cdc` | CDC-11 Critical ×2, plus Warnings/Info as before |

**CDC-11 disposition (FPGA-only XPM wrapper).** The two CDC-11 entries are
in `dsm_xpm_async_fifo` (`g_independent_resets`). The core reset launch flop
fans out to `rd_reset_in_wr` (async clear) and `rd_reset_sync` (D), both in
the write domain. They can disagree by one write cycle on release. Any write
in that window is still blocked by XPM `wr_rst_busy`, which is high from
`rst` assertion until several cycles after its release. This is pre-existing
HEAD logic; the clock groups hid it from `report_cdc` before. It is not part
of the ASIC configuration, which uses the Generic FIFO.

## Regression on the final RTL

- **Main and AXI-Lite UVM:** `make thermo5-vcs-regression` and
  `make thermo5-axil-vcs-regression` both exit 0. This includes the
  bubble/backpressure test, `fifo_empty` with its own frame-aligned vectors,
  the negative test with the updated checker, register access, and the
  parameter guard.
- **Compile-time Product Top:** EF1 and MASH bit-true and reset-epoch PASS,
  with end times and stall counts unchanged.

## Commands

```bash
cd research/vcu118_arch/round12_cdc_rdc
R12_WAIVER=$PWD/round14_product_waivers.awl ./run_one.sh <out> <0|2> cdc/cdc_verify "" canonical $PWD/round12_product.sgdc
R12_WAIVER=$PWD/round14_product_waivers.awl ./run_one.sh <out> <0|2> rdc/rdc_verify_struct "" canonical $PWD/round12_product.sgdc
# unwaived reference: same commands without R12_WAIVER
make -C dv/uvm/sim thermo5-vcs-regression THERMO5_OUT=<out> THERMO5_VECTORS=<vectors>
make -C dv/uvm/sim thermo5-axil-vcs-regression THERMO5_USE_AXIL=1 THERMO5_OUT=<out> THERMO5_VECTORS=<vectors>
THERMO5_AXIL_RESET_SEQUENCER=1 vivado -mode batch -source syn/run_ooc_thermo5_axil_control.tcl \
  -tclargs xczu15eg-ffvb1156-2-i 125.0 218.75 100.0 <out> full 0 1 5120 1 1
```

## Remaining

1. Restart the SpyGlass environment and rerun the waived CDC to restore
   SpyGlass formal statuses.
2. Full proof at product depth of the 14 F1 pointer/occupancy properties
   (bounded only).
3. ASIC synthesis (DC) and its own CDC constraint set: still to plan.
4. No commit, merge, or promotion.
