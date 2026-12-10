# Thermo5 Round 12 — Product Top RDC Closure by Reset Sequencing

**Status: RDC CLOSED at Product Top (EF1 and MASH 1-1, 0 Errors / 0 Warnings);
CDC 0 Errors, 19 CDC-goal Warnings per architecture remain OPEN.**
This is a research candidate in an isolated worktree. Nothing was committed,
merged, or promoted.

> **Update (Round 12b):** VC Formal block proofs, the convergence review, and
> an RTL fix for a real drain-ordering race (four-phase drain handshake) are in
> [`thermo5-round12b-cdc-warning-disposition.md`](thermo5-round12b-cdc-warning-disposition.md).
> Final SpyGlass evidence is the v7 runs: RDC 0/0, CDC 0 Errors and 21
> dispositioned Warnings per architecture.
>
> **Update (Round 13):** the clock-ratio contract below is retired. The
> AXI-Lite reset now waits for a four-phase core freeze acknowledge, and
> drain completion uses an acknowledge-plus-snapshot. Both are proven without
> ratio assumptions. See
> [`thermo5-round13-ratio-free-ordering.md`](thermo5-round13-ratio-free-ordering.md).

Machine-readable evidence: [`thermo5-round12-evidence-manifest.json`](thermo5-round12-evidence-manifest.json).
Raw tool output is under the ignored `runs/thermo5_round12/` directory.

## Scope and configuration

- Worktree / branch / HEAD: `/home/ray/workspace/dsm_ip_cdc_rdc_round10`,
  `work/thermo5-round10-eco`, `336c1ce2a2f4a780cc586eb77173240c141b9bbd`,
  plus the uncommitted Round 11 changes and the Round 12 changes below.
- Tool: Synopsys SpyGlass V-2023.12-SP1 (`sg_shell`), GuideWare goals
  `rdc/rdc_verify_struct` and `cdc/cdc_verify`; VCS V-2023.12-SP1.
- Product Top: `tid32_thermo5_compiletime_tx`, W=16, GAIN_W=16,
  DPD_MAX_TAPS=1, INTERP_TAPS=2, FPGA_USE_XPM_FIFO=0 (Generic AFIFO),
  DSM_ARCH=0 (EF1) and DSM_ARCH=2 (MASH 1-1).
- DPD: canonical `rtl/dpd/dpd_memory_poly.v`. The Round 10 DPD E4 research
  candidate is no longer needed and is not used.
- Constraints: `research/vcu118_arch/round12_cdc_rdc/round12_product.sgdc`.
  No waiver, `reset_filter_path`, `quasi_static`, black box, `cdc_false_path`,
  or rule disable. The goal default `report_all_reset_cross=yes` is kept.

## Root cause of the Round 11 RDC Errors

All 2,979 (EF1) / 3,687 (MASH) Round 11 `Ar_resetcross01` Errors had the same
shape. There was one reset, `common_aresetn`. Asynchronously reset control
flops drove reset-less payload or storage flops (`Reset: NULL`) on the same
clock: 1,622 through the load enable, 1,357 through data. When reset asserts
asynchronously, a reset-less register can sample a control signal while it
changes. The SpyGlass V-2023.12-SP1 resetless-skip parameters
(`rdc_skip_resetless_flop`, `enable_source_reset_at_sync_rdc`,
`rdc_resetless_qualifier_analysis`) are unsupported in this release. A
measured run left 2,979 → 2,979. A structural fix was therefore required.

## Architecture change: one reset sequencer per clock domain

New module `dsm_reset_seq` (in `rtl/axis/dsm_reset_sync.sv`) samples
`common_aresetn` as data through a two-flop synchronizer. Its outputs change
only on local clock edges:

1. Assertion: `freeze_n` falls first. `rst_n` falls `HOLD` cycles later
   (minimum 2).
2. Release: `rst_n` rises first. `freeze_n` rises one cycle later.
3. A sequence that has started always completes, even after a short pulse.
   Unknown power-up state follows the freeze/assert branch.
4. `ifndef SYNTHESIS` assertions check the ordering on every cycle.

`freeze_n` is ANDed into the load enable of every reset-less register that is
fed by reset-domain control. SpyGlass accepts this only with two coding rules,
which small experiments confirmed:

