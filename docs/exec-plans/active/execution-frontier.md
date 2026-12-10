# 2026-11-26 SGT — Round 14 CDC/RDC convergence: 0 unwaived Errors/Warnings (EF1, MASH), OPEN items listed

- Same worktree/branch/HEAD (`336c1ce` + uncommitted Rounds 11–14). No commit, merge, or promotion.
- SpyGlass V-2023.12-SP1 final (`v14w_*`): RDC 0/0 (only SYNTH_89 ×2 waived as W01; no RDC-rule waiver); CDC 0 unwaived, 34 messages waived per architecture by 22 per-object waivers (`research/vcu118_arch/round12_cdc_rdc/round14_product_waivers.awl`), each backed by VC Formal F1–F4 or a design decision in `docs/verification/thermo5-round14-cdc-rdc-waivers.md`. Unwaived diff shows no over-matching.
- RTL cleanups: latch-free runtime-DSM constants in `thermo5_dpd_axi_lite_cfg`, simulation-only checks under `translate_off`, redundant `$signed` removed; synchronizers in separate `always_ff` blocks (async reset kept).
- Reset_sync04 Option B (synchronous-reset synchronizers) implemented and measured: 11 RDC Errors by default, clean only with `sync_reset yes`; reverted (saved), W22 waiver instead. Needs user acceptance.
- DV: bubble default gap moved to beat 6 (ECO `aad03a2` timing; all bins, 8 seeds); negative checker expects interp2 event absent under ECO timing (root cause traced); `fifo_empty` uses dedicated frame-aligned vectors. `thermo5-vcs-regression` and `thermo5-axil-vcs-regression` exit 0; compile-time EF1/MASH PASS. VC Formal final RTL: F1(AW2) 23/23, F2 4/4, F3 7/7, F4 11/11.
- FPGA OOC: per-path `set_max_delay -datapath_only` replaces asynchronous clock groups (fail-closed check); RS=1 routed PASS WNS +0.381 / WHS +0.004; CDC-11 ×2 in XPM wrapper dispositioned.
- Environment: SpyGlass built-in CDC formal reports Not-Analyzed / hangs since 2026-11-25 18:14 (also on git HEAD); restart environment before signoff rerun.
- Next: user decision on Reset_sync04 (W22 vs `sync_reset yes` + Option B); DC synthesis plan; product-depth F1 full proof.

# 2026-11-25 SGT — Round 13 clock-ratio-free reset/drain ordering: CDC 0 Errors, RDC 0/0, OPEN decisions

- Same worktree/branch/HEAD (`/home/ray/workspace/dsm_ip_cdc_rdc_round10`, `work/thermo5-round10-eco`, `336c1ce` + uncommitted Rounds 11–13). No commit, merge, or promotion.
- Step 1: AXI-Lite reset waits for a four-phase core freeze acknowledge (`dsm_freeze_handshake`, 2-bit Gray epoch; `dsm_reset_seq` `ACK_TIMEOUT=32` escape with `timed_out`). VC Formal F4 `thermo5_r13_reset_order_harness` (free resets, stoppable free-tick clocks, metastability models): 11/11 PROVEN, 4/4 covers. The clock-ratio contract `(AXIL_RESET_HOLD+1)·T_axil > 3·T_core` is retired.
- Step 2: drain completion = acknowledge + source accepted-beat snapshot vs core pop count. F3 (ratio assumptions removed) 7/7 PROVEN, 3/3 covers including drain completion.
- Step 3: MASH output banks use per-entry write enables (freeze final term). `Ac_fifo01` Errors 8→0 (10 Partially-Proved Warnings); RDC stays 0/0; MASH bit-true/reset-epoch PASS with identical end times. Rejected: unmasked address (130 RDC Errors), SGDC `fifo` constraint (no effect).
- Step 4: 4 baseline failures root-caused. `axil_register_access` fixed in DV (midrange tap probe now cap-aware; PASS at cap 4 and 1). `bubble_backpressure` and `axil_negative` trace to interpolator ECO `aad03a2`; `fifo_empty` is a vector/frame-alignment mismatch (passes with frame starts 1,8,15,36). Those 3 need a user decision. Legacy list: 14/17 PASS.
- SpyGlass final (v9 EF1, v11 MASH): RDC 0 Errors 0 Warnings; CDC 0 Errors, 22 Warnings per architecture (new: `Ac_conv03` on `timed_out_q`), all dispositioned except `Reset_sync04` ×3.
- Step 5: XPM OOC (Vivado 2026.1, ZU15EG, 125/218.75/100 MHz, `full`, pre-board): baseline `336c1ce` PASS WNS +0.357; Round 13 RS=0 PASS +0.450; RS=1 PASS +0.548 (WHS +0.007). Registers −8.5%, LUTs +0.6%, BRAM/DSP unchanged. RS=1 has no Vivado `report_cdc` Critical (baseline 25.7k from raw reset ports). Drain snapshot bundle routed at 0.44 ns but only clock-group constrained (integration item). Vectorless power not comparable.
- Report: `docs/verification/thermo5-round13-ratio-free-ordering.md`; manifest regenerated.
- Next: user decisions on `Reset_sync04` (A filter / B RTL), on the 3 baseline-failure expectations, and on the product-depth AFIFO/MASH FIFO full proofs; XSim rerun on Windows; review before promotion.

# 2026-11-25 00:11 SGT — Round 12b CDC Warning disposition: VC Formal proofs, drain race fixed, OPEN items remain

- Same worktree/branch/HEAD as Round 12 (uncommitted). New VC Formal harnesses `dv/uvm/formal/thermo5_r12_{afifo_cdc,cfg_cdc,drain_order}_harness.sv` + `run_thermo5_r12_cdc_formal.tcl`: free-tick asynchronous clocks, snipped synchronizer first stages with per-bit metastability models, power-on reset.
- F2 (AXI-Lite config): 4/4 PROVEN (`cfg_ack_core` hold, mailbox hold, capture after sync, req hold) → closes `Ac_cdc01a` and mailbox `Ac_datahold01a`. F1 (Generic AFIFO): 20/20 PROVEN at ADDR_W=2; at product 466×16, 9 PROVEN (Gray source, metastability coherence, lemmas) and 14 pointer/occupancy properties bounded to depth 219–220 with no counterexample (full proof OPEN).
- F3 falsified the original drain logic: a stale `ingress_closed` pulse after RUN 1→0→1→0 could end graceful stop while a beat was still in the FIFO (baseline race). Fixed with a four-phase drain request/acknowledge FSM in `tid32_thermo5_axi_lite_axis_frontend_tx.sv` (registered request; sticky ack; CANCEL on RUN return). F3 PROVES `a_acked_empty_is_empty` under the clock-ratio contract (f_core ≥ 1.5 f_axis, ≥ 2 core edges per AXI-Lite period); `c_drain_completes` cover inconclusive (drain completion shown in simulation).
- SpyGlass v7 (final RTL): RDC EF1/MASH 0 Errors 0 Warnings; CDC 0 Errors (a temporary `Ac_glitch03` Error from a decoded request was fixed), 21 Warnings per architecture all dispositioned: 12 partial proofs → VC Formal (PROVEN or PROVEN-SMALL), 6 convergences → 4 design decisions + 2 drain-handshake items proven by F3, 3 `Reset_sync04` OPEN pending a choice between the tool-checked filter `filter_reset_resync` (measured: removes exactly those 3) and an RTL change to synchronous-reset data synchronizers.
- Regression after the drain change: compile-time EF1/MASH bit-true and reset-epoch PASS (0 SVA/UVM errors); 17-test legacy list identical to the clean `336c1ce` baseline (13 PASS, 4 baseline FAIL).
- Report: `docs/verification/thermo5-round12b-cdc-warning-disposition.md`; manifest updated. Next: decide Reset_sync04 option; product-depth AFIFO full proof; document clock-ratio contract; timing/PPA, XSim, XPM build.

# 2026-11-24 21:50 SGT — Round 12 reset sequencing: Product Top RDC 0, CDC Warnings OPEN

- Worktree/branch/HEAD: `/home/ray/workspace/dsm_ip_cdc_rdc_round10`, `work/thermo5-round10-eco`, `336c1ce2a2f4a780cc586eb77173240c141b9bbd` plus uncommitted Round 11/12 changes. No commit, merge, or promotion.
- Root cause of all Round 11 RDC Errors: async-reset control → reset-less payload/storage on the same clock. SpyGlass V-2023.12-SP1 resetless-skip parameters are unsupported (measured 2,979→2,979), so a structural fix was used: `dsm_reset_seq` per domain (freeze first, reset HOLD cycles later; release reset first, freeze one cycle later), with `freeze_n` as the final enable term and write-address qualifier of every reset-less bank. Enabled only in `tid32_thermo5_compiletime_tx` (`RESET_SEQUENCER=1`); all other instances tie freeze high. Canonical DPD (no E4).
- SpyGlass (`round12_product.sgdc`, no waiver/rfp/quasi_static): RDC EF1 2,979→0 and MASH 3,687→0 Errors, 0 Warnings, 3,369/3,955 paths Synchronized. CDC 0 Errors; CDC-goal Warnings 20→19 per architecture (9 `Ac_datahold01a`, 1 `Ac_cdc01a`, 3 `Ac_conv01`, 1 `Ac_conv02`, 2 `Ac_conv03`, 3 `Reset_sync04`) remain OPEN. Exploratory FIFO-formal run: AFIFO `Ac_fifo01` Partially-Proved; MASH banks 8 `Ac_fifo01` FAILED due to freeze-qualified address inferred as write pointer (counterexample analyzed, OPEN).
- VCS: compile-time EF1/MASH bit-true and reset-under-PA-stall PASS with 0 SVA errors. Legacy regression lists per test identical to clean HEAD baseline: 13 PASS, 4 baseline-existing FAIL (bubble coverage, fifo_empty BITTRUE, axil MIDRANGE commit, axil illegal-frame tail event).
- Contract change (compile-time top only): clocks must run during reset; interfaces drop within ≤3 local edges; `(AXIL_RESET_HOLD+1)·T_axil > 3·T_core`. Report: `docs/verification/thermo5-round12-cdc-rdc-reset-sequencing.md`; manifest `thermo5-round12-evidence-manifest.json`.
- Next: prove partial CDC checks (block/VC Formal), resolve `Ac_conv01/03` and `Reset_sync04`, MASH bank FIFO inference, formal proof of sequencer ordering, timing/PPA of the freeze terms, contract documentation and review before promotion.

# 2026-11-24 20:12 SGT — Round 11 Product closure plus AFIFO E4.1 static experiment, OPEN

- Worktree/branch/HEAD: `/home/ray/workspace/dsm_ip_cdc_rdc_round10`, `work/thermo5-round10-eco`, `336c1ce2a2f4a780cc586eb77173240c141b9bbd`. No commit, merge, or promotion. The DPD-only Product Top baseline keeps canonical `rtl/axis/dsm_async_fifo.sv`.
- Product Top baseline remains EF1/MASH CDC 0 Errors and RDC 2,979/3,687 Errors after DPD E4 plus the static compile-time `runtime_idle` fix. DPD E4 contributes −1,400 RDC Errors per architecture from Round 9; all 2,979/3,687 native paths remain OPEN.
- AFIFO E4.1 block SpyGlass rerun on 466×16 exits 0: RDC Error 0 and structural CDC crossings 0, but `Ac_datahold01a` is only partially proved at depth 59/200. Four Product Top substitutions (EF1/MASH CDC/RDC) also exit 0 using only the matched DPD SGDC declaration: CDC stays 0 Errors with four partial checks; RDC worsens 2,979→2,982 and 3,687→3,690. Native deltas are 118 removed / 121 new / 2,861 or 3,569 retained; all rows OPEN. An earlier candidate SGDC with four AFIFO `sync_cell` declarations was discarded because SpyGlass reported them unused at Product Top.
- VCS startup probe with `VCS_ARCH_OVERRIDE=linux` exits 1 because `/opt/Synopsys/vcs/V-2023.12-SP1/linux/bin/vcs1` is missing. AFIFO E4.1 466×16 functional regression, runtime reset, epoch exclusion, and Product scoreboard are NOT RUN. Do not promote the research candidate. Existing Round 11 EF1/MASH Product Top Golden 56-word and reset-under-stall runs remain PASS; pending-configuration reset remains FAIL at 59 versus 57 on both E4 and original baseline.
- Evidence: `docs/verification/thermo5-round11-product-error-closure.md`, `thermo5-round11-evidence-manifest.json`, and the AFIFO E4.1 native path delta CSV/JSON. Next, resolve or explain E4.1's new reset crossings and prove bundled-data/abort flushing with VCS or a supported formal/simulation platform; keep PPA, runtime-reset Formal, and Vivado closure OPEN/NOT RUN.

# 2026-11-24 15:35 SGT — Round 10 DPD and Generic AFIFO ECOs, OPEN

- Worktree/branch/HEAD: `/home/ray/workspace/dsm_ip_cdc_rdc_round10`,
  `work/thermo5-round10-eco`, `336c1ce2a2f4a780cc586eb77173240c141b9bbd`.
  Canonical Product RTL remains unchanged; ECOs are research candidates.
- DPD block native SpyGlass: baseline 60 RDC Errors; E2 75; E3 11; E4 0.
  E4 CDC also has 0 Errors. The exact E4 reset synchronizer is reported as one
  synchronized-reset Info path; zero waivers/suppressions/black boxes.
- VCS baseline/E4 reset pulse plus 56-word replay, counter contract, and
  random ready/valid protocol all PASS. Formal POR has 0 setup reset
  violations, 7/7 assertions and 2/2 covers. Runtime reset proves 8/8
  assertions and hits 4/4 covers with free `epoch_n`, but setup retains one
  dynamic-reset violation group; runtime Formal remains OPEN. Mutation
  falsifies three intended payload provenance assertions.
- Round 9 ASIC Generic AFIFO product baseline is separately classified: EF1
  CDC 1 / RDC 4,379 Errors; MASH CDC 1 / RDC 5,087 Errors. Research-only
  Generic AFIFO E4 block candidate uses 466x16; native RDC is 32 -> 0, CDC is
  0 Error / 1 bundled-data Warning (native ID 43), 19 RDC `moresimple` Info
  rows overall (12 in the RDC goal, four synchronized-reset paths), no reported
  waived messages. Functional reset/epoch and startup-skew scoreboards pass.
  F1/F2/F4 property suites prove all assertions and hit all covers but each
  has three Formal reset-setup groups. F3 watched-data provenance is
  inconclusive at depth 25; F5 proves 8/9 assertions and is inconclusive on
  watched provenance at depth 27. F3/F5 covers hit. Formal and candidate
  acceptance remain OPEN; no product-top run or promotion.
- FPGA missing 5-bit read-extended Gray group remains OPEN: Round 9 DCP is not
  accessible from WSL, and Vivado, DC, and Yosys are unavailable here. No P&R
  was restarted. PPA and Product Top propagation are NOT RUN.
- Report and artifacts: `docs/verification/thermo5-round10-rtl-eco-cdc-rdc.md`,
  DPD and Generic AFIFO native closure CSV/JSON, Round 9 Generic baseline JSON,
  and evidence manifest. Raw run outputs are under ignored
  `runs/thermo5_round10/`.
- Next: resolve reset setup without freezing runtime reset, prove full-width
  watched-data provenance and bundled-data CDC,
  obtain the routed DCP and prove `expected=matched+eliminated`, then run
  candidate PPA and product-top regressions before any promotion.

# 2026-11-23 22:28 SGT — Round 7 consolidated CDC/RDC report, OPEN

- Worktree/branch: `/home/ray/workspace/dsm_ip_cdc_rdc`,
  `work/thermo5-linux-cdc-rdc`; Round 6 evidence HEAD is `0c87190`, product
  source baseline is `2901ccd`. The worktree was clean at task start.
- P0: the final free-`epoch_n` VC Formal run reports one reset setup violation;
  all 7 assertions prove, all 4 covers hit (including abort/restart and
  payload-after-abort), and the six vacuity-checked assertions are non-vacuous.
  `epoch_n` remains unconstrained. Setup is still FAIL, so P0 remains OPEN.
- P1: added a compile-time product reset-under-stall UVM test, independent
  56-word Golden scoreboard checks, source/PA stall stability checks, and a
  VCS runner for EF1/MASH. Both compile attempts are NOT RUN because VCS rejects
  the current WSL kernel before compilation. No Round 7 simulation result is
  claimed.
- P2: Tcl now fail-closes on unmatched/empty XPM Gray pointer groups and emits
  all expected routed timing/skew/CDC/exception reports plus an endpoint TSV.
  Static XDC/Tcl review and Tcl completeness check pass; routed P2 is NOT RUN
  because the Vivado Linux launcher lacks `prodversion`.
- P3: all 9,542 native RDC paths, 16 CDC IDs, and seven root-cause families
  remain OPEN. Their counts, representative native flops, reset domains,
  qualifiers, evidence gaps, and hash ledgers are consolidated in the report.
  Separate Round 7 JSON/CSV report artifacts were removed after consolidation;
  Round 6 exact path inventory and Round 7 raw run logs remain available.
- Report: `docs/verification/thermo5-linux-cdc-rdc-round7.md`.
- Next: resolve the VC Formal reset setup finding without fixing `epoch_n`, run
  P1 on supported VCS, run P2 on complete Vivado, and close each native ID only
  with family-specific safety proof or a counterexample-driven ECO.

# 2026-11-23 20:29 SGT — Round 6 CDC/RDC closure checkpoint, OPEN

- Branch/source HEAD: `work/thermo5-linux-cdc-rdc` / `2901ccd493f259fe2627f985703074d81b5d9ab4`. No product RTL or constraint change was made; only the 466-bit XPM reset/epoch test and evidence files were added.
- Fresh no-waiver SpyGlass: EF1/MASH CDC 8/8 errors; RDC 4,417/5,125 `Ar_resetcross01` errors across 93/94 source-line groups. All 16 CDC IDs match Round 5; 9,542 complete RDC paths are retained in the Round 6 compressed inventory. All findings remain OPEN.
- VCS: EF1 and MASH 56-word XPM product bit-true tests PASS, seed 610216, zero UVM warnings/errors/fatals. The width-466/depth-16 XPM wrapper reset/phase test passes 16/16 trials with source VALID/payload and FIFO VALID/data stall-hold checkers; it fills the FIFO and verifies a blocked seventeenth write. The first draft's results were invalidated after review found that source VALID could be withdrawn while stalled; corrected results replace them. This is targeted evidence, not full product reset signoff.
- VC Formal: local DPD valid-provenance/reset-clear properties returned 2 proofs and 3 covers, but reset setup reports one violation for `epoch_valid`/`dut.valid_pipe`; whole-product reset proof remains OPEN. No assertion was weakened.
- Physical: XPM Gray max-delay/bus-skew constraint code inspected; no fresh routed endpoint/skew audit. DE Freeze remains NOT READY. Original logs/reports are preserved under ignored `runs/linux_cdc_rdc_round6/` and hashed in the evidence manifest.
- Next: resolve formal runtime-reset setup semantics without vacuity, prove full-chain payload/config/epoch validity through PA on reset/abort/drain/restart, then audit exact routed Gray-bus endpoints. Keep all 187 RDC source-line groups and 16 CDC findings OPEN until evidence closes them; do not merge `thermo5`.

# 2026-11-23 19:15 SGT — Round 5 XPM port model and reset probes, OPEN

- Product baseline `b9cc9ac`; candidate port SGDC was read in all four EF1/MASH CDC/RDC runs, but requires parent-domain approval. Counts remain 8/8 CDC errors and 4,417/5,125 RDC errors, zero waivers; all original findings OPEN.
- VCS configuration common-reset abort/restart passed with compile-time `ENABLE_RUNTIME_DSM=0`. New 466-bit XPM FIFO prefill/reset directed probe passed four epochs and 32 checked words; it is not a whole-product or arbitrary-clock proof.
- Next: close Gray/FWFT and reset crossings with precise formal/structural and physical evidence; prove full payload/epoch integrity and resolve existing formal setup warnings. No DE freeze. See `docs/verification/thermo5-linux-cdc-rdc-round5-20261123.md`; preserve `runs/linux_cdc_rdc_round5/`.

# 2026-11-23 19:10 SGT — Round 4 port model and CDC/RDC audit, OPEN

- Baseline `b2c364f`; no product RTL or default SGDC change. Port-domain candidate is opt-in and NOT tool validated. Current SpyGlass and VCS runs failed to obtain licenses; raw logs are preserved under `runs/linux_cdc_rdc_round4/`.
- Runtime idle source review: compile-time product disables the only runtime-architecture consumer; DPD config commit has a distinct path. FWFT count is registered pointer difference and must be proved at actual prefill usage; do not assume universal conservative count.
- EF1/MASH original errors remain OPEN. All destinations in original RDC records are unreset, with 32 source Set records in each; no exception or waiver was made. Detailed checkpoint and commands: `docs/verification/thermo5-linux-cdc-rdc-round4-20261123.md`.
- Next: restore licenses, validate candidate SGDC and all setup warnings, run EF1/MASH CDC/RDC and targeted reset/config tests, then resolve formal and physical timing obligations. No DE Freeze.

# 2026-11-23 15:36 SGT — Round 3 Generic AFIFO evaluation, OPEN

- Baseline `2fc960a`, product RTL unchanged. `run_compiletime_spyglass.tcl` permits explicit Generic FIFO selection for analysis; XPM remains default. Report: `docs/verification/thermo5-linux-cdc-rdc-round3-afifo-20261123.md`.
- VCS Generic FIFO full/reset and skew-release tests PASS; Generic EF1/MASH 56-word XPM-disabled bit-true UVM directed tests PASS. These do not establish cycle equivalence or physical resource mapping.
- SpyGlass Generic EF1/MASH CDC: 1/1 errors; RDC: 4,379/5,087 errors; no waivers. Generic formal: 4 proven, 4 inconclusive assertions; 1 covered, 1 inconclusive cover; reset setup check disabled in existing harness. XPM original findings unchanged and OPEN.
- Next: verify XPM Gray and reset paths, close Generic formal, conduct product reset-under-traffic checks, and review Generic synchronizer attributes and end-to-end physical Gray constraints before any replacement. Preserve `runs/linux_cdc_rdc_round3/`; DE Freeze OPEN.

# 2026-11-23 14:40 SGT — CDC/RDC path inventory and scoped reset proof, OPEN

- Baseline `2bbe3b94ce1a0c6f33176d0da45c56916c95ce06`, independent branch `work/thermo5-linux-cdc-rdc`; no RTL or constraint changes. Remote long-lived branches remain untouched.
- Reran EF1/MASH CDC and structural RDC after license restoration: respectively 8/8 CDC errors and 4,417/5,125 RDC errors; zero waivers. Exact path inventories retain every message. See `docs/verification/thermo5-linux-cdc-rdc-review-20261123.md`.
- Current XPM EF1 and MASH 56-word UVM directed bit-true tests passed; standalone reset contract passed. DPD lane valid-provenance assertions proved and three activities covered, but reset setup reports one issue, so formal remains OPEN. Whole-system reset/abort/epoch, full regressions and DE freeze remain OPEN.
- Next: analyze each CDC path and RDC cone using true product clocks/reset and physical constraints; resolve formal reset setup and prove old data cannot become valid across the full chain. Preserve `runs/linux_cdc_rdc_round2` logs and reports.

# 2026-11-23 11:20 SGT — Linux EF1/MASH CDC/RDC bring-up, OPEN

- Independent worktree `work/thermo5-linux-cdc-rdc`, based on `1391a30f04c76117864ab82fb8fb5b23d60c0868`; original worktree left untouched. The current product RTL is unchanged.
- SpyGlass XPM read now recognizes SV2009 and synthesis translate pragmas. Both product CDC runs completed with 8 errors each; EF1 RDC has 4,417 and MASH RDC 5,125 errors, all `Ar_resetcross01`; no waivers. All require disposition. Raw per-source grouping and reproducible commands: `docs/verification/thermo5-linux-cdc-rdc-bringup-20261123.md`.
- Standalone reset release simulation passed. The common-reset AXI-Lite formal harness has 2 non-vacuous proven assertions and 2 covered properties; it constrains external `rst_n` and disables reset setup checking, so whole-system reset proof remains OPEN.
- Next: review XPM Gray and reset crossing constraints, group and check RDC state/data paths, then complete product-level reset proofs and three-configuration UVM. Preserve local raw evidence before cleanup. No DE or Linux DV signoff.

# 2026-11-22 — EF1/MASH physical exploration and closure status

- Current result supersedes the earlier “MASH implementation in progress” note below. Branch/HEAD remain `work/thermo5-compiletime-timing` / `16e0605dede359b83ee371319eba4e88d5d9bca0`; no RTL was changed in this timing exploration.
- Current compile-time OOC routes: EF1 WNS/WHS `+0.025/+0.026 ns`; MASH 1-1 `+0.108/+0.015 ns`; TNS/THS are zero for both. The earlier severe violation was the pre-pipeline centered-cubic path; current worst paths are DPD DSP48E2 cascade plus four CARRY8 stages.
- EF1 physical-only AggressiveExplore, route Explore, and full placement Explore, plus MASH route Explore, completed from preserved checkpoints. None improved the default route. The full comparison is in `docs/verification/thermo5_compiletime_timing_cdc_closure_20261122.md`; all DCPs/reports remain under `runs/de_timing_20261122/`.
- Vivado OOC CDC classifies current crossings Safe with scoped mailbox/Gray bus bounds and targeted synchronizer exceptions; warnings remain visible. Exact-source SpyGlass RDC is `BLOCKED_LICENSE`; no RDC waiver or product-wide CDC/RDC signoff is claimed. Parent `HD.CLK_SRC`/pin budgets, +0.15 ns reserve, full-top formal/UVM, sustained GTY, and RF are OPEN/NOT_RUN. Do not promote this to DE Freeze.

# 2026-11-22 14:41 SGT — EF1 routed result; MASH implementation in progress

- Branch/HEAD: `work/thermo5-compiletime-timing` /
  `16e0605dede359b83ee371319eba4e88d5d9bca0`. The pre-existing dirty RTL,
  testbench and flow edits are preserved; this round has not changed RTL. A
  new physical-only EF1 strategy Tcl and unique wrapper were added for a later
  run from the preserved pre-phys-opt placement.
- Current EF1 compile-time OOC route `runs/de_timing_20261122/ef1_common_epoch03/`
  completed on Vivado 2026.1 build 6511674 / `xcvu9p-flga2104-2L-e`:
  WNS/TNS `+0.025/0 ns`, WHS/THS `+0.026/0 ns`, no failing or unconstrained
  endpoints. Worst path is core-clock DPD DSP48E2 cascade plus four CARRY8
  stages from `r4_full_s2[0]` to `p_49_out__0/B[17]`; data delay 4.231 ns
  (2.625 ns cell, 1.606 ns route), skew −0.017 ns. This is a small positive
  OOC margin, below the requested +0.15 ns reserve, and is not board signoff.
- Routed EF1 resources: 50,182 LUT, 53,469 FF, 496 DSP48E2, 6.5 BRAM tiles,
  4,777 CARRY8. Vectorless power is 4.986 W at Medium confidence without
  SAIF. `report_cdc`: 125 Safe, 0 Unsafe, 0 Unknown; no reset Critical.
  Bundled mailbox and Gray-pointer data remain max-delay/bus-skew constrained;
  only validated synchronizer first-stage/async CLR pins are cut. Four bus-skew
  groups meet their bounds; worst actual skew is 1.135 ns against 4.571 ns.
