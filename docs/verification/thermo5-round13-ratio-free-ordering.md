# Thermo5 Round 13 — Clock-Ratio-Free Reset and Drain Ordering

> **Update (Round 14):** all remaining CDC/RDC messages are converged (0 unwaived Errors/Warnings) with per-object waivers and evidence in [`thermo5-round14-cdc-rdc-waivers.md`](thermo5-round14-cdc-rdc-waivers.md); the 3 baseline DV failures are fixed and the FPGA flow uses per-path CDC constraints.

**Status: CDC 0 Errors and RDC 0 Errors / 0 Warnings on the Product Top (EF1
and MASH 1-1), with no clock-ratio assumption left in the reset or drain
ordering. 22 SpyGlass CDC-goal Warnings per architecture remain, all
dispositioned. `Reset_sync04` (3) still needs a decision.** This work is in
the research worktree only; nothing was committed, merged, or promoted.

Follows [`thermo5-round12b-cdc-warning-disposition.md`](thermo5-round12b-cdc-warning-disposition.md).
Worktree `/home/ray/workspace/dsm_ip_cdc_rdc_round10`, branch
`work/thermo5-round10-eco`, HEAD `336c1ce` plus uncommitted Round 11–13
changes. Evidence index: [`thermo5-round12-evidence-manifest.json`](thermo5-round12-evidence-manifest.json)
(now covering Rounds 12–13).

## What changed against Round 12b

Round 12b closed RDC, but two of its orderings relied on clock frequencies:

- **AXI-Lite reset vs. core mailbox capture.** This needed
  `(AXIL_RESET_HOLD+1)·T_axil > 3·T_core`.
- **Drain completion.** This needed at least 1.5 core edges per source
  period and 2 core edges per AXI-Lite period.

Round 13 replaces both with handshakes. Both are proven in VC Formal without
any frequency relation.

| Step | Change | Result |
|---|---|---|
| 1 | Freeze acknowledge replaces the AXI-Lite clock-ratio contract | F4 11/11 PROVEN, 4/4 covers |
| 2 | Drain completion uses an acknowledge plus a source accepted-beat snapshot | F3 7/7 PROVEN, 3/3 covers, no ratio assumption |
| 3 | MASH output banks coded with per-entry write enables | `Ac_fifo01` Errors 8 → 0; RDC still 0/0 |
| 4 | Root-caused the 4 baseline regression failures | 1 test fixed; 3 dispositioned (below) |
| 5 | XPM FPGA OOC build, timing, and resources | Routed PASS at 218.75 MHz: WNS +0.450 (RS=0) / +0.548 (RS=1) vs +0.357 baseline; registers −8.5%, LUTs +0.6% |

## Step 1 — AXI-Lite reset ordering by freeze acknowledge

RTL: `rtl/axis/dsm_reset_sync.sv` and `rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv`.

- `dsm_reset_seq` gains `ACK_TIMEOUT`, `peer_ack`, and `timed_out`. With
  `ACK_TIMEOUT > 0`, `rst_n` asserts only after HOLD frozen cycles **and**
  `peer_ack`, or after `ACK_TIMEOUT` local cycles. `timed_out` reports that
  the timeout path was taken. The timeout is a unary shift register, so an
  unknown power-up state resolves without a reset.
- New `dsm_freeze_handshake`: the requester's freeze is encoded as a 2-bit
  Gray state (idle0 → req0 → idle1 → req1). The peer steps its own copy one
  Gray step per peer clock, holds while that copy is a request state, and
  echoes it back. `ack` is true only when the echo equals the **current**
  request state, so an echo of an earlier request cannot acknowledge a new
  one. All flops are reset-less.
- Wrapper (`RESET_SEQUENCER=1`): the AXI-Lite sequencer uses
  `ACK_TIMEOUT=32` with the core as peer. Mailbox capture is
  `cfg_capture_ok = core_freeze_n && !axil_hold_c`. The SGDC qualifier
  `cfg_capture_ok -from_rst axil_rst_n` cites F4.