- `freeze_n` is the **final** AND term of the storage write enable. If it is
  folded into an upstream `ready`, the qualifier reconverges with the source and
  is rejected.
- The storage **write address** is also qualified (`wr_ptr & {freeze_n}`).
  Otherwise the address-decode path is reported as `Qualifier not found`.

Applied to:

| Domain | Storage / logic | File |
|---|---|---|
| core | DPD pipeline (`pipe_ce & rdc_freeze_n`), 16 lanes | `dpd_memory_poly.v`, `dpd_vector16_memory_poly.sv` |
| core | Four two-entry elastic FIFOs (separate reset-less bank block) | `tid32_thermo5_frontend_tx.sv` |
| core | Frame gain (hold branch before `!enable`) | `dsm_frame_gain_vector.sv` |
| core | EF1/EF2 metadata bank, MASH output banks | `thermo5_compiletime_dsm_backend.sv`, `thermo5_mash_backend.sv` |
| core | AXI-Lite mailbox capture (`cfg_pending_core`) | `thermo5_dpd_axi_lite_cfg.sv` |
| source | Generic AFIFO memory write | `dsm_async_fifo.sv`, `dsm_axis14_to_core8_cdc.sv` |
| AXI-Lite | All AXI-Lite handshakes held inactive while frozen | `tid32_thermo5_axi_lite_axis_frontend_tx.sv` |

The wrapper parameter `RESET_SEQUENCER` (default 0) enables the three
sequencers. Only `tid32_thermo5_compiletime_tx` sets it to 1. That top now
connects the raw `common_aresetn` to all three domains, and the cascaded second
reset synchronizer in the AXIS bridge is bypassed (`INPUT_RESET_SYNCED`). Every
other instance ties the new `rdc_freeze_n` / `wr_freeze_n` / `s_axis_freeze_n`
/ `core_freeze_n` ports high, which is the original behavior. Module and
instance hierarchy is unchanged, so coverage paths and hierarchical TB
references keep working.

### AXI-Lite to core ordering

After the core domain was sequenced, the AXI-Lite mailbox (reset immediately)
could change while the core was still capturing it. This was 5 native Errors,
and a real reset-ordering window. The AXI-Lite domain therefore also uses
`dsm_reset_seq` with `AXIL_RESET_HOLD=2`. The core capture enable uses
`core_freeze_n` as its final term. The ordering relies on the clock ratio:
`(AXIL_RESET_HOLD + 1) × 10 ns = 30 ns > 3 × 4.571 ns = 13.7 ns`. The
wrapper asserts in simulation that `axil_rst_n` never falls while
`core_freeze_n` is high. The SGDC states the same contract next to the
corresponding qualifier.

### Contract changes for the compile-time Product Top (SPEC impact)

- All three clocks must run while `common_aresetn` is asserted. The domain
  resets assert synchronously, 2 + HOLD (+1 metastability) local cycles after
  `common_aresetn`.
- External interfaces go inactive when their domain freezes (≤ 3 local clock
  edges), not combinationally at the reset edge: AXI-Lite ready/valid, AXIS
  `tready`, PA `valid`/`ready`.
- Required clock-ratio contract: `(AXIL_RESET_HOLD + 1)·T_axil > 3·T_core`.
- Before promotion, update the compile-time reset contract in the DE/DV handoff
  documentation
  (`docs/verification/compiletime_architecture_20261121/de_dv_handoff_checklist.md`)
  and the integration notes. The runtime-top SPEC is unaffected.

## Results

### RDC (`rdc/rdc_verify_struct`)

| Architecture | Round 9 | Round 11 | Round 12 Errors | Round 12 Warnings | Paths reported Synchronized |
|---|---:|---:|---:|---:|---:|
| EF1 | 4,379 | 2,979 | **0** | **0** | 3,369 |
| MASH 1-1 | 5,087 | 3,687 | **0** | **0** | 3,955 |

Synchronization methods reported by the tool:

| Method | EF1 | MASH |
|---|---:|---:|
| Synchronization at And gate (user-defined qualifier) | 2,446 | 2,812 |
| Enable Based User-Defined Qualifier | 786 | 908 |
| Mux-select sync (user-defined qualifier) | 95 | 95 |
| Synchronization at Or gate (user-defined qualifier) | 32 | 130 |
| Conventional multi-flop | 10 | 10 |