- New MASH-only run `runs/de_timing_20261122/mash_common_epoch03/` is using
  the same Tcl/XDC/device/clock/boundary model. Synthesis passed (0 errors,
  0 critical warnings); synth WNS/TNS `+1.140/0 ns`, WHS/THS `+0.039/0 ns`,
  0 unconstrained endpoints. Synth resources: 38,568 LUT, 49,308 FF, 496 DSP,
  6.5 BRAM tiles, 3,391 CARRY8. Its CDC summary is 131 Safe, 0 Unsafe, 0
  Unknown. Place is running; no MASH routed result exists yet.
- The historical centered-cubic fix remains valid: old unpipelined path was
  7.294 ns / −2.744 ns; the present worst path is a different DPD DSP/carry
  path. The older pipeline result (+0.249 to +0.307 ns) came from a different
  product-top elaboration/placement and is not equivalent current signoff.
  Current DPD path has 2.625 ns logic vs 1.606 ns route; physical placement
  strategy is the immediate optimization target, before any DPD RTL retiming.
- SpyGlass is present in Rocky-8.10 at the documented path but has not yet
  been re-run on the current source. Prior current-product attempt was blocked
  by license checkout. No waiver is added. Recheck exact-source CDC/RDC after
  Vivado releases memory; the old 17,895-row Runtime/Generic-FIFO report is not
  disposition evidence for this common-reset compile-time XPM design.
- Next: finish MASH route, run the EF1 `AggressiveExplore` physical-only trial
  from `ef1_common_epoch03/placed.dcp`, then run exact-source SpyGlass with no
  waiver and record tool/license status. Keep parent clock-source/pin budgets,
  board timing and SpyGlass RDC closure OPEN.

# 2026-11-22 10:35 SGT — Resume EF1 route; CDC and constraint audit

- Branch/HEAD: `work/thermo5-compiletime-timing` /
  `16e0605dede359b83ee371319eba4e88d5d9bca0`. Existing successful/failed
  DCPs, VCDs, reports, and logs are preserved. The original route05 completed
  synthesis and placement (`synthesized.dcp`, `placed.dcp`) but its process
  ended as `route_design` began; no route05 Routed DCP exists. A separate
  route-resume run is now routing from that saved placement, in a new output
  directory.
- Route05's corrected timing-driven synthesis has zero unconstrained internal
  endpoints, no missing I/O delays, synth WNS/TNS `+1.140/0 ns`, WHS/THS
  `+0.039/0 ns`; placement estimated WNS `+0.040 ns`. These are not routed
  results. The three top-level clocks still have no `HD.CLK_SRC`, and vector
  I/O ports have no `HD.PARTPIN_LOCS`; this is an OOC/parent-boundary limit.
- The fresh synthesized CDC table shows AXI-Lite→Core bundled mailbox at 101
  bounded endpoints, AXIS→Core at 14 bounded FIFO/pointer endpoints, and
  Core→AXIS with 12 endpoints, 10 safe and 2 unsafe. The two unsafe entries
  are `core_aresetn` into the XPM FIFO remote-reset synchronizer's
  `rd_reset_in_wr_reg[0]/CLR` and `rd_reset_sync_reg[0]/D`; they are a reset
  contract/model issue, not the centered-cubic Core datapath. The parent must
  assert resets in one epoch and synchronize release in each domain. Exact STA
  exceptions do not remove CDC findings. AXI-Lite synchronizer first-stage
  exceptions are present and scoped; mailbox data is constrained by
  max-delay and bus-skew, not cut.
- The historic 17,895-row SpyGlass RDC run is from the abort/runtime candidate
  with a generic FIFO and independent reset domains. Its dominant
  `Qualifier not found` messages target unqualified generic FIFO memory write
  enables and mixed reset epochs; it is not evidence for the current static
  XPM compile-time top. `sg_shell` is unavailable in this environment, so a
  fresh product-top RDC run is NOT_RUN; no bulk waiver is applied.
- New `research/vcu118_arch/resume_route_from_placed.tcl` resumes only a
  preserved placement into a new directory and checks the three clock
  periods. No product RTL or Golden was changed. Next: collect EF1 routed
  timing/CDC reports, then run MASH with the same fresh synthesis and
  constraints. Keep parent-level reset/clock/pin and SpyGlass signoff OPEN.

# 2026-11-22 10:46 SGT — Common reset contract and targeted regression

- RTL reset interface is now one `common_aresetn` on
  `tid32_thermo5_compiletime_tx`. Its asynchronous assertion resets all three
  domains; `dsm_reset_sync` synchronizes deassertion separately to AXI-Lite,
  AXI-Stream, and Core. Independent reset inputs are removed from this product
  top; all in-flight configuration/streaming transactions are aborted on the
  common reset. The existing Runtime Top is unchanged.
- EF1 and MASH compile-time XPM-backed 56-word PA Golden regressions pass at
  seed 610216 with the new reset top. Logs are in
  `runs/de_timing_20261122/compiletime_arch{0,2}_common_reset/`.
- PPA Tcl now applies the provisional reset input budget against each of the
  three destination clocks. New no-waiver SpyGlass scripts and one common-reset
  SGDC were added for exact-source compile-time CDC/RDC. SpyGlass V-2023.12-SP1
  exists in Rocky WSL, but its checker license could not be checked out because
  the configured license service was unavailable; the attempted run is
  preserved and current SpyGlass CDC/RDC is BLOCKED_LICENSE, not PASS.
- The route-resume run is from the pre-reset-interface checkpoint and is only
  a comparison baseline. Its global route currently reports intermediate
  WNS/WHS `+0.050/+0.026 ns`, TNS/THS `0`; final reports are still running.
  This result must not be attributed to the new common-reset RTL. Fresh EF1 and
  MASH route runs with the updated product top remain required.
- No branch merge or push. Next: finish preserved baseline route, validate
  updated top with required XSim smoke, then run fresh EF1/MASH synthesis and
  routed timing. RDC remains open pending a working licensed SpyGlass run.

# 2026-11-21 23:35 SGT — Compile-time EF1 route and CDC timing audit

- Active branch/HEAD: `work/thermo5-compiletime-timing` /
  `16e0605dede359b83ee371319eba4e88d5d9bca0`. The worktree was clean at
  entry; the timing Tcl and this frontier are the only tracked changes. No
  RTL, Golden, existing DCP, VCD, or prior log was
  overwritten. Centered-cubic two-stage pipeline ECO is present from
  `aad03a2` and its differential/II=1/reset/STOP regressions passed earlier.
- Fresh EF1 compile-time synthesis DCP is preserved at
  `runs/de_timing_20261121/eco_route01_arch0/synthesized.dcp`. This first
  constraint attempt exposed two real reset-CDC endpoints: Core reset to the
  AXIS-domain XPM reset-level synchronizer D and recovery to its asynchronous
  reset synchronizer CLR. It also showed the provisional zero-min input delay
  created 949 hold endpoints; that boundary model was corrected to 0.2 ns
  min/max. The first place/route attempt was stopped before placement and its
  console log and synthesis reports remain preserved.
- PPA Tcl now applies reset-stage exceptions only after validating
  `ASYNC_REG`, and only at the XPM reset synchronizer CLR pins and remote-reset
  stage-zero D pin. Single-bit mailbox/status synchronizers, bundled-data
  mailbox max-delay/skew, and Gray-pointer bounds remain separately scoped.
  Detailed CDC reports are enabled for the current run.
- Route-only retry `runs/de_timing_20261121/eco_route02_arch0/` completed on
  Vivado 2026.1. With the corrected 0.2 ns min/max boundary model, routed
  WNS/TNS is `+0.010/0 ns`, WHS/THS `+0.027/0 ns`, with zero failing and
  unconstrained endpoints. The worst core path is DPD DSP cascade register
  `r4_full_s2[0]` to `p_49_out__0` DSP input: 4.243 ns data delay (2.673 ns
  cell, 1.570 ns route), 10 logic levels, −0.017 ns clock skew. Utilization is
  50,053 LUT / 53,495 FF / 496 DSP / 6.5 BRAM tiles / 4,777 CARRY8. This is
  compile-time EF1 OOC evidence, not parent/board signoff: `HD.CLK_SRC` and
  vector-port `HD.PARTPIN_LOCS` are missing, and the vectorless power estimate
  has Medium confidence.
- `check_timing` reports zero unconstrained endpoints and zero missing
  input/output delays. However, routed CDC details still show 2 CDC-11 Critical
  FIFO reset crossings, 99 CDC-15 bundled mailbox warnings, 3 CDC-6 Gray-pointer
  warnings, and 1 CDC-26 LUTRAM collision warning. The first two CDC-11 paths
  are the XPM remote-reset CLR and reset-level sampler D. Exact STA exceptions
  do not close the structural CDC findings. SpyGlass is unavailable; RDC remains
  OPEN and no new SpyGlass result or waiver is claimed.
- Route02 global WNS was only 10 ps. The old `−2.712 ns` result and this result
  are not equivalent builds: the old result used the unpipelined centered
  Interp2→FIFO path; the present RTL contains the proven two-stage cubic ECO,
  and its new critical path is DPD DSP cascade. Route02 also read timing XDC
  after synthesis, so a timing-driven resynthesis is now running as route03.
- Route03 `runs/de_timing_20261121/eco_route03_arch0/` is preserved as an
  invalid constraint attempt. Vivado emitted two `Designutils 20-1307` Critical
  Warnings because `foreach` was placed in XDC; the run was stopped after
  synthesis and before implementation. Its reports are excluded from timing
  comparison. The XDC is now native clock definitions only; the provisional
  0.2 ns input/output budgets are applied with Tcl after synthesis or DCP load.
- Route04 is preserved as a launch failure: the wrapper's `vivado` command was
  not found in its child environment. It produced no design run. A launcher
  probe confirmed that invoking the full `vivado.bat` path works. Route05 is
  the next fresh full synthesis/route attempt; route03/04 output and logs remain
  untouched. RDC, parent-level clocks/reset, MASH timing, and board timing
  remain OPEN.
- The detailed Vivado CDC report still has two CDC-11 Critical reset findings
  at the XPM FIFO remote-reset synchronizer CLR and reset-level sampler D.
  Precise STA exceptions remove only those asynchronous reset endpoints; they
  do not close the structural CDC findings. At this OOC boundary, the resets
  are separate ports; the board parent derives them from shared assertion.
  Parent-level reset/clock integration still needs CDC/STA review. SpyGlass is
  not installed; RDC is OPEN and no new SpyGlass result or waiver is claimed.
- `docs/UPDATE_LOG.md` records this route result and route03 status. EF1 has a
  narrow provisional OOC timing PASS; product CDC/RDC and board-level signoff
  remain OPEN, and MASH routed closure is not complete.

# 2026-11-21 20:37 SGT — Compile-time timing closure checkpoint; reset exception gate not met

- Active branch is `work/thermo5-compiletime-timing`. Functional evidence below
  was generated from source HEAD `d89f56e0b48c2d74b67d5a8380ee1dd777b81750`;
  the tracked worktree was clean for those runs. The original architecture-research branch remains at
  `01a0b1b505e460cc4fea5aaf30f04df8f04693e7`. No product RTL or Golden was
  changed in this checkpoint.
- Fixed the Windows PowerShell XSim runner's batch-process exit-code capture.
  Centered-cubic differential XSim passes against frozen commit
  `dfa34dbd4848499448f2ddb146ead9f324db8490` (19 inputs, 16 outputs, reset and
  STOP flush checks). Sustained XSim passes at 1025 input / 1024 output words,
  zero bubbles. Compile-time EF1/EF2/MASH each pass 56-word XPM-backed Golden;
  Runtime Top passes 448 words across 8 streams, 6/6 mode transitions, 715
  stalls, 185 partial stalls and one reset. Python reference-model tests pass
  66/66. All new logs and manifests are unique under
  `runs/de_timing_20261121/` or `runs/centered_cubic_*_xsim_*`.
- Read-only reset-leaf enumeration on the preserved EF1 synthesized DCP found
  non-synchronizer loads on every reset port: AXI-Lite reset 585 leaves / 575
  non-ASYNC_REG; AXIS reset 92 leaves / 82 non-ASYNC_REG; Core reset 45,228
  leaves / 45,205 non-ASYNC_REG. Therefore the plan's reset-port false-path
  safety gate is not met. No reset exception was added and no new route was
  launched. This enumeration is not itself a reset-protocol failure proof.
- Latest available compile-time OOC routed evidence remains a real setup FAIL:
  EF1 WNS/TNS `−2.712/−6264.759 ns`, WHS/THS `+0.027/0 ns`; MASH WNS/TNS
  `−2.818/−4411.104 ns`, WHS/THS `+0.029/0 ns`. EF1's worst synchronous
  `core_clk` path is Interp2 `q_count_reg[0]` to the Interp2-to-TID FIFO data
  register: 7.263 ns data delay (4.652 logic / 2.611 route), 24 logic levels,
  skew `−0.010 ns`. This existing DCP/report was not rerun in this checkpoint;
  source manifest is absent, so it is historical OOC evidence only.
- Open: audit/split reset uses before approving any reset exception; optimize
  the actual Interp2 arithmetic/saturation/FIFO path with a bit-true and latency
  contract; rerun formal/CDC/RDC and fresh EF1/MASH routed PPA afterward. Do
  not claim timing closure or DE Freeze.
- Detailed run commands, SHA-256 values, reports and limitations are in
  `docs/verification/compiletime_architecture_20261121/timing_closure_checkpoint_20261121.md`.

# 2026-11-21 17:28 SGT — Compile-time DSM architecture finalization complete; DE closure remains open

- New Product Top static configurations 0/1/2 pass the XPM-backed 56-word
  independent PA Golden regression and synthesis hierarchy checks: only the
  selected DSM remains; runtime backend and unselected DSMs are pruned; zero
  blackboxes/latches. Runtime Top was not changed and its baseline test remains
  passing.
- EF1 and MASH new-top `route_design` runs completed, but both fail setup at
  the shared centered-cubic Interp2-to-FIFO path. EF1 WNS/TNS is
  `−2.712/−6264.759 ns`, WHS/THS `+0.027/0 ns`; MASH is
  `−2.818/−4411.104 ns`, WHS/THS `+0.029/0 ns`. Both have 0 unconstrained
  internal endpoints, 3 reset inputs without input delay, and medium-confidence
  vectorless power estimates. Routed DCPs and reports are preserved and hashed.
- Clock interaction explicitly classifies AXIS-to-Core as `No Common Clock` /
  `Partial False Path (unsafe)`. This is an open CDC/constraint issue; the
  inter-clock setup number is not a CDC signoff result. No broad clock-group
  false path was added. These are OOC part runs, not board timing signoff.
- EF2 synthesis confirms a real 32-lane intra-Core feedback failure
  (`−93.246 ns`, 419 logic levels/194 CARRY8); route remains NOT_RUN.
- The required AXI-Lite Tcl port check was corrected. The PowerShell wrapper
  returned empty logs and left background Vivado processes; two unique wrapper
  attempts produced retained synthesis DCPs and were stopped. A foreground
  `cmd.exe` full route completed on the required ZU15EG part. Final status is
  `FAIL_SETUP`, WNS/TNS `−0.283/−0.542 ns`, 2 setup endpoints, WHS/THS
  `+0.015/0 ns`. The worst path is Core `draining_status_c_reg` to AXI-Lite
  `draining_sync1_reg/D`; the clock interaction says `No Common Clock` /
  `Partial False Path (unsafe)`. It is an unclosed CDC/constraint crossing,
  not a new intra-Core timing result. 528 input and 310 output ports lack OOC
  delay budgets; no board signoff is implied.
- Final reports and the source/run SHA-256 manifest are complete. CSV shape,
  Python syntax, and Git whitespace checks pass. The manifest hashes 449
  source/report/evidence files; generated run products remain local and will
  not be committed. Open handoff: EF1/MASH setup closure, AXIS/Core CDC disposition,
  parent clock/pin/I/O constraints, Formal, full UVM, GTY and RF. Do not mark
  DE Freeze or Full-Top signoff PASS.

# 2026-11-21 12:57 SGT — Compile-time top verified; fresh OOC implementation in progress

- The compile-time EF1/EF2/MASH XSim Golden runs pass at 56 PA words each.
  The preserved Runtime Top also passes its XPM-backed architecture-switch
  regression: 8 streams, 448 words, 6/6 transitions, 728 stall cycles, 187
  partial stalls, one reset, and zero UVM errors/fatals. The required VCS
  regression remains BLOCKED because VCS is unavailable.
- EF1, EF2, and MASH new-top synthesis reports pass the one-branch-only,
  unselected-DSM-pruned, zero-blackbox, and zero-latch structural checks. EF1
  and MASH synth timing currently show a shared centered-cubic Interp1 path at
  WNS `−1.823 ns`; EF2's real intra-Core feedback path is WNS `−93.246 ns`,
  TNS `−43,219.352 ns`, 419 levels/194 CARRY8. EF2 remains research-only.
- The first EF1 opt/place attempt stopped at `opt_design` with Vivado
  `[Synth 20-411]`; no placed/routed DCP was produced. A fresh route from its
  saved synthesized DCP is in progress using targeted clock-pin-to-D mailbox
  and Gray-pointer bounds. The initial MASH VCU118-part route is in placement.
- The Q-pin constraint experiment emitted repeated `Constraints 18-515` path
  segmentation warnings and was stopped; its logs and partial reports remain
  preserved and are excluded from comparison. The PPA Tcl was restored to
  clock-pin startpoints. All output paths are unique; no prior DCP/VCD/log was
  overwritten.
- New deliverables are being assembled under
  `docs/verification/compiletime_architecture_20261121/`. PPA is still
  constrained OOC: three reset inputs lack I/O delays and parent `HD.CLK_SRC`,
  board pin constraints and product CDC/RDC signoff are absent. Do not mark
  this as Full-Top/board signoff. Next: finish corrected EF1/MASH route, record
  DCP/report hashes, run the required AXI-Lite OOC smoke, refresh docs, then
  commit only source/scripts/docs on this research branch.

# 2026-11-21 12:19 SGT — First new-top synthesis exposed PPA Tcl report command issue

- EF1 compile-time top synthesis completed successfully on Vivado 2026.1 with
  no critical warnings. The synthesized hierarchy check found `g_ef1`, found no
  `g_ef2`/`g_mash11` or runtime backend, zero blackboxes and zero latch cells.
- The first report script stopped after synthesis because `report_hierarchy`
  is not a Vivado command. Its failed log is preserved in
  `runs/de_compiletime_20261121_01/ppa/arch0_route_console.log`; the flow now
  uses hierarchical `report_utilization` for that evidence. EF1 route is being
  rerun in a fresh output directory. An arch1 synthesis using the original
  script is also running and will be repeated with the corrected script if it
  reaches the same reporting failure.

# 2026-11-21 12:13 SGT — Compile-time single-DSM product top in progress

- Preserved Runtime Top and existing evidence. Added a new
  `tid32_thermo5_compiletime_tx` wrapper with `DSM_ARCH=0/1/2` and a generate
  backend that elaborates one DSM only. The external-DSM frontend branch no
  longer elaborates its unused legacy TID core; DPD and RUN/STOP AXI-Lite
  functions remain enabled, while DSM mode writes return DECERR.
- Independent XPM-backed 56-word PA Golden/XSim runs passed for all three
  static architectures. The EF1 standalone legacy frontend directed XSim smoke
  also passed with unique vectors and output paths. Vivado 2026.1 OOC route for
  the new EF1 top has started on `xcvu9p-flga2104-2L-e`; final routed timing,
  resource and hierarchy checks are pending. New MASH route and EF2 synthesis
  are pending.
- Original failed XSim launcher attempts are retained under
  `runs/de_compiletime_20261121_01/`; they exposed macro, option and path
  argument parsing issues and were not counted as functional failures.
- Required VCS regression is not available from the current WSL invocation;
  local `vcs` is absent. XSim and the Python scalar Golden are available.
  CDC/RDC, combined Formal, board-level constraints and UVM coverage remain
  handoff items, not closed by the compile-time refactor.
- Current SHA remains `aa78ce7a821760acd74bba2a96c68ff147f90909` before
  committing these changes. No existing DCP/VCD/log was overwritten and the
  Runtime Top is unchanged. Next: finish the EF1 route, synthesize EF2, route
  MASH, capture reports/manifests, run available directed checks, then commit
  only the source/scripts/reports on this research branch.

# 2026-11-20 23:37 SGT — EF1 and MASH A v11 OOC routes complete; DE Freeze blocked

- v9 EF1 route's raw timing failure was traced to a naming mismatch: the
  generated AMD XPM reset synchronizer stage is
  `syncstages_ff_reg[0]/D`, while v9's exception pattern targeted the wrapper
  name. The separate read-only post-route audit verified the actual
  `ASYNC_REG` cells and passed scoped STA, but it did not reroute.
- Added research Tcl v11 with a fail-closed match for exactly the two XPM
  FIFO reset `syncstages_ff_reg[0]/D` pins, each checked for `ASYNC_REG`.
  Fresh EF1-only OOC synthesis/place/route completed in
  `runs/de_final_closure_20261120/ef1_candidate4_ooc_v11/`: routed WNS/TNS
  `+0.171/0 ns`, WHS/THS `+0.027/0 ns`, 47,061 LUT, 49,829 FF, 496 DSP,
  6.5 BRAM tiles, 4,239 CARRY8, and 3.532 W vectorless estimate.
- Fresh selected MASH A OOC synthesis/place/route completed in
  `runs/de_final_closure_20261120/mash_a_candidate4_ooc_v11/`: routed WNS/TNS
  `+0.037/0 ns`, WHS/THS `+0.025/0 ns`, 35,883 LUT, 47,731 FF, 496 DSP,
  6.5 BRAM tiles, 2,981 CARRY8, and 3.426 W vectorless estimate. MASH B
  remains paused.
- Both reports have zero unconstrained internal endpoints, but each has three
  reset inputs without input delays, no parent `HD.CLK_SRC`/`HD.PARTPIN_LOCS`,
  and unsafe asynchronous clock-interaction rows. These are scoped OOC results,
  not product timing signoff. Router completion reported no unrouted nets or
  route overlaps.
- Existing v9 routes/audits, 16-frame PASS and all dirty work remain
  preserved. No product RTL/Golden change, commit, tag or merge. Full-top
  Formal, CDC/RDC disposition, parent XDC, integrated EF1+MASH route, and
  combined reset/backpressure/epoch stress remain open. DE Freeze remains
  BLOCKED.

# 2026-11-20 19:20 SGT — DE final closure follow-up

- Research worktree remains on `work/thermo5-vcu118-architecture-research`,
  HEAD `30ba6cb5ef53d0a9bed4889e1b0efdb881bdecef`; pre-existing dirty files
  are preserved. No product RTL or Golden changed. The fresh EF1 candidate4
  v9 OOC route completed at 18:49 SGT and produced routed DCP
  `49c85415d4e7d16a033fc51d9067ce5f7edf8c3b1c989aa7232297c946db9a3d`.
- Raw EF1 OOC route WNS/TNS is `−0.244/−0.244 ns` at the Core-to-AXIS XPM
  reset synchronizer stage-zero D pin; WHS/THS is `+0.009/0 ns`. A read-only
  exact stage-zero audit on the same routed DCP verified seven ASYNC_REG
  first-stage cells and reports WNS/TNS `+0.254/0 ns`, WHS/THS `+0.027/0 ns`,
  zero unconstrained internal endpoints, and no unsafe inter-clock STA row.
  This is a scoped OOC timing audit, not a reroute or Full-Top signoff.
- EF1 core worst setup path is the centered Interpolator-2 output to the
  Interpolator-2 FIFO data register: 4.298 ns data delay, 15 logic levels,
  −0.009 ns skew. Three async reset input ports still lack input delay,
  `HD.CLK_SRC` is unset, and the parent VCU118 XDC is absent.
- Refreshed `de_final_closure_20261120.md` and `de_ppa_matrix_20261120.csv`.
  CDC/RDC remains OPEN (3 Vivado Critical, 101 CDC-15, 17,895 RDC Errors/86
  signatures), Full-Top Formal and EF1+MASH Full-Top PPA remain NOT_RUN. DE RC
  remains BLOCKED. No DCP/VCD/log was overwritten; no commit/tag/merge.

# 2026-11-20 17:43 SGT — DE final closure refresh

- Branch/HEAD remain `work/thermo5-vcu118-architecture-research` /
  `30ba6cb5ef53d0a9bed4889e1b0efdb881bdecef`; pre-existing dirty work is
  preserved. No product RTL, Golden, DCP, VCD, or previous log was modified.
- Reproduced the original 16-frame XSim launch failure in a fresh directory:
  `xvlog` was absent from the child PATH and compile exited 1 before DUT
  simulation. Added a no-wave launcher that orders `Vivado/bin` before
  `unwrapped/win64.o`, records stage return codes, checks PASS markers, and
  refuses existing outputs.
- Fresh `runs/live_long_16frame_fix04/` completed Vivado script generation,
  Compile, Elaborate, XSim, and PASS-marker checks with return code 0. All
  84,224 PA words/lane across 16 frames are exact against the independent
  continuous Golden; dual-lane TX/RX bit-true at 14.000 Gb/s, zero skew, no
  underflow/overflow/protocol fault. First-frame fixed-offset metrics:
  EVM 2.551442%, SNDR 31.864285 dB, BER 15/37,376. See
  `de_final_closure_20261120.md` and the run manifest.
- RC remains BLOCKED. Mailbox Formal v7 is PASS scoped only (25/25 assertions,
  28/28 non-vacuity, 11/11 covers). The 3 reset-critical CDC paths, 101
  CDC-15 warnings, and 17,895 RDC errors/86 structural signatures are
  undisposed. MASH A +0.240 ns WNS/+0.032 ns WHS is scoped OOC only; legacy
  EF1 timing fails, current EF1 and EF1+MASH routes/full-top Formal are
  NOT_RUN. Parent VCU118 constraints and combined reset/backpressure/epoch
  stress remain open. No RC, tag, commit, or merge.

# 2026-11-19 12:18 SGT — MASH A routed audit PASS; 16-frame XSim BLOCKED

- Branch/HEAD remain `work/thermo5-vcu118-architecture-research` /
  `30ba6cb5ef53d0a9bed4889e1b0efdb881bdecef`; pre-existing dirty work is
  preserved. No product RTL was edited in this turn.
- MASH A candidate4 v9 routed DCP SHA-256:
  `0645758fc5a89ea58683acd3d45188bfa4209faeac2ef906584e2ddd5f291e29`.
  The raw report's only failing setup endpoint is the XPM async FIFO remote
  reset synchronizer stage-zero D pin. A read-only audit verified exactly two
  such cells have `ASYNC_REG=TRUE` and re-timed the routed netlist with only
  those two D pins excluded. Result: WNS `+0.240 ns`, TNS `0`, WHS `+0.032 ns`,
  THS `0`; the actual worst Core path is DPD DSP/CARRY at `+0.240 ns`.
- This is a scoped OOC MASH A routed timing PASS. It is not a fresh v10 route or
  product signoff: 3 reset-class Vivado CDC Critical findings and CDC-15
  mailbox warnings remain; reset inputs lack I/O delay, OOC `HD.CLK_SRC` is
  unset, and board timing/clock budgets are absent.
- The 16-frame Live GTY run has nine recorded launch/compile attempts; none
  reached DUT simulation. The generated `compile.bat` cannot resolve `xvlog`
  under the Vivado launcher environment. A custom loader attempt stalled
  without a log and was stopped. All attempts and artifacts are preserved;
  16-frame status is BLOCKED. The existing 4-frame digital PASS is bounded;
  physical RF remains NOT_MEASURED.
- Next: establish a supported XSim child-tool environment, then rerun the
  16-frame test. EF1, MASH B, EF1+MASH, full RDC dispositions, parent-level
  timing, and DE Freeze remain OPEN/BLOCKED.

