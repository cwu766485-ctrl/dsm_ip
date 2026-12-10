# Thermo5 Round 12b — CDC Warning Disposition (VC Formal + Convergence Review)

**Status: CDC 0 Errors, RDC 0 Errors / 0 Warnings (EF1 and MASH 1-1).
21 SpyGlass CDC-goal Warnings per architecture remain in the native report;
each is dispositioned below. Status per item: PROVEN, PROVEN-SMALL (full
proof at reduced FIFO depth plus bounded proof at product depth), DESIGN
DECISION, or OPEN.** Research worktree only; nothing was committed or
merged.

Follows [`thermo5-round12-cdc-rdc-reset-sequencing.md`](thermo5-round12-cdc-rdc-reset-sequencing.md).

## Method

SpyGlass's own formal engine is bounded, so its Partially-Proved checks stay
Partially-Proved in the native report. They are closed here with VC Formal
V-2023.12-SP2 full proofs of the corresponding property. The SpyGlass entry
itself remains in the report, and this document is the disposition record.

Formal model, shared by all harnesses (`dv/uvm/formal/thermo5_r12_*`):

- **Clocks:** one formal clock. Each design clock toggles on a free tick with a
  half period of at least 2 formal cycles, so every relative ordering of edges,
  including coincident edges, is explored.
- **Metastability:** the first stage of every synchronizer involved is cut with
  `snip_driver` (formal only) and pinned to an explicit model. At each
  destination edge every bit independently resolves to the source value at the
  edge or one formal cycle earlier.
- **Reset:** power-on reset only. Runtime reset ordering is covered by
  `dsm_reset_seq` and the Round 12 RDC qualifiers.
- **Clock-ratio contract (F3 only):** at least one core edge per source period,
  three core edges per two source periods (f_core ≥ 1.5·f_axis), and two core
  edges per AXI-Lite period. The product values are 218.75 / 125 / 100 MHz.

## Proof results

| Harness | Scope | Result |
|---|---|---|
| F1 `thermo5_r12_afifo_cdc_harness` | Generic AFIFO, Gray pointers, 466-bit data | ADDR_W=2: **20/20 PROVEN** (head entry never written while visible, no overflow/underflow, synchronized views bounded, `rd_count` legal, all lemmas). ADDR_W=4 (product 466×16): 9 PROVEN (Gray source, metastability coherence, lemmas); 14 pointer/occupancy properties bounded at depth 219–220, no counterexample (see F1 note) |
| F2 `thermo5_r12_cfg_cdc_harness` | AXI-Lite config handshake, MAX_TAPS=1 | **4/4 PROVEN**: `a_ack_hold`, `a_mailbox_hold`, `a_capture_needs_sync`, `a_req_hold`; 3/3 covers hit |
| F3 `thermo5_r12_drain_order_harness` | Product-configured wrapper, drain ordering | Original RTL: **FALSIFIED** (real race, below). Fixed RTL: **PROVEN** `a_acked_empty_is_empty` (non-vacuous); covers for stop→restart→stop and ack with data in flight hit; `c_drain_completes` inconclusive at depth 232 (drain completion is shown by simulation) |

The metastability coherence assertions `a_rsync_coherent` and
`a_wsync_coherent` are proven: per-bit metastable resolution of either Gray
pointer always yields the old or the new pointer, never a mixture.

## RTL change found by formal: drain ordering race (Ac_conv01 on `drain_complete`)

The original design ended a graceful stop when `ingress_closed_c3`
(source → core, three flops) and the FIFO-empty view were both true. F3
produced a counterexample (`runs/thermo5_round12/formal/f3_try2`). In it,
RUN goes 1→0→1→0 within a few source cycles. The short first stop leaves a
closure pulse in the core synchronizer, and a beat is accepted during the brief
restart. That stale closure then reaches the core after the second stop, before
the new beat's write pointer. The core declares the drain complete and leaves
the beat in the FIFO. With an aggressive AXI-Lite master, the window is roughly
30 ns. This race exists in the baseline design as well.

