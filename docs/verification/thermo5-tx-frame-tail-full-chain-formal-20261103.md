# Thermo5 TX Frame-Tail Full-Chain Formal Review

Date: 2026-11-03 (Asia/Singapore)  
Verification source SHA: `74e19368c5b87453d60f8caa87a4aea2f58e31c8`  
Product RTL SHA: `1236d49c72360aa62e316aea147528d93a1b3705`  
Product configuration: Centered-Cubic x2+x2, EF2 ORDER=2 / STEP=5120 /
20-bit state, `DPD_MAX_TAPS=1` with Identity reset image, AXI-Lite and Generic
FIFO.

## Result

**PASS_WITH_RAW_OPEN.** The two line-310 `q1_tail` assertion antecedents are
proven unreachable in the legal product schedule. Both exact active-condition
Covers are `uncoverable`; the packet-end, metadata, FIFO, tail-drop, and output
transfer witness Covers are reached. This closes the composition gap in the
earlier frame-tail review. It does not change Raw URG, approve a waiver, or
activate an exclusion.

The proof composes the production stage-1 centered-cubic interpolator, both
production registered elastic FIFOs, the production 16-lane one-tap Identity
`dpd_vector16_memory_poly` metadata pipeline (11 stages), and the production
stage-2 interpolator. The legal schedule is seven accepted 8-lane vectors per
56-sample DSP frame, eight DSP frames per 448-sample packet, with packet-end
only on the final input vector. Source bubbles and downstream backpressure are
otherwise unconstrained. The sole source hold assumption was reported
non-vacuous.

I/Q data is tied to zero because this run proves metadata reachability, not DPD
arithmetic or bit-true output data. The DPD uses the product Identity
coefficient image. The proof does not include the upstream asynchronous CDC,
frame-gain block, PA, or EF2 output chain.

## Exact Raw records

| Semantic Bin | Raw Bin | Instance / source | Operands | Formal result | URG treatment |
|---|---|---|---|---|---|
| `TXB-8ed12996edaade43bb74` | `8f6d3ab31932cb2fac24` | stage 1, `dsm_interp_x2_centered_cubic_vector.sv:309` | `0/1/1/1` | Reset-empty property proven; exact reset-low Cover uncoverable | Raw miss retained; waiver review pending |
| `TXB-1a3c01edbe1a6cdf4f0f` | `622fb84f8bc9af1ca577` | stage 2, same source line | `0/1/1/1` | Reset-empty property proven; exact reset-low Cover uncoverable | Raw miss retained; waiver review pending |
| `TXB-e04591df73cbd238b0f0` | `2aef3ac569e044b8a469` | stage 2, same source line | `1/1/1/1` | Full product metadata-route assertion proven; exact Cover uncoverable | Raw miss retained; waiver review pending |

These three evidence records have not yet been appended to the Round-7 371-row
waiver candidate CSV; the ledger must be rebound from a current VDB inventory
before review. They are not approved and cannot affect Adjusted coverage.

The reset-low results are from the earlier clean-source reset proof linked in
[`frame-tail Condition Formal evidence`](thermo5-tx-frame-tail-condition-formal-20261103.md).
This run proves both active contexts. The stage-1 active tuple has no matching
Raw bin in the retained URG inventory, but its assertion context is also proven
unreachable. All three listed Raw bins remain in the Raw denominator.

## Reproduction

Python: 3.12.13. VC Formal: V-2023.12-SP2 for linux64. The clean-source run
completed in 156.16 seconds with 0 black boxes and zero selected setup issues.

```bash
PATH=/opt/Synopsys/vc_formal/V-2023.12-SP2/bin:$PATH \
python3.12 dv/uvm/formal/run_thermo5_scoped_formal.py \
  --jobs frame_tail_full_chain \
  --out-dir runs/thermo5_tx_closure_current/frame_tail_full_chain_signoff_20261103
```

Results: 2/2 assertions proven; 7/9 Covers reached and the two exact active
condition Covers are `uncoverable`; source-hold assumption non-vacuous; 0
black boxes; 0 clock, glitch, combinational-loop, or multidriver setup issues.
The full source manifest and report hashes are in
[`machine-readable evidence`](data/thermo5-tx-frame-tail-full-chain-formal-20261103.json).

## Coverage and signoff impact

VCS and URG were not rerun: this change modifies only the Formal harness,
runner, and Formal Tcl. The retained same-list 247-test report is unchanged:
Branch 525/637, Condition 658/849, Line 3351/3796, Toggle 84340/104480, FSM
states 13/13 and transitions 17/22, legal applicable Functional Coverage
392/392. Raw equals Adjusted; approved waivers=0, active exclusions=0, and the
gate remains `RAW_100_OPEN`.

The exact line-309 reachability evidence is now complete, but all three Raw
misses await independent waiver review. The broader code-coverage ledger still
has substantial OPEN records. Outstanding-counter saturation/underflow Formal
remains INCONCLUSIVE; full TX DPD Identity across shadow/COMMIT/CDC/active
epoch remains OPEN. Real XPM, GT Wizard, FPGA PPA/routed timing, and physical
RF/QAM256 BER remain outside Linux signoff.