# 2026-11-19 11:16 SGT — Candidate4 RDC completed; MASH A route active (history)

- Current research branch/HEAD remain `work/thermo5-vcu118-architecture-research` /
  `30ba6cb5ef53d0a9bed4889e1b0efdb881bdecef`; the worktree was already dirty.
  All prior evidence and uncommitted files are preserved.
- Exact-source SpyGlass candidate4 setup and CDC completed: 0 setup errors,
  0 CDC errors, 0 unsynchronized crossings, 0 waivers. The previous 3
  `Clock_sync06` outputs do not reproduce in this candidate4 scope.
- Candidate4 Generic FIFO RDC completed with 17,895 errors (`Qualifier not
  found`), 12 informational synchronized crossings, and 0 waivers. All
  17,907 messages reconcile into 86 normalized endpoint/reset signatures;
  every signature is `OPEN_REVIEW`. See
  `reset_cdc_rdc_root_cause.md` and
  `runs/de_resetfix_spyglass_candidate4_04/rdc_triage_02/`. The count is not
  comparable to the older 45,778/239 Runtime or 10,539 frontend-only run.
- Vivado MASH A candidate4 v9 PID 40944 is still active in Phase 5 Rip-up and
  Reroute. It has a placed DCP but no routed DCP/final STA; the intermediate
  WNS/TNS `−0.260/−0.260 ns` and WHS/THS `−0.018/−0.018 ns` still include the
  XPM reset stage-zero path and are not closure evidence. Preserve and finish
  this route, then perform the read-only exact-endpoint STA audit.
- A 16-frame continuous Live GTY test is prepared under
  `runs/live_long_16frame_02/`: its independent scalar MASH Golden has 84,224
  words/lane (5,390,336 serialized bits/lane), and source/Tcl/testbench hashes
  are saved. XSim is NOT_RUN pending the active Vivado route. The 4-frame PASS
  remains the only completed extended continuous test.
- Formal v7 remains scoped PASS (25 assertions, 28 non-vacuity goals, 11
  covers); this does not close combined product reset behavior. EF1/MASH B
  routes, combined Top, long randomized reset/backpressure, parent timing,
  product serializer integration and RF measurement remain open. DE Freeze
  remains **NO**.

# 2026-11-19 10:49 SGT — MASH A v9 post-placement WNS remains negative

- v9 MASH A completed Detail Placement and entered Post Placement Optimization
  Phase 4.1; Vivado PID 40944 remains active and responsive. The tool has
  inserted a BUFG for the Core abort/reset net (estimated 11,003 loads).
  Post-placement estimated WNS remains `−0.262 ns`; this is before the exact
  XPM reset stage-zero endpoint correction and is not final routed STA. No
  placed or routed DCP exists yet. Its
  synthesis-only result
  remains WNS/TNS `−0.361/−0.361 ns` at the XPM asynchronous reset stage-zero
  input, WHS `+0.039 ns`, Core intra-clock WNS `+1.140 ns`.
- The exact XPM reset-stage root cause, v10 constraint script, read-only
  corrected-STA audit, and fresh serial MASH B/EF1 run directories are
  documented below. No exceptions were applied to functional paths or whole
  clock groups.
- Current blockers remain: output-cone CDC disposition, exact-source RDC,
  combined EF1+MASH timing, reset-during-long-stream GTY, parent clock/I/O
  contracts. DE Freeze remains NO.
- The preserved first-frame-boundary continuous-stream failure is now traced
  to `thermo5_frame_prefill_tx` bank handover: it emits one cycle with the
  output mask cleared before reading the next READY bank. The later
  `thermo5_elastic_pa_tx` FIFO removes this bubble and the preserved 2-frame
  and 4-frame loopback runs pass. This buffer remains a research-side external
  integration; randomized stalls/reset and product-top integration remain open.

# 2026-11-19 09:40 SGT — MASH A v9 placement and XPM reset stage audit

- v9 MASH A synthesis and `opt_design` completed; placement is active. The
  synthesized DCP and intermediate timing/CDC/exception reports are saved.
  Setup WNS/TNS is `−0.361/−0.361 ns` at one endpoint; hold WNS is `+0.039 ns`;
  Core intra-clock setup is `+1.140 ns`.
- The single setup path is Core→AXIS into XPM FIFO
  `rrst_wr_inst/syncstages_ff_reg[0]/D`, where a remote FIFO reset request
  enters stage zero of an AMD `xpm_cdc_sync_rst` chain. Vivado XPM source marks
  the chain ASYNC_REG and clocks later stages in the destination domain. v9
  missed the internal generated name; v10 narrowly selects the two such D
  pins and checks ASYNC_REG. v10 is prepared but not run.
- Wait for v9 route and reports before starting another implementation. The
  three unsafe output-cone CDC endpoints, current-source SpyGlass/RDC, combined
  EF1+MASH route, parent clocks and board output remain open. A read-only
  post-route audit is prepared to apply only the two XPM reset stage-zero D
  exceptions in-memory and collect routed reports without rewriting the DCP.

# 2026-11-19 09:17 SGT — Tcl Boolean guard diagnosis and v9 rerun

- Candidate4/Tcl v8 MASH A stopped after synthesis but before saving a DCP.
  Vivado 2026.1 returns the valid `ASYNC_REG` Boolean as `1`; v8 compared it
  only with `TRUE`. A read-only query of the preserved EF1 synthesized DCP
  reports all ten reset synchronizer cells as `ASYNC_REG=<1>`. This is an
  exception-script parser error, not missing RTL attributes or a timing result.
- v9 now accepts `TRUE`/`1` only and retains fail-closed checks. It does not
  broaden the CLR/first-stage D exceptions or cut clocks. Fresh MASH A v9 route
  is running under `runs/de_resetfix_ppa_08/candidate4/mash_a/`; B and EF1 are
  queued.
- v9 MASH A synthesized and passed the guard: 18 local reset CLR pins, 2 XPM
  reset-sync first-stage D pins, held-mailbox bundles of 99 and 2 bits, and
  four bounded XPM Gray-pointer synchronizer instances. The synthesized CDC
  summary still has three unsafe critical output-cone endpoints (1 Core→AXI-Lite,
  2 Core→AXIS); the routed detailed CDC audit and reset/PA contract are open.
  No routed DCP or timing summary exists yet.
- Candidate A/B have prior arithmetic bit-true PASS (W=4 65,536 cases; W=16
  100,000), sustained-stream PASS (1,025 inputs / 1,024 outputs), and stream
  equivalence PASS under 887 stalls, 668 bubbles and one reset (3,575 outputs).
  This is not a substitute for PPA or product reset/CDC signoff.
- Dated status matrix is `docs/verification/vcu118_de_closure_20261118/de_signoff_matrix_20261119.csv`; the detailed old-route path/resource report is `timing_root_cause_20261118.md`.
- Formal v7 remains scoped PASS (25/25, 28/28 non-vacuous, 11/11 covers).
  Old Tcl v3 routes all remain timing FAIL. Current-source SpyGlass CDC/RDC,
  combined EF1+MASH top, randomized reset/backpressure Live GTY stress,
  parent timing, RF measurement and DE Freeze remain OPEN.

# 2026-11-19 09:07 SGT — DE closure sprint refresh

- Independent-reset Runtime mailbox Formal v7 completed **25/25 assertions,
  28/28 non-vacuity goals, 11/11 covers**. The v6 non-convergence was a
  checker sampling error: it sampled AXI-source `arch_req_q` on Core clock.
  V7 uses synchronized `arch_req_c2` and proves request provenance from a
  successful AXI-Lite write. No new assumptions or weakened assertions.
- Tcl v3 OOC EF1, MASH A and MASH B routes have completed and all fail overall
  setup: WNS/TNS = −0.435/−31.817 ns, −0.377/−30.773 ns, and
  −0.435/−28.402 ns respectively. EF1 Core path is −0.187 ns; MASH A Core
  path is −0.029 ns; MASH B Core paths pass but AXI mailbox and Core→AXIS
  paths remain failing. Full path data and DCP identities are in the timing
  root-cause report and preserved run directories.
- Candidate4/Tcl v8 routes are prepared under `runs/de_resetfix_ppa_07/`.
  MASH A launched first and is synthesizing; MASH B and EF1 are queued. V8
  checks `ASYNC_REG` before cutting only local reset-sync CLR/first-stage D
  endpoints; it preserves mailbox and XPM Gray-bus max-delay/skew checks and
  does not cut whole clock groups. OOC I/O budgets remain provisional.
- Top-level CDC/RDC structural disposition, combined EF1+MASH route, randomized
  live reset/backpressure GTY stress, parent clock constraints and board RF
  remain OPEN. DE Freeze remains **NO**. Keep all new results in this research
  worktree; do not commit, tag, or merge.

## 2026-11-18 23:37 SGT — Routed timing root cause and corrected-candidate preparation

- EF1 OOC synthesis reports were inspected path-by-path. The worst `−0.827 ns`
  is recovery from Core reset release into the asynchronous CLR of the AXIS
  `rd_reset_in_wr` reset synchronizer; this is the first reset-sync stage, not
  a Core data path. The separate `−0.283 ns` path is AXI-Lite mailbox data to
  the Core pending bank, falsely phase-checked between independent clocks;
  the source holds the bundle through the four-phase handshake. Exact path
  delay/skew and scope are recorded in
  `docs/verification/vcu118_de_closure_20261118/timing_root_cause_20261118.md`.
- Prepared v4 timing Tcl with asynchronous-reset exceptions limited to local
  reset-synchronizer CLR pins, plus one-Core-period max-delay and bus-skew
  checks on held-data mailboxes. It does not cut clock groups. Prepared v5
  switches the OOC frontend to the reset-epoch candidate proven by Formal v5.
  The additional Formal v6 covers the separate runtime architecture mailbox;
  it has not run yet, so no candidate PPA with mailbox bounds has launched.
- Current EF1 attempt 04 and MASH A/B attempt 05 are still placing under Tcl v3
  and the original config RTL; their DCP/STA, if completed, are exploratory and
  cannot be represented as candidate3 closure. Candidate3 EF1, MASH A and B
  runs are hash-manifested and PREPARED_NOT_LAUNCHED under
  `runs/de_resetfix_ppa_06/candidate3/` pending Formal v6 and worker capacity.
- Four-frame serial capture remains exact Golden on both lanes; first-frame
  receiver metrics are EVM 2.551442%, SNDR 31.864285 dB, BER 15/37,376. Formal
  v5 scoped PASS remains distinct from full Runtime reset/CDC disposition.
  Runtime RDC groups, output reset fan-in/physical PA mute, combined Top,
  arbitrary backpressure/reset in the long stream, and board RF remain OPEN.
  DE Freeze remains NO.

## 2026-11-18 23:19 SGT — Long-capture receiver metrics and current routes

- The four-frame live GTY serial captures were checked word-for-word against
  the independent continuous Golden: 21,056 words/lane, zero mismatches. The
  first frame was demodulated with the existing fixed source-offset receiver:
  EVM 2.551442%, SNDR 31.864285 dB, BER 15/37,376. Analysis script:
  `research/vcu118_arch/analyze_live_serial_qam.py`; result:
  `runs/live_long_4frame_02/receiver_metrics_01/qam_metrics.json`. Physical RF
  and ACLR remain NOT_MEASURED.
- Current EF1 XPM OOC attempt 04 has a synthesized DCP and valid four-instance
  bounded Gray-pointer constraints, then advanced into placement. No placed or
  routed DCP/STA is present yet. MASH A attempt 05 has synthesized and is
  finishing CDC/constraint processing; no placed or routed DCP/STA is present.
  MASH B has not started. Both flows use exploratory OOC boundary budgets;
  neither can establish parent-top/board timing signoff. Preserve all prior
  failures and reports.
- Formal candidate mailbox proof remains scoped PASS (17/17 assertions,
  20/20 non-vacuous goals, 6/6 covers). Runtime CDC/RDC disposition and
  combined EF1+MASH remain OPEN. DE Freeze remains NO.

## 2026-11-18 23:04 SGT — Four-frame Live GTY digital result

- Four-frame continuous Runtime MASH full digital chain PASS: 21,056 PA words and 1,347,584 raw bits per lane at 14.000 Gb/s; two-lane TX/RX bit-true, zero skew, all four frame metadata sequences matched, drain completed without underflow/overflow/protocol error/gap. This is GT Wizard behavioral simulation only.
- Open live-chain contracts: serial start is found by payload scan rather than asserted fixed latency; buffer epoch is testbench constant zero; random backpressure and reset during the same long stream were not exercised; physical RF and ACLR NOT_MEASURED. See `live_chain_4frame_20261118.md`.
- EF1 corrected XPM OOC attempt 04 continues synthesis; no timing result yet. MASH A/B attempts are prepared but not started. Formal v5 candidate Mailbox proof is complete at 17/17 assertions, 20/20 non-vacuous goals and 6/6 covers. DE Freeze NO.

## 2026-11-18 22:55 SGT — DE closure update

- Formal v5 completed with 17/17 assertions proven, 20/20 non-vacuous goals and 6/6 covers. All seven atomicity slices proved with `MAX_TAPS=4`; no property weakening or new environment assumption. Scope is the research Mailbox candidate block only; parent reset CDC/RDC and physical output contracts remain open. See `docs/verification/vcu118_de_closure_20261118/formal_disposition_20261118.md`.
- Formal v4 (`MAX_TAPS=1`) was interrupted after it proved several goals because its final tap-count slice is structurally vacuous; logs retained. License-environment startup failures for v5 are also retained; retry 03 is the valid proof.
- EF1 corrected-constraint attempt 03 is synthesizing in `runs/de_resetfix_ppa_03/ef1/`; no routed DCP or final STA yet. Attempt 02, with Vivado path-segmentation warnings on Gray-pointer constraints, was stopped after its synthesized DCP and reports were saved.
- Four-frame, 21,056-word/lane Live GTY simulation is compiling in `runs/live_long_4frame_02/`; no simulation result yet. Earlier two-frame bit-true evidence remains separate.
- Branch/HEAD unchanged at `work/thermo5-vcu118-architecture-research` / `30ba6cb5ef53d0a9bed4889e1b0efdb881bdecef`; existing dirty files and experiment artifacts preserved. DE Freeze remains NO pending routed EF1/MASH A/B and combined Top, Runtime CDC/RDC disposition, long-frame results, and board-level RF evidence.

## Timing and live GTY closure (2026-11-17 22:27 SGT)

## 2026-11-18 22:27 SGT — DE closure sprint status

- Research HEAD remains `30ba6cb5ef53d0a9bed4889e1b0efdb881bdecef`; branch is
  `work/thermo5-vcu118-architecture-research`. Existing dirty work and all
  run evidence remain preserved.
- EF1 reset-fix Route attempt 01 completed synthesis but stopped before DCP:
  the script required generic FIFO Gray-pointer names while this product
  candidate uses XPM FIFO. This is a script-scope failure, not an RTL timing
  result. Attempt 02 is running with XPM Gray source-period max-delay and
  bus-skew constraints; no routed result yet.
- Independent-reset Formal v3 completed 10/11 assertions, 14/14 non-vacuous
  goals and 4/4 covers. Pending-bank atomicity is inconclusive at depth 67.
  V4 exact 387-bit chunk partition is running, but its final 3-bit tap-count
  chunk is expectedly vacuous with MAX_TAPS=1. V5 uses MAX_TAPS=4 plus a tap
  change cover and is prepared, not run.
- Research PA elastic-buffer unit regression passes continuous traffic,
  partial-frame STOP/drain, reset flush, restart and intentional underflow
  detection. Two-frame live XSim at 14.000 Gb/s passes 10,528 words per lane,
  serialized TX/RX bit-true and zero inter-lane skew. Four-frame Golden with
  21,056 words is generated; its live simulation is NOT_RUN.
- DE Freeze remains NO. Full current XPM EF1 route, MASH A/B current reset-fix
  routes, combined EF1+MASH routed top, product integration of the elastic
  buffer, reset/epoch proof with non-vacuous tap coverage, unresolved RDC
  groups, and physical RF measurement remain open.

## 2026-11-18 — Isolated sample proof and RDC hierarchy triage

- Candidate3 `a_sample_stable` proven in a single-property run, with same
  fixed-clock/reset-released model; vacuity and remaining goals NOT_RUN there.
  `runs/de_candidate3_combined_seeded_01/` checks the isolated property then
  the full unchanged property/cover set in one session; completion pending.
- All 45,778 Runtime RDC messages were additionally bucketed by hierarchy;
  each group remains OPEN. See reset report and reproducible summary script.
- MASH B route is still running; no completed result or RC freeze.


## 2026-11-18 — New routed candidate and formal results

- Coordinated-reset EF1/MASH A OOC routes completed: overall WNS -0.532 /
  -0.547 ns, WHS +0.009 / +0.007 ns. Worst paths are reset boundary/recovery
  with speculative input clock assumptions; Core WNS +0.015 / +0.056 ns.
  Exploratory 4 ns mailbox bound and unspecified clock source remain open.
  MASH B same-script route started under `runs/de_abort_integration_sandbox/
  runs/abort_ppa_mash_b_01/`; no result yet.
- Longer candidate combined Formal is 6/7 proven, four covers, all assertions
  non-vacuous. Sample stability remains inconclusive at depth 312; a same-model
  isolated attempt is running. Reset epoch and arbitrary clock phase unproved.
- Three CDC output errors trace to asynchronous reset fan-in / PA masking;
  parent glitch/pulse, release and physical mute contracts are unproved.


## 2026-11-18 — Runtime structural results and deeper formal

- Candidate Runtime Generic SpyGlass completed: 45,778 RDC errors in 239
  reconciled structural groups, zero waived; CDC has three output clock-cone
  errors. They remain OPEN and are not directly comparable to the older
  frontend-only 10,539 count. See Runtime groups CSV and reset report.
- Longer same-harness combined formal started in
  `runs/de_candidate3_combined_formal_deep_01/`; fixed clock ratio and reset
  setup limitation remain. Previous 5/7 result remains the current evidence.
- EF1 route remains running; its intermediate WNS is not a final result.


## 2026-11-18 — Candidate Runtime static CDC/RDC launched

- Generic-FIFO Runtime candidate CDC/RDC run `runs/abort_candidate_static_01/`
  uses three unrelated clocks and independent reset assumptions. Setup finished;
  CDC and RDC are in progress, with no disposition or waivers yet. The driver,
  SGDC, source hashes and raw logs are retained. This scope differs from the
  historical frontend-only RDC run and their counts cannot be compared directly.
- EF1/MASH queue 02 is still running. Vivado reports missing `HD.CLK_SRC` on
  OOC clock ports, so any routed result requires a parent-clock/skew audit and
  cannot establish board-level clock timing or product signoff.


## 2026-11-18 — Pending AXI response during Core reset

- Second bounded live GTY Core-reset test passed in `runs/live_core_abort_02/`:
  an accepted AXI-Lite status-write B response remained stable/completed while
  Core alone reset; reconfigured output matched 5264 Golden words and 336896
  TX/RX bits per lane, with no observed underflow. EVM 2.551442%, SNDR
  31.864285 dB, BER 15/37376. It is not a pending configuration commit test.
  Serial pattern search, synthetic epoch, parent physical PA gate, board RF,
  CDC/RDC, formal and routed timing remain open.

## 2026-11-18 — Coordinated-reset PPA and Core-only live test

- Runtime-mode PPA proxy with candidate reset coordination passed 448-word
  Golden VCS mode-switch regression; static pruned modes were not separately
  validated. EF1/MASH full implementations are queued under
  `runs/de_abort_integration_sandbox/runs/abort_ppa_queue_02/`. Queue 01 was
  stopped because its added source-reset output had the wrong clock assignment;
  original Tcl and logs are retained. Same study clocks/DPD/XPM, but added
  reset ports and experimental 4 ns mailbox bound;
  no system/board timing signoff or result yet.
- Core-only reset while AXI-Lite remains live, during live GT serialization,
  passed in `runs/live_core_abort_01/`: 5264 Golden words, 336896 TX/RX bits
  per lane, no observed underflow, EVM 2.551442%, SNDR 31.864285 dB, BER
  15/37376. No pending AXI write during this full-chain test; bit-frame search,
  synthetic epoch, research buffers and physical limitations remain open.

## 2026-11-18 — Live AXI-reset abort prototype result

- User selected abort/safe-stop/reconfigure. Research Runtime wrapper + external
  frame buffer reset integration passed bounded digital live GTY attempt 02:
  abort during active output cleared PA mask; after restart 5264 Golden words
  and 336896 TX/RX bits per lane match with zero simulated skew and no observed
  underflow. EVM 2.551442%, SNDR 31.864285 dB, 15/37376 errors.
- Scope: one finite prefetched frame and legal STOP, synthetic epoch, pattern
  scan for serial capture boundary. Parent must connect resets/physical PA
  enable. Board RF, arbitrary stalls, Core-only live reset, reset CDC/RDC,
  formal closure and routed timing remain OPEN. Attempt 01 underflow FAIL is
  retained. See `docs/verification/vcu118_de_closure_20261118/`.

## 2026-11-18 — Runtime abort wrapper and candidate formal

- User selected active-frame abort and safe stop on AXI-Lite reset, followed
  by reconfiguration. Runtime abort wrapper prototype gates PA valid and
  coordinates source/Core epochs, exposing reset to the external serializer;
  parent/physical PA gating is not integrated or signed off.
- Normal three-mode runtime Golden XSim passed in isolated worktree
  `runs/de_abort_integration_sandbox/runs/runtime_abort_normal_01/` (448 words,
  6/6 transitions); live GT serialization reset test is running in
  `runs/live_axil_abort_01/`. Attempt 01 observed PA mask clear but had a
  pre-reset underflow and is FAIL; attempt 02 sends legal STOP and explicitly
  checks underflow. VCS normal three-mode test passed. No physical RF proof.
- Candidate 3 seven-property combined formal completed 5/7 proofs, two
  inconclusive at depth 175, all seven non-vacuous and 4/4 covers. It is not
  formal signoff; fixed clocks and disabled reset setup check remain.

## 2026-11-18 — Selected active-frame reset policy

- User selected abort current frame and safely stop transmission on AXI-Lite
  reset; reconfiguration is required before restart. This is a target contract,
  not yet implemented or signed off. Core-only reset must leave AXI-Lite live
  and report aborted transactions without changing already-presented B.
- Research runtime abort-wrapper prototype coordinates source/Core reset and
  exports reset signals for external serializer/input buffering. It is not
  product RTL; actual GT/PA integration and reset/traffic behavior remain open.

## 2026-11-18 — Active-frame AXI reset policy clarification

- Asked user whether AXI-Lite-only reset while transmitting should abort and
  safely stop the frame, preserve continuous output/PA mode, or be permitted
  only after STOP/drain. The answer is required before implementing a safe
  mode/PA reset policy; no option has been assumed.
- Candidate 3 changes Core mode with `core_tx_active=1` and Core reset high
  (`runs/de_candidate3_axil_mode_active_witness_01/`), so it remains FAIL for
  product qualification. Seven-property candidate formal is still running.

## 2026-11-18 — Bidirectional reset candidates and mode witness

- User selected Core-only reset while AXI-Lite remains live: pending AXI writes
  must complete; aborted configuration is reported as failure, preserving any
  B response already presented. Candidate 2 covers both reset directions,
  partial write SLVERR, held B response and sticky status in directed tests.
  Candidate 2 fails a completed-mode Core-reset readback test.
- Candidate 3 corrects that readback and passes six directed tests, normal
  independent-Golden XSim and two VCS tests (coverage disabled), plus a
  scoped 4/4 assertion Core-reset formal with 2/2 covers. It nevertheless
  resets the Core mode to EF2 on AXI-only reset while Core remains active:
  `runs/de_candidate3_axil_mode_witness_01/`. A second directed test sets
  `core_tx_active=1` and observes the same change in
  `runs/de_candidate3_axil_mode_active_witness_01/`. Live PA safety remains
  unproven; candidate 3 remains FAIL/not product RTL.
- Full candidate 3 mailbox seven-property formal is running in
  `runs/de_candidate3_combined_formal_01/`. All evidence and both dirty
  candidate sandbox worktrees are intentionally preserved.

## 2026-11-18 — DE independent-reset candidate and RCA

- Run-start SHA `267812fbbe9153f5cf3ce3eb7efafb80018aeb63`; evidence hashed
  in `runs/de_closure_baseline_20261118_01/manifest.json`. User now requires
  independent AXI-Lite reset not to commit a stale pending configuration.
- Original RTL fails that witness. Research-only DPD reset candidate passes
  the directed witness/new-request test and a limited 2/2 formal reset-state
  proof with 2/2 covers; it restores active config to default and does not fix
  the runtime mode mailbox. Core-only reset causes old request replay in
  `runs/de_core_reset_candidate_witness_01/`, so candidate is FAIL.
- In isolated dirty worktree `runs/de_epoch_candidate_sandbox/`, the candidate
  passed AXI-Lite XSim independent Golden (32 beats/56 words). Candidate VCS
  bit-true passed but AXI-Lite bubble test timed out; unchanged original RTL
  does likewise. Test incorrectly used direct Core enable under AXI-Lite; a
  driver correction preserves checks and passes candidate bubble test. Fix is
  now on this branch; baseline two-mode checks passed in
  `runs/de_bubble_test_repair_regression_01/`. Candidate EF1 PPA was stopped
  after a Core-only reset witness showed stale request replay; logs preserved.
- Original mailbox combined formal completed 7/7 proved, 7 non-vacuous, 4/4
  covers in one fixed-phase/common-reset model; independent resets and physical
  CDC are not proven by that run. `runs/de_cdc_rdc_clusters_04/` accounts for
  101/101 CDC-15 warnings and 10,539/10,539 RDC errors in 46 groups, all open.
- Candidate mailbox seven-assertion combined formal is running in
  `runs/de_epoch_candidate_combined_formal_01/`; it is distinct from the
  2-assertion independent-reset candidate proof and full system proof.

## 2026-11-18 — Asynchronous clock treatment and ACK exception audit

- User selected treating Core 218.75 MHz and AXI-Lite 100 MHz as asynchronous
  for this study; physical board clock-source confirmation remains open.
- A post-route STA experiment queued in `runs/ef1_ack_first_stage_audit_01/`
  was INVALID before applying any exception because the ASYNC_REG string check
  rejected its value; its exit code 0 is not success. A fresh retry in
  `runs/ef1_ack_first_stage_audit_02/` completed: both ASYNC_REG values are 1,
  first→second stage setup +9.699 ns / hold +0.066 ns. With the one ACK
  exception, overall WNS -0.337 ns / TNS -4.562 ns and WHS +0.005 ns; new
  worst is draining status → first AXI-Lite synchronizer. OOC FAIL. This is
  read-only timing on the same routed DCP, not signoff or a new route.

## 2026-11-18 — Routed CDC and regression follow-up

- EF1 routed Vivado CDC report lists 16 CDC-3 infos, 101 CDC-15 warnings,
  3 CDC-6 warnings and 2 CDC-26 warnings. Classification and remaining
  dispositions are open in `runs/ef1_vivado_cdc_audit_queue_01/`; native
  audit completed and post-route check_timing found no unconstrained internal
  endpoints under its provisional study constraints.
- Required VCS attempt 01 failed first bit-true comparison with EF1/causal
  vectors against the default centered EF2 build. Attempt 02 with newly
  generated matching centered EF2 vectors passed all seven tests. Preserve both.

## 2026-11-18 — Common reset integration candidate

- Added research-only three-domain reset coordinator and directed test; common
  assertion and two local clock edges before release passed in
  `runs/common_reset_coordinator_01/`. It is NOT integrated into product or
  qualified with timing/CDC/RDC. Existing product XSim bit-true regression
  passed using unique seed 880291; it does not exercise the new coordinator.
