# Thermo5 V1.8 final DV coverage closure

EF1 and Pipelined MASH11 were rechecked at the frozen RTL baseline
`c4033e0`. This update adds verification code and evidence to the V1.8
integration branch. The academic release tag still identifies the earlier
release snapshot. DV coverage closure, engineering signoff and DFT
qualification remain **OPEN**.
[Product RTL and configuration hashes](PRODUCT_BASELINE.json)
[Previous 37-case baseline](V18_COVERAGE_FOLLOWUP.md)

## Functional and cross coverage

Fresh VCS builds and bit-true regression passed 39/39 executions per
SKU. Each SKU has 11 Parallel and 28 AXI-Lite cases. The separate
14-case directed arithmetic replay also passed across both SKUs.
[Case inventory](v18-final-dv/CASE_RESULTS.csv)

| Raw product coverage | EF1 before → now | Pipelined MASH11 before → now |
| --- | ---: | ---: |
| Parallel functional bins | 51/52 → 52/52 | 59/66 → 60/66 |
| Parallel cross bins | 24/26 → 26/26 | 28/31 → 30/31 |
| Parallel Reset × FIFO occupancy × phase cross | 4/6 → 6/6 | 4/6 → 6/6 |
| AXI-Lite functional bins with lifecycle groups | 140/144 → 140/144 | 148/158 → 148/158 |
| AXI-Lite cross bins with lifecycle groups | 66/74 → 66/74 | 70/79 → 70/79 |
| AXI-Lite Reset × Pending COMMIT × Mailbox | 4/6 → 4/6 | 4/6 → 4/6 |
| AXI-Lite Restart × FIFO state × Configuration epoch | 2/6 → 2/6 | 2/6 → 2/6 |

The parallel tests fill the real FIFO behind a disabled core, select the
source or core clock edge for common reset, and compare the entire
replayed stream with the independent four-plane oracle. All six raw
parallel MASH functional misses describe old even levels or the old
`1010` startup code. Its remaining cross miss is the corresponding +2
startup pairing. All 64 per-bit encoder assertions proved again. They map directly to the
monitor's Fs/4 polarity removal. Valid canonical outputs are one-hot
and map to weights −3, −1, +1 and +3. Raw denominators retain the
legacy bins. Approved adjusted coverage is unavailable with zero approved
waivers.
[Raw counts and proof mapping](v18-final-dv/FUNCTIONAL_DISPOSITION.csv)
[Existing encoder proof](v18-refresh/mash11_encoder_properties.txt)

### Mailbox reset

With only the AXI-Lite side reset during a legal CONTROL.COMMIT,
VC Formal found a depth-5 counterexample to `a_pending_has_request`
and reached `c_pending_without_request`. VCS reproduced the sequence.
After the synchronized request falls, Pending stays high for one core
cycle, then clears. The same directed common-reset sequence clears
both in the test window. The common-reset invariant remains
inconclusive. The directed witness establishes block-level reachability
for independent reset. The normal UVM product reset sequence and the
parent-level reset contract have separate scopes. Pending/ACK exclusion
is scoped separately from the independent-reset witness. The raw mailbox bin
remains open for the product coverage population.
[Formal and replay evidence](v18-final-dv/EVIDENCE.json)

### Drained restart

The formal driver polls the real 0x04 STATUS response and issues the
next RUN only after STOP and a drained-idle observation. The assertion
checks the actual FIFO Gray pointers and gearbox state at the accepted
RUN write. The ingress-closed handshake property proved non-vacuously
on both builds. The restart and pointer-equality proofs are still
inconclusive, with the synchronized-reset setup diagnostics retained.
The VCS restart test also checks both pointer equality and gearbox empty
at the accepted software RUN write after a real 56-word drain. The
positive simulation establishes the observed legal sequences with the
reset image and after an applied identity COMMIT.
[Formal status and VCS case records](v18-final-dv/EVIDENCE.json)

## Gate 3 randomized campaign

VCS accepted **100/100 seeds per SKU** across the agreed tiers.

| Workload | EF1 | Pipelined MASH11 | Input beats per seed |
| --- | ---: | ---: | ---: |
| Smoke | 10/10 | 10/10 | 1,024 |
| Standard random | 50/50 | 50/50 | 10,240 |
| Stress random | 10/10 | 10/10 | 102,400 |
| Software lifecycle variants | 30/30 | 30/30 | Scenario-specific |

Each SKU accepted 1,546,240 input beats and compared 2,705,920
four-plane words (692,715,520 bits) in the three packet tiers. All
200 seeds had zero unexpected assertions and zero UVM errors or fatals.
The 140 packet-tier cases had zero bit-true mismatches and no pending
expected transactions at completion. Lifecycle cases have their own
checks and are outside the packet-tier volume totals.

Smoke uses 1,024 input beats per seed,
standard uses 10,240, and stress uses 102,400. Those cases vary I/Q,
frame gain, PA readiness and bounded source prefill gaps, with legal
TLAST and no intentional underflow. The software lifecycle variants
exercise COMMIT timing, AW/W skew, pending-COMMIT reset, STOP/drain and
restart through existing checked sequences. They vary scenario and timing
across seeds. Each case keeps its existing sequence length and configuration
schedule. Extended randomized lifecycles combining multiple configuration
changes and concurrency in the same run remain open.