**F4** `dv/uvm/formal/thermo5_r13_reset_order_harness.sv`: real
`dsm_reset_seq` ×3 and `dsm_freeze_handshake`. `common_aresetn` is a free
input, so power-on and arbitrary runtime resets are both explored. Each clock
runs on a free tick and may stop. Both handshake first stages are snipped and
use a metastability model.

Result (`f4_try9`): 11/11 PROVEN.

- Per sequencer (×3): reset only after freeze, no unfreeze while in reset,
  and unfreeze only after release.
- `a_axil_reset_core_blocked`: while the AXI-Lite reset is asserted on the
  acknowledge path, the core holds mailbox capture.
- `a_timeout_needs_stopped_core`: the timeout fires only if fewer than 7 core
  edges occurred in the usable part of the window, that is, the core clock was
  effectively stopped.

Covers hit: acknowledge-path reset, timeout-path reset, back-to-back reset,
and all domains released.

Limitation, documented in the RTL: if the peer clock is stopped across two
complete request cycles, epochs can alias. The timeout escape covers a
stopped peer, and ordering resumes once the handshake has converged.

## Step 2 — Drain completion by acknowledge plus snapshot

- The source counts accepted beats (`src_accept_count_q`). When the sticky
  drain acknowledge rises, a reset-less, freeze-gated `drain_snap_s` captures
  the count; the snapshot is bundled with the acknowledge. The core captures
  `drain_snap_c` on the synchronized acknowledge edge.
- `dsm_axis14_to_core8_cdc` adds `core_pop_count` (FIFO reads) and
  `core_gearbox_empty`.
- `drain_complete` requires all of the following:
  - state ACKED and `drain_ack_c3`;
  - `core_pop_count - drain_snap_c` not negative (modulo 256, window < 128);
  - gearbox empty, no outstanding words, and no core or PA valid.

  The synchronized FIFO-pointer view is no longer the emptiness test.
  SpyGlass still reports the structural `Ac_conv01` convergence of
  `wr_gray_rd_sync1_q` and `drain_ack_c1` on `drain_complete`, because the
  gearbox and valid state are fed from the FIFO. F3 closes it.

**F3** `thermo5_r12_drain_order_harness.sv` (ratio assumptions removed):
`f3_r13b` 7/7 PROVEN.

- `a_ack_rise_closed`: ingress is closed when the acknowledge rises.
- `a_snapshot_is_true_count` and `a_snap_c_matches`: the snapshot equals the
  true number of accepted beats, and the core copy equals the source copy.
- `a_drain_complete_safe`: completion implies every beat accepted before the
  acknowledged closure has been popped.
- Three counter lemmas.

Covers hit: drain completes, drain after traffic, and stop → restart → stop.
The Round 12b inconclusive `c_drain_completes` is now covered.

## Step 3 — MASH output-bank FIFO inference (`Ac_fifo01`)

In Round 12 the banks were written at `bank_ptr = wr_ptr & {freeze}`. With
`enable_fifo strict`, SpyGlass inferred `bank_ptr` as the write pointer and
reported 8 `Ac_fifo01` **Errors** (underflow/overflow FAILED).

Two other fixes were tried first:

| Attempt | RDC | `Ac_fifo01` |
|---|---|---|
| Address the banks by `wr_ptr` directly (freeze only in the enable) | **130 `Ar_resetcross01` Errors**: `wr_ptr` → bank Q→EN paths are not seen as qualified | not run |
| SGDC `fifo -memory … -rd_ptr … -wr_ptr …` (accepted, no SGDC fatals) | — | unchanged, 8 Errors (`x13b_mash_cdc_fifoc`) |
| **Per-entry enable** `bank_we[e] = bank_write && (wr_ptr == e) && rdc_freeze_n`, banks addressed by entry | **0 Errors / 0 Warnings** (3,962 synchronized, as before) | **0 Errors**; 10 Warnings, all Partially-Proved (8 MASH banks, 2 AFIFO) |