- Required VCS regression retry `runs/cdc_followup_required_vcs_02/` passed
  seven tests with matching generated vectors; the earlier mismatched-vector
  failure in `runs/cdc_followup_required_vcs_01/` remains preserved. Neither
  run instantiates the research reset coordinator.

## 2026-11-18 — Fresh EF1 timing report

- Fresh synthesis and route generated `routed.dcp` and native timing reports in
  `runs/ef1_fresh_synth_route_20261118_01/implementation/`. Overall WNS -0.352
  ns, TNS -4.915 ns, WHS +0.005 ns; core-only WNS +0.099 ns. FAIL. The study
  check_timing reports zero unconstrained internal endpoints under provisional
  constraints. One exploratory 4 ns mailbox max-delay exception remains open.
- Vivado completed with its final marker and vectorless power estimate 4.912 W.
  The post-route Vivado CDC audit completed; its warning dispositions remain
  open. Post-route check_timing reports zero unconstrained internal endpoints
  relative to study constraints.

## 2026-11-18 — Chosen common-reset epoch contract

- User selected common reset assertion and abort of in-flight transactions.
  `docs/spec/thermo5-runtime-dsm.md` records common assertion, local synchronized
  release and reconfiguration after abort. Existing three reset ports do not
  enforce the parent distribution; system integration/CDC/RDC remain OPEN.
- Actual configuration RTL with two local reset synchronizers passed pending
  update abort and new-epoch reconfiguration in `runs/cfg_common_reset_abort_01/`.
  `runs/cfg_common_reset_formal_01/` adds 2/2 non-vacuous config-block reset
  state proofs and 2/2 covers; fixed clock ratio and reset setup disabled. Whole
  product reset epoch and physical RDC are still open.

## 2026-11-18 — CDC reset-epoch witness and audits

- Research HEAD at start `80b2167844a3338cb6cf746f1da1829977aac5f4`; baseline
  evidence hashed in `runs/cdc_sta_closure_baseline_20261118_01/manifest.json`.
- Actual AXI-Lite configuration RTL independently reset while a Core pending
  transaction is waiting can apply that pre-reset pending bundle at a boundary.
  Witness VCD/log: `runs/cfg_independent_reset_epoch_01/`; this exposes an
  unsupported/undefined epoch contract, not a proven common-reset failure.
- Atomic-harness remaining property proved on isolated retry without new
  assumptions in `runs/mailbox_sample_isolated_01/`; vacuity/cover were not run
  there but the original seven-property run marked it non-vacuous with capture
  cover hit. Composite fixed-phase/common-reset proof, not full CDC signoff.
  Generic AXI-Lite SpyGlass
  structural CDC reports 0 errors/29 warnings and 6 convergences; RDC reports
  10,539 Ar_resetcross01 errors/18 warnings and no waivers in
  `runs/cdc_rdc_generic_static_20261118_02/`. This is not Runtime/XPM signoff. EF1 fresh route and its queued post-route Vivado CDC
  audit are running; no repaired RTL or new timing exception is claimed.
- Candidate A/B local stream comparison including markers, randomized stalls,
  reset and module enable interruption passed in `runs/cubic_enable_equiv_01/`.
  This does not prove product STOP/Restart or full-chain equivalence. See
  `docs/verification/vcu118_cdc_closure_20261118/`.

## 2026-11-18 — Fresh routed comparison

- EF1 CDC-bound route completed: overall WNS -0.352 ns, WHS +0.005 ns;
  worst path core ACK to AXI-Lite first synchronizer. OOC FAIL. A fresh
  synthesis and route is running in `runs/ef1_fresh_synth_route_20261118_01/`.
- MASH cubic candidates A/B completed OOC routing: overall WNS -0.333/-0.363 ns,
  hold WNS +0.006/+0.004 ns; both FAIL overall. Original -2.879 ns core path
  improved, but CDC and full product equivalence remain open.
- Baseline DCP/log/VCD hashes and pre-work status are in
  `runs/convergence_evidence_20261118_01/manifest.json`. New comparison and
  strict status matrix are in `docs/verification/vcu118_convergence_20261118/`.
- Mailbox atomic-update formal completed 6/7 assertions proved, 1 inconclusive
  (sample stability, depth 127), 4/4 covers; earlier smaller proof covered that
  stability property. Fixed phase/common reset only, not CDC signoff. EF2 4/8
  remains inconclusive; live GTY remains finite-frame digital simulation.

## 2026-11-18 — VCU118 implementation interruption

- EF1 candidate attempt 03 and the prior Runtime/MASH controllers are no longer
  running after a WSL session restart. EF1 stopped during placement without a
  routed completion marker. Preserve the incomplete evidence; no new timing PASS.
- Restarted EF1 from the preserved synthesized DCP in
  `runs/ef1_cdc_candidate_restart_04/`. Next: finish route, inspect setup/hold
  and CDC exceptions, then run both MASH candidates in fresh directories.
- Live two-frame STOP/restart and common-reset digital simulation evidence is
  preserved; physical GT/RF and full signoff remain open. See the five reports
  in `docs/verification/vcu118_timing_live_20261117/`.

Research HEAD at start `773983f29158edc8aff64aab5ce5fc7b54d15e6b`; worktree
was clean. Baseline DCP/report/replay hashes are recorded in
`runs/timing_live_closure_baseline_01/manifest.json`. Runtime is temporarily suspended in routing to prioritize the EF1 CDC-bound candidate; `runs/ef1_cdc_candidate_preempt_01/` was stopped as INVALID due to path segmentation; `runs/ef1_cdc_candidate_preempt_02/` was stopped because datapath-only implicitly false-paths hold without full justification. `runs/ef1_cdc_candidate_preempt_03/` reuses the same-source synthesized checkpoint with ordinary max-delay and is active with resume-on-completion and watchdog. MASH A/B priority queue `runs/mash_candidates_preempt_02/` waits for EF1, then temporarily suspends Runtime during its two serial routes and resumes with an independent watchdog.
The EF1 bundled-data mailbox common-reset digital formal has 3 proven assertions
and 3 covers with zero black boxes, including source hold, sample stability and
capture identity; independent reset, arbitrary phases, metastability and bus
physical delay/skew remain open. A 4 ns datapath bound is a reviewable candidate,
not system signoff. MASH-only Worst-20 paths all originate in cubic1 and end at
the elastic buffer; arithmetic candidates A/B passed minimum block tests, with
matched OOC routing queued. Live AXIS-to-GTY attempt 02 checked 5,264 golden words and both serial lanes (336,896 bits/lane), but the overall stress test FAILS with `drain=1 underflow=1 protocol=0` under periodic source bubbles. Receiver EVM 2.551442%, SNDR 31.864285 dB, BER 15/37376. A separate contiguous-source control attempt 03 passed payload/serial and STOP with no underflow; the failing stress case is retained. Research-only 3,008-beat source frame-prefill candidate passed the original stress in live XSim attempt 04: 5,264 words, 336,896 bits/lane, no underflow/protocol error, STOP drain; receiver EVM 2.551442%, SNDR 31.864285 dB, BER 15/37376. A live common-reset-during-traffic and restart test also passed one subsequent full frame and both serial lanes (`runs/live_reset_restart_01/`). A separate two-frame live STOP/restart without reset also passed both Golden PA frames and all serial bits (`runs/live_stop_restart_01/`); the single-bank source buffer has a between-frame gap. PPA, independent reset epoch, uninterrupted back-to-back operation and product integration remain open. EF2 4- and 8-lane formal each: 4 proven / 3 inconclusive,
4 covers, zero blackboxes. See `docs/verification/vcu118_timing_live_20261117/`.

## VCU118 convergence follow-up (2026-11-17, in progress)

Research worktree remains `work/thermo5-vcu118-architecture-research`. Detailed
handoff: `docs/verification/vcu118_convergence_20261117/signoff_frontier.md`.
EF2 routed core WNS -97.149 ns, overall WHS +0.009 ns; MASH-only routed core
WNS -2.879 ns, overall WHS +0.004 ns, vectorless power 4.896 W. Both FAIL.
Runtime PPA implementation is running with the common original Tcl. A read-only watcher will write fresh `runs/runtime_ppa_autosummary_02/summary.json` and `summary.csv` after the driver finishes; it does not update tracked reports or assert signoff. Optimized EF1
worst path is an unexpanded AXI-Lite/core mailbox CDC, with 0.011 ns modeled
edge separation; data/clock-domain contract and valid constraints remain open.
Actual-PA/prefill/GTY replay passed 336,896 serial bits per lane and PMA
loopback, and recovered serial data passed the same receiver; failed attempts
01-03 are preserved. This replay is not live AXI-to-GTY integration. No system
or board signoff is claimed. Runtime synthesis WNS -93.355 ns is not routed. Full 32-lane EF2 formal miter has zero black boxes: 3 proven, 4 inconclusive, four covers; no full proof. Attempt 03 had missing dependencies and invalid black-box counterexamples; extended attempt 05 was interrupted under host memory pressure to prioritize Runtime placement.

## VCU118 architecture and 14-Gb/s GTY research (2026-11-17 SGT, in progress)

Independent branch `work/thermo5-vcu118-architecture-research` is based on
`67d68abb402f9bb2c9a87a43a99f46955acfe9d9`; existing user changes and prior
runs are preserved. Report: `docs/verification/thermo5-vcu118-architecture-research-20261117.md`;
tradeoff: `docs/verification/data/architecture_tradeoff.csv`.

All three runtime backends passed 2,048 continuous words at II=1 with ready
held high in both Icarus and VCS (latencies EF1/EF2/MASH 3/2/8 cycles);
Fs/4 mapping and PSD are checked from RTL accepted bits. Existing continuous
serializer faults on MASH's two-plane mask and early STOP. An isolated two-bank prefill candidate passes directed tests at both the default
56-word and a 5,264-word frame capacity; isolated replay also passes all 5,264
actual MASH QAM PA words with bubbles and STOP. It is not in the product top. Resource cost, live QAM/GTY integration and system continuity remain
OPEN.

On the QSFP1 GTY sites X1Y48/X1Y49 the vendor model accepts nominal 125 MHz
reference and exactly 14.000 Gb/s RAW. TXUSRCLK2, two 16,384-bit serial
sequences and internal TX/RX loopback pass in digital simulation; board clock,
physical electrical/RF output and product integration remain OPEN.

Actual RTL EF1/EF2/MASH EVM is 3.502994%/2.505986%/2.551442% for fixed seed
281001; EF1 narrowly misses the suggested 3.5% limit. Matched scalar MASH111
models have exact third-order cancellation and MATLAB agreement across 168,448
samples, with two documented seeds. MASH111 is not product RTL. XSim directed
and VCS required regression pass with preserved vectors.

Four equal-boundary VCU118 PPA cases are running serially in a new run directory.
Baseline EF1 routed with core/overall WNS -2.797 ns (FAIL), overall WHS
+0.007 ns, 47,321 LUT, 50,206 FF, 670 DSP and vectorless power 5.331 W. Core
Fmax is approximately 135.722 MHz under these OOC assumptions. Worst hold is an
unexpanded CDC path; port partial-location warnings prevent physical I/O
signoff. EF2 synthesis core WNS is -93.320 ns, from the second-interpolator FIFO read
pointer through EF2 to its error-state register (419 logic levels). Its Vivado
process was suspended under low host RAM and automatically resumed after the
optimized EF1 route. As of 17:30 SGT EF2 completed detailed placement and is in post-placement optimization; no EF2 routed report exists. MASH-only and runtime baseline cases remain queued.
Corrected standalone MASH OOC routed: 12,451 LUT, 22,814 FF, WNS +0.789 ns,
WHS +0.027 ns, estimated core Fmax 264.410 MHz, vectorless power 2.694 W, no
failed nets. HD.CLK_SRC/HD.PARTPIN_LOCS are unset; this is not full-top/GTY
signoff and differs from the historical MASH wrapper and I/O assumptions.
Matched optimized EF1 routed: core WNS +0.075 ns, core WHS +0.023 ns, versus
baseline core WNS -2.797 ns; 47,053 LUT, 49,853 FF, 496 DSP and 4.815 W
vectorless estimate. Overall WNS -0.363 ns is an unexpanded mailbox CDC path;
A scoped common-reset VC Formal check proves source mailbox hold and covers
request/ack, but arbitrary phase/reset and physical bus delay are not proven.
CDC/physical constraints and the small core margin remain open. All 36 QAM PA
hashes match baseline; formal checks of full arithmetic remain inconclusive.
An isolated centered-cubic arithmetic candidate in branch
`work/thermo5-vcu118-cubic-optimization` at `3f88efef965e2d5705adc57d06f530c265af2e82`
passes XSim, VCS and all 36 phase/plane QAM PA capture hashes; its RTL formal
miter timed out and a clocked arithmetic VC Formal attempt was inconclusive; the candidate has an EF1 routed comparison as reported above, and is not in the baseline PPA.
No full four-case routed comparison, GTY integration or board signoff is claimed. Next:
complete all routes, inspect genuine paths (especially the current 32-sample
EF2 combinational recurrence; lookahead candidate branch `947f7d4332f2e5f00890219ab3acf3bb713322bd` matches all 36 QAM PA files and passes scoped two-sample formal, but has no PPA), add post-route reports/estimates,
then address measured bottlenecks and integrate the reviewed serializer design.

## Runtime EF1/EF2/MASH digital product qualified (2026-11-17 11:17 SGT)

Implementation: `7fe5bbb0c5e2ee35062ef797a18b73b3c9771bf5`, independent branch
`work/thermo5-runtime-product`, based on remote thermo5 `599959a`. Canonical
runtime top: `tid32_thermo5_runtime_tx`; default EF2, STOP/drain before AXI-Lite
0x40 selection. PA mask/weight sidebands distinguish four equal channels from
two channels weighted1:2. Register/software contract and commands are indexed.

Confirmed fixes: corrected accumulator-residue MASH/q1 companion alignment;
legal centered-interpolator tail-discard bubble witness; self-recursive local
PowerShell profile; disabled XPM read count blocking independent RUN startup
(feature0400). All original failure artifacts and six IDE dirty files remain
preserved. The final Generic/XPM test observes blocked MASH PA before reset.

PASS: required VCS six legal plus one expected-negative test; runtime VCS and
XSim Generic/XPM suites (six directed mode pairs, eight streams/448 words each);
legacy AXI-Lite config VCS; six legal legacy XSim tests; required directed
causal-EF1 XSim Generic/XPM; Python reference66/66; YAML/whitespace checks.
Three independent QAM seeds compare336384 bits with99 errors; worst EVM2.551442%,
minimum SNDR31.864285dB. Corrected XPM and Generic PA words match exactly. Receiver
uses fixed528-source offset; original42056 input samples are unchanged, with
only56 trailing zeros added for legal product packet length.

Fixed-source XPM ZU15EG synthesis PASS:92144 LUT,74767 FF,670 DSP,6.5 BRAM;
checkpoint/hash evidence is in the runtime product summary. The native tool reports
a worker load ERROR and explicitly recovers through single-core optimization,
then completes synthesis and writes the DCP. This is synthesis only.
The historical static AXI-Lite OOC script fails its exact top-name assertion
and remains FAIL; no timing evidence is taken from it. Initial license/launcher,
reset-setup and compiler failures remain preserved alongside successful reruns.

Evidence: `docs/verification/thermo5-runtime-product-report.md` and its summary
JSON/VCD witness CSV. Licensed CI now runs both runtime FIFO implementations.
Next: full-top routed PPA, physical weighted PA/GTY integration, complete code
coverage and system CDC/RDC/Formal closure. No physical RF signoff is claimed.

## Current execution state: PR #62 ECO revalidation - partial, signoff open (2026-11-12)

## Current execution state: CDC debug checkpoint and partial UVM recovery (2026-11-13)

Work continued in isolated candidate branch `task/thermo5-cdc-quantified-research`
at `3b60f37929c23d014ab533ba80099e02f67c3e8d`; immutable PR #62 baseline is
`ac08611af825586dc378041d2568eb7ee1ea563c` in `/tmp/thermo5-cdc-rdc-rootfix`.
The IDE checkout is a separate dirty branch and was not modified. Original
diagnostics, failed UVM timeout logs, SpyGlass reports and native VCDs remain
preserved. AXI-Lite bit-true testbench control was repaired and replayed with
the same seed on baseline and candidate: both passed 32 source beats, 56
four-plane output words, zero UVM errors/fatals and zero underflow. Candidate
STOP/Restart 112-word test and nine-reset sweep also passed; trace oracle
passed 206 CDC / 101 EF2 / 91 PA words with no underflow. Full regression is
not complete.

Candidate Full CDC v6 has zero Error rows; the remaining convergence and data
hold warnings include Partially-Proved checks and stay OPEN. The old four
errors are severity-closed in this run, not all formally discharged. Candidate
RDC v2 is worse by native tally: 10,539 Error / 15 Warning / 67 Info and
10,549 reset-cross records, versus baseline 10,506 Error / 15 Warning / 70
Info and 10,519 records. No RDC root is closed; no waiver is approved.
Async FIFO initialized-epoch and live-reset recovery remain INCONCLUSIVE.
Full 594-scenario replay, complete negative regression, fresh Raw URG, and
the requested eight-group A/B provenance are OPEN/NOT_RUN.

Checkpoint reports: `docs/verification/cdc_final_debug_report.md`,
`rdc_root_closure_report.md`, `warning_delta_report.csv`,
`uvm_regression_report.md`, `coverage_signoff_report.md`,
`architecture_ab_comparison.csv`, and `research_ppa_tradeoff_report.md`.
CSV schemas and source/report hashes validate; 70 thermo5 utility tests pass
with one skip under Python 3.12. The host `python3` is 3.6 and cannot import
the project's annotations syntax. No merge or PR integration was performed.

## Current execution state: PR #64 candidate integrated, signoff open (2026-11-13)

Fetched `integration/thermo5-vivado-ppa-20261113` at
`3c9d371be89b1fabc8a2afd3ed2628ffbc48d991` and retained it in the candidate
merge. Candidate HEAD is `10520b5` (full SHA recorded by Git); it contains
separate source ECO, DV, Formal/report, model comparison, and Vivado PPA commits.
The PR #64 remote branch has not yet been updated from this isolated worktree.

Vivado OOC flow now fixes the four-way STEP=5120 comparison to AXI-Lite top,
`DPD_MAX_TAPS=1`, XPM FIFO, ZU15EG part and 125/218.75/100 MHz clocks. Its
runner synthesizes all cases before routing from each checkpoint and records
the Vivado version, source commit, and constraint Tcl hashes in its manifest. Vivado
Windows payload is mounted at `/mnt/d/AMDDesignTools/2026.1/Vivado`, but Linux
Vivado exits because the `lnx64.o` payload is absent and Windows PowerShell/CMD
interop is unavailable. Synthesis and routing are therefore NOT_RUN. The new
flow is not PPA evidence. Tcl completeness and 70 thermo5 utility tests pass;
no integrated CDC/RDC/full regression signoff is claimed. The requested new
eight-group raw held-out bundle remains unlocated/NOT_VALIDATED.

Revalidated immutable Draft PR #62 HEAD `ac08611af825586dc378041d2568eb7ee1ea563c`
in a clean detached checkout. Fresh SpyGlass setup/structural CDC/full CDC/RDC
and four isolated VC Formal harnesses completed. Setup `0E/15W/65I`, structural
CDC `0E/27W/101I`, full CDC `4E/34W/109I`, RDC `10506E/15W/70I`, with zero
waivers. Full CDC retains three `Ac_cdc01a` short-status hold failures and one
`Ac_conv02` mixed FIFO/RUN/prefill convergence failure. The depth-16 async
FIFO has three inconclusive assertions and one inconclusive recovery cover.

Fresh hierarchy-scoped VCS product build/regression and nine-reset sweep passed;
the independent trace oracle passed 206 CDC/101 EF2/91 PA words with zero
underflow. A legal-only seven-test Raw URG snapshot has 14,972 open bins and
zero exclusions; it is not the inherited full 594-test baseline. The 12,580
vs 12,577 inherited discrepancy is narrowed to three Condition hits at metric
level but remains unreconciled by exact bin ID because source/VDB sets differ.
Gate 0 full baseline, coverage closure, CDC/RDC closure, complete scenario
replay, independent approvals, and integrated signoff remain OPEN.

Reports: `docs/verification/baseline_reconciliation.md`,
`docs/verification/thermo5_verification_signoff_report.md`, and
`docs/verification/data/thermo5-pr62-signoff/run_manifest.json`.
No PR was merged. Next: obtain one authorized integrated commit after review,
then replay the complete legal inventory, regenerate homogeneous Raw/Adjusted/
What-if URG, and resolve exact Condition IDs and residual CDC/RDC obligations.

# Full CDC debug follow-up — 2026-11-12

Full cdc_verify executed:5E35W108I->4E34W109I after explicit clock edges.
FIFO write-side Gray now PASSED;three short status hold failures and mixed
FIFO/RUN/prefill convergence remain OPEN,with reset-inactive native traces.
Clean immutable ec9127e identity/stall FPV audited PASS:41lemmas/4final goals;
not CDC/repeated-reset proof.Depth16 epoch strengthening inconclusive;no
waiver or RTL shortcut.70utility tests complete,one skipped.No merge.
See docs/verification/thermo5-cdc-debug-followup.md for exact evidence.

# CDC/RDC source ECO candidate — 2026-11-12

PR61 c3a84fe baseline audited:10525Ar_resetcross01 records,10506errors;
Frontend7576/DPD2680/Gain149/FIFO98/Config12/Top10 exact. Independent ECO
registers activity/draining/closed sources and uses registered single-bit
prefill; actual SpyGlass CDC5E29W→0E27W, reconvergence5→7OPEN; RDC10506E
unchanged,10519records. No waiver/rule disable/URG exclusion. Owner confirms
common assertion/all3domains, own-clock synchronous release, no runtime
independent reset. Product VCS/STOPrestart112/reset9epochs+independentOracle
PASS. Source FPV7/7;Elastic repeat-reset4/4;DPD epoch3/3;Generic async epoch
4/5 with initialized-read INCONCLUSIVE. Six skew epochs384words PASS does not
close that proof. Global CDC/RDC remains OPEN; no merge. See rootfix report.

# CDC/RDC Phase2 actual structural results — 2026-11-12

FrozenRTL unchanged;new task fromPR59. ActualAXIL/MAX_TAPS1/Generic SpyGlass setupPASS0E15W;CDC5E29W;RDC10506E15W;zero waivers,all OPEN. MissingTop fixed;Gray encoding checkdisabled/reset correlation unresolved. VCS block same-edgeDONE/W1C105nsPASS explicitcross100%,DECERR/SLVERR checked;GenericFIFO full/pendingreset/64wordrecoveryPASS independentqueue. These are block evidence,no productHIT/crossclaim,no productcompile/VDBchange. XPM actualmodels missing even /mnt/d/Xilinx/Vivado contains onlycoe.65utilityPASS. Remaining systemconcurrency/negative/staticdispositions OPEN;46technical/930counterOPEN,no approvals/merge. Evidence:docs/verification/data/thermo5-cdc-phase2/phase2_report.md.

# Final CDC/reset partial execution — 2026-11-12

ParentPR58; frozenRTL unchanged. New reset-sync component VCS PASS6epochs/18releases/25checks. Two fixed Generic source/AXIL phase pending-commit/nonzeroEF2/PAstall reset tests PASS independent oracle. Same-parent594+2 incremental596 merge,5URGviews clean,delta0,no hit loss/denominator drift.65utilityPASS. No new approvals/exceptions,46technical unresolved,8proofpending,930counterOPEN. XPM real models not located,NOT_RUN;SpyGlass setup probe failed no-top,static violation countUNKNOWN. TBAXIL single-stage release hardware-contractOPEN. Remaining concurrency/negative/full reset closure not implemented,no integration/signoff. Evidence:docs/verification/data/thermo5-final-cdc-reset/final_signoff_report.md.

# Current execution state: v5 Gain composition proven (2026-11-12)

Frozen RTL unchanged. New actual FIFO->Gain compositional Formal:4 proven,3 nonvacuous,2 target uncoverable,3 positive covers,0 blackboxes/setup violations. Gain2 now PROVEN_UNREACHABLE pending independent approval;46 technical unresolved;new HIT/approval/exception0. Existing11599 candidates preserved;2 new proof targets separate pending.930 counter scope OPEN. P1 crosses not implemented;Outstanding/q1_tail/event semantics OPEN. PR55->56->57 not merged,independent reviews absent. No VDB change/no generic rerun.65 utility PASS. Evidence:docs/verification/thermo5-signoff-v5.md.

# Current execution state: DV v4 exact triage (2026-11-12)

Frozen635be68 unchanged. Re-indexed remaining48 against v3 same-parent594 evidence: 22 Interpolator,7 CDC,2 Gain,2 Frontend,15 TX Top remain OPEN. Existing four P0 functional scenarios retain independent oracle/watchdog PASS but Exact URG delta0. No new Formal run because no new hypothesis; Outstanding/q1_tail and CDC/Gain/TX obligations remain OPEN. Added v4 disposition/matrix/formal/cross/remaining-open/signoff artifacts under docs/verification/data/thermo5-dv-v4. 11599 exclusion candidates pending, approvals0, exceptions0,930 counters OPEN. PR57 remains open; no merge. Both signoffs OPEN.
Evidence: docs/verification/data/thermo5-dv-v4/coverage_v4_signoff_report.md.

# Execution frontier

## Current execution state: B pipeline partial signoff and PPA stability (2026-11-15)

The isolated `work/vcu118-ab-ppa` candidate remains at base commit
`dfa34dbd4848499448f2ddb146ead9f324db8490`; preserve existing uncommitted
research changes. B pipeline module differential, occupied-pipeline reset and
STOP flush/restart, Verilator SVA simulation, sustained II=1, and the product
four-plane XPM-FIFO bit-true oracle all passed under Vivado 2026.1 XSim or
Verilator. The full product run checked 32 source beats/56 outputs. The
AXI-Lite DPD commit test failed with both Generic and XPM FIFO configurations;
baseline-versus-ECO root cause remains open. VCS and VC Formal are not
available here, so no Formal PASS or full B signoff is claimed.

Two same-DCP VCU118 implementation strategies now pass: existing Explore
route WNS/WHS `+0.307/+0.028 ns`, and RuntimeOptimized `+0.249/+0.028 ns`;
both have zero TNS/THS and zero setup/hold failing endpoints, with identical
48,624 LUT / 53,556 FF / 496 DSP48 / 6.5 BRAM tile resources. Reports and the
second routed DCP are under
`runs/thermo5_vcu118_B_pipeline_runtimeoptimized_20261115/`. Power is
vectorless, without SAIF. OOC `HD.PARTPIN_LOCS`/`HD.CLK_SRC` and external I/O
budget limits remain.

Next: compare the failing AXI-Lite commit test against the unmodified B
baseline, then add a passing COMMIT/Frame-boundary plus product reset/STOP
regression and replay it on the ECO. Only after that consider fixing a local
ECO commit/PR. Keep EF2 E2 bounded to CHANNELS=2/4/8, stopping if the existing
area/depth gates fail; keep communication-equivalent DSM modeling separate
from exact bit-true optimization.

## Thermo5 VCU118 timing closure and EF2 study (2026-11-15, continued)

The isolated `work/vcu118-ab-ppa` source base remains `dfa34dbd4848499448f2ddb146ead9f324db8490`; the earlier A CDC exception audit and A routed result (`WNS +0.141 ns`, `WHS +0.011 ns`) remain preserved under `runs/thermo5_vcu118_A_cdc_fixed_timing_20261114_2310/` and `runs/thermo5_vcu118_A_cdc_fixed_audit_20261115/`.