Fix in `tid32_thermo5_axi_lite_axis_frontend_tx.sv`, for all wrapper users:
a four-phase drain request/acknowledge.

- Core FSM states: IDLE → REQ → ACKED → DROP → IDLE. CANCEL is entered from REQ
  if RUN returns. A request is held until its acknowledge arrives. A new request
  waits until the released acknowledge has been observed low.
- The request (`drain_req_c`) is a dedicated flop. A decoded version produced a
  SpyGlass `Ac_glitch03` **Error**, which was fixed.
- Source acknowledge: `drain_ack_s <= req_s2 && (drain_ack_s || ingress_closed_s)`.
  It rises only for a request seen while ingress is closed and falls only when
  the request is released.
- `drain_complete` requires `drain_state == ACKED && drain_ack_c3`.

Three intermediate versions were each falsified by F3 before the final version
was proven. The failures were: a stale acknowledge in the synchronizer pipeline,
an acknowledge produced before a reopen, and a second acknowledge pulse from the
stale request pipeline.

Verification of the change: compile-time EF1/MASH bit-true and reset-epoch
PASS (0 SVA/UVM errors). Reset-epoch old-epoch PA stalls changed 8→9 (EF1) and
3→4 (MASH) because of the handshake round trip. The 17-test legacy comparison is
identical to the clean baseline: 13 PASS, including AXI-Lite graceful stop,
coefficient transport and boundary phase; 4 baseline-existing FAIL.

## Disposition of the 21 CDC-goal Warnings (per architecture)

| # | Rule | Object | Disposition |
|---|---|---|---|
| 1–8 | `Ac_datahold01a` | AFIFO `mem` → gearbox `out_*`, `rem_*`, `end_pending_q`, `core_protocol_error` | PROVEN-SMALL (F1). The gearbox consumes FIFO data only while `fifo_rd_valid`, which is the visible head |
| 9 | `Ac_datahold01a` | `cfg_mailbox_q` → `cfg_pending_core` | PROVEN (F2 `a_mailbox_hold`, `a_capture_needs_sync`) |
| 10 | `Ac_cdc01a` | `cfg_ack_core` → `cfg_ack_sync1` | PROVEN (F2 `a_ack_hold`: every level held until it reaches `cfg_ack_sync2`, independent of clock ratio) |
| 11 | `Ac_conv02` | `wr_gray_rd_sync1_q` → `fifo_rd_count[4]` Gray | PROVEN (F1 `a_wgray_onehot`, `a_rsync_coherent`) plus PROVEN-SMALL `a_rd_count_legal` |
| 12 | `Ac_conv02` | `rd_gray_wr_sync1_q` → `wr_full_next` Gray | PROVEN (F1 `a_rgray_onehot`, `a_wsync_coherent`) plus PROVEN-SMALL `a_no_overflow` |
| 13 | `Ac_conv01` | `cfg_req_sync`, `run_sync` → `cfg_pending_valid` | DESIGN DECISION: independent software controls. Their arrival order only selects which DPD frame boundary applies the pending configuration; the 4-phase protocol (F2) is unaffected |
| 14 | `Ac_conv01` | FIFO pointer sync, `drain_ack_c1` → `drain_complete` | RTL FIXED + PROVEN (F3), under the clock-ratio contract |
| 15 | `Ac_conv01` | FIFO pointer sync, `source_error_c1` → `core_protocol_error` | DESIGN DECISION: OR of sticky diagnostic error flags; no coherence requirement |
| 16 | `Ac_conv03` | `rd_gray_wr_sync1`, `run_s1` → `wr_full_next` | DESIGN DECISION + PROVEN-SMALL: `run` only gates whether a push is offered; F1 proves no overflow for unconstrained `wr_valid` |
| 17 | `Ac_conv03` | `run_s1`, `drain_req_s1` → `drain_ack_s` | Part of the fixed drain handshake; PROVEN by F3 |
| 18 | `Ac_conv03` | FIFO pointer sync, `run_sync1` → `core_datapath_enable` | DESIGN DECISION: both inputs are registered core-domain signals and their order only shifts the start cycle; F1 proves `rd_count` never exceeds the true occupancy |
| 19–21 | `Reset_sync04` | Data synchronizers in the AXI-Lite, source, and core domains | OPEN, needs a decision (below) |

