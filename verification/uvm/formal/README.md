# Formal Verification

The current V1.8 formal results and reproduction commands are in the
[product evidence audit](../../../docs/evidence/PRODUCT_EVIDENCE_AUDIT.md).
The accepted-RUN endpoint, conservative frontend cut, boundary reset
checks and replay evidence are indexed in the
[final formal coverage review](../../../docs/evidence/v18-final-formal/FINAL_DUAL_SKU_COVERAGE_REPORT.md).
The archived unrolled MASH11 harness applies to its historical RTL.

## Thermo5 scoped coverage proofs

```bash
python3.12 dv/uvm/formal/run_thermo5_scoped_formal.py --out-dir runs/thermo5_formal_review
```

Each `*_harness.sv` is a formal verification wrapper: it instantiates the
production RTL, provides clocks/reset and legal-environment assumptions, then
states assertions and covers for one proof topic. The thermo5 harnesses are
split by topic so the runner reads only the proof top and dependencies needed
for that job:

| Proof topic | Harness source | Main top(s) |
| --- | --- | --- |
| Reset release | `thermo5_reset_harness.sv` | `thermo5_reset_gap_harness` |
| DPD sample counter | `thermo5_dpd_counter_harness.sv` | bounded and unbounded counter tops |
| Generic FIFO CDC / 14:8 residual | `thermo5_generic_cdc_harness.sv` | `thermo5_cdc_residual_harness` |
| Generic FIFO `core_data_empty` Condition reachability | `thermo5_cdc_data_empty_harness.sv` | `thermo5_cdc_data_empty_harness` |
| Product 14:8 CDC frame-end branch | `thermo5_cdc_end_branch_harness.sv` | `thermo5_cdc_end_branch_harness` |
| Product 14:8 CDC outer-case default | `thermo5_cdc_default_branch_harness.sv` | `thermo5_cdc_default_branch_harness` |
| Product consecutive-frame start alignment | `thermo5_cdc_frame_start_alignment_harness.sv` | `thermo5_cdc_frame_start_alignment_harness` |
| Product 14:8 CDC final-word threshold | `thermo5_cdc_frame_end_threshold_harness.sv` | `thermo5_cdc_frame_end_threshold_harness` |
| Identity DPD payload/latency | `thermo5_dpd_identity_harness.sv` | `thermo5_identity_harness` |
| Identity DPD intermediate lemmas | `thermo5_dpd_identity_lemmas_harness.sv` | `thermo5_identity_lemmas_harness` |
| Interpolator bounds | `thermo5_interp_bounds_harness.sv` | `thermo5_interp_bounds_harness` |
| EF2 arithmetic bounds/no-wrap and streaming safety | `thermo5_ef2_stability_harness.sv` | `thermo5_ef2_stability_harness` |
| EF2 pairwise look-ahead equivalence | `thermo5_ef2_pair_equiv_harness.sv` | `thermo5_ef2_pair_equiv_harness` |
| XPM reset/FWFT/CDC | `thermo5_xpm_fifo_harness.sv` | three XPM proof tops |
| AXI-Lite config | `thermo5_axil_cfg_coverage_harness.sv` | AXI-Lite configuration top |

The reset model allows runtime reassertion but changes reset only on the falling
edge; the exact active-edge collision cover is uncoverable within that model.
The bounded counter model independently counts acceptances and limits them to
2072 per reset epoch; the unbounded variant proves all 32-bit transition
relations without that traffic budget. Runners gate setup, assertions,
expected cover outcomes, vacuity and **zero black boxes**, recording commands,
source hashes and tool banners. These scoped proofs do not replace full-chain
URG hits or prove analog metastability, system CDC timing, or every SKU.

Run the EF2 and baseline thermo5 safety proofs in fresh `runs/` directories
from Linux. On this workstation, add the installed VC Formal binary directory
to `PATH`:

```bash
PATH=/opt/Synopsys/vc_formal/V-2023.12-SP2/bin:$PATH \
  python3.12 dv/uvm/formal/run_thermo5_scoped_formal.py --jobs ef2 ef2_pair \
  --out-dir runs/thermo5_ef2_formal_review
PATH=/opt/Synopsys/vc_formal/V-2023.12-SP2/bin:$PATH \
  python3 dv/uvm/formal/run_thermo5_scoped_formal.py \
  --unbounded-counter --residual-only \
  --out-dir runs/thermo5_formal_review
PATH=/opt/Synopsys/vc_formal/V-2023.12-SP2/bin:$PATH \
  python3.12 dv/uvm/formal/run_thermo5_scoped_formal.py \
  --jobs cdc_end_branch --out-dir runs/thermo5_cdc_end_branch_review
PATH=/opt/Synopsys/vc_formal/V-2023.12-SP2/bin:$PATH \
  python3.12 dv/uvm/formal/run_thermo5_scoped_formal.py \
  --jobs cdc_data_empty --out-dir runs/thermo5_cdc_data_empty_review
PATH=/opt/Synopsys/vc_formal/V-2023.12-SP2/bin:$PATH \
  python3.12 dv/uvm/formal/run_thermo5_cdc_default_branch_fpv.py \
  runs/thermo5_cdc_default_branch_review
PATH=/opt/Synopsys/vc_formal/V-2023.12-SP2/bin:$PATH \
  python3.12 dv/uvm/formal/run_thermo5_cdc_frame_start_alignment_fpv.py \
  runs/thermo5_cdc_frame_start_alignment_review
PATH=/opt/Synopsys/vc_formal/V-2023.12-SP2/bin:$PATH \
  python3.12 dv/uvm/formal/run_thermo5_cdc_frame_end_threshold_fpv.py \
  runs/thermo5_cdc_frame_end_threshold_review
```

The CDC outer-case proof binds the Generic FIFO and 14:8 product gearbox to a
legal aligned 32-beat packet source. It proves the residual count remains in
`{0,2,4,6,8,10,12}` and the exact `advance && case-default` path is unreachable.
The matching Cover must be uncoverable while Covers for normal advancement and
a completed frame must be reached. The flow uses no environment assumptions
and fails on Formal setup violations, black boxes, or tautological goals. Its
Raw URG bin remains in the denominator; Formal reachability is audit evidence,
not a simulator coverage hit.

The 14:8 final-word threshold job uses explicit `SRC_LANES=14` and
`CORE_LANES=8` on the production CDC/Generic FIFO. It requires a non-vacuous
frame-end witness and proves the exact short-final-word branch target
uncoverable while the legal tail-drain assertion passes. Its source-bound Raw
bin remains in the denominator; this proof does not change simulator
coverage.

The EF2 assertions cover all 32 chronological lanes in I and Q. They prove
the 22-bit RTL arithmetic agrees with its one-bit-wider signed recomputation,
the derived bounds hold, accepted state transitions are captured, unaccepted
state holds, and the output boundary holds data under stall. This is a scoped
arithmetic-safety and handshake proof; formal equivalence to the Python
four-plane oracle and clamp-free operation for every input remain unproven.

The `ef2_pair` proof compares the production two-sample look-ahead transfer to
the scalar two-sample recurrence for all signed-16 sample values. It proves
both encoded output samples, final error state, bounds, and handshake behavior
with 7 assertions and 4 covers. This is a local transfer proof; full-vector
composition is also checked by a 32-sample VCS miter. The optional
`PAIR_LOOKAHEAD` parameter remains disabled in the product wrappers until
FPGA mapping and routed timing are measured.

This directory contains the VC Formal FPV flow for the frozen DSM IP
Performance SKU control and protocol boundary.

## Scope

The harness elaborates the real `dsm_ip_axi_top` with:

- BP EFDSM2 and the Fs/4 IF path;
- interpolation bypass, because interpolation arithmetic is signed off by
  MATLAB/Python/RTL bit-true simulation;
- polynomial DPD enabled at order 5;
- memory-polynomial DPD enabled with four taps;
- LUT DPD disabled.

The proof checks AXI response stability, RF bit encoding, software-reset drain,
serialized coefficient-bank commit, bank/acknowledge/epoch causality, failed
commit retention, and observer ready-state legality. Source-side AXI payload
stability is modeled as an environment assumption.