The original B timing-driven attempt produced only `synthesized.dcp` before Vivado stopped during `phys_opt_design`; it had no placed/routed evidence. A fresh run from that immutable baseline DCP completed through route in `runs/thermo5_vcu118_B_timing_resume_20261115/`: WNS -2.739 ns, WHS +0.014 ns, 46,029 LUT / 49,768 FF / 668 DSP / 6.5 BRAM tiles / 0 URAM. Worst path remains 24 levels from centered-cubic into `u_interp2_to_tid_fifo`, 7.291 ns (4.708 ns logic / 2.583 ns net), so this gives no material physical closure (+0.005 ns from the earlier route).

An isolated Cubic pipeline ECO is complete in `rtl/interp/dsm_interp_x2_centered_cubic_vector.sv`: stage 1 registers the exact Q14 pre-add terms and even samples; stage 2 performs the algebraically equivalent shift/add, original round/saturate, and output/metadata register. Differential iverilog passed 19 inputs (three frames with synthetic tails), 16 outputs, shared randomized backpressure, exact I/Q plus Frame/Tail comparison, and +2-cycle first-valid latency. Sustained test passed 1025 inputs/1024 outputs with zero bubbles (II=1); Verilator lint passed. XSim did not start because Windows `cmd.exe` interop failed from this Linux shell. Vivado full implementation passed in `runs/thermo5_vcu118_B_pipeline_route_20261115/`: routed WNS +0.307 ns, WHS +0.028 ns, zero setup/hold failing endpoints; 48,624 LUT / 53,556 FF / 496 DSP / 6.5 BRAM tiles / 0 URAM. Worst path is an 11-level DPD DSP path at 3.939 ns (2.622 ns cell / 1.317 ns net). Power is vectorless 4.186 W, not measured. The OOC result is not board-level signoff.

EF2 status remains experimental: exact pair lookahead was previously bit-true checked but changed standalone synthesis from 5301 to 7616 LUT and improved WNS only from -91.093 to -67.360 ns. Exact 4-sample prediction has a worst-case branch tree (up to 2^4 quantizer histories per real/imag stream); first screen CHANNELS=2/4/8, require equivalence and a measured area/depth benefit before considering 32. A new communication-equivalent block architecture remains a model-only proposal and must separately measure EVM/SNDR/BER/PSD/adjacent-channel leakage. No EF2 or Cubic candidate is integrated into product defaults.

## Current execution state: VCU118 thermo5 A/B PPA matrix complete, timing open (2026-11-14)

The isolated worktree `E:\workspace\chip\dsm_ip_thermo5_vcu118` on
`work/vcu118-ab-ppa` remains at source commit
`599959a9ed84eeefb24354df88d0f5296178ecef`. Vivado 2026.1 loaded
`xcvu9p-flga2104-2L-e`; the non-AXI-Lite smoke synthesis and all four AXI-Lite
cells completed through routed implementation. The matrix root is
`runs/thermo5_vcu118_ab_ppa_20261114_183800/`.

Final routed statuses are A causal/order1 `FAIL_SETUP` WNS -0.276 ns, B
centered-cubic/order1 `FAIL_SETUP` -2.744 ns, C causal/order2 `FAIL_SETUP`
-97.148 ns, and D centered-cubic/order2 `FAIL_SETUP` -97.717 ns. WHS is
non-negative in every cell, but none meets the 218.75 MHz core constraint.
All route-status reports show zero routing errors and complete routable nets.
The EF2 critical paths are 389-396 logic levels from the interpolation FIFO
into the order-2 error state. OOC port `HD.PARTPIN_LOCS`/`HD.CLK_SRC` warnings
and the modeled clock-domain assumptions remain limitations; this is not board
timing signoff. Power reports are Vivado vectorless without SAIF.

Review artifacts: `ab_ppa_manifest.csv`, `ab_ppa_comparison.csv`,
`ab_ppa_summary.md`, per-cell `*_route/{routed.dcp,utilization.rpt,
timing_summary.rpt,timing_max_paths.rpt,route_status.rpt,vectorless_power.rpt}`.
The comparison parser now accepts both synthesis and routed `CLB LUTs` labels.
Next action is architecture/timing closure on the EF2 datapath and explicit
CDC/clock constraints review before any board-level claim; do not report an
estimated Fmax as routed Fmax.

## Current execution state: DV v3 P0 execution complete (2026-11-11)

Frozen635be68 byte-identical. Four fixed P0s PASS:old40/56 output at651.510ns
boundary/pending/PA-stall conjunction;long64/96 STOP<TLAST<drain with7partial
stall edges each;reset pending/nonzero EF2/stalled PA plus postreset56words.
Independent CDC/EF2/four-plane trace oracles PASS.590inventory=>472recorded
signatures/118duplicates/47missing traces;330gap windows preserved,no seed search.
Final DV compile required;590replay+4P0=594PASS(590legal/4negative),sameparent.
Five URG views clean;Raw/Official/What-if unchanged,Exactdelta0.48technicalOPEN,
11599pending,930counterOPEN;newapproval/exception0. No new Formal hypothesis,
no inconclusive rerun;Outstanding/q1_tail fullproduct obligationsOPEN.
Two overlap scheduling failures retained and corrected at driver sampling edge.
Short task Review PR stacks on56;no automatic merge. Both signoffsOPEN.
Evidence:thermo5-dv-convergence-v3.md and data/thermo5-dv-v3/.

## Previous execution state

## Current execution state: DV v2 directed cross and exact Formal (2026-11-11)

Frozen635be68 unchanged. New non-identity COMMIT/boundary/PA-stall single-packet
window passes licensed UVM and independent56-word CDC/EF2/four-plane oracle.
Existing589 results retained +one directed=590 inventory, not a full rerun.
Fresh mailbox/gain Formal:5 nonvacuous PROVEN,5 target UNCOVERABLE,5 positive
covers,0 blackboxes/setup violations; reused source-bound DPD proof.54 targets
now6 pending proven/48 unresolved,not official closure.11599 pending candidates;
930 counter OPEN. Raw/Official/What-if rebuilt sameparent590,delta0,no diagnostics.
57utilityPASS. No seed expansion; Outstanding full refinement/q1_tail remainOPEN.
Separate stacked short-task PR for independent review; no auto merge/deletion.
Both signoffsOPEN. Evidence: thermo5-pr55-v2-execution.md and v2 manifest.

## Previous execution state

## Current execution state: DV convergence v2 Gate0 inventory (2026-11-11)

PR55 latest7b0c59c; frozen635be68 unchanged. Generated v2 exact triage for54
remaining technical rows and589-scenario inventory (585legal/4negative), with
same-packet/epoch evidence references. No bins reclassified: newHIT0, approved0,
exceptions0,54OPEN,930counter separate. Existing Raw=Official and What-if984
remain unchanged. DPD line93/CDC data_empty/Formal evidence reviewed; no duplicate
INCONCLUSIVE harness rerun. Weighted capacity28 remains conditional/UNPROVEN.
49utility checksPASS; no RTL/test/compile change, no regression needed. Code
Coverage/Full Linux DV OPEN. Evidence: thermo5-pr55-v2-execution.md.

## Previous execution state

## Current execution state: Previous141 strict analysis applied (2026-11-11)

PR55 previous141 maps139 native directives; shared DPD Block5/13 complete.
Strict delta4Line/17Cond/120Toggle,covered counts unchanged,no diagnostics.
All174 +old analysis gives What-if984=54noncounter+930counter;Line3352/3352,
Cond667/713,Branch526/528,Toggle92640/93576. Raw=Official unchanged12577OPEN.
No newHIT/approval/exception.11593candidatePENDING. No RTL/DV/executable change,
no regression/identical Formal rerun/no seeds. Weighted real-slot capacity28
conditional on unresolved RTL token/metadata/reset/STOP refinement;strict max
UNPROVEN. Empty-line-gap inventory bug fixed,49utilityPASS. BothsignoffsOPEN.
PR55 await independent review; no official.el or fabricated merge approval.
Evidence: thermo5-pr55-coverage-sprint.md and sprint_manifest.json.

## Previous execution state

## Current execution state: PR55 exact analysis application; approvalsOPEN (2026-11-11)

Input36c2839 preserved33 technical decisions. Fresh native dump from frozen589
VDB set verifies30 directives/33semanticIDs:23parameter+10legal CDC. Strict URG
exact deltas7Line/11Cond/14Toggle/1Branch,zero lost covered,zero diagnostics.
Shared Block47 covers230/231;Block43 covers224/225/226,complete membership.
Combined analysis What-if1125=195noncounter+930counter; Raw/Official unchanged
12577open. Candidate index11593unique=11419+141+33,allPENDING,no overlap.
Formal capacity29 retry INCONCLUSIVE depth51,4min;other goalsNOT_RUN,restricted
RUN harness not full STOP/reset proof.54 remain technicallyOPEN,87 officially
OPEN. NewHIT/approved/exception0;no seed expansion,no official.el. Existing589
regression/48utilityPASS;no executable/source change,no regression rerun.
Code Coverage/Full Linux DV OPEN. PR55 awaits actual independent review;
never use What-if delta as official closure. Evidence: thermo5-pr55-exact-application.md.

## Previous execution state

## Current execution state: Licensed589-test closure validation; zero exact delta (2026-11-11)

PR55 optional tail-reset target fixed: inspect HDL bit0,24-beat legal prefix.
Target347472ps, public reset,56-word four-plane oracle PASS; strict runnerPASS.
Two initial target failures retained; root cause full-width HDL vector compare.
Frozen635be68 unchanged. One frozen compile,589/589 scenarios PASS (585legal,
4negative). Raw=Official Branch526/637,Cond667/849,Line3352/3796,Toggle92640/104480;
What-if unchanged1158. Exact delta0,official approved/accepted0;87 stillOPEN.
Test native siminfo identifies same executable; Test VDB auxiliary file absent,
initial binding attempt fixed before URG. Five URG logs clean. Legal asserts
13success/0fail/two without attempts;combined3 failures only negative.48utility
checksPASS. New33 candidates pending,54 unresolved; no seed expansion.
Code Coverage/Full Linux DV OPEN. Update PR55 for external technical review;
no reviewer approval inferred, no official.el. Evidence: thermo5-rtl-grounded-closure.md.

## Previous execution state

## Current execution state: RTL invariants reviewed; licensed execution blocked (2026-11-11)

Base02b5c95; frozen635be68 unchanged. Exact87-row review adds33 pending technical
candidates (requested22 plus11 constant-dependent Conditions),54 unresolved;
all87 officially OPEN. Existing11560 candidates preserved. CDC source-reviewed
control abstraction exhausts89states/299transitions: legal end_remaining0/8;
arbitrary-TLAST counterexamples retained. Not an RTL equivalence/Formal PASS.
Prepared read-only-observed/public-reset-at-ready-tail test; isolated VCS
compile exits255, license service unreachable. No new HIT, approval, exception,
regression or URG result. Latest measured588-test baseline unchanged. Outstanding
29-slot capacity count needs real-word/tail conservation proof; guards stayOPEN.
Counter optionA retention recommended; optionB future parameter ECO only.
Preston confirmed owner/login cwu766485-ctrl, same PR author; no independent
approval. Code Coverage/Full Linux DV OPEN. Short task PR remains Draft pending
licensed compile/witness/URG and external review; do not merge unvalidated DV.
Evidence: docs/verification/thermo5-rtl-grounded-closure.md.
Next: restore authorized license service, validate prepared directed target;
obtain independent exact-scope decisions. No random-seed expansion.

## Previous execution state

## Current execution state: Two legal public-reset Condition hits (2026-11-10)

Frozen product635be68 unchanged. Stalled public-reset test gives native
Condition19 vector1110 in both interpolators, event VCD548640ps. These are
reset combinational propagation hits, not stable active-clock handshakes.
Full post-reset56-word independent four-plane oracle PASS.588/588 uniform
parent scenarios PASS (584legal/4negative);48 utility tests PASS. Raw=Official:
Branch526/637,Cond667/849,Line3352/3796,Toggle92640/104480,FSM13/13+22/22.
What-if1158=228noncounter+930counter. Actual delta+2Condition. Official
approved/accepted0; technical ledger3HIT/141pending/87unresolved. All five
URG logs clean. Legal asserts13success/0fail/two q1_tail without attempts;
combined3 failures only expected-negative. Redundant compile interrupted154
jobs and changed195 early parents; fixed by freezing compile and replaying
all affected inputs, failed attempts retained. Preston login/approvals absent.
Both signoffs OPEN. Evidence: thermo5-stalled-reset-exact-closure.md.

## Previous execution state

## Current execution state: Legal boundary COMMIT exact hit (2026-11-10)

PR52 merged c98cd519; technical review separate from independent approval;
remote task branch deleted. Frozen product635be68 unchanged. New legal
Identity COMMIT hits TXB-fe4a2292a0aa4da543b9 (cfg line333 vector101), pre-edge
VCD560070ps,112-word four-plane oracle PASS. Unified587/587 replay:583 legal,
4 expected-negative.48 hardware/66 reference tests PASS. Raw=Official:
Branch526/637,Condition665/849,Line3352/3796,Toggle92640/104480,FSM13/13+22/22.
What-if remaining1160=230 noncounter+930counter. Actual delta+1 Condition.
Eight native mappings resolved via VDB statement membership/branch shape;
five shared block entries require all-member scope approval. Historical11419
and141 new candidate IDs disjoint,union11560. Official approvals/exceptions0.
Technical231 ledger:1HIT/141pending/89unresolved. Legal asserts13success,0fail,
two q1_tail without attempts;3 combined failures confined expected-negative.
Both signoffs OPEN. Short task PR for code review; approval still separate.
Evidence: thermo5-native-and-boundary-closure.md and data/thermo5-native-closure.

## Previous execution state

## Current execution state: Final exact review; approvals pending (2026-11-10)

Frozen635be68/586-Test baseline unchanged. Repaired2448 historical root-cause
cells with source-batch ID checks; all11419 IDs/other fields and371 Waiver IDs
preserved. Fixed24 expression/subexpression native ambiguities:223 exact,
8 unresolved. Preston assigned Reviewer; no actual approval/product-owner
counter decision supplied. Official Adjusted remains Raw.

New DPD Formal:10 independent internal lemmas proven; gated promotion proves
Invalid sum zero/no-saturation; target cover uncoverable,2 positive covers hit.
16 DPD rows become pending candidates; fresh EF2 six-assertion/three-cover
proof plus width bounds adds16 more:141 candidates/90 OPEN technical rows.
No URG delta; What-if1161 and all930 counters OPEN. First blackbox/source-list
attempt discarded; monolithic timeout and session-lock failures recorded.
Code Coverage/Full Linux DV signoff OPEN. Short-term task PR for Preston;
merge/delete only after review. Evidence: thermo5-final-exact-review.md.

## Previous execution state

## Current execution state: Consolidated thermo5; final coverage OPEN (2026-11-10)

PR #49/#50/#51 merged in dependency order. Verified product SHA:
635be681046b3ab7d6fdda7f4e9818d7226efd66, tree identical to PR #51.
37 remote branches deleted after ancestry/SHA/PR checks; 18 remain (five
long-term +13 legacy diverged). All13 legacy heads have pushed archive tags;
104/164 source reverse checks pass; evolved hunks remain to review, branches
retained. No blanket merge or force push.

Fresh unified compile and 586/586 replay PASS (582 legal, four expected-negative),
one Design/Test compile parent. Raw=zero-approved Adjusted: Branch526/637,
Cond664/849, Line3352/3796, Toggle92640/104480. Same-input What-if OPEN1161
=231 non-counter+930 counter. Legal assertions13 success, zero failure, two
q1_tail without attempts; three combined failures only expected-negative.
48 hardware /66 reference-model tests PASS. No new seeds or extra exact hits.

231 dispositions:109 EXCLUSION_CANDIDATE,122 OPEN; approvals=0. Native lookup
199 unique objects needing exact-vector review,24 ambiguous,8 missing.
11,419 source/ID/link checks pass;2,448 inherited root-cause group cells empty.
All930 legally reachable counter directions remain OPEN pending scope approval.
Code Coverage and Full Linux DV signoff OPEN; no official exclusions/exceptions.

Next: review evolved legacy hunks and minimal ports; resolve122 reachability
and32 native-mapping gaps; obtain real independent approvals. Work from clean
thermo5 with disposable task branches; no new Round-N branches.
Evidence: docs/verification/thermo5-consolidation-and-coverage-20261110.md
and docs/verification/data/thermo5-consolidation-20261110/.

## Previous execution state

## Current execution state: Thermo5 Round 21 root-cause closure (2026-11-10)

GitHub integration gate completed: authenticated account verified; 8a61798
uploaded to codex/thermo5-round21-resume. Draft PR #51 targets
codex/thermo5-round20-exact-bin-closure, preserving #49 -> #50 -> #51.
https://github.com/cwu766485-ctrl/dsm_ip/pull/51
No regression rerun, merge, exclusion approval or signoff change.


Blocked-B follow-up: directed register protocol/readback PASS, actual delta 0.
Exact line93 Formal proves the missing tuple unreachable (1 non-vacuous
assertion, 2 positive covers, 1 uncoverable cover; reset constraints recorded).
Native Condition21/vector011 bound; still PENDING independent approval.
No official exclusion; What-if remains 1161. Chinese local inventory is under
runs/coverage_status_zh/. See thermo5-round21-bstall-exact-review.md.


Latest queue milestone: eleven source-clock gap cycles before packet beat 32
produce legal single-entry pop+push in BOTH stages. Strict UVM event checks,
four-plane independent oracle, counters, drain and VCD PASS. Actual URG delta
+2 Branch/+14 Line/+2 Condition. Incremental Raw 526/637 Branch, 664/849 Cond,
3352/3796 Line, 92640/104480 Toggle. What-if OPEN 1161 = 231 non-counter +930
counter. Approvals/exclusions=0. Gap12 real-underflow failure excluded; gap10
functional PASS/target miss excluded. New strict runner checked. Product RTL
unchanged; final homogeneous replay and independent approvals still required.
Evidence: docs/verification/thermo5-round21-single-replacement-closure.md.
Counts in earlier entries below are historical incremental/baseline results.


Latest follow-up: one focused AXI-Lite address-return test adds eight exact
Toggle hits, with checked DECERR/OKAY and VCD witness. Incremental Raw Toggle
92640/104480; What-if OPEN 1179 = 249 non-counter + 930 counter. Approved=0.
Product RTL hashes unchanged; DV-only compile differs from frozen aggregate.
Incremental URG has no mapping diagnostics; homogeneous replay before final
signoff remains required. Full regression/Formal not rerun. Evidence:
docs/verification/thermo5-round21-address-return-closure.md. Earlier counts
below are the preserved homogeneous 584-Test baseline.


PR #50 base 818e1de. Five exact DPD Condition bins gained legal I-only/Q-only
witnesses; Condition Raw is 662/849. Product RTL/configuration unchanged.
All inherited 580 scenarios are rebuilt with one current compile parent;
four focused scenarios complete the 584-Test baseline. Legal and four expected-
negative inputs are separated for assertion reporting. One missing old oracle
file was reconstructed independently; its first failure is retained.

Raw/zero-approved Adjusted: Branch 524/637, Condition 662/849, Line 3338/3796,
Toggle 92632/104480; FSM 13/13 states and 22/22 transitions. What-if retains
1,187 open bins: 257 non-counter and 930 Counter. Approved exclusions and
exceptions=0. The 11,419 analysis candidates remain pending independent review.
Counter arithmetic (31 carry boundaries, wrap, async reset, hold) passes at
block level; deposited registers never contribute product toggle coverage.
Two scoped q1_tail metadata/reset Formal jobs PASS; full-chain transfer remains
open. Legal assertions: 13 success, zero failures, two q1_tail without attempts.
Combined three failures are confined to expected-negative runs.

Evidence: docs/verification/thermo5-tx-root-cause-closure-round21-20261110.md
and docs/verification/data/thermo5-r21/. Review proposals cover the AXI-Lite
Branch, four MAX_TAPS=1 Lines, and counter system acceptance. No reviewer has
approved them. PR #49 -> #50 -> Round 21 review order remains required.

Integration follow-up: uploaded a98a32d verified. Current URG native dump
identifies Blocks for DPD lines 61/80, but no separate objects for 62/81;
companion-line mapping stays OPEN. Reviewer addendum includes the queue
transition table, 257-bin source grouping and assertion/Formal obligations.
No new hits or approvals from this read-only follow-up.

Next: review Draft #51 after #49/#50; obtain real independent approval and
resolve native companion-line mapping;
close the remaining queue/handshake and counter/formal obligations. Never call this final signoff. XPM/GT/FPGA/board/RF remain outside scope.

## Previous execution state

## Current execution state: Thermo5 Round 20 exact-bin closure (2026-11-09)

Review branch `codex/thermo5-round20-exact-bin-closure` starts at PR #49 base
`49b9121a860c6b85057047c7696876df7f6cd740`. Product RTL is unchanged at
`fe315cabf058dd184b6d94ffa4ed3b5fb9916733` / aggregate SHA-256
`fc046317c99fe2a89b60f3ddeff1c7a0e178cd1c219349b942b7565fa7cec003`.
Product configuration remains Centered-Cubic x2+x2, EF2 ORDER=2 STEP=5120,
20-bit state, 32 chronological lanes, DPD_MAX_TAPS=1 Identity reset, AXI-Lite,
Generic FIFO.

Added optional source bubble probability and 32/64/96-beat packet selection to
the existing random packet test. The default path preserves legacy uniform
random-gap behavior. Replayed 21 R19 scenarios with the R20 compile and ran
five focused scenarios; all 26 VCS tests passed. The focused interpolator
seeds used PA stall/source-bubble probability 25% and packet lengths 32/64/96;
AXI-Lite register and legal CDC frame-end/drain checks passed. The DPD
saturation replay passed where its oracle applies. The combined Raw URG exact
delta was zero for Branch, Condition, Line, and Toggle; the 263 non-counter
targets remain open.

Fresh same-input URG results: Raw = zero-approved Official Adjusted = Branch
524/637, Condition 657/849, Line 3338/3796, Toggle 92632/104480. Strict
Analysis-only What-if maps one additional exact AXI-Lite default-response
Branch, leaving 1,192 bins (5 Branch, 84 Condition, 25 Line, 1,078 Toggle).
That one-bin exclusion is supported by a source-matching, zero-assumption,
zero-black-box prior Formal result but has no independent Reviewer approval;
official approvals/exclusions remain zero. The 371 official Waiver IDs remain
present (2 semantically Raw-hit-resolved, 369 pending review).

The R20 VDB manifest records the refreshed fingerprints: all 26 standalone
VDBs share the current Design VDB parent; the frozen Round 18 aggregate still
has a Round 16 parent. Thus the URG results are diagnostic and the aggregate
must be rebuilt/replayed before homogeneous final signoff. URG logs have zero
warning/error/mapping/checksum/scope diagnostics. Inherited Assertions remain
15 success, 3 failure, 4 uncovered, 2 without attempts (overlapping groups).
Full Product Regression and Formal were not rerun. The 930 Counter bins stay
in scope, with a reviewed acceptance proposal still open. **Coverage and Linux
DV signoff remain OPEN.**

Evidence: `docs/verification/thermo5-tx-exact-bin-closure-round20-20261109.md`
and `docs/verification/data/thermo5-r20/`, including the exact 263-bin, 1,192-
bin, and 930-Counter ledgers, test matrix, VDB manifest, and URG evidence.

Next: submit as an independent review PR stacked on PR #49. Do not merge,
approve the Analysis-only candidate, or claim signoff. Before official
closure, rebuild the frozen aggregate with the current parent; obtain real
Waiver approval; close exact remaining bins, Formal/Assertion, and full
regression obligations.

## Previous execution state: Thermo5 Round 19 non-counter coverage closure (2026-11-09)

The Round 19 report remains at
`docs/verification/thermo5-tx-final-code-coverage-round19-20261109.md` and is
superseded for current status by the Round 20 report above.

## Previous execution state: Thermo5 Round 18 targeted coverage closure (2026-11-09)

Review branch `codex/thermo5-round18-final-coverage-closure` starts at PR #47 source `f9275273ef2137c5c181cb5395cdd9f706dd4b90`; Product RTL remains unchanged at aggregate SHA-256 `fc046317c99fe2a89b60f3ddeff1c7a0e178cd1c219349b942b7565fa7cec003`. Product compile fingerprint is `e723c226349f61a5f150e193f578995af02452dcfdea473ac2b79ecfe0eccca7`.

A legal AXI-Lite non-Identity one-tap DPD saturation test passed on 65,632 output words and 1,172 56-word frames. The independent Python oracle matched all 16 lane sample/saturation counters, all four PA planes were bit-true, queues drained, and early/final underflow were zero. A post-drain STATUS read checked the independently predicted lifecycle bits after the settling window. The 553→554 Test-VDB Raw delta is 430 exact Toggle hits: 80 sample-count, 350 saturation-count, zero other.

Actual Full64 URG was rerun on the same VDB manifests for Raw, zero-Waiver Official Adjusted, and strict Analysis-only What-if with 11,405 and 11,418 candidates. Official remains Raw because approvals=0 and exclusions=0: Branch 524/637, Condition 657/849, Line 3338/3796, Toggle 92568/104480. After exact mapping of 9 Branch and 4 Line candidates, Analysis-only What-if leaves 1,257 bins (Branch 6, Condition 84, Line 25, Toggle 1,142). It is not official signoff.

Review packets retain all 371 official Waiver IDs (367 matched pending, 2 pending outside the old set, 2 resolved by Raw hit) and group 11,418 candidates by seven root causes. No candidate is approved. There are 115 remaining non-toggle bins (113 UNKNOWN, 2 DEFENSIVE_NEGATIVE), 496 sample-count counter toggle directions, 498 saturation-count directions, and 148 other data toggle directions. The two 32-bit counters stay in scope; no product-lifetime bound supports excluding their high bits. No dead RTL was established or removed.

Evidence/report: `docs/verification/thermo5-tx-final-code-coverage-round18-20261109.md` and `docs/verification/data/thermo5-r18/`. Python reference suite is 66/66, hardware/coverage tool suite 47/47, and targeted VCS test PASS. Full product regression and Formal were not run; the inherited URG assertion summary still has 3 FAILURE and 2 UNCOVERED. **Coverage and Linux DV signoff remain OPEN.**

Next: publish this evidence as an independent-review PR targeting `thermo5`; do not mark final signoff or activate Waivers without real Reviewer approval. After review, target the 115 control bins and counter/data toggle groups by Exact Bin, rerun Formal/Assertion obligations, then perform a clean final product regression and official Raw/Approved Adjusted URG.

## Previous execution state: Thermo5 Round 17 final residual review (2026-11-09)

The final residual review is documented in `docs/verification/thermo5-tx-r17-final-residual-coverage-review-20261109.md`. It strictly applied all 2,448 new EF2/Active-Tap exact candidates in Analysis-only URG. On the frozen 1-Design +551-Test input, the combined What-if residual is 1,766 bins; two directed UVM Test VDBs added 66 exact Raw Toggle hits, leaving 1,700 bins on the 1-Design +553-Test incremental set. The full ledgers and input/log hashes are in `docs/verification/data/thermo5-r17/analysis_only/round17_supplemental_urg_evidence.json`.

The 1,700 remaining bins comprise Branch 15, Condition 84, Line 29, Toggle 1,572. All remain OPEN. 1,685 are still classified UNKNOWN; 10 have static-review CONFIG_UNREACHABLE labels, 3 STATIC_UNREACHABLE, and 2 DEFENSIVE_NEGATIVE_ONLY, none independently approved or excluded. Sample-count high bits remain in-scope absent a product lifetime bound; DPD saturation-count reachability is unresolved. No product RTL was removed or modified.

