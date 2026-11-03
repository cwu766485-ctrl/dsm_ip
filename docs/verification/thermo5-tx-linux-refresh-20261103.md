# Thermo5 TX Linux Verification Refresh — 2026-11-03

## Scope and result

This checkpoint uses the `codex/thermo5-tx-frame-tail-full-chain-formal`
worktree, starting from Git HEAD `4ec3cbd3fa2bcadb6efc4d0be76fa38ed033dc37`.
The frozen product RTL is unchanged at source SHA
`1236d49c72360aa62e316aea147528d93a1b3705`: Centered-Cubic x2+x2, EF2
ORDER=2 / STEP=5120 / 20-bit state, one-tap Identity DPD reset image, four
64-bit PA planes, AXI-Lite control, and Generic FIFO.

Fresh Linux checks pass for this selected scope: product-hierarchy VCS compile,
13 directed AXI-Lite tests, six Generic-front-end tests, a separate
expected-negative test, 42 hardware-tool Python unit tests, and Raw URG
generation. The EF2 long-corner test passes with positive and negative clamp,
clamp stall, state-rail stall, reset/replay, and 2,072 bit-true PA words. This
is a selected Linux RTL/UVM checkpoint, not full TX code-coverage or physical
signoff.

The complete 247-test historical URG snapshot remains the full-run reference.
This refresh is a new 13-test VDB subset from one product-hierarchical
compile; it does not replace or directly compare with the larger historical
inventory.

## Verification-only changes

- `thermo5_sku_coverage.svh`: accepted TLAST tracking applies the
  32-beat-multiple packet condition only to the AXI-Lite wrapper. The
  standalone frontend accepts its legal short-frame TLAST without a false
  frame-end checker failure.
- `thermo5_sku_reset_test.svh`: final-word PA backpressure is requested
  immediately after the penultimate transfer. The old extra half-cycle could
  consume the tail before the sink driver applied READY.
- `thermo5_sku_axil_ef2_corner_test.svh`: detect the registered EF2 rail state
  just after the active edge before requesting backpressure. Falling-edge
  polling added a cycle and missed the transient rail state. Timeout messages
  now include the test phase and public/read-only interface diagnostics.

No synthesizable RTL, product algorithm, fixed-point definition, latency, or
external interface changed.

## Tools and product configuration

| Item | Value |
|---|---|
| Python | 3.12.13 |
| VCS | V-2023.12-SP1_Full64 |
| URG | V-2023.12-SP1 |
| Product top | `thermo5_sku_uvm_tb` |
| Coverage hierarchy | `dv/uvm/sim/thermo5_tx_product_coverage.hier` (`+tree thermo5_sku_uvm_tb.dut`) |
| Defines | AXI-Lite, Centered-Cubic, `TIDSM_ORDER=2`, `STEP=5120`, `DPD_MAX_TAPS=1` |
| WSL architecture override | `VCS_ARCH_OVERRIDE=linux` for installed Linux64 tools |

Compile result: **PASS**. VCS used
`-cm line+cond+fsm+tgl+branch+assert` with the product-only `-cm_hier` file. The
exact command, compile log hash, and design VDB tree hash are in the run
manifest.

## Fresh AXI-Lite directed tests

All 13 tests ran from the same compile/VDB with zero UVM warnings, errors, or
fatals.

| Test | Seed | Result |
|---|---:|---|
| AXI-Lite register access | 420100 | PASS |
| Product Identity configuration | 610801 | PASS |
| Graceful STOP/drain | 420108 | PASS |
| Coefficient transport | 610803 | PASS |
| Reset sweep | 610802 | PASS |
| STOP/restart | 610215 | PASS |
| Reset-release source handshake | 610713 | PASS |
| Non-Identity one-tap DPD saturation | 620131 | PASS |
| Boundary phase | 420107 | PASS |
| Multi-agent virtual-sequence smoke | 620301 | PASS |
| Reset with pending COMMIT | 630002 | PASS |
| Frame replacement | 620510 | PASS; target pop/push bins remain open |
| EF2 long-corner qualification | 271030 | PASS |

The EF2 test accepted 1,184 source beats and checked 2,072 four-plane PA
words. It recorded 683 positive and 979 negative clamp events, 30 clamp-stall
cycles, 234 state-at-rail cycles, and 20 state-rail stall cycles. Underflow,
protocol error, UVM warning, UVM error, and UVM fatal counts were all zero.
The frame-replacement stream oracle passed 112/112 words, but its branch probe
reported stage 1 and stage 2 as `0/1/1`; those code-coverage targets remain
open.

The separate Generic-front-end run passed six tests: bit-true,
bubble/backpressure, FIFO boundary, FIFO empty/short frame, reset, and reset
sweep. Its expected-negative illegal-frame test passed the expected-assertion
checker. These Generic runs are not mixed into the AXI-Lite product Raw VDB
list.

## Fresh Raw URG — selected 13-test subset

URG merged one design VDB and the 13 test VDBs from the same product-hierarchy
compile. No `.el` directive was applied. Counts are raw covered / total bins:

