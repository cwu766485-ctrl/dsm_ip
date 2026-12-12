# V1.8 open-gate closure: V18-SYS-06, V18-SYS-07, V18-SYS-11

Date: 2026-12-11. RTL unchanged (frozen `c4033e0`). Netlists, SDF and
libraries are the R0 inputs bound by
`asic/release/signoff_summary/FRONTEND_SIGNOFF_MATRIX.md`.

The waivers were prepared during this closure. The project owner reviewed
and accepted [SPYGLASS_DISPOSITION_LEDGER.csv](SPYGLASS_DISPOSITION_LEDGER.csv)
(117 lint/CDC line waivers) on 2026-12-11, and on the same day reviewed and
accepted the five parent RDC groups RDC-01 to RDC-05
(`asic/integration/thermo5_soc_reset_ref_rdc*.awl`).

## Summary

| Testpoint | Before | After | Scope of the closure |
| --- | --- | --- | --- |
| V18-SYS-06 Lint/CDC | OPEN: 105/115 lint and 17 CDC warnings | PASS: 0 errors, 0 unwaived warnings, both SKUs | IP RTL; parent CDC constraints are an integration item |
| V18-SYS-07 parent reset/RDC | OPEN: 10,364/10,492 `Ar_resetcross01` | PASS on the reference parent: 0 unwaived RDC errors; 32/32 simulations | Reference parent `thermo5_soc_reset_ref`; the real SoC must implement the same contract |
| V18-SYS-11 timed GLS | OPEN: `NOT_RUN_NO_MATCHED_SDF` | PASS: EF1 and MASH11 Max/Min 16/16 bit-true, every violation classified, 0 unexplained | Pre-layout SDF (no routed parasitics) |

## V18-SYS-06: SpyGlass lint and CDC

Tool: SpyGlass V-2023.12-SP1, GuideWare 2021.09 `block/initial_rtl`, goals
`lint/lint_rtl` and `cdc/cdc_verify_struct`, block SGDC
`asic/constraints/thermo5_asic_tx_top_struct.sgdc`, the same setup as the
V1.8 product refresh (`runs/v18_product_refresh.PFFJ5i`).

Every warning was reviewed against the source line and given one waiver
that names the rule and the line (`waive -file_line`), not a rule-wide
waiver. 117 distinct sites, 99 for EF1 and 107 for MASH11:

| Class | Sites | Meaning |
| --- | ---: | --- |
| STYLE | 82 | Coding idiom (default-then-override assignment, task-written state, redundant signed cast, FSM style, argument width with values that fit) |
| NO_HW | 18 | Creates no hardware in this product (parameter-check initial block, unused diagnostic output or variable, enable folded to constant) |
| CDC_REVIEWED | 13 | Convergence of independently synchronized levels/Gray pointers, and resets synchronized twice in one domain; see below |
| BY_DESIGN | 4 | Reset used as a data qualifier (ingress gating, RF mute); fixed-point truncation that matches the bit-true model |

The CDC sites, in detail:

- `Ac_conv01/03`: single-bit levels (RUN, drain, source error, core
  active) and 2-bit Gray prefill counts converge in one decision. Each is
  a level that holds for many destination cycles around the event, so a
  one-cycle skew delays the decision by one cycle. Existing evidence: the
  CDC frame-start/end, restart-FIFO and mailbox formal proofs and the
  restart regressions.
- `Ac_conv02`: bits of one Gray pointer compared for full/empty. One bit
  changes per step; the comparison is conservative.
- `Reset_sync04`: a reset pin feeds both `dsm_reset_sync` and directly
  reset synchronizer stages of the same domain. Ingress is gated by the
  synchronized reset (`s_axis_tready = s_rst_n && fifo_wr_ready`), so the
  one- or two-cycle release difference cannot accept a beat.

Result, `runs/v18_sys06_sg2/{ef1,mash11}_ip`:

| SKU | Lint waived | CDC waived | Unwaived lint/CDC | Fatal/error |
| --- | ---: | ---: | ---: | ---: |
| EF1 | 105 | 17 | 0 | 0 |
| MASH11 | 115 | 17 | 0 | 0 |

The waived counts equal the V1.8 totals, so no message was waived that was
not reviewed. Parent clock constraints for the three asynchronous clocks
remain an SoC integration item (the IP SGDC already declares them
asynchronous).

## V18-SYS-07: parent common reset and RDC

`asic/integration/thermo5_soc_reset_ref.sv` is a reference parent, not
product RTL. One `por_n` asserts all three IP resets asynchronously, and a
`dsm_reset_sync` per domain releases them. This is the contract that
V18-BLK-12 and F012/F038 require of the SoC.

RDC, SpyGlass `rdc/rdc_verify_struct`:

- On the IP alone (three independent resets) there are 10,364 (EF1) and
  10,492 (MASH11) `Ar_resetcross01` errors. Five of them cross reset
  domains: `cfg_mailbox_q` (AXI-Lite reset) to `cfg_pending_core` (core
  reset), which is the F012/F038 independent-reset case.