## Signed-Off Result

The VC Formal V-2023.12-SP2 run on 2026-08-15 produced:

```text
Assertions: 14 found, 14 proven
Vacuity:    18 found, 18 non-vacuous
Covers:      7 found,  7 covered
Black boxes: 0
```

The selected setup audit reports zero clock, glitch, oscillating-loop,
combinational-loop, and multi-driver violations. The generic reset setup check
is deliberately excluded: `core_rst_n = aresetn & ~soft_reset` is a runtime
software reset, not an initialization-only reset. Its assertion, drain, commit
cancellation, and reachability behavior remains in the formal state space and
is checked by dedicated SVA. Constraining `soft_reset` inactive would make the
proof weaker and is not used.

The proof found and drove fixes for two real wrapper defects:

- a sticky rejection from an older memory-DPD commit could reject a new commit
  before the new pulse reached the DPD frontend;
- software reset coincident with commit completion could incorrectly increment
  the commit epoch and leave stale wrapper transaction state.

Hardware completion now wins over a same-cycle W1C status clear. Linux VCS
memory-DPD bit-true and safety tests pass after these fixes.

Generated reports are under `dv/uvm/formal/out/dsm_ip_fpv/` and are ignored
by Git. The sign-off source files are:

- `dsm_ip_formal_harness.sv`
- `dsm_axi_protocol_sva.sv`
- `dsm_formal_filelist.f`
- `run_dsm_ip_fpv.tcl`
- `run_dsm_ip_fpv_linux.sh`
- `run_dsm_ip_fpv_wsl.ps1`

## Commands

Probe the installed tools and license:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\dv\uvm\formal\run_formal_tool_check_wsl.ps1
```

Run the proof directly through Rocky WSL:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\dv\uvm\formal\run_dsm_ip_fpv_wsl.ps1
```

The runner fails if the selected setup audit has a nonzero violation count, a
report is missing, or an assertion is falsified, inconclusive, undetermined, or
unprocessed.

The shared bridge entry remains available for machines where only the bridge
daemon owns the Linux EDA session. A stale `status.txt` or `result.log` is not
new evidence. The direct WSL runner is preferred on this workstation because
the Synopsys PATH is loaded by the interactive shell.

## Boundary

Thermo5 scoped runner also supports `--unbounded-counter`: production 32-bit
counter, external-tap identity configuration, no acceptance budget, 35
assertions (including each bit/carry relationship), four covers, zero-black-box
and vacuity gates. Run in a new `runs/` directory. Latest passing evidence
and coverage boundaries are in
`docs/verification/thermo5-coverage100-assessment.md`.
Optional `--identity-and-residual` adds expensive arithmetic/gearbox
experiments; arithmetic remains inconclusive. The completed residual repeat
at `runs/thermo5_coverage100_residual_exact_20261006/` passes four assertions
and nine covers after constructing a registered legal source and setting
exact 7:4 clock periods; source stability is non-vacuous and black boxes zero.
`--residual-only` adds this job without arithmetic; `--jobs cdc_residual`
runs only that job. Original reset/budget defaults remain. Proofs do not
become URG hits, and no exclusions are applied.

The product CDC end-branch job elaborates the production 14:8 gearbox and
Generic FIFO with a deterministic legal 32-beat AXIS source. It proves the
line-210 immediate frame-end arm unreachable, while Covers demonstrate both
the enclosing frame-end context and a completed legal frame. It uses no
environment assumptions. Its dedicated Tcl flow leaves the shared historic
Formal Tcl source unchanged so prior source-hashed dispositions stay valid.

The consecutive-frame alignment job sends two back-to-back legal 32-beat
packets through the production 14:8 CDC and Generic FIFO. It proves every
frame-start pop has zero residual samples, covers the second frame start and
frame completion, and requires the exact misaligned-start target Cover to be
uncoverable before the source-bound Raw Branch can be classified unreachable.
The runner fails closed on missing witnesses, vacuity, setup violations,
black boxes, assumptions, or tautology warnings. Formal classification is
audit evidence; the Raw URG bin and denominator remain unchanged.

