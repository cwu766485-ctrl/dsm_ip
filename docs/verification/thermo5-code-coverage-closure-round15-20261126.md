# Thermo5 TX Code-Coverage Closure — Round 15

The [2026-11-27 follow-up](#8-qualified-tlast-follow-up--2026-11-27) records
the qualified TLAST behavior and current coverage results.

**Result: Raw code coverage 87.26% → 99.70% (13,984 → 296 open bins) on the
frozen AXI-Lite product; 248/248 tests PASS. Raw 100% and Adjusted 100% are
not yet achieved: 226 bins are reviewed-exclusion candidates (approval
pending), 11 need a design decision, 13 need a completed proof, and 46 remain
OPEN.** No exclusion or waiver was applied; Approved waivers = 0.

Product: AXI-Lite product top, Centered-Cubic x2+x2, EF2 ORDER=2 / STEP=5120,
`DPD_MAX_TAPS=1` Identity reset image, Generic FIFO. Coverage scope:
`dv/uvm/sim/thermo5_product_dut_coverage.hier` (`+tree thermo5_sku_uvm_tb.dut`),
`line+cond+fsm+tgl+branch+assert`. VCS/URG V-2023.12-SP1, VC Formal
V-2023.12-SP2, DC V-2023.12-SP1, Python 3.12.13, Rocky 8.10 / WSL2.

## 1. Coverage

Both columns use the same runner (`run_thermo5_code_coverage_closure.py`) and
the same product compile. The baseline column is the pre-change RTL
(HEAD `c8fe429` RTL plus the Round 14 testbench).

| Metric | Baseline (231 VDB) | Round 15 (248 VDB) |
|---|---:|---:|
| Line | 3335/3796 (87.86%) | 3028/3059 (98.99%) |
| Condition | 650/849 (76.56%) | 622/681 (91.34%) |
| Toggle | 91272/104480 (87.36%) | 93666/93864 (99.79%) |
| Branch | 521/637 (81.79%) | 531/539 (98.52%) |
| FSM states/transitions | 100% | 100% |
| Functional covergroups | 100% | 100% |
| **Open code bins** | **13,984** | **296** |

The Round 13 official 233-VDB Raw report had 13,955 open bins; the baseline
differs by 29 error-detection bins because the Round 14 legal-only merge
excluded the two error-injection VDBs. Round 15 merges those two
checker-confirmed error-injection VDBs into code coverage again (they cover
error-detection RTL); their expected assertion failures stay in the separate
negative assertion report and do not count toward legal assertion status.

Denominators shrink because parameter-dead logic is no longer elaborated (Section 2).
This is an RTL change, not a coverage-configuration change: no
`-cm_noconst`, hierarchy exclusion, `.el` file, or pragma was added.

## 2. RTL changes (structural; behavior unchanged)

| File | Change | Bins removed (approx.) |
|---|---|---:|
| `rtl/dpd/dpd_memory_poly_core.v` (new) | Memory-polynomial datapath with external tap window only; second partial sum generated only when `MAX_TAPS>1`; exposes `sat_out` | — |
| `rtl/dpd/dpd_memory_poly.v` | Now a port-compatible wrapper: core + scalar history (generated only for `USE_EXTERNAL_TAPS=0 && MAX_TAPS>1`) + sample/saturation counters | 8,368 + 1,488 |
| `rtl/dpd/dpd_vector16_memory_poly.sv` | Instantiates the core directly (lane counters were unconnected); shared history generated only for `MAX_TAPS>1`; redundant `in_ready \|\| !out_valid` term reduced | ~10 |
| `rtl/tx_bandpass_if/tid32_cartesian_ef2_fs4_gt_tx.sv` | `PAIR_LOOKAHEAD` alternatives in separate generate blocks; constant `q_one_check` becomes a localparam; parameter guard is elaboration-selected | ~2,700 |
| `rtl/axis/dsm_axis14_to_core8_cdc.sv` | Residual registers sized to the 12-sample maximum; impossible immediate-frame-end arm (`rem+14<=8`) removed; 14:8 elaboration guard | ~135 |
| `rtl/interp/dsm_interp_x2_centered_cubic_vector.sv` | Tail sample/pending state generated only for `APPEND_TAIL_VECTOR=1`; history/tail disable policy selected by generate on `HOLD_STATE_ON_DISABLE` | ~80 |
| `rtl/frontend/dsm_frame_gain_vector.sv` | Data disable policy selected by generate; stage-1/output frame markers copy the already-qualified previous stage | ~5 |
| `gt_tx_user_bridge.sv`, `thermo5_dpd_axi_lite_cfg.sv`, `tid32_thermo5_axi_lite_axis_frontend_tx.sv` | Parameter guards moved into generate blocks (`initial $error` only when illegal; same message) | ~12 |

Interfaces of every product module are unchanged except the internal
`dpd_memory_poly_core` boundary used by `dpd_vector16_memory_poly`.
The per-lane DPD status counters that the UVM and XSim testbenches read
hierarchically are now computed in the testbench top from the lane core
handshake (same increment rules), outside the DUT coverage hierarchy.

### Refactor verification

| Check | Result |
|---|---|
| Cycle-accurate random miter, current RTL vs `c8fe429` RTL (`dv/verif/integration/refactor_equiv/run_round15_refactor_equiv_vcs.sh`), 19 parameterizations (DPD 1/2/3/4 taps × external/history, vector 1/2/4 taps, EF2 PAIR 0/1, frame gain HOLD 0/1, interpolator APPEND×HOLD, CDC with misaligned starts/early TLASTs), 200,000 cycles, random resets/enables/backpressure | **PASS: 11,524,835 compares, 0 mismatches**; activity confirmed (e.g. 84k DPD outputs, 46k–91k saturated, 4,455 tails, 10k CDC frame ends) |
| Product closure regression (248 tests, bit-true scoreboards, trace oracle) | PASS |
| Generic-FIFO EF2 SKU regression (`thermo5-centered-cubic-ef2-vcs-regression`, incl. negative and STOP/restart) | PASS |
| EF2 pair look-ahead equivalence (`thermo5-ef2-pair-vcs`) | PASS (4,096 cycles, 817 clamps) |
| Four-tap and two-tap nonlinear DPD bit-true (`DPD_MAX_TAPS=4`) | PASS (56 and 112 words) |
| DPD block: identity exhaustive; random protocol | PASS (196,608 samples; 173 samples) |
| DC elaborate (GTECH) of product top `DPD_MAX_TAPS=1/4` and the modified modules in all parameter combinations | PASS; elaboration warnings 603 → 520 (one new benign VER-104 for the CDC generate guard) |
| Python hardware/coverage utilities; reference-model suite | 47/47 PASS; PASS |
| Scoped VC Formal, current source (`run_thermo5_scoped_formal.py`) | reset, counter, cdc_residual, cdc_data_empty, cdc_end_branch, ef2, ef2_pair, frame_tail, ef2_product_params: PASS. identity: unchanged from Round 13 (a_valid_latency proven; 4 properties INCONCLUSIVE at depth 177), not counted as proven |

## 3. Stimulus added

`run_thermo5_code_coverage_closure.py` adds a `closure` suite (15 tests), all
with the four-plane bit-true scoreboard and, for random-packet cases, the
independent trace oracle:

- Eight full-scale corner payloads (`generate_thermo5_tx_corner_vectors.py`,
  previously unused) with Q2.14 frame gains 1.0, +1.99994 and -2.0; oracle
  recomputed from the same source words by the canonical generator.
- Two gain-bit sweeps toggling every gain bit in both directions
  (0x5555/0xAAAA, ±1, +max/−2.0).
- Existing but previously unmerged legal tests: DPD saturation bit-true
  (C1=+1.99994; extreme and random payloads), 2,072-word outstanding-counter
  stress, and expected starvation.
- New `thermo5_sku_axil_early_tlast_test` (error injection, beat selectable).
  Beat 11 (residual phase 2) is in the suite.
- `run_register_access_checks` now also writes TAPS=2 with readback, and
  returns the write address to a low unmapped word after the high DECERR write.

## 4. Finding — early-TLAST frame-end placement (decision required)

SPEC (`thermo5-axil-control.md`): an early TLAST sets sticky
`core_protocol_error` and neither resets beat alignment nor closes the packet.
With an early TLAST at source beats 12/13/14 (gearbox residual phase 0/6/4),
the CDC marks `core_frame_end` one to two core words after the word that holds
the TLAST beat's last sample. The testbench's sample-accurate CDC model and
unified scoreboard flag this (4 UVM errors per case). A TLAST at phase 2
(beats 11, 15, and every legal TLAST) is exact. This is pre-existing
behavior: Round 15 removed only the arm that could never execute.

Options: (a) make early-TLAST frame-end placement sample-accurate in RTL
(check the pending end in the mixed residual/new-beat path), then add beats
12/13/14 to the suite; or (b) declare frame-end placement unspecified after
an early TLAST and relax the TB checkers for that error state. Until decided,
11 CDC bins remain `DECISION_PENDING`.

## 5. Remaining 296 bins

Per-bin records: `docs/verification/data/thermo5-r15/thermo5_r15_open_bin_disposition.csv`
(generated by `tools/hw/thermo5_r15_open_bin_disposition.py`; every bin must
match a rule).

| Status | Bins | Content |
|---|---:|---|
| EXCLUSION_CANDIDATE | 226 | SPEC-constant tap count under `MAX_TAPS=1` (144); formally proven EF2 observers (24) and CDC residual properties (5); per-instance parameter/tie-off constants of the two interpolator stages and FIFO metadata (41); simulation-only checker terms (6); integration-gated redundant operands (6) |
| DECISION_PENDING | 11 | CDC early-TLAST frame-end bookkeeping (Section 4) |
| FORMAL_OPEN | 13 | Outstanding-counter bound and guards (9; counter proof INCONCLUSIVE); stage-2 frame-end zero padding (4) |
| OPEN | 46 | Interpolator single-entry pop/push and enable-timing corners (32); drain/handshake/config timing combinations (14) |

Path to Adjusted 100%: independent review and approval of the 226 candidates
(then a strict `.el` with `-excl_strict` through the existing waiver
pipeline); the early-TLAST decision; completed counter and stage-2 tail
proofs; and a legal witness or non-vacuous proof for each of the 46 OPEN
bins. Raw 100% would additionally require removing the SPEC-constant and
per-instance-constant logic from the product elaboration (for example a
`MAX_TAPS`-sized committed tap field and stage-specialized interpolator
queues).

## 6. Not run / limitations

- XSim (PowerShell) and Vivado OOC synthesis/timing: not available on this
  Linux host; not run. The RTL change removes logic that synthesis already
  pruned, but routed timing/resource evidence is not refreshed.
- SpyGlass lint/CDC: not run in this round.
- Scoped formal: the DPD identity job remains INCONCLUSIVE (as in Round 13);
  the XPM FIFO harness and Formality LEC were not run. The `cdc_residual` gate
  now expects 5 assertions (the two unused-slot properties target bits that
  no longer exist). `cdc_end_branch` proves the removed CDC arm unreachable;
  `frame_tail` covers single-entry pop/push at block scope, which does not by
  itself close the product-level OPEN bins.
- Exclusion candidates are not approvals. Raw = Adjusted; no `.el` applied.
- Real XPM, GT Wizard, FPGA, board/RF: outside scope, not run.

## 7. Reproduction

```bash
export VCS_HOME=/opt/Synopsys/vcs/V-2023.12-SP1
python3.12 dv/uvm/sim/run_thermo5_code_coverage_closure.py --out runs/thermo5_cov_closure_r15
python3 tools/hw/thermo5_r15_open_bin_disposition.py \
  runs/thermo5_cov_closure_r15/open_bins.csv runs/thermo5_cov_closure_r15/disposition.csv
dv/verif/integration/refactor_equiv/run_round15_refactor_equiv_vcs.sh \
  c8fe4299e4d87ead3daca41800ce6c331e6c0ea6 200000
```

Evidence: `docs/verification/data/thermo5-r15/` (closure manifest with
changed-RTL and filelist SHA-256, Raw open-bin inventory, disposition CSV and
summary).

## 8. Qualified TLAST follow-up — 2026-11-27

Sections 1–7 retain the pre-filter Round 15 results. The AXI-Lite wrapper now
forwards TLAST to the CDC only at an accepted 32-beat boundary. An early marker
sets the sticky protocol error and its payload remains part of the current
packet. The predictor, scoreboard and coverage monitor use that contract.

The five VCS directed cases passed for zero-based early markers at beats
11, 12, 13 and 14 and the 64-beat case with an early marker at beat 12.
The checks require one early-marker error, exact legal CDC frame ends,
four-plane bit-true output, graceful STOP under PA backpressure, and reset
clearing the sticky error. The combined illegal-frame test still checks the
separate misaligned frame-start diagnostic. The generic VCS regression passed.
Vivado XSim 2026.1 passed the generic parallel causal EF1 case with matching
oracle vectors (seed 112705), and the AXI-Lite centered-cubic EF2 product case
(seed 112704).

| Raw metric | Open | Hit / total |
|---|---:|---:|
| Line | 31 | 3028 / 3059 |
| Branch | 8 | 531 / 539 |
| Condition | 61 | 618 / 679 |
| Toggle | 198 | 93668 / 93866 |
| Total | 298 | 97445 / 97743 |

The frozen Generic-FIFO, DPD_MAX_TAPS=1 EF2 product remerge accepted 252 VDBs.
The follow-up added 32 reset and 32 COMMIT cases with independent oracle
passes, and 6 two-packet cadence cases that passed the same UVM and oracle
checks. Twelve other cadence schedules missed the required packet-scoped
FIFO-full/source-gap/PA-stall cross and were excluded from the merge. The
322-VDB merge has the same exact open-bin set and denominators.
The old malformed marker exercised the `1/1/1/1` assertion-antecedent
condition at line 277 in both centered interpolator instances. These two
conditions account for the net increase in open bins. The inventory includes
the instance, exact bin and condition expression for disambiguation. The
wrapper source lines also moved by two.

| Remaining disposition | Bins | Required evidence |
|---|---:|---|
| Exclusion candidates | 226 | Independent review and final approval of exact SKU-scoped evidence |
| Formal open | 26 | 11 qualified-ingress CDC bins, 9 outstanding counter and guard bins, 4 stage-2 padding lines, 2 interpolator assertion contexts |
| Open | 46 | Legal witness or product-scoped proof for 32 interpolator and 14 lifecycle/configuration bins |

No waiver was applied. The coverage manifest, exact inventory and
disposition are in
`runs/thermo5_early_tlast_filter_20261127/coverage_followup/`.
Regenerate the disposition from the new inventory with
`tools/hw/thermo5_r15_open_bin_disposition.py --qualified-tlast`. Replay a
legal witness in the production VCS top before using it as an URG hit.

Current-source scoped VC Formal completed the two-interpolator legal-metadata
and reset checks. The two line-277 assertion antecedents were uncoverable
under the composed stage schedule with arbitrary input valid and output ready.
The scope omits the intervening elastic FIFOs, DPD, and product enable
lifecycle, so the bin dispositions still need product-level composition
evidence. The outstanding counter assertions and both guard covers were
INCONCLUSIVE in the full product run, with assertion depths 34–47. This result
provides no basis to waive counter bits or narrow the counter.

The continuous-source, always-ready Generic-FIFO CDC proof passed for the
end-remaining false arm. An exploratory harness then admitted arbitrary legal
source bubbles, core readiness and core enable. It covered a source bubble,
a 64-beat packet, legal frame completion and a stall while the end was pending.
The target false arm and end-remaining invariants were INCONCLUSIVE at
depth 124. The experiment, harness snapshot and source fingerprints are in
`runs/thermo5_early_tlast_filter_20261127/cdc_arbitrary_stall_fpv_retry/`.
All 11 CDC bins remain open at the product scope.

The exclusion-candidate subset and source/artifact SHA-256 fingerprints are
`exclusion_candidates.csv` and `review_fingerprints.json` alongside the
current disposition. They have no approval status. Full Vivado OOC routed
timing for the XPM/DPD_MAX_TAPS=4 build was still pending at this checkpoint.

## 9. CDC frame-end simplification and cadence witness — 2026-11-27

**Result: 298 → 262 Raw open bins; 500/500 VDBs PASS (`runs/thermo5_cov_closure_r16`).
Raw = Adjusted; approved waivers 0.**

| Raw metric | Open | Hit / total |
|---|---:|---:|
| Line | 12 | 3041 / 3053 |
| Branch | 5 | 531 / 536 |
| Condition | 55 | 618 / 673 |
| Toggle | 190 | 93666 / 93856 |

Changes:

- `dsm_axis14_to_core8_cdc.sv`: with qualified TLAST every frame-end beat is
  read at residual 2, so the residual-distance counter was always 8. It is
  replaced by `end_pending_q`, cleared by the residual-only rem=8 word that
  carries `core_frame_end`; the redundant `!end_pending_q` term of
  `core_data_empty` is removed (a pending end always has residual samples).
  Behavior is unchanged for contract-legal TLAST. For a contract-violating
  TLAST reaching the CDC (possible only through the generic AXIS top, which
  does not qualify TLAST), the frame end is emitted with the next rem=8 word
  instead of the former counter-selected word; both placements are
  undefined for that input. The CDC assertion stays at line 262.
- `dsm_interp_x2_centered_cubic_vector.sv`: `have_head` removed from
  `can_emit_head` (implied by the count term for every input).
- New `cadence` suite: a deterministic source-gap sweep (beats 2..63 × 8..12
  source cycles, 310 schedules) over a legal two-frame stream with the
  four-plane bit-true frame-replacement test. 248 pass and are merged; 62 fail
  only through legal source starvation (sticky underflow) and are excluded;
  any other failure fails the suite. The beat-32 / 11-cycle schedule is the
  first legal product witness for the single-entry pop+push interpolator path
  (both stages); the sweep also closed the stage-2 padding lines and the
  checker-antecedent CDC condition.
- TB: CDC end-remaining probes follow the new structure; report-only
  `THERMO5_INTERP_POP_PUSH_HITS` counters. The obsolete optional
  `+REQUIRE_CDC_END_FALSE_ARM` checks were removed with the branch they named.
- Formal: `thermo5_cdc_end_remaining_harness` now proves the new premise
  (`a_frame_end_read_at_residual_2`, `a_pending_end_has_residual`, both
  non-vacuous, continuous source with core always ready/enabled); scoped
  `cdc_residual`, `cdc_data_empty`, `cdc_end_branch` PASS on the new CDC.
- Refactor miter: CDC stimulus now obeys the frame-end contract with a shared,
  idle-bracketed reset and handshake-edge beat counting; 11,524,835 compares,
  0 mismatches (10,580 legal frame ends) across all 19 parameterizations.
- Generic-FIFO EF2 SKU regression, DC elaboration (14), Python 47/47: PASS.

Remaining (`docs/verification/data/thermo5-r16/thermo5_r16_open_bin_disposition.csv`):

| Status | Bins | Content |
|---|---:|---|
| EXCLUSION_CANDIDATE | 228 | Tap-count SPEC constants (144), proven EF2 observers (24), per-instance interpolator constants (39), FIFO tie-off (4), checker terms (6), gated operands (6), proven CDC residual properties (5) |
| FORMAL_OPEN | 20 | Outstanding counter bound/guards (9); interpolator enable-low-with-live-queue combinations that need the product lifecycle invariant (8); line-277 assertion contexts (2); stage-2 tail protocol (1) |
| OPEN | 14 | Lifecycle/handshake/config timing combinations (12: drain completion, run/close sync, CDC empty view, AXI-Lite write during pending B, config boundary); `q1_start` left stale with one queued word (2) |

The highest-leverage next step is one product-lifecycle proof with per-stage
occupancy helper invariants: it bounds the outstanding counter (9 bins) and
shows the datapath enable falls only with empty interpolator queues (8 bins).
Not run this round: Windows XSim on this revision, Vivado OOC, SpyGlass, LEC.

## 10. Round 16 exclusion what-if — 2026-11-27

The same 500 test VDBs and one design VDB were used in a fresh Raw report and
two analysis-only reports. Both exclusion runs used URG V-2023.12-SP1 with
`-excl_strict`. All three runs exited successfully without URG warnings.

| DUT metric | Raw | 228-candidate what-if | 262-bin what-if |
|---|---:|---:|---:|
| Line | 3041 / 3053 | 3041 / 3041 | 3041 / 3041 |
| Branch | 531 / 536 | 531 / 534 | 531 / 531 |
| Condition | 618 / 673 | 618 / 643 | 618 / 618 |
| Toggle | 93666 / 93856 | 93666 / 93672 | 93666 / 93666 |
| FSM states and transitions | 100% | 100% | 100% |
| **Open code bins** | **262** | **34** | **0** |

The 262-bin what-if yields 100% for each DUT code metric. It removes
228 pending candidates, 20 Formal-open items and 14 open timing items.
Per-instance reconciliation confirms that the denominators dropped by the
requested bins and every covered numerator stayed constant. Native URG
mapping uses explicit instance-scoped objects, including direction and bit
selection for Toggle. Two native Line blocks map to two reported lines each.
The assertion results and FSM denominators are identical across the three
reports.

The 228-candidate what-if leaves 3 Branch, 25 Condition and 6 Toggle gaps.
Official signoff still has zero applied waivers. The 228 candidates await
independent review and final approval. The other 34 bins still require
product evidence.

The paired reports, native mapping CSV, both analysis-only `.el` files, VDB
list and verification manifest are in
`runs/thermo5_r16_waiver_whatif_20261127_nmFtum/`.

## 11. Round 17 closure: directed witnesses and compositional product formal — 2026-12-01

**Result: 262 → 259 Raw open bins (503 VDBs PASS); 31 of 34 remaining gaps
closed (3 legal Raw hits + 28 VC Formal proofs). Disposition: 256
`EXCLUSION_CANDIDATE`, 3 `FORMAL_OPEN` (bounded unreachable to depth 59–75),
0 `OPEN`. Approved waivers remain 0 (official Raw = Adjusted).**

No product RTL changed in Round 17. Three deterministic legal witnesses were
verified on the exact Round 16 product `simv` and added to `DIRECT_CASES` in
`dv/uvm/sim/run_thermo5_code_coverage_closure.py`:

- `fr_b33_g11_rp3` (`thermo5_sku_axil_frame_replacement_test`, beat 33, 11-cycle
  gap, `run_phase=3`): closes `u_interp_1:66:0/1` (`q_count != 2 && q1_start`).
- `gs_b25_g20` (`thermo5_sku_axil_graceful_stop_test`, beat 25, 20-cycle gap
  during graceful STOP drain, 0 underflow): closes `u_cdc:127:1/1/0/1`.
- `bp_s10_o24` (`thermo5_sku_axil_boundary_phase_test`, 112-word 3-frame
  stream `1,29,57`, `start_after_beats=10, offset=24`): closes `u_cfg:333:1/0/1`.

Three VC Formal V-2023.12-SP2 suites (zero black boxes) closed 28 bins:

- `dv/uvm/formal/thermo5_product_lifecycle_fpv_harness.sv`: proves 5 base helper
  lemmas (including FIFO pointer parity `(wr_ptr_q ^ rd_ptr_q) == count_q[0]`
  and control-plane FSM invariant under the documented STOP/restart contract),
  then proves exact per-stage real-word conservation
  `outstanding_words_q == real_words_in_flight <= 28` and
  `!core_datapath_enable -> real_words_in_flight == 0`. All 6 target assertions
  prove non-vacuously (`a_outstanding_lt_32`, `a_no_counter_saturation`,
  `a_no_counter_underflow`, `a_pa_valid_implies_outstanding_nonzero`,
  `a_enable_low_implies_interp_empty`, `a_ingress_closed_implies_run_seen`) and
  `c_dut_218_0_1` is UNCOVERABLE (20 bins closed).
- `dv/uvm/formal/thermo5_frontend_tail_metadata_fpv_harness.sv`: proves 8
  compositional 1-cycle inductive stream-order lemmas across full
  `tid32_thermo5_frontend_tx` (including both elastic FIFOs and 11-stage
  `dpd_vector16_memory_poly`), proving `u_interp_1:277:1/1/1/1`,
  `u_interp_2:277:1/1/1/1`, and `u_interp_2:74:0/1` UNCOVERABLE (3 bins closed).
- `dv/uvm/formal/thermo5_axil_cfg_r17_harness.sv`: proves `u_cfg:190` write-case
  default under OKAY, `u_cfg:93:0/1/1`, and `u_cfg:333:0/1/1` UNCOVERABLE with
  3/3 non-vacuous assertions (3 bins closed).
- `thermo5_cdc_data_empty_harness` (Generic FIFO `fifo_rd_valid == !fifo_rd_empty`):
  maps `u_cdc:127:0/1/1/1` and `127:1/0/1/1` (2 bins).

| DUT metric (503 VDBs) | Raw | 256-candidate `-excl_strict` | 259-bin `-excl_strict` |
|---|---:|---:|---:|
| Line | 3041 / 3053 (99.61%) | 3041 / 3041 (100%) | 3041 / 3041 (100%) |
| Branch | 531 / 536 (99.07%) | 531 / 531 (100%) | 531 / 531 (100%) |
| Condition | 621 / 673 (92.27%) | 621 / 624 (99.52%) | 621 / 621 (100%) |
| Toggle | 93666 / 93856 (99.80%) | 93666 / 93666 (100%) | 93666 / 93666 (100%) |
| FSM & Functional | 100% | 100% | 100% |
| **Open code bins** | **259** | **3** | **0** |

Both strict `-excl_strict` URG runs completed with zero warnings and unchanged
covered numerators. The 3 remaining `FORMAL_OPEN` bins (`u_cdc:231:0/1/1`,
`dut:98:1/0/1/1/1`, `u_interp_2:66:0/1`) were bounded unreachable to depths
59–75 with zero counterexamples. Evidence: `docs/verification/data/thermo5-r17/`
and `runs/thermo5_r17_closure_20261201/`.