- On the reference parent those five do not occur. All remaining errors
  (11,326 EF1, 11,486 MASH11) go from `por_n`-reset flops to non-reset
  flops of the same clock domain: the frontend payload pipeline, the DPD
  coefficient pipeline, the gain pipeline, FIFO memory and the MASH11 PA
  word pipeline. They are waived in five groups
  (`asic/integration/thermo5_soc_reset_ref_rdc*.awl`) because each
  destination is rewritten before it is consumed after reset.
- Result, `runs/v18_sys07_sg_parent/{ef1,mash11}`: 0 unwaived lint, CDC or
  RDC messages; 11,330 and 11,490 RDC messages waived.

Simulation, `integration/tests/tb_thermo5_asic_tx_top.sv` with
`+define+THERMO5_SOC_RESET_REF` (`make v18-soc-reset-ref`): the ASIC RTL
smoke (payload bit-true, reset during a pending AXI-Lite write, underflow
recovery, link loss) runs through the reference parent with `por_n`
released at a random phase. 16 seeds per SKU, 32/32 PASS, 128 reset
epochs. Release orders seen (A AXI-Lite, S source, C core): EF1 CSA 44,
CAS 20; MASH11 CSA 48, CAS 15, SCA 1.

Gate-level support: zero-delay Post-DFT GLS starts the non-reset flops at
X and found 0 post-reset Xs (V18-SYS-10). The timed GLS below shows the
asynchronous reset assertion reaching non-reset state as timing-check
violations on the first core edge, followed by a bit-true epoch.

Integration requirement that remains with the SoC: drive the three reset
pins from one source with common asynchronous assertion and per-domain
synchronized release, as `thermo5_soc_reset_ref` does. A SoC that resets
one domain alone is outside the contract (V18-BLK-12).

## V18-SYS-11: timed SDF GLS

Inputs: the R0 Pre-layout SDF candidates (PrimeTime V-2023.12-SP2, SDF 3.0,
derates 0.95/1.05, no routed parasitics) exported from the same Post-DFT
netlists the zero-delay GLS uses (EF1 `e46c77aa...`), with the RVT Verilog
model `tcbn28hpcplusbwp7t40p140.v` (`e7c023f7...`). Max uses the ssg0p81vm40c
SDF and its max triplet, Min the ffg0p99vm40c SDF and its min triplet.

`asic/gls/scripts/run_gls.py --sdf FILE --delay max|min` drops
`+nospecify`, annotates with `-sdf`, keeps timing checks (`+neg_tchk`) and
classifies every timing-check violation:

| Class | Rule | Why it is not a timing failure |
| --- | --- | --- |
| `sync_first_stage` | instance listed in `asic/gls/config/cdc_sync_first_stage.txt` (26 first flops of the CDC and reset synchronizers, from the SpyGlass `Ac_sync01`/`Ar_sync01` list) | metastability window the synchronizer absorbs |
| `reset_assertion` (V1.8 only; split in V1.10, see below) | within one core period (4.571 ns) after the TB common reset falls | asynchronous reset assertion reaching non-reset state, the RDC class of V18-SYS-07 |
| `reset_flop` (V1.10) | same window, on a flop with an asynchronous clear or set pin (from the cell model) | the reset overwrites what the flop captured |
| `rdc_destination` (V1.10) | same window, on a non-reset flop listed in `asic/gls/config/rdc_destinations.txt` (44 signatures, RDC-01 to RDC-05) | an owner-accepted RDC destination, rewritten before use |
| `icg_gating` (V1.10) | same window, on a clock-gate enable whose gated registers are all reset flops or RDC destinations | the gated registers are reset or rewritten |
| `scan_shift` | check on scan-in pin SI (armed only while SE=1) | the TB shifts at the asynchronous functional clocks; V1.7 shift-mode STA at the test clock is positive (setup 44.8 ns, hold 0.045 ns or more, both corners) |
| `other` | anything else | fails the case |

A case passes only if it is also bit-true with zero UVM errors.

SDF annotation, both EF1 corners: 0 errors. All IOPATH, INTERCONNECT and
setup/hold entries annotate. 597,084 conditional `$removal` checks on
asynchronous clear/set pins find no matching condition in the Verilog
model (`SDFCOM_CFTC`); removal timing therefore rests on PrimeTime, not on
this simulation. 30 `SDFCOM_IWSBA` notes (interconnect still annotated).

EF1 results (`runs/v18_sdf_gls_ef1_max2`, `runs/v18_sdf_gls_ef1_min`;
classes recomputed from the logs with the final classifier):