The runner records observed input beats, four-plane words and bits,
assertion counts, and drained checker queues for the packet tiers.
Comparison totals count 256 checked output bits per complete
four-plane word. Lifecycle tests retain the separate case markers
and their oracle-specific checks. Standard and stress are longer packet
runs with code coverage instrumentation disabled at runtime. Smoke and
lifecycle provide per-case VDBs.
[Completed seed campaign and per-SKU counts](v18-final-dv/EVIDENCE.json)

## Code coverage

The raw URG population includes the earlier accepted cases, measured
smoke/lifecycle VDBs for AXI-Lite, two new FIFO-reset cases for parallel,
and 14 directed arithmetic replays. The arithmetic replays exercise
large frame gain, interpolation range and legal single-tap C1/C3/C5
configurations. No exclusion file or denominator adjustment was applied.

| SKU and mode | Unhit line | Unhit branch | Unhit condition | Unhit toggle |
| --- | ---: | ---: | ---: | ---: |
| EF1 parallel | 150 | 72 | 99 | 4,612 |
| EF1 AXI-Lite | 24 | 13 | 60 | 5,512 |
| Pipelined MASH11 parallel | 153 | 76 | 94 | 4,908 |
| Pipelined MASH11 AXI-Lite | 27 | 17 | 69 | 5,804 |

EF1 Raw FSM state plus transition coverage is 35/35 in each mode.
MASH11 is 41/42 in each mode. The MASH11 adapter's instance-linked
unhit FSM row remains in the native inventory.

The per-file ledger tracks remaining bins in AXI-Lite control, the
Generic FIFO and gearbox, centered-cubic interpolation, DPD, the
MASH adapter and encoder. Remaining code bins require exact source
review, legal stimulus or formal evidence. Module-level triage does not
establish reachability. Test-local DPD cross groups remain separate
from the established product functional and cross denominators.
[Raw counts](v18-final-dv/CODE_COVERAGE.csv)
[Per-file remaining bins](v18-final-dv/CODE_GAPS_BY_SOURCE.csv)
[Native report hashes](v18-final-dv/EVIDENCE.json)

## Register model and checker qualification

The standard UVM register block maps CONTROL, STATUS, TAPS, ID and
12 coefficient words. The AXI-Lite adapter and explicit successful
transaction predictor reuse the existing sequencer and monitor. A
register test checks reset-image reads, mirrors coefficient writes,
and verifies that a one-byte write preserves the other bytes. The
existing transaction predictor and directed checks cover dynamic
RUN/COMMIT, W1C, invalid address and response behavior.

A single-bit mutation now changes a sampled PA pin value before monitor
transaction construction. Both SKUs pass the paired clean control.
Both injected tests reach the bit-true scoreboard with exactly the
injected bit changed. MASH11 additionally raises the expected codebook
error. The earlier six event-boundary mutations keep their original
scope. Other fault classes at the PA sample boundary remain open.
[Checker qualification outputs](v18-final-dv/EVIDENCE.json)

## Reproduction

Load the VCS/URG and VC Formal environments. From the project root:

```sh
run=$(mktemp -d "$PWD/runs/v18-final-dv.XXXXXX")
repo=$PWD
python3 verification/uvm/sim/run_v18_product_refresh.py "$run/uvm"
python3 verification/uvm/sim/run_v18_gate3.py "$run/gate3" \
  --build-root "$run/uvm" --tiers smoke lifecycle standard stress --jobs 8 --stress-jobs 4
python3 verification/uvm/sim/run_v18_pa_sample_qualification.py "$run/pa"
mkdir "$run/arithmetic_build"
for sku in ef1 mash11; do
  ln -s "$run/uvm/$sku/uvm/axil_0" "$run/arithmetic_build/${sku}_product"
  ln -s "$run/uvm/$sku/uvm/axil_1" "$run/arithmetic_build/${sku}_axil"
done
python3 verification/uvm/sim/run_dsm_v13_round5_arithmetic.py \
  --build "$run/arithmetic_build" --out "$run/arithmetic" --sku ef1 --sku mash11

for common in 0 1; do
  mkdir "$run/mailbox_$common"
  (cd "$run/mailbox_$common" && THERMO5_MAILBOX_COMMIT_ONLY=1 \
    THERMO5_COMMON_RESET="$common" "$VC_STATIC_HOME/bin/vc_static_shell" \
    -f "$repo/verification/uvm/formal/run_thermo5_v18_mailbox_reset_fpv.tcl")
done
for arch in 1 3; do
  mkdir "$run/restart_$arch"
  (cd "$run/restart_$arch" && THERMO5_RESTART_DSM_ARCH="$arch" \
    "$VC_STATIC_HOME/bin/vc_static_shell" \
    -f "$repo/verification/uvm/formal/run_thermo5_v18_restart_fpv.tcl")
done
```

The local campaign was interrupted by a WSL restart. Completed log hashes
were revalidated when the campaign resumed. The evidence index
binds all 200 completed native VCS logs by SHA-256.

Pass `--resume` with the same build root to revalidate completed packet
logs and restart interrupted cases. To replay the mailbox witness,
compile `thermo5_v18_mailbox_reset_replay` with the production AXI-Lite
register RTL and `thermo5_axil_cfg_coverage_harness.sv` under VCS.
For the raw merge, include only accepted case VDBs from the matching
SKU and control mode. Include smoke/lifecycle VDBs only in the AXI-Lite
merge, and include the matching directed arithmetic VDBs in each mode.
Run URG with `-format both` and export unhit instances with
`tools/hw/thermo5_coverage_open_inventory.py`.
[VCS and Formal source hashes and local artifact locations](v18-final-dv/EVIDENCE.json)