### Reset_sync04 root cause and options

Mini SpyGlass experiments (`research/vcu118_arch/round12_cdc_rdc/mini_rs04/`)
show that the rule fires whenever two or more two-flop data synchronizers in
one clock domain carry that domain's asynchronous reset. Whether the source flop
is reset does not matter. With synchronizers that have no asynchronous reset, or
with a single chain, it does not fire. No reset is actually synchronized twice:
each domain reset is produced once by `dsm_reset_seq` in that domain's clock.

- **Option A, parameter:** `reset_reduce_pessimism =
  same_data_reset_flop,remove_overlap,filter_reset_resync`. The first two values
  are already the GuideWare default. `filter_reset_resync` drops the violation
  when the effective reset and the synchronizers are in the same clock domain,
  which is a tool-checked condition. Measured on EF1: all 3 `Reset_sync04`
  removed, and the other 18 Warnings unchanged. This is a filter, so it needs
  explicit approval under the no-suppression policy.
- **Option B, RTL:** give the data-synchronizer flops synchronous instead of
  asynchronous reset. About 20 chains across the three domains are affected.
  This is equivalent at reset release, because the local clock runs and reset
  lasts at least two edges in both sequenced and legacy configurations. It needs
  full regression and coverage re-mapping.

## F1 note (product FIFO depth)

All F1 properties are fully proven at ADDR_W=2 (20/20). At the product
466×16 configuration, the final run (`f1_aw4b`: 20 min default orchestration
plus 45 min per property on e15/e16/e1) proves 9 properties:
`a_wgray_onehot`, `a_rgray_onehot`, `a_rsync_coherent`, `a_wsync_coherent`,
`l_gray_w`, `l_gray_r`, `l_wd_eq`, `l_rd1_eq`, and `l_rsync_m`. The 14
pointer and occupancy properties are bounded at depth
219–220 with no counterexample (ADDR_W=3: depth ~290). That depth exceeds the
covered full-FIFO (63) and read-after-wrap (287 at ADDR_W=4 in an earlier run)
witnesses. The invariant set is identical at all depths, but the product-depth
full proof of these 14 properties is still OPEN.

## Commands

```bash
cd runs/thermo5_round12/formal/<run>
THERMO5_FORMAL_REPO=<worktree> THERMO5_FORMAL_OUT=$PWD \
THERMO5_FORMAL_TOP=thermo5_r12_afifo_cdc_harness|thermo5_r12_cfg_cdc_harness|thermo5_r12_drain_order_harness \
[THERMO5_FORMAL_PVALUES="ADDR_W=2 DATA_W=4"] THERMO5_FORMAL_MAX_TIME=30m \
vcf -batch -fmode FPV -f <worktree>/dv/uvm/formal/run_thermo5_r12_cdc_formal.tcl
```

Optional: `THERMO5_FORMAL_FVORC_PROPS/ENGINES/TIME` for per-property prover
orchestration, and `THERMO5_FORMAL_FVTRACE` for FSDB counterexamples. Convert a
counterexample with `fsdb2vcd`, then view it with
`research/vcu118_arch/round12_cdc_rdc/vcd_table.py`.

## Remaining

1. Full proof of the F1 pointer and occupancy properties at ADDR_W=4.
2. Reset_sync04: choose Option A or Option B.
3. ~~The clock-ratio contract used by F3 and by the AXI-Lite reset ordering
   must be written into the integration contract.~~ Superseded by Round 13:
   both orderings are now handshake-based and proven without ratio
   assumptions ([`thermo5-round13-ratio-free-ordering.md`](thermo5-round13-ratio-free-ordering.md)).
4. Timing/PPA of the drain FSM and freeze terms; XSim; and the XPM FIFO build.