The final coding is functionally identical: it writes the same entry under
the same condition. The MASH compile-time bit-true and reset-epoch UVM tests
pass with unchanged end times (830,000 / 1,170,000 ns). The default CDC
report is identical to v9. The bounded `Partially-Proved` MASH FIFO checks
are on a single-clock FIFO whose overflow is excluded by the `in_ready`
credit check. A full proof of the MASH FIFO checks is not part of this round.

## Step 4 — The four baseline regression failures

All four also fail on the clean `336c1ce` baseline; none was introduced by
Rounds 12–13.

| Test | Root cause | Action |
|---|---|---|
| `axil_register_access` (`AXIL_TAPS_MIDRANGE_COMMIT`) | Commit `f927527` (Round 17 coverage) added a check that TAPS=2 is rejected, which assumes `DPD_MAX_TAPS=1`. The regression elaborates the testbench default `DPD_MAX_TAPS=4`, where 2 is legal | **Fixed (DV only):** the probe now uses `cap+1` when the elaborated cap is below 4 (still 2 for the MAX_TAPS=1 product), and checks that the active image is unchanged. PASS at cap 4 (regression) and cap 1 |
| `bubble_backpressure` (`BUBBLE_COVERAGE`) | Interpolator timing ECO `aad03a2` (2026-11-15) changed the cycle timing the bubble coverage expects; with the pre-ECO interpolator file swapped into HEAD the test passes | **Decision needed:** update the coverage expectation to the ECO timing, after review of the ECO |
| `axil_negative` (missing `centered_cubic_stage2_frame_tail` event) | Same ECO `aad03a2`; with the pre-ECO interpolator all 3 events are produced. Checker `tools/hw/check_thermo5_axil_illegal_frame.py` predates the ECO | **Decision needed:** this is a negative-test expectation, so it is not changed without approval |
| `fifo_empty` (`BITTRUE` at word 6) | Test/vector mismatch: the default vectors (frame starts 1, 15, 36) put word 6 mid-frame, but the test flushes a short 4-beat frame tail. With quantum-aligned frame starts `1,8,15,36`, oracle word 6 = `09B9F9091DBA90B9`, which is exactly the RTL output, and the test passes | **Decision needed:** generate the test's own quantum-aligned vectors in the regression target. Not an RTL defect |

Regression after Round 13 (`compare_round13_v6.txt`): 14/17 PASS. The only
change from the baseline/Round 12 list is `axil_register` FAIL → PASS. The 3
failures above are unchanged.

## SpyGlass results (Round 13 final)

Tool: SpyGlass V-2023.12-SP1, GuideWare `cdc/cdc_verify` and
`rdc/rdc_verify_struct`.

- Top: `tid32_thermo5_compiletime_tx` with W=16, DPD_MAX_TAPS=1,
  INTERP_TAPS=2, Generic FIFO, `RESET_SEQUENCER=1`.
- SGDC: `round12_product.sgdc`. No waiver, `reset_filter_path`,
  `quasi_static`, black box, false path, or rule disable.

| Run | Errors | Warnings |
|---|---|---|
| EF1 RDC (`v9_ef1_rdc`) | 0 | 0 (3,376 paths reported Synchronized) |
| MASH RDC (`v11_mash_rdc`) | 0 | 0 (3,962 Synchronized) |
| EF1 CDC (`v9_ef1_cdc`) | 0 | 22: `Ac_datahold01a` 9, `Ac_conv03` 4, `Ac_conv01` 3, `Ac_conv02` 2, `Ac_cdc01a` 1, `Reset_sync04` 3 |
| MASH CDC (`v11_mash_cdc`) | 0 | 22, same classes and counts |