The official 371-row Waiver CSV is unchanged; all are pending, approved Waivers=0 and official Exclusions=0. The 2,448 new candidates are pending independent review. Official Adjusted therefore remains Raw. URG assertion counts are still 13 SUCCESS, 3 FAILURE, and 2 UNCOVERED; Formal obligations were not rerun. **Linux DV signoff remains OPEN.**

Fresh targeted UVM tests passed: long AXI-Lite-controlled stream (seed 271030, 8,232 core words) and register access (seed 271032). The long finite-source test recorded 70 post-source underflow cycles and zero early-underflow cycles; it was not reported as zero underflow. Full product regression and Formal were not rerun. PR #47 remains a review branch; this is an intermediate coverage result, not final signoff.

Next: independently review the exact 2,448 candidates and keep approvals external; then close or formally assess exact residual groups. Prioritize the 84 Conditions, 15 Branches, 29 Lines, 148 other Toggle bins, and clarify the Counter/saturation proof scope. Do not bulk-add random seeds, weaken assertions, broaden Exclusions, or claim 100% from Analysis-only output.

## Previous execution state: Thermo5 Round 17 remaining-bin review package (2026-11-09)

The historical 4,214-bin report remains `docs/verification/thermo5-tx-r17-remaining-uncovered-bin-report-20261109.md`; it records the 551-Test What-if result before the new 2,448 candidate batch. It is superseded by the final residual report above for current What-if counts. The preceding precise-exclusion report and static review remain historical evidence and are linked from the new report.

## Previous execution state: Thermo5 TX Round 17 static reachability audit (2026-11-09)

PR #47 remains Draft/Open against `thermo5` (base `7708d0eb9a2128942ff802202c0d1716c8c11f8b`). This review started from local PR commit `a33894e445df07c91899bc76104ffb39a8a656e9`; Product RTL is unchanged at aggregate SHA-256 `fc046317c99fe2a89b60f3ddeff1c7a0e178cd1c219349b942b7565fa7cec003`, compile fingerprint `e723c226349f61a5f150e193f578995af02452dcfdea473ac2b79ecfe0eccca7`, and 97/97 source hashes match the compile-parent manifest.

Static review of all 13,171 semantic exact-bin rows classifies 138 `STATIC_UNREACHABLE`, 8,832 `CONFIG_UNREACHABLE`, 2 `DEFENSIVE_NEGATIVE_ONLY`, and 4,199 `UNKNOWN`; no `TRUE_DEAD_CODE`, established `REACHABLE_UNTESTED`, or reproducible `TOOL_OR_MAPPING_ISSUE` was identified. “No reachable row established” does not resolve the UNKNOWN set. All 8,970 structural/configuration candidates remain unapproved; reviewer approvals=0 and official exclusions=0. The exact-bin CSV now carries a per-row rationale, trace references, and trace-completeness status; UNKNOWN rows remain explicitly incomplete/open. Generated ledgers and hashes are indexed by `docs/verification/thermo5-tx-static-reachability-review-20261109.md` and `docs/verification/data/thermo5-r17/static_reachability_review/thermo5_tx_static_reachability_review_manifest.json`.

Last recorded same-input Raw and zero-exclusion Adjusted URG remains Branch 524/637, Condition 657/849, Line 3338/3796, Toggle 92072/104480, FSM states 13/13 and transitions 22/22. Actual What-if URG is NOT RUN: the exact 1-Design +551-Test VDB set identified by manifest SHA `e0f306b30b206df08b6c37991c940d855e4e03d0659640d38c066b4b6897b509` is absent from available workspaces and GitHub workflow runs have no artifacts. Do not substitute another VDB set or report arithmetic projection as Adjusted Coverage.

No RTL, algorithm, product parameter, Formal harness, official Waiver, or Exclusion changed. VCS smoke failed before compile: the default launcher selected a missing `linux/bin/vcs1`; `VCS_ARCH_OVERRIDE=linux64` then reported the WSL2 kernel unsupported. No targeted test or new URG hit is claimed. Next: run this directed campaign on a supported licensed Linux host; obtain/rebuild the exact frozen VDB set; independently review the per-bin candidate package; then produce same-VDB Raw/Analysis-only What-if URG. Plan minimum witnesses only against the 4,199 UNKNOWN rows, stopping any campaign without exact new hits. Linux DV signoff remains OPEN.

## Previous execution state: Thermo5 TX Round 17 DPD Identity closure (2026-11-09)

PR #47 remains Draft/Open, based on `thermo5` `7708d0eb9a2128942ff802202c0d1716c8c11f8b`; local source tree `2e4e2f583eba13338171a024b01eca090eaf5e13` matches the remote PR tree. Product RTL hash and parameters are unchanged. The official VC Formal Identity runner (`--auto-lemmas`) reached 1/24 assertions PROVEN, 23 INCONCLUSIVE, 4/4 original Covers, zero black boxes and no SAT counterexample; the runner gate correctly returned INCONCLUSIVE/FAIL. Separate local S7–S10 proofs are not accepted as full composition because a transfer replay was inconclusive and the automatic composition did not reproduce them. New report/evidence: `docs/verification/thermo5-tx-dpd-identity-stage7-10-formal-closure-20261109.md` and `docs/verification/data/thermo5-r17/final_closure_audit/thermo5_tx_r17_identity_stage7_to10_formal_followup_20261109.json`.

Last same-manifest coverage remains Branch 524/637, Condition 657/849, Line 3338/3796, Toggle 92072/104480, FSM 13/13 states and 22/22 transitions; 13,171 code bins remain open. Waivers: 2 resolved by Raw hit, 369 pending review, 0 approved, 0 exclusions. Full Linux DV signoff remains OPEN. Next work is reproducible staged proof binding and root-cause analysis for q-saturation/arbitrary-stall properties; no new random campaign or official URG merge is justified by this Formal-only update.

## Previous execution state: Thermo5 TX Round 17 final closure audit (2026-11-08)

Latest follow-up is based on `thermo5` HEAD `7708d0eb9a2128942ff802202c0d1716c8c11f8b`; Product RTL and product parameters are unchanged. A new Formal-only Harness change adds 14 S0–S6 I/Q alignment Lemmas. VC Formal proved all 14 non-vacuously and then proved the gain-identity Lemma through staged composition. The final arbitrary-stall payload/no-saturation/saturation-count goals remain INCONCLUSIVE (no SAT counterexample); full-chain Identity stays OPEN. A one-test AXI-Lite register-access VCS/URG smoke passed on this HEAD, but it is not a full regression or the 551-Test official URG rerun. Details: `docs/verification/thermo5-tx-final-closure-round17-20261108.md` and `docs/verification/data/thermo5-r17/final_closure_audit/thermo5_tx_r17_identity_formal_followup.json`.

The PR #46 checkout `codex/thermo5-round16-coverage-closure` was reverified at source HEAD `4d92ecb8467b095b50478065e29e9646f2cff27e`, based on `thermo5` `fe315cabf058dd184b6d94ffa4ed3b5fb9916733`. Product RTL aggregate SHA-256 remains `fc046317c99fe2a89b60f3ddeff1c7a0e178cd1c219349b942b7565fa7cec003`; compile fingerprint `e723c226349f61a5f150e193f578995af02452dcfdea473ac2b79ecfe0eccca7`; 95/95 compile input hashes match. Product remains Centered-Cubic x2+x2, EF2 ORDER=2 / STEP=5120 / 20-bit, DPD_MAX_TAPS=1 Identity reset, AXI-Lite, Generic FIFO.

Tool availability is **PASS** in Rocky 8.10 / WSL2. VCS `V-2023.12-SP1_Full64`, URG `V-2023.12-SP1` and CovDB 13.1 run in 64-bit mode. The earlier kernel blocker was a mistaken conclusion caused by URG's default 32-bit support-directory probe; use `urg -full64` and VCS `-full64`. No `VCS_ARCH_OVERRIDE` is required. VC Formal is `V-2023.12-SP2`.

Fresh checks on this source passed: Generic FIFO and AXI-Lite product UVM; DUT hierarchy AXIL coverage suite; System Random 110/110 (seeds 720000–720099 and long seeds 820000–820009); DPD/gain/profile 60/60; COMMIT-boundary/PA-stall 2/2; Reset/Pending-COMMIT 8/8; STOP/Drain/Restart (2 packets, 112 ordered PA words); Unified SV scoreboard mutations 6/6; Python oracle unit tests 64/64; reset-only Formal smoke (3 assertions proven, 4 covers reached, one modeled collision cover uncoverable, 0 black boxes). Details and reproduction commands: `docs/verification/thermo5-tx-r17-wsl-vcs-reverification-20261108.md`.

Raw and zero-exclusion Adjusted URG were regenerated from the same manifest: one current Design VDB + 551 Test VDBs (362 carry-forward, 189 freshly generated). The VDB manifest SHA-256 is `e0f306b30b206df08b6c37991c940d855e4e03d0659640d38c066b4b6897b509`; all 95 compile input hashes matched. Branch 524/637, Condition 657/849, Line 3338/3796, Toggle 92072/104480; FSM states 13/13 and transitions 22/22. There are 13,171 open code bins. Fresh VDBs added zero exact DUT code hits over the 362-test baseline. Approved Waivers=0 and active Exclusions=0, so Adjusted equals Raw.

The final property audit classified the 3 DUT URG Failure rows: the CDC alignment assertion and both stage `q1_tail` assertions fire only in expected-negative illegal-frame tests whose checker/reset recovery passes. The 2 `q1_tail` URG Uncovered rows overlap those same assertions because no legal successful attempt was recorded. A scoped legal-frame metadata proof makes the antecedents uncoverable in its 56-sample schedule, but omits FIFO/DPD composition, so product obligations remain OPEN. The current-source DPD Identity monolithic runner has one PROVEN and four INCONCLUSIVE assertions with no SAT counterexample; a new 14-property S0–S6 I/Q alignment decomposition proves all 14 non-vacuously and proves the gain identity Lemma, but the final payload/arithmetic/saturation goals remain INCONCLUSIVE under arbitrary stalls. A no-stall leaf decomposition proves 5/5 but does not cover arbitrary backpressure. Outstanding Counter and COMMIT lifecycle remain OPEN. The current AXI-Lite Active-Tap runner correctly fails closed with 4/6 assertions proven and 2 inconclusive. No Waiver was approved, no `.el` exclusion applied, and no XPM/GT Wizard, Vivado timing/PPA, FPGA, RF or physical QAM256 validation ran.

The Waiver audit now compares the product compile fingerprint and Waiver-audit fingerprint according to their separate schemas, then validates product source hashes, compile manifest, VDB inventory and URG report binding. The official inventory has 371 unique IDs: 2 `RESOLVED_BY_RAW_HIT`, 369 pending (361 ELIGIBLE, 4 NEEDS_REPROOF, 4 UNRESOLVED); 0 reviewer approvals and 0 exclusions. All 369 pending rows map to one exact current Raw gap and all 371 source hashes match. A new Pair-1 ledger binds all 8,192 Toggle candidates to the 551-Test VDB manifest while retaining pending approval. The 189 fresh VDBs still add zero exact DUT code hits.

A 9-job scoped VC Formal batch also ran at docs-only HEAD `e5437af88232a743e6097f1d50734152683db933` with the same RTL hashes. The unbounded 32-bit DPD counter transition harness passed 35 assertions and 4 Covers; CDC residual/data-empty/end, EF2 pair/product-parameter, and frame-tail metadata/reset jobs passed within their harness scopes. The DPD Identity job returned only 1/5 required assertions PROVEN and failed the runner gate; its arithmetic identity claim remains OPEN. No Formal Cover was added to URG. Exact job statuses, property lists and log hashes are in the current Round 17 evidence manifest.

**Decision: full Linux DV signoff remains OPEN (`RAW_100_OPEN`).** Raw equals zero-exclusion Adjusted: Branch 524/637, Condition 657/849, Line 3338/3796, Toggle 92072/104480; 13,171 exact bins remain. The detailed root-cause, waiver and assertion audit is `docs/verification/thermo5-tx-final-closure-round17-20261108.md`; machine evidence is under `docs/verification/data/thermo5-r17/final_closure_audit/`. PR #46 was merged into `thermo5` as an intermediate evidence snapshot at `76f485d370c89493c46098b142ffad64544b2cfc`; this is not final signoff. Next work is independent review of exact candidate mappings and proof decomposition / directed stimulus against Exact Bin IDs, not broad random seeds. Do not report FPGA/physical signoff.

Machine evidence/hash inventory: `docs/verification/data/thermo5-r17/thermo5_tx_r17_wsl_vcs_reverification.json`. Run outputs remain ignored under `runs/thermo5_r16_gate1_20261108/` in the isolated worktree.

The previous snapshot below records the state before the 64-bit tool mode was corrected; its VCS/URG-blocked statement is superseded by this current execution state.

## Previous execution state: Thermo5 TX Round 16 coverage closure (2026-11-08)

PR #45 is already merged into `thermo5` at `fe315cabf058dd184b6d94ffa4ed3b5fb9916733`. Product configuration remains Centered-Cubic x2+x2, EF2 ORDER=2 / STEP=5120 / 20-bit, DPD_MAX_TAPS=1 Identity reset image, AXI-Lite, Generic FIFO. Product RTL aggregate SHA-256 is `fc046317c99fe2a89b60f3ddeff1c7a0e178cd1c219349b942b7565fa7cec003`; the 95-source compile fingerprint is `e723c226349f61a5f150e193f578995af02452dcfdea473ac2b79ecfe0eccca7`.

Round 16 Raw and zero-exclusion Adjusted URG use one Design VDB + 362 Test VDBs, including all 240 Round 15 test VDB trees and 122 additional Test VDBs. VDB manifest SHA-256: `75b83f5b49a6fd180f3485f56066a7325a27825edc78284be2d83d24c6fd6fef`; path-free manifest SHA-256: `d457cd7eb89f8e607a3c18be6197d58982afe93186611dd5be9f76ccb60c4e34`. Branch 524/637, Condition 657/849, Line 3338/3796, Toggle 92072/104480; FSM states 13/13 and transitions 22/22. The 784 Round 15 Toggle hits are preserved. No new exact Raw Code Coverage bins were hit in the 122 added VDBs; 13,171 exact bins remain. No waiver is approved and no exclusion is active, so Raw equals official Adjusted.

The clean 369-row waiver set was revalidated against current exact bin IDs and current source hashes: 361 analysis candidates, four historical scoped Formal candidates, and four unresolved candidates; all remain pending. The official 371-row CSV still contains two bins already hit by Raw and needs reviewed `RESOLVED_BY_RAW_HIT` reconciliation. The malformed Round 15 refresh CSV is not used. A separate Pair-1 package maps 8,192 exact Toggle bins to 64 scoped Formal properties; it is pending independent review and excluded from official Adjusted. No `.el` exclusion was applied.

The fail-closed Coverage Gate was attempted after adding the 95-file source hash map and audit-tool hash. It exited 3 because the legacy zero-approval audit is not bound to the current official 371-row waiver CSV. This is **BLOCKED / NOT PASS**, not a coverage regression; the same-input Raw/zero-exclusion Adjusted URG figures remain unchanged. Do not claim Coverage Gate signoff until the current waiver inventory is reconciled (including two Raw-hit rows) and reprocessed by the formal waiver pipeline.

Generic FIFO and AXI-Lite product VCS, System Random 110/110, DPD/Gain/Profile 60/60, COMMIT-boundary/PA-stall 2/2, Reset/Pending-COMMIT 8/8, scoreboard mutations 6/6, and Python reference 64/64 passed. The two current-source q1_tail assertions still have zero legal attempts. AXI outstanding-counter Formal is INCONCLUSIVE; full-chain DPD Identity and COMMIT lifecycle remain OPEN. The EF2 product-parameter proof passes only its stated static-configuration scope.

**Decision: Linux DV signoff OPEN (`RAW_100_OPEN`).** Current coverage table, exact root-cause ledger, waiver review, Formal matrix, and 977-entry run-log hash manifest are in `docs/verification/thermo5-tx-round16-final-coverage-closure-20261108.md` and `docs/verification/data/thermo5-r16/`. Next: independent review of Pair-1/configuration-only candidates; targeted legal witnesses for the 25 open Branch and 192 Condition bins; then exact Line/Toggle and required Formal/Assertion closure. Keep unresolved items open. FPGA/XPM/GT/Vivado/physical QAM256 remain not run.

## Previous execution state: Thermo5 TX Round 14 targeted coverage and Linux signoff (2026-11-07)

PR #42 and PR #43 are integrated into `thermo5` as `42960c12cc381a7c58dddc501d4a851bbead13ec` and `253268f38783c37b3bbb19479654b236fff3f732`. Round 14 was run on tested product source `f22dad56f7cd56e94158cb86cdad04e3d11e489d` in `/tmp/dsm_ip_thermo5_round14`; PR #44 (`codex/thermo5-round14-coverage-closure`) is the open draft review branch. The current product compile fingerprint is `e723c226349f61a5f150e193f578995af02452dcfdea473ac2b79ecfe0eccca7`; RTL aggregate SHA-256 is `fc046317c99fe2a89b60f3ddeff1c7a0e178cd1c219349b942b7565fa7cec003`. No RTL, frozen algorithm, product parameter, VDB input set, or coverage denominator changed.

Fresh Linux runs and evidence are in `docs/verification/thermo5-tx-round14-targeted-coverage-signoff-20261107.md` and `docs/verification/data/thermo5-r14/`. Generic FIFO and AXI-Lite product regressions passed; System Random 110/110, DPD/Gain/Profile 60/60, randomized Reset/COMMIT 24+24, Python reference 64/64, hardware utilities 47/47, and direct SV Unified Scoreboard mutations 6/6 passed. The homogeneous coverage set contains one Design VDB and 232 Test VDBs, all matching the compile/configuration manifest. All 16 functional covergroups are 220/220 including two expected-negative-only bins; legal-applicable bins are 218/218 and both negative-only bins are separately hit.

Current DUT Raw and official Adjusted URG are identical because approved Waivers and active Exclusions are both zero: Branch 524/637, Condition 657/849, Line 3338/3796, Toggle 91288/104480; FSM states 13/13 and transitions 22/22. There are 13,955 exact open Raw bins. The source-linked Round 12 bin ledger was revalidated against 11 current RTL files with zero source-hash mismatches; it is carried forward, not represented as a newly exported per-toggle ledger. The Round 14 machine summary and 21-file product RTL audit are included in the evidence package.

Focused AXI-Lite configuration Formal passed four assertions with no assumptions or black boxes; three assertion checks were non-vacuous. Scoped DPD gap-counter and EF2 product-parameter proofs passed within their stated bounds. Full-chain DPD Identity remains INCONCLUSIVE, AXI outstanding-counter guard remains OPEN/INCONCLUSIVE, and both legal product `q1_tail` properties have zero legal attempts. These remain signoff blockers; negative tests intentionally exercise the associated defensive assertions in a separate campaign. No Waiver is independently approved, and the Formal results do not automatically exclude any URG bin.

**Decision: Linux DV signoff OPEN (`RAW_100_OPEN`).** Functional legal-applicable coverage and the recorded regression set pass; code coverage, required Formal/Assertion closure, and independent waiver review are not complete. Real XPM/GT Wizard, integrated CDC/RDC, Vivado timing/PPA, board/RF and physical QAM256 validation are NOT RUN.

**Next:** review exact 113 Branch and 192 Condition bins against legal tests and current source; then handle 458 Line bins and 13,192 Toggle bins by signal/root cause. Independently review the 369 pending waiver candidates without pre-approval; resolve DPD Identity, AXI outstanding-counter, and legal `q1_tail` obligations or submit a reviewed alternative acceptance policy. Keep PR #44 open until the evidence and reviewer decisions are complete; do not merge it as final signoff.

## Previous execution state: Thermo5 TX Linux DV Final Signoff Round 13 (2026-11-07)

## Historical execution state: Thermo5 TX Linux DV Final Signoff Round 13 (2026-11-07)

Working checkout: branch `codex/thermo5-round13-closure`, HEAD
`fd65aae8fead67b736205610e59d1f706088774a`. Product compile-source commit
`a03c2ddf2b997a3aff7ea54acdd2f6e2f6cdcce0`, fingerprint
`9f5e2d49d42795bb4b38f62b909cc690dcb726f1217efcdc4cd50029a0d4184a`.
Configuration remains Centered-Cubic x2+x2, EF2 ORDER=2 / STEP=5120 /
20-bit, DPD_MAX_TAPS=1 / Identity reset, AXI-Lite, Generic FIFO. Current
checkout revalidates all 97 compile-input hashes (0 mismatch). The same
homogeneous official coverage input is 1 Design VDB + 232 Test VDBs; all 3,040
VDB files match their manifest.

VCS V-2023.12-SP1_Full64, URG V-2023.12-SP1, VC Formal V-2023.12-SP2, and
Python 3.12.13 are operational under Rocky 8.10 / WSL2. Fresh Generic
Centered-Cubic/EF2 and AXI-Lite product regressions passed. System random
110/110, DPD/gain/profile 60/60, COMMIT-boundary/PA-stall 2/2,
reset-pending-COMMIT 8/8, direct SV scoreboard mutations 6/6, Python model
64/64, and hardware utilities 45/45 passed. These fresh build VDBs are kept
separate from official coverage; the Round 12 232-test VDB set is same-source
carry-forward evidence, not a claim that all 232 tests were freshly rerun.

Raw and official Adjusted URG were regenerated on the same validated VDB
manifest. Raw=Adjusted because approved Waivers=0 and Exclusions=0:
Branch 524/637, Condition 657/849, Line 3338/3796, Toggle 91288/104480;
FSM states 13/13, transitions 22/22. There are 13,955 Raw uncovered code bins.
A historical analysis-only What-if with 361 candidate exclusions leaves
13,594 open bins; it is not official Adjusted. Exact Raw inventory:
`docs/verification/data/thermo5-r12/thermo5-tx-coverage-open-bins.csv.gz`.

Four stale candidate properties have fresh current-source focused Formal
results PROVEN, but exact URG mapping and independent reviewer approval remain
pending. 361 other candidates remain pending review; four interpolator
candidates remain unresolved. No exclusion is active. Outstanding-counter
Formal remains INCONCLUSIVE; full-chain DPD Identity remains INCONCLUSIVE; two
legal `q1_tail` assertions at centered interpolator stages 1 and 2 remain
without legal attempts. Legal-only assertion URG has 13 successes and zero
failures; expected-negative assertion failures are isolated.

**Decision: Linux DV / Code Coverage signoff OPEN (RAW_100_OPEN).** Strict 100%
Adjusted coverage is not achieved. No product RTL or frozen algorithm changed.
Real XPM, GT Wizard, Vivado timing/PPA, FPGA, board/RF, and physical QAM256
signoff remain NOT RUN.

Detailed report:
`docs/verification/thermo5-tx-linux-final-signoff-round13-20261107.md`.
Machine-readable source/VDB/formal/regression and log-hash index:
`docs/verification/data/thermo5-r13/thermo5_tx_r13_final_coverage_manifest.json`.
Candidate review with current-source proof hashes:
`docs/verification/data/thermo5-r13/thermo5_tx_r13_final_waiver_reproof_review.csv`.
The initial Round 13 snapshot below has been superseded where it described the
tool environment and current run status; it remains as historical context.

## Superseded execution snapshot: Thermo5 TX Final Coverage Closure Round 13 (2026-11-07)

## Previous execution state: Thermo5 TX Linux DV closure Round 12 (2026-11-06)

Latest integrated `thermo5` base is `73577475230a9c4e51273ac7071437f0a7373d48`;
the tested closure branch is `codex/thermo5-linux-dv-signoff-closure` at
`a03c2ddf2b997a3aff7ea54acdd2f6e2f6cdcce0`, three verification-only commits
ahead. All 21 product RTL hashes match the integrated base. Product profile:
Centered-Cubic x2+x2, EF2 ORDER=2 / STEP=5120 / 20-bit, DPD_MAX_TAPS=1 with
Identity reset image, AXI-Lite, Generic FIFO. The 97-input compile manifest
fingerprint is `9f5e2d49d42795bb4b38f62b909cc690dcb726f1217efcdc4cd50029a0d4184a`.

Gate 1 Functional criteria PASS at this product SHA: 230 legal product tests
plus two separate expected-negative tests pass; Python reference tests are
64/64; legally applicable Functional Coverage is 436/436 across 16/16 groups;
the seven named system crosses pass; all 232 expected queues drain; and direct
SV Unified Scoreboard mutation detection passes 6/6. Legal assertion
regression has zero failures, with two `q1_tail` properties still uncovered
and without attempts.

Fresh same-input Raw/Adjusted URG: Branch 524/637, Condition 657/849, Line
3338/3796, Toggle 91288/104480, FSM states 13/13 and transitions 22/22.
Adjusted equals Raw because there are zero approved waivers and zero active
Exclusions. There are 13,955 open code-bin records grouped into 415 OPEN
root-cause tasks; the inherited plan says 416, so the task-ledger discrepancy
remains explicit. The fail-closed gate is `RAW_100_OPEN`.

Separate Round 12 What-if analysis (not official coverage/signoff) used the
same one Design VDB + 232 Test VDBs and a strict analysis-only `.el` containing
361 exact candidate bins (normalized SHA-256
`9a4c29b2ec8ac8392057621a0d65f43fdd9a40abdda9140623e9a94702ee7fbb`). The final
Raw/Adjusted inventories were rerun and matched. URG reports show Branch 524/536,
Condition 657/741, Line 3338/3644, Toggle 91288/104480, FSM states 13/13 and
transitions 22/22. The remaining exact OPEN set is 13,594 bins: Branch 12,
Condition 84, Line 306, Toggle 13,192. GitHub has 371 waiver rows versus 369
local; the two remote-only rows are current Raw HITs, not missing candidates.
No official waiver status or exclusion changed. Full report:
`docs/verification/thermo5-tx-round12-waiver-what-if-20261106.md`.

Waiver audit: two old candidates are archived as Raw hits; 369 remain PENDING
(361 configuration candidates, four Formal candidates, four stale-context
unresolved), 0 approved, 0 rejected. The generated `.el` has no active
directives. No independent Reviewer approval is recorded.

Formal: product AXI-Lite outstanding saturation/underflow run is
INCONCLUSIVE (all five assertions and both guard Covers unresolved at effort
limit). The separate DPD counter budget proof passes in its scoped harness.
DPD Identity arithmetic/output-under-stall proof passes in its scoped leaf
harness, but excludes config mailbox/CDC/full TX chain. COMMIT → Pending →
Apply → ACK → DONE and full-chain DPD Identity remain OPEN. Do not infer FPGA
or physical signoff: real XPM/GT Wizard, integrated CDC/RDC, Vivado PPA/timing,
board/RF and physical QAM256 were not run.

Full report and machine evidence:
`docs/verification/thermo5-tx-linux-final-closure-round12-20261106.md` and
`docs/verification/data/thermo5-r12/`. VDBs and tool logs are under ignored
`runs/thermo5_linux_dv_signoff_gate1/source_a03c2/`.

Next: review the 361 What-if candidates and the 13,594-bin root-cause ledger;
start with the 12 remaining Branch bins, then targeted Conditions and Lines.
Audit the 8,312 fixed-configuration Toggle candidates before proposing any
exact exclusions; keep the high-counter and 130 CDC residual Toggle bins
open pending stimulus or reachability evidence. Reconcile the 415/416 task
count, obtain independent exact-bin waiver approval, and split the outstanding
counter proof into product-bound lemmas without strengthening legal stimulus
assumptions. Keep full-chain Commit/DPD and the two `q1_tail` attempts open.