This FPV result is not a CDC/RDC report, formal arithmetic equivalence proof,
gate-level/SDF sign-off, physical implementation sign-off, or proof of every
compile-time DSM/DPD/interpolation SKU. `dsm_async_fifo_order_checker` remains a
simulation-only data-order checker for the asynchronous feedback subsystem.
Formality is an equivalence-checking product and does not replace VC Formal FPV.

## One-tap Identity datapath leaf proof

Run the local, no-backpressure Identity datapath proof from Linux with:

```bash
PATH=/opt/Synopsys/vc_formal/V-2023.12-SP2/bin:$PATH \
  python3.12 dv/uvm/formal/run_thermo5_convergence.py \
  --job identity_nostall \
  --out-dir runs/thermo5_dpd_identity_nostall
```

`thermo5_dpd_identity_nostall_harness.sv` instantiates production
`dpd_memory_poly` at `MAX_TAPS=1`, uses an external one-tap Q14 unity
coefficient image, feeds the input sample as the single tap, and ties
`out_ready` high. It proves the local payload, latency, ready, and no-saturation
properties for arbitrary I/Q and `in_valid`, and covers valid output plus both
signed endpoints. The harness has no protocol/environment assumptions; VC
Formal reports its initialization constraint `rst_n==1`.

This leaf proof deliberately avoids elastic backpressure and does not include
AXI shadow/commit, mailbox transfer, active-epoch switching, or full-chain
latency alignment. It is not a proof of the complete product Identity path,
does not disposition URG bins, and does not replace the existing
monolithic full-chain Identity proof, which remains INCONCLUSIVE. A separate
under-stall local one-tap Identity datapath proof is documented below. The
exact 2026-11-03 result and hashes are recorded in
[`thermo5-tx-assertion-dpd-local-formal-20261103`](../../../docs/verification/thermo5-tx-assertion-dpd-local-formal-20261103.md).

### One-tap Identity datapath under backpressure

Run the source-bound compositional proof of Identity arithmetic, output
alignment, and saturation under arbitrary downstream stalls with:

```bash
PATH=/opt/Synopsys/vc_formal/V-2023.12-SP2/bin:$PATH \
  python3.12 dv/uvm/formal/run_thermo5_dpd_identity_stall_fpv.py \
  --out-dir runs/thermo5_dpd_identity_stall_formal \
  --evidence runs/thermo5_dpd_identity_stall_formal/evidence.json \
  --vcf /opt/Synopsys/vc_formal/V-2023.12-SP2/bin/vcf
```

The flow first proves 41 internal pipeline lemmas in the base model. Only
those already proven facts may be promoted as assumptions for the composed
run; the four output/saturation assertions remain active and must prove. The
flow fails closed on a changed property set, an unproven lemma, missing stall/
recovery/endpoint witnesses, setup violations, black boxes, dirty source
state, or source-revision/hash mismatch. It uses one legal source payload-hold
assumption and the reset initialization constraint. AXI-Lite commit/mailbox/CDC
and the whole TX chain are out of scope; see
[`scoped Identity under-stall evidence`](../../../docs/verification/thermo5-tx-dpd-identity-stall-formal-20261103.md).

## Coverage convergence proofs

`run_thermo5_convergence.py` adds actual-XPM residual/reset contracts,
valid-state interpolation accumulator bounds, and intermediate identity-DPD
lemmas. Run from the licensed Linux shell in a new `runs/` directory, e.g.:

```bash
python3.12 dv/uvm/formal/run_thermo5_convergence.py --job xpm_residual \
  --xpm-root /path/to/Vivado/2024.1 --out-dir runs/xpm_residual_fresh
```

Use `--job identity`, `interp_bounds`, `xpm_reset`, or `xpm_fwft` for focused
work. Manifests distinguish complete PASS, scoped saturation proof with
payload equivalence OPEN, and inconclusive/failing experiments. Source/vendor
hashes, setup issues, zero-blackbox gates and each cover result are recorded.
Only independently proven intermediate properties may become later lemmas.
The FWFT cover requires accepted traffic after observed reset busy; a short
arbitrary-initial-state cover is not usable as reset-transition evidence.