Round 12b had 21 Warnings. The one added is an `Ac_conv03` convergence of
`u_axil_reset_seq.req_n_q[0]` and `u_axil_core_freeze_hs.a1_q[1:0]` on
`u_axil_reset_seq.timed_out_q`, from the new freeze handshake. Disposition
changes from Round 12b:

- `Ac_conv01` on `drain_complete`: now PROVEN by F3 **without** the
  clock-ratio contract.
- `Ac_conv03` (`run_s1`, `drain_req_s1` → `drain_ack_s`): PROVEN by F3
  (`a_ack_rise_closed`, `a_snapshot_is_true_count`).
- New `Ac_conv03` (`timed_out_q`): DESIGN DECISION plus F4. The reset
  request and the acknowledge echo are independent events. Their relative
  order only decides whether the acknowledge or the timeout releases the
  reset assertion. F4 proves that ordering is kept on the acknowledge path
  and that the timeout path is taken only for a stopped core. `timed_out` is
  a diagnostic status.
- `Reset_sync04` ×3: still OPEN, Option A or Option B as in Round 12b.
- Product-depth (466×16) full proof of the 14 AFIFO pointer and occupancy
  properties: still OPEN (bounded at depth 219–220).

## Timing and resources (XPM OOC)

Setup:

- Tool and part: Vivado 2026.1 (Windows), `xczu15eg-ffvb1156-2-i`, out of
  context.
- Top: `tid32_thermo5_axi_lite_axis_frontend_tx` with XPM FIFO,
  DPD_MAX_TAPS=1, EF1, causal interpolation, STEP 5120.
- Clocks: source 125 MHz, core 218.75 MHz, AXI-Lite 100 MHz.
- Flow: `syn/run_ooc_thermo5_axil_control.tcl`, `full` (opt / place /
  phys_opt / route).
- The baseline is a clean `git archive` of `336c1ce` running its own script.
- `RESET_SEQUENCER=1` is selected through the new optional
  `THERMO5_AXIL_RESET_SEQUENCER` variable. The script also bounds the two
  Gray handshake synchronizer inputs with
  `set_max_delay -datapath_only <core period>`.

This is pre-board OOC evidence only. Parent I/O budgets are not included:
528 inputs and 310 outputs have no I/O delay, as in the baseline.

| Build | Status | WNS (ns) | WHS (ns) | CLB LUTs | CLB Registers | CLBs | BRAM tiles | DSP |
|---|---|---|---|---|---|---|---|---|
| Baseline `336c1ce` | PASS | +0.357 | +0.026 | 44,462 | 52,762 | 10,319 | 6.5 | 496 |
| Round 13, `RESET_SEQUENCER=0` | PASS | +0.450 | +0.007 | 44,684 (+0.5%) | 48,205 (−8.6%) | 9,749 | 6.5 | 496 |
| Round 13, `RESET_SEQUENCER=1` | PASS | +0.548 | +0.007 | 44,714 (+0.6%) | 48,275 (−8.5%) | 9,647 | 6.5 | 496 |

Observations:

- Timing improves slightly in both Round 13 builds. All three builds report
  0 unconstrained endpoints and 0 pins without a clock.
- Registers fall by about 4.5k. This is consistent with the Round 12 change
  that made payload pipelines and FIFO banks reset-less, which lets Vivado
  merge and trim those registers. SRL count is unchanged at 8,952 (from
  post-synthesis reports).
- Vivado `report_cdc`:
  - Baseline and `RESET_SEQUENCER=0`: Critical classes CDC-1, CDC-7, and
    CDC-13 (21,566 / 1,056 / 3,058 and 17,004 / 1,056 / 5,740) from the
    raw, false-pathed reset ports, plus 18.5k CDC-26 LUTRAM collisions.
  - `RESET_SEQUENCER=1`: **no Critical**. CDC-9 (2 synchronized resets) is
    reported, CDC-6 rises to 5 (the 2-bit Gray handshakes), and CDC-26 drops
    to 3.