| Metric | Covered / total | Percent | Missing |
|---|---:|---:|---:|
| Branch | 517 / 637 | 81.1617% | 120 |
| Condition | 629 / 849 | 74.0872% | 220 |
| Line | 3,330 / 3,796 | 87.7239% | 466 |
| Toggle | 86,826 / 104,480 | 83.1030% | 17,654 |
| FSM states | 13 / 13 | 100% | 0 |
| FSM transitions | 22 / 22 | 100% | 0 |

The master waiver ledger has 371 `PENDING` rows, zero approved waivers, and
zero active `.el` directives. This selected Raw report has no Adjusted URG
companion; the historical 247-test report remains the source for the
previously checked Raw=Adjusted result. No denominator was reduced.

URG lists nine covergroups with an aggregate score of 93.34%:

| Group | Score |
|---|---:|
| `reset_pending_cg` | 56.25% |
| `core_cg` | 87.50% |
| `source_cg` | 96.30% |
| `stop_restart_cg` | 100% |
| `ef2_cg` | 100% |
| `plane_atomic_cg` | 100% |
| AXI-Lite read, write, reset groups | 100% each |

These simulation covergroup scores are not the source-linked 392/392
applicable-bin matrix from the historical full inventory. The latter remains
historical evidence and was not rerun here.

The selected legal assertion report has 13 DUT successes, zero failures, two
uncovered, and two without attempts. The two DUT properties without legal
attempts are `q1_tail` in Centered-Cubic stages 1 and 2; the legal 56-sample
frame contract does not trigger the malformed-tail guard. The two other
no-attempt records are `uvm_reg_map` library properties, outside the DUT.
Existing full-chain Formal evidence proves the exact legal `q1_tail`
antecedents unreachable, but their Raw bins remain present and pending
independent waiver review. The illegal-frame assertion test is a separate
expected-negative class and is not merged into this legal Raw report.

## Linux signoff state

| Area | Result |
|---|---|
| Selected legal directed UVM | PASS, 13/13 AXI-Lite tests |
| Generic-front-end directed smoke | PASS, 6/6; negative class separate |
| Python hardware-tool unit suite | PASS, 42/42 |
| EF2 long-corner / reset replay | PASS, 2,072/2,072 bit-true PA words |
| Selected Raw code coverage | `RAW_100_OPEN`; exact counts above |
| Waivers / Exclusions | 371 pending; 0 approved; 0 active |
| Outstanding-counter Formal | INCONCLUSIVE; guard branches remain open |
| DPD Identity full-chain Formal | OPEN; leaf proofs do not prove COMMIT/CDC/epoch composition |
| Full 247-test Raw/Adjusted refresh | NOT RUN in this checkpoint; retain historical evidence |
| XPM FIFO / GT Wizard | Vendor simulation/signoff not run here |
| FPGA timing/PPA, board RF and physical QAM256 BER | Outside Linux RTL signoff |

The selected run does not close all DUT code coverage. Continue with exact
reachable-bin closure, outstanding-counter guard proof/witness, DPD full-chain
Identity/COMMIT/CDC proof, and independent review of any proposed waiver.
Formal Inconclusive remains OPEN. Do not claim FPGA, board, or physical
QAM256 signoff from these Linux results.

## Reproduction and evidence

Run from the repository root. The explicit WSL environment selects the
installed Linux64 VCS tools:

```bash
export PATH=/opt/Synopsys/vcs/V-2023.12-SP1/bin:$PATH
export VCS_HOME=/opt/Synopsys/vcs/V-2023.12-SP1
export VCS_ARCH_OVERRIDE=linux
make -C dv/uvm/sim thermo5-vcs \
  THERMO5_USE_AXIL=1 THERMO5_CENTERED_CUBIC=1 \
  THERMO5_TIDSM_ORDER=2 THERMO5_STEP=5120 THERMO5_DPD_MAX_TAPS=1 \
  THERMO5_COV_HIER="$PWD/dv/uvm/sim/thermo5_tx_product_coverage.hier" \
  THERMO5_VECTORS="$PWD/runs/thermo5_tx_closure_current/fresh_vcs_axil_20261103/vectors56" \
  THERMO5_OUT="$PWD/runs/thermo5_tx_closure_current/fresh_product_axil_20261103/vcs"
```

The exact 13 test commands and per-run log/VDB hashes are in
`runs/thermo5_tx_closure_current/fresh_product_axil_20261103/vcs/selected_rerun_manifest.json`.
Combined machine-readable evidence is
`runs/thermo5_tx_closure_current/fresh_product_axil_20261103/linux_checkpoint_manifest.json`
(SHA-256 `5221806f26baf026d2a3a9ad54f4ca29bf9719d65aa4f689ae84592f0894c039`).
The Raw summary is in
`runs/thermo5_tx_closure_current/fresh_product_axil_20261103/raw_summary/summary.json`;
full reports, logs, and VDBs remain under ignored `runs/`.

Python utility check:

```bash
python3.12 -m unittest discover -s tools/hw/tests -v
```

Result: 42/42 PASS. The log SHA is indexed in the machine-readable manifest.