## Previous execution state: Thermo5 Branch Consolidation (2026-11-06)

`thermo5` now contains PR #40 and #41. PR #40 merged as
`f8b14df743eeb6facfd0378b402f1670a6cf9b0f`; PR #41 merged as
`8fddad5ba59814d9a0b95a9d94b88e7036efc16f` (tree
`76b082af1c94a1082f3c68cc64fa42c1b63c6838`). PRs #27–#39 were commented as
superseded by the integrated snapshots and closed. Their remote branch refs
remain intact and recoverable; the available GitHub connector has no branch
ref deletion operation.

The branch/patch audit and final post-merge record are in
`docs/verification/thermo5-branch-consolidation-audit-20261106.md`,
`docs/verification/thermo5-branch-consolidation-postmerge-20261106.md`, and
their adjacent JSON manifests. All 404 paths touched by PR #27–#39 are present
in the final tree; 278 blobs match exactly and 303/404 reverse-patch checks
pass. The remaining 101 files evolved and are not mechanically proven by the
original patches; their refs remain recoverable. Parallel PR #36/#37 Formal
changes were reviewed with their inconclusive/scoped limits preserved. The
independent dirty Formal worktree and stash are unchanged.

The requested post-merge Linux matrix passed from the exact product source
SHA: Generic FIFO and AXI-Lite VCS, System Random 110/110, DPD/Gain/Profile
60/60, randomized Reset 24/24 and COMMIT 24/24, and Python 64/64. All 96
compile-input file hashes and all 21 product RTL hashes match the final
merged source; the compile fingerprint is
`08e62a87420ee9a9acce7724d2cca3c909f8cb7265dac22563522ac97a74b300`.

The retained same-manifest Raw/Adjusted URG remains valid for this unchanged
source fingerprint: Branch 524/637, Condition 657/849, Line 3338/3796,
Toggle 91112/104480, FSM states 13/13 and transitions 18/22. Legal applicable
Functional Coverage is 436/436 and all seven named system crosses remain
closed. Waivers remain 371 pending, 0 approved, 0 active exclusions; the gate
is still `RAW_100_OPEN`. Counter Formal remains INCONCLUSIVE; scoped
frame-tail/DPD evidence does not close full-chain proof. Direct SV scoreboard
mutation, real XPM/GT Wizard, Vivado PPA/timing, and physical RF/QAM256 remain
open or not run. No RTL or frozen algorithm changed during consolidation.

No force push or remote branch deletion was performed. The five independent
long-lived/history branches remain preserved: `main`, `thermo5`, `thermo3`,
`dsm`, and `dv-de-portfolio-20261006`.

## Previous execution snapshot: TX Final Verification Convergence Round 11 (2026-11-06)

Working branch `codex/thermo5-final-verification-round11`; local simulation source commit `d823654cba715e9093bb8cc08e6d819e8ae1365f`; the published code commit
`cd9532a7d805f2f60250f2ef687a15711a9c485e` has the identical source tree `244b49c4daf1561806d7f02d6dfb560227757571` and is directly stacked
on PR #40 HEAD `330815a5db5a26af50de81aff0c304dea714ead3`. PR #40 remains
Draft/Open and unmerged. Its 266 changed paths include all 255 unique paths
from PRs #27–#39. Product RTL, frozen TX algorithm, RX, and AI-DPD are unchanged.

Product profile: Centered-Cubic x2+x2; EF2 ORDER=2, STEP=5120, 20-bit state;
DPD_MAX_TAPS=1 with Identity reset image; AXI-Lite; Generic FIFO. VCS
V-2023.12-SP1_Full64, URG V-2023.12-SP1, VC Formal V-2023.12-SP2_Full64,
Python 3.12.13. The 96-file compile-input fingerprint is
`08e62a87420ee9a9acce7724d2cca3c909f8cb7265dac22563522ac97a74b300`; all
listed compile files and all 21 Product RTL files match the current source.

Status:

- **Source and regression baseline: PASS for the stated package.** Fresh Generic
  FIFO and AXI-Lite product VCS suites passed. System Random passed 110/110;
  DPD/Gain/Profile 60/60; randomized Reset/COMMIT 24/24 each; Python tests
  64/64. The previous 195-path/193-test discrepancy is resolved: two inputs
  were design VDBs, not test VDBs. Current coverage uses 449 test VDBs plus one
  fresh design VDB. 231 retained test VDBs match the current compile-input
  fingerprint; 218 test VDBs are from fresh current-source campaigns.
- **Named Functional Coverage crosses: PASS.** All seven crosses are closed at
  60/60, 2/2, 4/4, 1/1, 1/1, 1/1 and 1/1. Source-gap/PA-stall/FIFO-full and
  RUN/prefill/source-gap use `(Epoch, Packet ID)` state. STOP/TLAST/Drain
  requires strict STOP < accepted TLAST < Drain. Cross-packet and TLAST-before-
  STOP negative checks passed. Legal applicable bins are 436/436; 16/16 groups
  report 100%.
- **Unified Scoreboard: PARTIAL.** Source/CDC metadata and indexing, all 32 EF2
  lanes, configuration event causality, Reset Epoch clearing, and drain checks
  are implemented/exercised. Offline Python mutation tests pass for missing,
  duplicate, reordered, wrong-Frame-ID and early-Apply traces. Direct SV
  Unified Scoreboard mutation injection remains OPEN.
- **DUT Code Coverage: OPEN.** Same-manifest Raw and Adjusted are identical:
  Branch 524/637, Condition 657/849, Line 3338/3796, Toggle 91112/104480,
  FSM states 13/13 and transitions 18/22. 14,135 records remain OPEN across
  416 root-cause tasks. Waivers: 371 PENDING, 0 APPROVED, 0 rejected, 0 active
  exclusions. Gate remains `RAW_100_OPEN`.
- **Assertions/Formal: OPEN.** Legal-only URG: 13 successes, zero failures, two
  uncovered and two without attempts. Both no-attempt properties are the
  centered interpolator `q1_tail` assertion at line 310. Expected-negative
  URG separately records three checker-confirmed RTL assertion failures.
  Focused AXI-Lite cfg Formal passes 4/4 assertions with zero assumptions and
  black boxes; outstanding-counter assertions/target Covers remain
  INCONCLUSIVE. Scoped `q1_tail` and DPD Identity evidence does not close Raw
  bins or prove the full chain. No INCONCLUSIVE result is waived.
- **Outside Linux / NOT_RUN:** real XPM and GT Wizard simulation, Vivado routed
  timing/PPA/power, physical RF and QAM256 BER.

Round 11 report and machine-readable source, VDB, coverage, Formal, assertion,
waiver, and log-hash evidence:
`docs/verification/thermo5-tx-final-verification-round11-20261106.md` and
`docs/verification/data/thermo5-r11/thermo5-tx-final-verification-round11-20261106.json`.
Raw logs, VDBs, and full URG trees remain under ignored `runs/`.

PR #41 is open as a Draft stacked on PR #40 and is mergeable; it has not been
merged. Next, review direct SV scoreboard mutation checks, reachable code-bin
closure, counter guard Formal, full-chain DPD Identity Formal, and independent
review of any exact waiver candidate. Do not call this a final Linux, FPGA, or
physical signoff.

## Previous execution snapshot: TX final integration and staged Oracle (2026-11-04)

Working branch `codex/thermo5-final-integration` now has implementation commit
`7e1ab1930921be1b293d8c59323611ef0b3f9359`, based on integrated branch head
`d2b5a1217707514d6d48047ff66f25f7c651000a`. The local cumulative branch
contains the recent UVM event-bus/unified-scoreboard and Formal/waiver changes.
It is not merged into or pushed to `thermo5`.

The independent Python monitor-trace Oracle now checks accepted CDC samples
against source AXIS transactions, reconstructs the 32-lane EF2 input from
source/frame configuration and checks it, then checks four-plane PA output.
It does not use DUT internal DSP values to build expected data. On the retained
product-profile traces, 228/228 replays passed: 13,328 CDC words, 13,328 EF2
words and 13,328 PA words matched; zero unexpected underflows. Python tests
passed 61/61. Fresh VCS V-2023.12-SP1 Generic-FIFO core and AXI-Lite product
regressions passed at this source SHA; exact commands and log hashes are in
`thermo5-tx-final-integration-20261104.md` and its JSON evidence.

Roadmap status:

- **P0 PASS locally:** one reproducible integration SHA and fresh product
  regressions. Upstream branch integration is not performed.
- **P1 PARTIAL:** UVM has a transaction event bus, epoch/index-aware
  scoreboard and CDC source checker; the independent Python replay now checks
  CDC, EF2 and PA stages. EF2 numeric prediction is offline rather than in a
  live UVM expected queue, so the requested unified online stage checker is
  still open.
- **P2 PARTIAL:** the 110-seed system suite and separate DPD, COMMIT and reset
  campaigns pass, but do not form a complete Cartesian system-cross matrix.
  DPD is Identity in the 110-seed baseline, and the long-frame STOP plus PA
  stall pairing remains an unresolved testbench deadlock.
- **P3 OPEN:** Raw/Adjusted DUT coverage is 524/637 Branch, 657/849 Condition,
  3338/3796 Line and 91112/104480 Toggle; no waivers are approved and the
  gate remains `RAW_100_OPEN`. Two legal `q1_tail` DUT assertions remain
  unattempted. Outstanding-counter and full-chain DPD Identity Formal remain
  inconclusive/open. The current Raw URG functional audit passes 412/412
  legal-product rows (206 distinct bins, 13 groups); the new system cross
  matrix is still partial. No real XPM, GT Wizard, FPGA timing/PPA or physical
  RF signoff was run.

The detailed snapshot records Raw and Adjusted as identical, 371 pending waiver
candidates, exact assertion separation, Formal scope, mutation outcomes, and
all remaining boundaries. Do not describe this as complete FPGA or TX
signoff. Next: close the online EF2 expected queue and unresolved legal
scenario pairing, then continue exact-bin coverage/Formal/waiver review. The
source-level status and evidence index are in
`docs/verification/thermo5-tx-final-integration-20261104.md`.

## Previous execution state: TX UVM observation event bus (2026-11-04)

Started from PR #38 head `184c68b6d704998f5126a75a8f86d7577bb69a1a` on the
independent branch `codex/thermo5-tx-platform-observation`. Implementation
commit `8a70597245a7ff18fd7eabb1bda714d0974be4f5` adds passive CDC, DSP, and
EF2-input observers and a typed UVM event bus carrying accepted AXIS, AXI-Lite,
PA, and internal observation events to Functional Coverage and JSONL Trace.
The Control Agent is now referenced by the Virtual Sequencer. No product RTL,
default algorithm, RX, AI-DPD, or FPGA implementation changed.

VCS V-2023.12-SP1 product-config compile and the AXI-Lite random-packet test
passed at seed 491802: UVM errors/fatals 0, source/CDC/EF2/PA counts
32/56/56/56, Register Predictor mismatches 0. The JSONL Trace replay passed
56/56 PA words with zero underflow; the Python suite passed 60/60. Evidence:
`thermo5-tx-observation-bus-round1-20261104.md` and its JSON manifest.
The non-AXI bit-true test also passed at seed 491803 with 56/56 PA words
matched by the existing static scoreboard and matching event-bus counts.

This is a partial platform milestone. The online dynamic expected queue and
stage-by-stage independent checks are still open. The existing PA Scoreboard
still checks the static bit-true vectors; the Python model remains offline.
Legacy configuration/status Trace sampling is not yet fully routed through
the event bus. The one-test event-kind coverage is not a product coverage
signoff. Continue with a transaction/epoch manager and independent expected
queue before expanding scenario Cross Coverage.

## Previous execution state: Thermo5 TX Linux coverage/formal closure (2026-11-03)

The product remains frozen at RTL source SHA
1236d49c72360aa62e316aea147528d93a1b3705: Centered-Cubic x2+x2, EF2
ORDER=2/STEP=5120/20-bit state, DPD_MAX_TAPS=1 with Identity reset image,
AXI-Lite and Generic FIFO. No RX, AI-DPD, product RTL/algorithm or Vivado
physical implementation work is in scope.

The two focused Condition Formal dispositions are published as Draft PR #33,
`codex/thermo5-tx-focused-condition-formal-closure`, stacked on PR #32 head
`96ac24b622a1d21b344de79e4d19adc555ee6a92`. PR #33 remains unmerged.

The scoped 16-lane DPD vector output stall-hold proof (33/33 assertions, 17
non-vacuous, 3/3 Covers) is the subject of Draft PR #34,
`codex/thermo5-tx-dpd-payload-hold-formal`, stacked on PR #33 and not merged.

Draft PR #36 is a separate outstanding-counter follow-up stacked on PR #35.
Its product-bound outstanding-counter
properties and exact saturation/underflow guard Covers remain INCONCLUSIVE;
the two Raw Branch records remain OPEN and are not waived.

Draft PR #38, `codex/thermo5-tx-cdc-data-empty-formal`, is stacked on PR #37
and not merged. On
clean code SHA `dffcd94f95ed6dd455dd892b49391e102594cb4b`, VC Formal proved the
exact `0/1/1/1/1` Condition tuple at
`dsm_axis14_to_core8_cdc.sv:113` unreachable because the production Generic
FIFO defines `rd_valid = !rd_empty`. Source acceptance, nonempty FIFO data and
`core_data_empty` Covers were reached; the exact tuple Cover was uncoverable.
The Raw bin remains visible and unhit; no URG or denominator change was made.
No waiver is approved and no exclusion is active. Report and hashes are in
`thermo5-tx-cdc-data-empty-formal-20261103.md` and its JSON evidence.

Draft PR #37, `codex/thermo5-tx-frame-tail-condition-formal`, is stacked on
PR #35 and not merged. On clean verification-source SHA
`2715b7a99042b3cd261884e53a82f287fe243ec6`, VC Formal V-2023.12-SP2 passed a
composed two-stage centered-cubic metadata proof and a separate runtime-reset
proof. The two exact reset-low line-309 Condition Covers are uncoverable with
non-vacuous reset-empty assertions and queue-full/runtime-reset witnesses. The
stage-2 active line-309 Condition Cover is uncoverable in the composed
interpolator chain under the 56-sample DSP-frame / 448-sample packet contract,
with non-vacuous frame-start, packet-end, tail and output Covers. The composed
proof omits the intervening elastic FIFOs and DPD pipeline, so all three Raw
rows remain present and OPEN pending independent waiver review; no `.el`, Raw
or Adjusted change was made. Exact mapping, commands and hashes are in
`thermo5-tx-frame-tail-condition-formal-20261103.md` and its JSON evidence.
It proves the vector leaf protocol only; full-chain DPD Identity remains OPEN.

A follow-up branch `codex/thermo5-tx-dpd-identity-stall-formal` is stacked on
PR #34 and is being published as a separate Draft PR. On clean Formal-input
commit `e21c1ece205b633809e1dfd84d275936294b6378`, a composed production
`dpd_memory_poly` proof verifies the one-tap Q14 Identity datapath under
arbitrary output stalls: 41/41 internal base lemmas and 4/4 final output,
latency, and saturation assertions prove; 4/4 endpoint/stall/recovery Covers
are reached. The single legal source payload-hold assumption is non-vacuous;
there are zero black boxes and zero selected setup violations. This remains a
DPD leaf proof: AXI shadow/COMMIT, mailbox, CDC, pending/active epoch, and full
TX composition remain OPEN. Full detail and hashes are in
`thermo5-tx-dpd-identity-stall-formal-20261103.md` and its JSON evidence.

### Current Raw/Adjusted coverage

The latest same-list Raw/Adjusted URG report uses one design VDB and 247 unique
test VDB trees: 243 legal positive, two expected negative, and two additional
legal directed cases. It is retained mixed-provenance evidence, not 247 fresh
runs from one verification-source SHA. The prior STATUS-mismatched 16-point
gap sweep is excluded. Raw equals Adjusted: approved waivers=0 and active
Exclusions=0. Results are Branch 525/637, Condition 658/849, Line 3351/3796,
Toggle 84340/104480, FSM states 13/13, transitions 17/22, and legal applicable
functional bins 392/392. The gate remains RAW_100_OPEN. The 20,893-record
open-bin snapshot has two subsequent exact reachability dispositions; 20,891
other code records remain OPEN. Raw/Adjusted hits and denominators are
unchanged, and no code-coverage delta was gained over the 246-test checkpoint.

### Assertion closure update

A separate legal-positive assertion URG report over 243 positive VDBs has 13
DUT successes and zero failures. Two DUT properties have no legal attempts:
assert(q1_tail) at rtl/interp/dsm_interp_x2_centered_cubic_vector.sv:310,
one for each Centered-Cubic stage. A separate corrected illegal-frame test
(seed 420102) observed the CDC frame-alignment assertion once and each stage's
frame-tail assertion once, then checked sticky protocol-error recovery by
public reset. UVM warnings/errors/fatals were zero. The fail-closed checker
tools/hw/check_thermo5_axil_illegal_frame.py verifies exact instances/counts
and rejects unexpected RTL assertion failures; its four mutation-focused unit
tests pass. Legal and expected-negative assertion outcomes remain separate.

### Formal and waivers

The local one-tap Identity DPD leaf proof passed 5/5 assertions and 3/3 Covers,
with zero black boxes and no environment assumptions. It fixes the Q14 unity
coefficient image and ties out_ready high; it does not cover stalls or AXI
commit/epoch control. Full-chain DPD Identity remains INCONCLUSIVE/OPEN. The
continuous-source outstanding-counter proofs and exact guard Covers remain
INCONCLUSIVE. A final extended product-bound run used a 22-minute global limit
and completed in 1,364.76 seconds: saturation/underflow assertions were
INCONCLUSIVE at depths 231/122, and the exact guard Covers at depths 196/126.
The proof used zero assumptions and zero black boxes; the source/core/output
activity Covers were reached. The two Raw Branches remain OPEN. All 371 waiver
candidates remain PENDING, with zero approvals and no active `.el`
Exclusions.

The waiver inventory was rebound in Review Round 7 after the focused Formal
Review JSON was updated. The audit uses the 247-test Raw ledger and current
compile/VDB manifests; 371 candidates remain pending (361 configuration and
10 Formal candidates), with zero approvals and zero active `.el` directives.
See `docs/verification/thermo5-tx-waiver-review-round7.md`.

Two earlier exact Raw Condition roots are `PROVEN_UNREACHABLE` by focused
VC Formal runs against the same 247-test Raw report. At
`dpd_vector16_memory_poly.sv:93`, the DPD ready/valid tuple `0/1` has a proven
non-vacuous `!out_valid -> in_ready` assertion and reached input/output/stall
activity Covers; the exact bad-tuple Cover is uncoverable. At
`thermo5_dpd_axi_lite_cfg.sv:93`, the `write_fire` tuple `0/1/1` has a proven
non-vacuous BVALID exclusion assertion and reached normal write/response
Covers; its exact tuple Cover is uncoverable. Both Raw bins remain unhit and
retained, with zero waivers and no `.el` exclusions. The former monolithic DPD full-output hold proof was INCONCLUSIVE at depth 15
and a later aggregate attempt at depth 294. A scoped vector-leaf proof now
splits the 512-bit payload into 16 lane properties and proves all lane payload
holds, metadata hold and lane-valid lockstep (33/33 assertions; 17 payload/
metadata assertions non-vacuous; 3/3 Covers; no assumptions or black boxes).
This closes the vector leaf's stall-hold protocol only; full-chain DPD Identity
arithmetic and COMMIT/CDC/epoch behavior remain OPEN. Raw URG remains unchanged.
See `thermo5-tx-dpd-payload-hold-formal-20261103.md` and its evidence JSON.

A separate composed one-tap Identity DPD leaf proof now closes local arithmetic,
sample alignment, output latency, and no-saturation under arbitrary output
stalls. It proves 41 internal lemmas in the base run, then keeps the four final
output/saturation goals active; all four prove and all four endpoint/stall/
recovery Covers hit. The legal source payload-hold assumption is non-vacuous;
zero black boxes and zero selected setup violations. The AXI shadow/COMMIT,
mailbox, CDC, pending/active epoch, and full TX proof remain OPEN. See
`thermo5-tx-dpd-identity-stall-formal-20261103.md` and its evidence JSON.

A further 311.08-second VC Formal run on branch `codex/thermo5-tx-outstanding-capacity-formal` added arbitrary legal AXIS source bubbles and a candidate 29-slot pipeline bound. The generated-array EF2 hierarchical reference that previously caused a false counterexample was removed after VC Formal trace checking identified it as UNDRIVEN. The corrected full run has zero setup issues and zero black boxes; the legal source-hold assumption is non-vacuous and arbitrary source-bubble Cover reaches depth 4. However, all five assertions remain INCONCLUSIVE at depths 34-46, and both exact guard Covers remain INCONCLUSIVE at depths 34/38. The candidate slot constant is not proof evidence. Both exact Raw Branches stay OPEN; Raw URG is unchanged, all waivers remain pending, and there is no coverage delta. Evidence is indexed in `docs/verification/thermo5-tx-outstanding-capacity-formal-followup-20261103.md` and its adjacent JSON.

### Checks, evidence, and next action

Checks: targeted illegal-frame VCS test PASS with exact expected failures;
the integrated AXI-Lite negative Make target and independent log checker PASS;
hardware utility tests 42/42 PASS; Formal Identity no-stall leaf proof PASS
within scope; composed DPD Identity under-stall leaf proof PASS within scope;
focused DPD ready/valid and AXI-Lite write-fire exact-bin Formal
dispositions PASS;
same-list Raw/Adjusted URG and gate PASS (RAW_100_OPEN); extended
counter Formal completed INCONCLUSIVE; `py_compile`, JSON validation, and
`git diff --check` PASS. Full UVM regression was not rerun.
Exact logs, VDBs and tool reports remain under ignored runs/; compact hashes
and commands are in the
assertion/DPD follow-up document and current Linux system signoff evidence JSON.
The extended outstanding Formal property matrix and tool/log hashes are indexed
in `docs/verification/thermo5-tx-outstanding-formal-extended-20261103.md` and
its adjacent JSON evidence file.

Do not spend more random seeds on the unchanged coverage gaps. Next, review the
three line-309 Condition records against the exact product metadata pass-through
through both elastic FIFOs and the DPD pipeline; keep the Raw rows OPEN and all
waivers pending until that review is recorded. Then select the next exact
Reset/State-Hold root by source position. Continue to treat the outstanding
counter as INCONCLUSIVE, with both guard goals OPEN and no source-gap or
PA-stall bound. The line-93 DPD condition root is formally dispositioned; its
Raw miss remains visible. Real XPM, GT Wizard, FPGA PPA/routed timing and
physical RF/QAM256 remain outside Linux signoff. Do not merge PRs or modify
the frozen TX algorithm.

## Previous execution state: TX branch consolidation and cleanup (2026-11-02)

## Previous execution state: Thermo5 TX branch consolidation and cleanup (2026-11-02)