- Routed delays of the new crossings (`cdc_path_delays.rpt`, RS=1):

  | Path | Worst routed delay (ns) | Constraint / slack |
  |---|---|---|
  | Handshake request | 0.360 | max-delay 4.571, slack +4.236 |
  | Handshake echo | 0.267 | max-delay 4.571, slack +4.329 |
  | Drain snapshot (8 bits) | 0.441 | asynchronous clock groups |
  | Drain request | 0.310 | asynchronous clock groups |
  | Drain acknowledge | 0.486 | asynchronous clock groups |

  The snapshot is sampled at least two core-clock synchronizer edges after
  the acknowledge changes (≥ 4.57 ns). Because source↔core is under
  `set_clock_groups -asynchronous`, that bound is not tool-enforced. This is
  recorded as an integration constraint item.
- Vectorless power (no SAIF): 3.02 / 3.12 / 1.21 W total. It is not
  comparable across builds. In particular, the RS=1 drop comes from
  vectorless default activity on the freeze-gated enables, not from a
  measured reduction.
- A first attempt running all three jobs at once failed after placement for
  two builds with a Windows out-of-memory error ("Timing 38-246 … Out of
  memory"). Those logs are kept as `*_oom`, and the builds were rerun with
  at most two jobs at a time.

Runs: `runs/thermo5_round13_ooc/{base_head,r13_rs0,r13_rs1}`.

## Commands

```bash
# SpyGlass (from research/vcu118_arch/round12_cdc_rdc)
./run_one.sh <out> <0|2> rdc/rdc_verify_struct "" canonical $PWD/round12_product.sgdc
./run_one.sh <out> <0|2> cdc/cdc_verify "" canonical $PWD/round12_product.sgdc
R12_ADDRULES=Ac_fifo01 ./run_one.sh <out> 2 cdc/cdc_verify "enable_fifo strict fa_atime 300" canonical $PWD/round12_product.sgdc

# VC Formal F3 / F4
THERMO5_FORMAL_REPO=<worktree> THERMO5_FORMAL_OUT=$PWD \
THERMO5_FORMAL_TOP=thermo5_r12_drain_order_harness|thermo5_r13_reset_order_harness \
vcf -batch -fmode FPV -f <worktree>/dv/uvm/formal/run_thermo5_r12_cdc_formal.tcl

# Compile-time Product Top UVM (runs/thermo5_round12/sim)
./run_sim.sh 0|2 <label>

# Legacy regression lists (default DPD_MAX_TAPS=4 build), and the cap-1 check
make -C dv/uvm/sim thermo5-vcs[-run-only] ...   # see thermo5-vcs-regression / thermo5-axil-vcs-regression
make -C dv/uvm/sim thermo5-vcs THERMO5_USE_AXIL=1 THERMO5_DPD_MAX_TAPS=1 THERMO5_OUT=<out>

# XPM OOC (Windows Vivado 2026.1); RESET_SEQUENCER=1 via environment
THERMO5_AXIL_RESET_SEQUENCER=1 vivado -mode batch -source syn/run_ooc_thermo5_axil_control.tcl \
  -tclargs xczu15eg-ffvb1156-2-i 125.0 218.75 100.0 <out> full 0 1 5120 1 1
```

## Remaining

1. `Reset_sync04`: choose Option A (tool-checked filter) or Option B
   (synchronous-reset data synchronizers).
2. Full proof of the product-depth AFIFO properties and of the MASH bank
   FIFO checks.
3. Decisions on the 3 baseline failures: the `aad03a2`-related expectations
   and the `fifo_empty` vectors.
4. Integration constraint for the drain snapshot bundle (source → core):
   replace the blanket asynchronous clock group with per-path
   `set_max_delay -datapath_only`, or document the bound. The routed delay
   is 0.44 ns against a ≥ 4.57 ns window, but it is not enforced.
5. XSim directed flow (Windows) not rerun; SAIF-based power not run. No
   commit, merge, or promotion.