| Case | Max words | Max violations (class) | Min words | Min violations (class) |
| --- | ---: | --- | ---: | --- |
| config | 1,232 | 0 | 1,232 | 0 |
| starvation | 1,207 | 0 | 1,207 | 0 |
| reset_stream | 1,232 | 624 (623 reset_assertion, 1 sync_first_stage) | 1,232 | 0 |
| scan_switch | 1,232 | 16 (15 scan_shift, 1 sync_first_stage) | 1,232 | 15 scan_shift |

All 8 cases: bit-true, 0 UVM errors, 0 oracle mismatches, `other` = 0.
The 623 reset-assertion violations are all on the first and second core
edges after the mid-stream reset falls (reset at 558.714 ns, checks at
559.999 ns and 560.145 ns): clock-gate enables and TID feedback registers
of the EF1 branches, then a bit-true epoch.

MASH11 results (`runs/v18_sys11_gls2/mash11_{max,min}`, netlist
`9b7f6142...`, run with the final classifier). SDF annotation 0 errors;
329,440 conditional `$removal` checks unmatched, as for EF1:

| Case | Max words | Max violations (class) | Min words | Min violations (class) |
| --- | ---: | --- | ---: | --- |
| config | 1,232 | 0 | 1,232 | 0 |
| starvation | 1,203 | 0 | 1,203 | 0 |
| reset_stream | 1,232 | 673 (672 reset_assertion, 1 sync_first_stage) | 1,232 | 0 |
| scan_switch | 1,232 | 12 (11 scan_shift, 1 sync_first_stage) | 1,232 | 11 scan_shift |

All 8 cases: bit-true, 0 UVM errors, 0 oracle mismatches, `other` = 0.

Result: 16/16 cases on two SKUs and two corners. V18-SYS-11 is PASS for
Pre-layout timed GLS.

What this does not cover:

- Correction (2026-12-11): an earlier version of this page gave MASH11 a
  -0.010 ns functional setup slack at ssg0p81vm40c. That was the Round 1
  state before the V1.7 ECO. A PrimeTime rerun with the frozen sized
  netlist, `mode.sdc`, library and derate reproduces the frozen
  **+0.009308 ns** at DPD lane 11 `q_gr_s7_reg_0__63_`
  ([status reconciliation](../v110-review/STATUS_RECONCILIATION.md), F1).
  The margin is pre-layout. V1.10 extends STA to five corners
  (R2-COV-01, see below); ssg -40 °C stays the worst setup corner.
- Removal checks on asynchronous clear/set pins are not annotated (see
  above) and rest on PrimeTime (V1.10: 0 recovery/removal violations at
  five corners).
- Post-P&R SDF with routed parasitics is outside this release.

## V1.10 update (2026-12-12)

Review findings F4 and F5 ([status reconciliation](../v110-review/STATUS_RECONCILIATION.md)):

- Timed GLS reruns with the classifier inside `asic/gls/scripts/run_gls.py`
  (the V1.8 classes above were recomputed after the runs) and two more
  scenarios, `backpressure` and `gated_wakeup`. Same netlists, SDF and
  cell model. Zero-delay 12/12, Max 12/12, Min 12/12; all bit-true,
  0 UVM errors, `other` = 0. Max violations by class:

| SKU | reset_stream | scan_switch | other cases |
| --- | --- | --- | --- |
| EF1 | 165 reset_flop, 458 icg_gating, 1 sync_first_stage | 15 scan_shift, 1 sync_first_stage | 0 |
| MASH11 | 18 reset_flop, 654 icg_gating, 1 sync_first_stage | 11 scan_shift, 1 sync_first_stage | 0 |

  Min: only `scan_switch` (15 and 11 scan_shift). No violation lands on an
  RDC destination or in the `other` class.
- Five-corner PrimeTime (`asic/sta/run_v110_corner_sta.py`): 30/30 runs
  positive; recovery and removal 0 violated.
- Bounded CDC crossing STA (`asic/sta/run_v110_cdc_sta.py`): 780 classified
  crossings per SKU, 0 unclassified, worst slack +3.870 ns.

Commands:

```bash
python3 asic/gls/scripts/run_gls.py --sku ef1 --cell-model $GLS_CELL_MODEL \
  --out-dir runs/<new> --sdf <ssg0p81vm40c candidate.sdf> --delay max
python3 asic/sta/run_v110_corner_sta.py --nldm-dir $TSMC28_STD_NLDM
python3 asic/sta/run_v110_cdc_sta.py --nldm-dir $TSMC28_STD_NLDM
```

## Reproduce

```bash
make v18-signoff-spyglass SG_SKU=ef1 SG_TOP=ip     SG_OUT=runs/<new>
make v18-signoff-spyglass SG_SKU=ef1 SG_TOP=parent SG_OUT=runs/<new>
make v18-soc-reset-ref V15_OUT=runs/<new>
make v18-gls-sdf GLS_SKU=ef1 GLS_DELAY=max GLS_CELL_MODEL=<RVT model> \
  GLS_SDF=<R0 ssg SDF> GLS_OUT=runs/<new>
```