The qualifier constraints are user declarations, and SpyGlass checks their
structure. The ordering that makes them valid is guaranteed by construction in
`dsm_reset_seq`. For the AXI-Lite → core case, it is guaranteed by the clock-ratio
contract. Both are covered by simulation assertions, which never fired in any
run below. Neither is formally proven in Round 12.

### CDC (`cdc/cdc_verify`, GuideWare defaults)

| Rule | Round 11 | Round 12 EF1 | Round 12 MASH | Status |
|---|---:|---:|---:|---|
| CDC Errors | 0 | 0 | 0 | PASS |
| `Ac_datahold01a` (Partially-Proved) | 8 | 9 | 9 | OPEN |
| `Ac_cdc01a` `cfg_ack_core` hold (Partially-Proved) | 1 | 1 | 1 | OPEN |
| `Ac_conv01` | 3 | 3 | 3 | OPEN |
| `Ac_conv02` `fifo_rd_count[4]` Gray (Partially-Proved) | 1 | 1 | 1 | OPEN |
| `Ac_conv03` | 2 | 2 | 2 | OPEN |
| `Reset_sync04` | 5 | 3 | 3 | OPEN |
| **CDC-goal Warnings** | **20** | **19** | **19** | OPEN |

- The cascaded AXIS bridge synchronizer removal fixed 2 `Reset_sync04`. The
  remaining 3 name data synchronizers (`tx_active_sync1`/`cfg_ack_sync1`,
  AFIFO Gray bit 1/0) as repeated synchronization of their own domain reset.
  The tool's inference basis is not yet understood.
- The new 9th `Ac_datahold01a` is the AXI-Lite mailbox → `cfg_pending_core`
  data-enable sequencing check. An earlier run reported it PASSED; the final
  default-goal run reports Partially-Proved.
- Design-read warnings (pre-existing): `SYNTH_5143` initial blocks
  (6 EF1 / 7 MASH), `SYNTH_12608` static-config latch inference for
  `arch_req_q`/`arch_ack_core`, `WRN_1024` `$signed` of signed operands
  (3), `SYNTH_5166` MASH `$error` (1). The Round 12 `dsm_reset_seq` initial
  check was removed so it adds none.

Exploratory (non-default) CDC run with `enable_fifo=strict`, `Ac_fifo01`
added, and `fa_atime=300`:

- The AFIFO is recognized as a FIFO, and its 8 data-hold checks become
  `DISABLED (FIFO Synchronized)`. But `Ac_fifo01` overflow/underflow is only
  Partially-Proved, so this does not close the family.
- MASH output banks report 8 `Ac_fifo01` **FAILED** (Error). The counterexample
  VCD (`Ac_fifo01.1.2.vcd`) shows `freeze_n` low with `rst_n` high. That is the
  legal pre-reset freeze window. The tool inferred `bank_ptr`, the
  freeze-qualified address, as the write pointer, and it reads 0 there while the
  real `wr_ptr`=1 and `fifo_count`=1. The read consumes valid entry 0, but
  `bank_ptr==rd_ptr` is judged empty. The real FIFO is protected by
  `fifo_count`. This is an inference conflict caused by the address
  qualification, not an observed functional failure. It remains OPEN until the
  bank invariants are proven or the banks are coded so that FIFO inference uses
  the true pointers.

## Simulation evidence

Compile-time Product Top (sequencer enabled), VCS/UVM, Generic FIFO, canonical
DPD, final RTL:

| Test | EF1 | MASH |
|---|---|---|
| `thermo5_compiletime_bittrue_test` (56 words) | PASS, mask f, unweighted | PASS, mask 3, weighted |
| `thermo5_compiletime_reset_epoch_test` (reset under PA stall, 56-word replay) | PASS (20 discarded beats, 8 stall cycles) | PASS (20 discarded beats, 3 stall cycles) |

All four have 0 UVM warnings/errors/fatals and 0 SVA errors. That includes the
`dsm_reset_seq` ordering assertions and the AXI-Lite→core ordering assertion.