TX Coverage Closure Round 1 (PR #24) and System UVM Phase 0–2 (PR #25) have
both been merged into `thermo5`. PR #24 merged at
`b42986ee31a8af5dc76cf6263454838ec23ba1b6`; PR #25 merged at
`50d4455a98c18f230ffe83f4263e9b92e652e440`. PR #25's correction commit
`7345a62340af7c97e1dadbae7f3af903fc26f836` fixed the CI indentation error;
the Python reference suite passed 51/51, and the GitHub digital-verification
and repository-hygiene workflows passed.

System UVM Phase 0–2 remains **PARTIAL**. Open items include timed source-gap
behavior, reset inside a partially assembled DSP frame, Python STOP/Drain
state assertions, an independent core STATUS predictor, constrained-random
stimulus/seed replay, and Formal/Mutation checks. No DUT code coverage or
final system signoff is claimed. See the PR #25 evidence index and report.

**Workspace cleanup:** `make -C dv/uvm/sim clean` removes generated VCS/URG
VDBs, VC Formal learn/runtime directories, simulator compilation caches,
Verdi/VC Formal scratch files, and waveform dumps. It retains logs, vectors,
manifests, and reports under `runs/` for auditability. VDBs must be
regenerated with VCS before another URG merge. `.gitignore` covers recurring
tool outputs. The cleanup command and post-clean scan passed locally.

**Next:** close the listed Phase 2 verification gaps in a new reviewable
change; keep future coverage/signoff claims tied to exact source and tool
evidence.

## Previous execution state: TX System UVM Phase 0–2 (2026-11-02)

Earlier frontier snapshots and Round 1 history follow.
## Previous execution state: TX coverage closure Round 1 (2026-11-01)

Round 1 is **PARTIAL / RAW_100_OPEN** on baseline `88c9682501fd60bb14e6ea9b1f569f8eeb97e708`. Product source SHA remains `19d295360aa6438f4af20e7a6ab44bfebf2fc1ea`: Centered-Cubic x2+x2, EF2 ORDER=2/STEP=5120/20-bit state, DPD_MAX_TAPS=1 Identity DPD, Generic FIFO, AXI-Lite TX.

Current Raw and Adjusted URG used the same design VDB plus 27 test VDBs; zero exclusions are active, so Adjusted equals Raw. Coverage: Branch 525/637, Condition 610/849, Line 3351/3796, Toggle 84343/104480; FSM states 13/13, transitions 22/22; legal applicable Functional Coverage 210/210. Tracked VDB/report manifests, Raw/Adjusted summaries and gate output are under `docs/verification/data/thermo5-tx-round1-*`; the VDB payload and full tool logs remain local under `runs/thermo5_coverage_closure_round1/` and are SHA-indexed in the closure report.

The mailbox stability branch at `thermo5_dpd_axi_lite_cfg.sv:364` is hit only by a separate expected-negative fault test. It is under `ifndef SYNTHESIS`, not synthesized product logic. The outstanding saturation/underflow guard branches at `tid32_thermo5_axi_lite_axis_frontend_tx.sv:203-204` remain OPEN: legal traffic peaked at 28 outstanding; existing VC Formal assertion/cover results are INCONCLUSIVE. The legal 112-word stress test is bit-true and records 112 core accepts and 112 output accepts.

A current-Raw-URG join lists all 131 exact OPEN condition bins in 71 task groups: 127 Reset Release/State Hold and 4 Interpolator Empty/Blocked. Every joined bin remains Not Covered; Condition is unchanged at 610/849. No broad seed sweep is planned without a new exact-bin stimulus hypothesis.

The waiver pipeline is fail-closed. There are 371 PENDING candidates, zero approved/rejected, and no active `.el` Exclusions. Legal-only assertions have 13 DUT successes, zero failures, two uncovered and two without-attempt records; the latter identify the two stages of the malformed frame-end defense. Expected negative assertions are reported separately. Raw union assertions include two expected negative DUT assertion failures and must not be called a legal Assertion PASS.

**Checks:** hardware utility tests 31/31 PASS; Python `compileall` PASS; exact condition audit 71/131 PASS; existing VCS V-2023.12-SP1 compile and legal/negative runs are recorded with hashes. A new compile attempt on 2026-11-01 could not obtain a VCS license and was not counted as PASS. No new uncompiled counter-guard test was retained.

**Next:** when a VCS/VC Formal license is available, finish the two outstanding counter guard roots with either a real exact legal witness or a separate fault-injection Negative Regression plus independent checker, and do not treat it as legal coverage. Then create new exact-condition stimulus hypotheses and refresh the VDB manifests. Keep Line/Toggle specialization for a later round; RX, AI-DPD and Vivado remain out of scope.

## Previous execution state: 13-test TX coverage refresh and audited closure queue (2026-10-31)

The frozen product RTL is at SHA `19d295360aa6438f4af20e7a6ab44bfebf2fc1ea`: Centered-Cubic x2+x2, EF2 ORDER=2/STEP=5120, 20-bit state, 32 chronological lanes, DPD_MAX_TAPS=1, identity reset image, AXI-Lite product frontend, and Generic FIFO for Linux. No product algorithm, RX, or AI-DPD RTL changed. Verification files and documentation are worktree changes; their exact compile inputs are hash-bound in the current VCS source manifest.

A fresh VCS V-2023.12-SP1 compile and 13 focused positive UVM tests passed, including the new legal AXI-Lite one-tap DPD saturation test (seed 620131). The test writes a legal non-identity coefficient image, checks all four output planes against generated Python bit-true vectors, observes 56 words/one TLAST, and exercises I/Q positive and negative saturation on all 16 DPD lanes (873 saturated samples in the model). Existing 12 tests were replayed on the same fresh compile. Their merge-to-13 delta is +80 Branch, +16 Condition, +144 Line, +654 Toggle. Full UVM regression was not repeated.

The current AXI-Lite frontend Raw URG has 210/214 scoreable functional records covered; all 210 legal positive records are hit. Four zero-hit Raw records are two illegal-only bins duplicated in type/monitor views; the separate negative regression hits them (49 bad-frame and 1 malformed-early hit). Twelve pre-existing URG-model Illegal/Excluded records remain visible. No functional bin or denominator was removed.

Raw DUT code coverage and adjusted coverage are identical, with zero approved waivers and zero active `.el` exclusions. The fail-closed gate is `RAW_100_OPEN`:

| Metric | Raw covered / total | Unhit |
|---|---:|---:|
| Branch | 520/637 (81.6327%) | 117 |
| Condition | 601/849 (70.7892%) | 248 |
| Line | 3,334/3,796 (87.8293%) | 462 |
| Toggle | 83,575/104,480 (79.9914%) | 20,905 |
| FSM states / transitions | 13/13; 22/22 | 0 |
| DUT assertions | 13 success / 15 attempted | 2 uncovered; 2 without attempts |

The current-source ledger retains all 21,732 unhit Raw records in 470 grouped tasks: 48 Branch, 107 Condition, 114 Line, 201 Toggle. Five exact records are `PROVEN_UNREACHABLE` under their reviewed source-bound Formal evidence; all remain in Raw. They are the aligned 32-beat CDC end false arm, CDC outer-case default, AXI-Lite write-case default Branch, coefficient-read default Branch, and the matching default Line. The other 21,727 records and 465 tasks remain OPEN. Root-cause labels are triage only. Current review artifacts and checksums are linked from `docs/verification/data/thermo5-tx-coverage-closure-index.json`.

Formal status is deliberately limited. The full identity-DPD payload equivalence property remains INCONCLUSIVE at depth 252. A new identity-only DPD saturation harness proves four no-clamp assertions and finds the four clamp Covers uncoverable under the reset-loaded unity coefficient, but AXI-Lite permits runtime coefficient writes; therefore this result does not disposition product Raw bins. The legal AXI-Lite stress test now hits those clamp paths. The PAIR_LOOKAHEAD exact-parameter run reported two proven assertions and two uncoverable Covers, but VC Formal explicitly marked both goals tautological; all four corresponding Raw branch bins remain OPEN. The source-bound Formal review closes five exact records; the AXI-Lite tuple condition assertion lacks a non-vacuous witness and stays OPEN.

Mutation verification passed at VCS V-2023.12-SP1: baseline bit-true test PASS; `late_gain` and EF2 `plane_swap` mutants were both detected by the independent `[BITTRUE]` scoreboard. This demonstrates those checker paths only, not all fault classes. A 16-cycle AXI source gap still fails the independent checker with 54 underflows (112 output words, no protocol errors); the interface has no maximum-gap contract, so this remains OPEN.

Scope remains focused frontend coverage, not full-system TX signoff. The separate one-test behavioral GT Parent report has no payload checker. Real XPM and GT Wizard simulation, full parent TX payload checking, EF2 identity Formal convergence, remaining reachable Branch/Condition/Line/Toggle closure, FPGA PPA, and physical QAM256 BER remain OPEN. Do not claim final signoff or 100% Raw/adjusted code coverage.

**Next:** use the source-position task table to target the highest-value legal Branch/Condition gap with an independent checker and DUT event. If a round produces no new valid Raw hits, stop seed sweeping and investigate reachability or monitor/bin mapping. Keep all candidate branches OPEN until exact evidence closes them.

## Previous execution state: Phase 0 and Phase 1 Linux complete (2026-10-30)

The working branch `codex/thermo5-tx-final-closure` started at exact PR #7
head `f5394c3eaa6d283caf91c5c64b08a7d83c714a57`; PR #2–#7 ancestry is
continuous, and none were merged. Phase 0 source/evidence reconciliation and
Phase 1 Linux architecture studies are complete. PR #8 is open as a draft
stacked on PR #7 and is not merged; do not merge it.

The product contract is unchanged: Centered-Cubic x2+x2, EF2 ORDER=2,
STEP=5120, 20-bit state, 32 chronological lanes, four planes, one-tap identity
DPD, Generic FIFO for Linux. No product algorithm/default, RX, AI-DPD, or
candidate parameter was changed. PR #7 product Raw remains 81.99%:
line 3,190/3,796, condition 583/846, branch 440/637, toggle 86,951/104,478,
FSM 13/13 states and 22/22 transitions; the then-reported functional tally was
170/174 raw and 170/170 applicable positive bins. A later complete Group
Report extraction found 40 omitted EF2 cross-bin records and corrected the
active count to 210/214, without changing URG data or the denominator. Raw
equals adjusted; there are zero waivers and zero
exclusions; status stays `RAW_100_OPEN`. No product VDB was regenerated or
merged during this study.

The common QAM256 benchmark used four development and four disjoint held-out
seeds, 12 symbols per seed, RMS 0.10, 4096 FFT, 512 CP, 584 active tones,
250 MHz bandwidth, 4097-tap receiver, and STEP=5120 for all four primary
architecture cells. Held-out EF2 + centered-cubic measured BER 21/224,256,
EVM 2.464%, SNDR 32.168 dB; causal interpolation measured about 20.8% EVM and
0.215 BER. First-order STEP=7168 remains a separate sensitivity point. These
are model-only rankings with no accepted product BER/BLER target.

The DPD ILA used development data to produce signed Q2.14 two-/four-tap images,
then tested four held-out seeds. The fitted 2-tap and 4-tap BER were
4.756e-5 and 7.135e-5 versus identity 4.162e-5; the BER confidence intervals
overlap. The fitted images passed 93,184-sample VCS bit-true RTL/oracle miters
with zero digital output saturation, but neither was promoted. Their PA/output
power and adjacent-band proxy results are in the ablation report/data; proxy
metrics are not standard ACLR or calibrated RF results.

The PAIR_LOOKAHEAD miter passed 4,096 cycles including directed exact negative
tie, positive and negative clamp, stalls, bubbles, and a drained midstream
reset; handshake/data and four EF2 states matched. Existing scoped Formal
equivalence is retained, but same-device synthesis timing/PPA was not run.

Checks for this follow-up: Python 3.12 unittest 44/44 PASS; fitted 2-tap and
4-tap DPD VCS miters PASS; PAIR_LOOKAHEAD VCS miter PASS; ablation and DPD
held-out model runs PASS; compact CSV/JSON/PSD/SVG package and SHA-256 evidence
manifest generated. Full product coverage/regression was intentionally not
repeated because its simulation inputs are unchanged from the source-linked
PR #7 evidence.

**Next:** review PR #8. Phase 2–6 TX coverage/formal closure, DPD identity
proof convergence, real XPM/GT Wizard, FPGA PPA/routed timing, and physical
QAM256 BER remain later OPEN work. Vivado is not available in this Linux flow.

The Gate 0–3 notes immediately below preserve the earlier closure checkpoints
for traceability; their source/configuration scopes do not change here.

Gate 0 remains **PASS for Linux Generic/behavioral scope** at verification
source `04550289e1ecb5fa0e38168869d4f2539929cb80`. Gate 1 equivalence tests
remain **PASS**…20636 tokens truncated…oreboard and code coverage | Generic and XPM bit24 long-stream simulation + separate URG + 16-lane audit PASS; raw coverage remains OPEN | Both FIFO builds passed 16,777,222 four-plane bit-true words, all16 counter resets, signed endpoints, and zero UVM errors/fatals. Same-binary URG confirms bit24 toggles both ways in all16 DPD lanes for each FIFO. Raw scores: generic87.01% (line87.09, condition76.46, toggle85.50, FSM100, branch73, assertion100); XPM80.18% (line76.99, condition67.89, toggle82.91, FSM90.91, branch62.37, assertion100). Bits25-31 remain reachable/open (224 directional misses per FIFO); raw coverage is not closed. XPM VDB used 2.5 GB oracle files staged on WSL ext4. Partial seeds610705-610708 remain excluded. |
| Exact XPM reset bins | Previous 464-trial phase grid PASS; fresh edge-observed 400-trial search PASS; target remains OPEN | New pre/post-`posedge core_clk` observation reports 5,464 stage1 edges, zero stage1+`rd_rst_i` edges, zero `stage1_valid->invalid` hits. Search is not a formal unreachability proof; no waiver. |
| Counter and other coverage gaps | Partial coverage remains OPEN | Bit23 and bit24 are closed on both FIFO models by same-binary URG and 16/16 lane-direction audits. Bits25-31 remain reachable/open. Generic interpolation clamp/condition bins and XPM vendor line/condition/branch/toggle gaps remain open. Do not waive reachable counters. |
| AXI-Lite configuration edge | Functional cases closed; raw coverage adjudicated, physical signoff OPEN | Current raw score98.21%; line315 tuples hit in separate legal tests; exact line88/write-default/parameter-guard dispositions are in the waiver ledger. OOC route and integrated CDC/RDC remain open. |
| Scoped VC Formal | Per-topic proofs PASS; full identity payload and FWFT OPEN | Fresh split-source results dated Oct19: reset3/3, bounded counter3/3, unbounded counter35/35, generic CDC7/7 with9/9 covers, interpolation16/16 with5/5 covers, XPM reset2/2, and XPM residual7/7 with9/9 covers PASS. The identity job has5 proven/13 inconclusive assertions after fixing stale s6 references. XPM FWFT proves state encoding and covers stage1/read; its reset-transition cover remains inconclusive. Fresh run manifests are under `runs/thermo5_formal_harness_split*20261019/`. |
| Exact missing-bin audit | AUDITED_OPEN | `runs/thermo5_coverage_reasons_20261007/`: every missing code/condition/signal and reason; exact XPM FSM transitions. Not an URG exclusion/signoff report. |
| SpyGlass | Zero errors/blackboxes; review OPEN |39 warnings +4 synthesis warnings; two physical reset-use/RDC items remain. See lint review. |
| Two real bug reconstructions | Fixed/faulty controls PASS | Both XSim and VCS reproduce historical AXI-Lite commit mechanisms on isolated copies. See bug walkthrough. |
| Fault injection | Four XSim mutants detected; VCS-UVM mutation status OPEN | Fresh XSim evidence `runs/thermo5_fault_detection_xsim_20261009/summary.txt`: PA-plane swap, stall corruption, late gain and stale FIFO reset all detected. New runner `dv/uvm/sim/run_thermo5_fault_detection_vcs.py`; the focused AXI-Lite VCS test now passes, but the separate VCS mutation suite has not been rerun. |
| Clean local CI syntax | PASS; hosted current-source CI OPEN | New clean scratch-copy syntax check `runs/thermo5_clean_ci_syntax_20261009/`; it is not a clean licensed regression nor a GitHub Actions result. Workflow syntax list includes the new runner/helper. |
| ASIC DC mapping | PASS | `runs/thermo5_asic_retest_20261006_2016/`: mapped Verilog/DDC/SDC/SVF, zero unmapped cells,544463 cells,170605 sequential; area507779.648216 library units. |
| ASIC pre-layout timing | Partial; constraints OPEN | Setup slack clk125 +6.79ns / clk218 +1.76ns; minimum reported hold0.00ns. Max-capacitance and zero leakage-target violations remain. TT/ideal clocks/assumed I/O budgets are not physical signoff. |
| RTL/netlist Formality LEC | PASS | `runs/thermo5_fm_restored_20261007_retry1/`:170869 matched compare points,0 unmatched,26148 SVF commands accepted/0 rejected. No DUT hierarchy blackbox paths. All170869 compare points equivalent, zero failing/aborted; PASS manifest and unchanged mapped artifacts. |
| Required Windows checks | Existing P0/IP smoke PASS; OOC12/14 | P0 XSim7/7 and IP smoke recorded PASS. Fresh Oct7 OOC reproduces mb_ef2 -0.093ns / mb_mash22 -0.688ns FAIL_TIMING; `syn/reports/ooc_xc7z020clg400_1_20261007_112340/summary_all.csv`. |
| FPGA parent/GT/board | OPEN | Direct route WNS +0.264ns / WHS +0.011ns under provisional budgets; two GT CDC-11 paths, real I/O, RX recovery, serial deskew and board/RF output remain OPEN. |

## Current-source package and exact remaining ledger

The Oct8 Rocky licensed package completed on its then-current dirty source with
digest `0e1d0d9040bb4f7aba2905295cf7f117d432a2fdf1b2ebfe38300674ca1089f8`
(202 RTL/DV source files). Coverage, scoped formal and historical bug controls
all PASS. Its same-binary 131075-word closure measured generic87.49% and
XPM80.27%. Bit18/19/20/21/22 long streams passed on generic and real XPM.
Latest bit22 raw URG scores are generic87.16% and XPM80.12%; reviewed adjusted
views are bit21-only at99.66%/96.71%, not100%. `sample_count[22:0]` toggles
both ways in all16 counters/FIFO. Later bit23 evidence is recorded separately;
bits31:24 remain reachable/open (256 directions/FIFO). The 4,194,309-word
integer oracle first matched all eight
files of its MATLAB-validated fixture. Seeds610078/610079 then passed
4,194,309 four-plane output words with zero UVM errors/fatals and the public
reset/all-counter check. Same-binary URG confirms bit22 in 16/16 instances for
both FIFO builds. Logs and raw reports are under
`runs/thermo5_frozen_regression_fwftmon_20261008/` and
`runs/thermo5_bit22_urg_20261008/`. Hosted current-source CI remains OPEN.
An initial optional bit18 MATLAB vector attempt stopped after about32minutes
near the30-minute resource cap before writing vectors; its record remains at
`runs/thermo5_bit18_20261008/attempt.json`. A later MATLAB process also ran
for about four hours without output and was stopped after its exact command
and empty target were verified. The independent NumPy integer oracle matched
all eight outputs of a MATLAB fixture and generated 262150 words. Same-source
generic and XPM VCS tests passed; exact same-binary URG confirms bit21 in both
directions for all16 DPD counters/FIFO. The bit21 logs show 2,097,158 output
words checked and all16 lane counters cleared. Full details:
`docs/verification/thermo5-reachability-closure-20261008.md`.

## Remaining priority

1. Current generic/XPM raw counter remainder:224 reachable directions across
   bits31:25 in all16 DPD counters; later high bits remain OPEN until hit.
   Generic retains four interpolation
   clamp lines and four branch arms; valid-payload proof does not cover invalid
   startup payload evaluation.
2. Current XPM adjusted view still has vendor line/condition/branch/toggle
   bins and one FWFT transition OPEN. Nineteen exact vendor candidates did not
   map to native signatures and are not excluded. Current manifests/reports:
   `runs/thermo5_bit21_reviewed_exclusions_20261008/`.
3. Historical Oct7 XPM candidate counts (15 lines,32 conditions,461 toggle
   directions,50 branches,one FWFT transition) are superseded by the bit21
   exact raw/adjusted inventory. Do not reuse those old counts as current.
   Historical CSVs remain under
   `runs/thermo5_followup_long_20261007/remaining_final/`; current vendor
   signature mappings and unreviewed records remain OPEN.
4. Keep the XPM FWFT `stage1_valid->invalid` transition OPEN. A same-source
   16-phase post-state sweep, 100 prefetch-only reset-request points and48
   full-prefix phase points left that transition uncovered; the latter did
   close `both_stages_valid->invalid`. Do not force internal pins or exclude
   the remaining bin; refine the public-reset arrival window and trace
   `rd_rst_i`/FWFT state at each core edge.
5. The parent drives both public reset requests in one epoch. A source-only or
   core-only **full-chain** reset is outside that parent contract. The legal
   common-assert/core-first-release test now hits line52 tuple `1/0`; remaining
   line57/59 rows stay OPEN as listed in the exact delta report.
6. Generic and real-XPM bit23 streams PASSed seeds610080/610081: 8,388,611
   four-plane output words each, all16 counter resets, zero UVM errors/fatals,
   and separate same-binary URG deltas showing both bit23 directions in all16
   lanes. The chunked bit24 oracle completed 16,777,222 words and passed its
   MATLAB fixture, record-count and SHA-256 checks. Generic seed610704 now
   PASSes four-plane bit-true replay, all16 counter reset checks, signed
    endpoints and zero UVM errors/fatals (CPU11512.180s). Generic URG has now
    completed with exit0; `bit24_delta_audit/summary.json` reports 16/16
    `.u_dpd` lane counters toggling bit24 in both directions. The merged raw
    generic score is87.01% (line87.09, condition76.46, toggle85.50, FSM100,
    branch73, assertion100); this is not full code-coverage closure. A fresh
    XPM 56-word bit-true license smoke seed610709 PASSed with zero UVM errors/
    fatals. Initial detached seed610708 spent most wall time blocked in WSL
    `p9_client_rpc` while reading the 2.5 GB vector set from `an external mounted drive`; it was
    stopped after 47 CPU seconds with exit255 and its partial VDB is excluded.
     All eight oracle `.mem` files were staged under
     `/tmp/thermo5_bit24_xpm_610710/vectors`. XPM seed610710 has now PASSed
     16,777,222 four-plane words; its fresh VDB completed XPM-only URG with
     exit0 and the 16-lane audit confirms both bit24 directions in all16
     counters. Raw XPM score after that VDB is80.18%; bits25-31 remain open.
    The first concurrent XPM seed610705 was stopped under memory pressure,
    seed610706 received SIGHUP, and seed610707 exited255 before UVM start due
    license-server connection failure; those VDBs remain excluded. Bits25-31
   remain reachable/open; bit31 is a multi-day estimate, not an unreachable
   proof. Evidence: `runs/thermo5_bit24_oracle_20261012/` and
   `docs/verification/thermo5-bit24-counter-closure-20261012.md`.
7. Coefficient transport VCS/URG was rerun in the interactive licensed shell.
   Functional transfer is PASS, but low16-bit tap0 toggle slices across the
   four payload images remain open. Design legal stimulus that toggles those
   fields without changing the frozen identity output oracle, then rerun both
   builds. VCS-UVM fault-injection suite and clean licensed CI remain separate
   work.
8. Review physical lint/RDC, ASIC cap/leakage constraints and measured stalled
   throughput; actual mapped LEC is already PASS and needs no repeated run until
   implementation changes.
9. Board clocks/pins/parent I/O/RX/serial deskew/RF output remain independent OPEN
   work. No board is available; digital coverage does not imply board signoff.

Never rename partial adjusted scores or analytical disposition accounting100%.
The source of truth is actual URG plus exact remaining bins and proof contracts.

## Evidence navigation and maintenance

- [Coverage reasons](../../verification/thermo5-coverage-reasons-20261007.md)
- [DV/DE delivery](../../verification/thermo5-dv-de-delivery.md)
- [SpyGlass review](../../verification/thermo5-spyglass-review.md)
- [Two bug walkthroughs](../../verification/commit-bug-case-studies.md)
- [Oct 9 coverage/fault/CI resume](../../verification/thermo5-coverage-resume-20261009.md)
- [Reset/CDC evidence](../../verification/thermo5-reset-cdc-evidence.md)
- Tool commands: `dv/uvm/sim/README.md`, `dv/uvm/formal/README.md`,
  `docs/ai-native/commands.md`. Use unique run directories and source hashes.

Update this frontier and `docs/UPDATE_LOG.md` after a material result or next-action
change. Keep generated reports, vendor/PDK files and licenses out of commits.
Historical plans are under `../inactive/`; their scores/blockers are historical.

## 2026-11-19 00:01 SGT — DE closure follow-up

- Added Formal v6 architecture-mailbox reset freshness assertions and covers;
  exact current source/harness SHA-256 are in
  `docs/verification/vcu118_de_closure_20261118/formal_disposition_20261118.md`.
  VC Formal has not run because the three existing Windows Vivado placement
  workers still occupy memory. Its new launch script creates a fresh output
  directory and refuses to overwrite one.
- Prepared candidate4 OOC runs using the candidate3 reset-epoch config, the
  qualified-reset/mailbox Tcl v6, and a wrapper that removes the redundant
  combinational top-level PA-valid reset gate. EF1, MASH A and MASH B source
  hashes/commands are recorded under
  `runs/de_resetfix_ppa_06/candidate4/`; all remain
  PREPARED_NOT_LAUNCHED pending Formal v6 and implementation capacity.
- Prepared a fresh current-source SpyGlass CDC-only sandbox at
  `runs/abort_cdc_pa_valid_v4_01/`. It uses a copied source tree with the
  research runtime top substituted only inside that new sandbox; it has not
  run. An earlier static reset-fix report showed 0 Clock_sync06 and 0 waivers,
  but its source SHA differs from the current workspace, so it is historical
  evidence only.
- Four-frame continuous digital GTY replay and receiver evidence remain
  bounded PASS: all serial-derived PA words bit-true; first-frame EVM
  2.551442%, SNDR 31.864285 dB, BER 15/37,376. Random backpressure, reset
  during active transmission, board RF/ACLR, and full product epoch/PA mute
  remain OPEN.
- The three current Tcl v3 OOC workers (EF1 attempt 04 and MASH A/B attempt
  05) are still in placement/physical optimization. They use original config
  RTL and incomplete reset/mailbox constraints; keep outputs as exploratory,
  not closure. No DCP or log was replaced. HEAD remains
  `30ba6cb5ef53d0a9bed4889e1b0efdb881bdecef`; no commit, RC, tag or merge.

## 2026-11-19 00:10 SGT — Formal v6 launch defect corrected

- Found that the new v6 Tcl selected top `formal_cfg_mailbox_candidate3_independent_v6`
  while the SystemVerilog module still declared the v5 name. Corrected the
  harness declaration and updated its SHA-256 in the Formal disposition.
- No DUT RTL changed and no Formal result is claimed. The three preserved
  Vivado route workers are still active; host free memory is about 2.2 GB, so
  Formal v6, current-source SpyGlass CDC, candidate4 routing and Live GTY
  replay remain NOT_RUN pending implementation memory release.
- Existing Tcl v3 EF1/MASH A/B outputs remain exploratory because their
  configuration RTL and exception set predate the corrected candidate. No
  existing evidence was overwritten.

## 2026-11-19 00:21 SGT — Reset wrapper smoke and route progress

- Candidate4 Runtime reset-boundary smoke passes Icarus 12.0 in
  `runs/de_v4_reset_contract_smoke_02/`: Core-only reset asynchronously
  aborts source/serializer epochs while AXI-Lite stays ready; Core and
  AXI-Lite resets both recover through their local synchronizers. The first
  Icarus attempt is retained separately; it failed to compile existing
  `$stable()` SVA, so the successful simulation defines `SYNTHESIS`. This is
  not active-frame/full-chain reset signoff.
- Formal v6 top-name mismatch is fixed; harness SHA-256 is
  `df7e10c44394e38b76c82ef029122937e078fd74ada980752d6e345baa12d6e1`.
  The DUT-only Verilator lint passes with two existing width warnings. Full
  harness lint reports unsupported ranged/delayed SVA in Verilator 5.020;
  VC Formal remains the required proof engine and has not run.
- Existing Tcl v3 routes progress: EF1 entered routing; MASH A entered routing
  with an intermediate WNS `−0.354 ns`, TNS `−26.488 ns`, WHS `0.000 ns`;
  MASH B remains in detail placement. These are incomplete, old-source OOC
  experiments. Vivado workers consume most RAM, so Formal, SpyGlass and
  candidate4 routes remain NOT_RUN.
- Reset smoke report references and hashes were added to the reset/CDC and
  live-chain reports. No functional product RTL, Golden or existing DCP/VCD
  changed; no RC, tag, commit or merge was created.
# 2026-11-19 11:02 SGT — MASH A v9 placed DCP and current-source CDC

- v9 MASH A saved `implementation/placed.dcp` at 10:53 SGT and is in Route
  Phase 2.4 (Update Timing); Vivado PID 40944 remains active. Routed DCP and
  setup/hold reports are pending. Its intermediate summary is WNS/TNS
  `−0.260/−0.260 ns`, WHS/THS `−0.018/−0.018 ns`, before correcting the exact
  asynchronous XPM reset stage-zero D endpoint. The OOC router warns that input ports lack
  `HD.PARTPIN_LOCS`, so system-boundary timing remains provisional.
- Fresh SpyGlass V-2023.12-SP1 on the exact `thermo5_ppa_top_v4` source passed
  setup with 0 errors/23 warnings and CDC with 0 errors, 0 waivers, 0
  unsynchronized clock-domain crossings, 12 convergences (41 warnings). The
  earlier three `Clock_sync06` output-cone errors do not reproduce in this
  source revision. Parent reset pulse/glitch and physical PA-mute contracts
  are still outside this static result. Current Generic-FIFO RDC is running.
- Keep the 45,778-message/239-group prior report separate: it used a different
  source/configuration and has no disposition for this candidate.
# 2026-11-22 11:37 SGT — Common-reset XPM FIFO refinement

- Branch/HEAD: `work/thermo5-compiletime-timing` /
  `16e0605dede359b83ee371319eba4e88d5d9bca0` at task start. Existing dirty
  files and run evidence are preserved. The checked-out branch name differs
  from the original architecture-research branch; no branch switch or merge
  was performed.
- Confirmed timing cause: pre-ECO cubic path was 7.263 ns data delay against
  4.571 ns Core period, 24 levels / 7 CARRY8; its thousands of failing endpoints
  replicate the same lane-wide cones. The verified two-stage cubic ECO is
  already in this branch. The separate pipeline route's +0.249 ns is historical
  and not a current compile-time Product Top signoff result.
- RTL CDC change: common-reset product mode omits Core-reset sampling into the
  AXIS FIFO-reset clock, retains a two-stage source-reset release guard in the
  read domain to prevent stale FWFT exposure, and keeps the legacy independent
  reset branch as the default. PPA exceptions validate ASYNC_REG and cover only
  synchronizer CLR/first-stage pins; mailbox and Gray-pointer data remain
  bounded with max-delay/bus-skew. No broad clock-group exception was added.
- Functional checks: EF1 and MASH compile-time XPM Golden regressions PASS at
  32 beats / 56 words; Runtime Top XPM regression PASS at 448 words, 8 streams,
  6/6 transitions, 715 stalls, one reset. VCS regression is BLOCKED by 10
  pre-existing hierarchy XMR errors in `thermo5_sku_uvm_tb.sv`. Prior current-
  product SpyGlass run is BLOCKED_LICENSE; old 17,895-row RDC report remains
  from a different runtime/generic-FIFO reset candidate.
- Active run: corrected EF1 synthesis/route is running in
  `runs/de_timing_20261122/ef1_common_epoch03/`; the earlier incomplete run is
  preserved in `ef1_common_epoch02*`. After EF1 completes, run MASH with the
  same XDC/Tcl. Then inspect routed CDC, clock interaction, exceptions,
  unconstrained endpoints, WNS/TNS/WHS/THS, Worst-20 paths and resources.
  Do not claim current PPA or CDC/RDC closure until those reports complete.