Legacy behavior (sequencer disabled, freeze tied high) uses the
`thermo5-vcs-regression` and `thermo5-axil-vcs-regression` test lists. Each was
run per test on Round 12 and on a clean `git archive` of HEAD `336c1ce`, with
the same Python vectors (`--seed 271031`, centered cubic, EF2, STEP 5120):

| Result | Tests |
|---|---|
| PASS on both | bittrue, fifo_boundary, reset, reset_sweep, main negative, axil config, graceful stop, coeff transport, nonlinear DPD, tap4 identity, boundary phase, mailbox negative, parameter guard (13) |
| FAIL on both, same ID and time | bubble_backpressure `BUBBLE_COVERAGE`; fifo_empty `BITTRUE` @294,894 ps; axil register_access `AXIL_TAPS_MIDRANGE_COMMIT` @900,000 ps (test expects MAX_TAPS=1, regression builds MAX_TAPS=4); axil illegal-frame negative, missing `centered_cubic_stage2_frame_tail` event (4) |

The four failures exist on the baseline and are not caused by Round 12. The
full regression make targets stop at the first failure on both trees.

NOT RUN: Windows XSim directed test (no PowerShell/Vivado in this WSL
environment), Vivado/DC timing and PPA, formal proof of the sequencer and of
the AXI-Lite→core ordering, and SpyGlass on the XPM FIFO build.

## Commands

```bash
# SpyGlass (from runs/thermo5_round12)
R=../../research/vcu118_arch/round12_cdc_rdc/run_one.sh
SG=$PWD/../../research/vcu118_arch/round12_cdc_rdc/round12_product.sgdc
$R $PWD/v4_ef1_rdc 0 rdc/rdc_verify_struct "" canonical $SG
$R $PWD/v4_mash_rdc 2 rdc/rdc_verify_struct "" canonical $SG
$R $PWD/v5_ef1_cdc 0 cdc/cdc_verify "" canonical $SG
$R $PWD/v5_mash_cdc 2 cdc/cdc_verify "" canonical $SG
R12_ADDRULES=Ac_fifo01 $R $PWD/v4_ef1_cdc 0 cdc/cdc_verify "enable_fifo strict fa_atime 300" canonical $SG

# Compile-time Product Top UVM (runs/thermo5_round12/sim)
./run_sim.sh 0 ef1; ./run_sim.sh 2 mash

# Legacy regression lists
python3.12 dv/uvm/refmodel/python/generate_thermo5_frontend_vectors.py \
  --output-dir runs/thermo5_round12/vectors_ef2_centered --words 56 --seed 271031 \
  --interp-mode centered_cubic --interp-taps 2 --tidsm-order 2 --step 5120 \
  --frame-start-words 1,15,36 --frame-gains 16384,14336,12288
make -C dv/uvm/sim thermo5-vcs-regression PYTHON=python3.12 \
  THERMO5_VECTORS=$PWD/runs/thermo5_round12/vectors_ef2_centered \
  THERMO5_OUT=$PWD/runs/thermo5_round12/thermo5_main_vcs
make -C dv/uvm/sim thermo5-axil-vcs-regression PYTHON=python3.12 \
  THERMO5_VECTORS=$PWD/runs/thermo5_round12/vectors_ef2_centered \
  THERMO5_OUT=$PWD/runs/thermo5_round12/thermo5_axil_main_vcs
```

## Remaining work

1. CDC Warnings (19/architecture). Prove the partially proved data-hold and
   Gray checks: block-level or VC Formal proof of AFIFO data hold,
   `cfg_ack_core` hold, and `fifo_rd_count` Gray. Review each `Ac_conv01/03`
   convergence and either restructure it (for example, carry `ingress_closed`
   in-band through the FIFO) or record a design decision. Explain or fix the
   3 `Reset_sync04` inferences.
2. MASH bank `Ac_fifo01` FAILED under FIFO inference: prove the bank
   invariants or restructure the banks so FIFO inference sees the true pointers.
3. Formally prove the `dsm_reset_seq` ordering and the AXI-Lite→core
   clock-ratio contract, or replace the latter with a handshake-based ordering.
4. Timing/PPA impact of the freeze AND terms (Vivado OOC at 218.75 MHz, DC),
   XPM FIFO build, and Windows XSim.
5. Update the compile-time reset contract documentation and obtain review before
   any promotion.
