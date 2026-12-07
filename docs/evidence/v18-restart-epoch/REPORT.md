# Restart STATUS freshness and empty-storage proof

This run starts from `54bcba4`. It checks two independent obligations
for EF1 and Pipelined MASH11 in the established AXI-Lite software
sequence. Each RUN is observed active before STOP. The driver consumes
its STOP write response, reads successful idle STATUS and issues the next
RUN only after that response. The assertion endpoint is the actual
slave `write_fire` edge, before RUN propagates to the source or core.

## Current STOP and STATUS sample

`a_idle_status_is_current_drain` is **unbounded proven and non-vacuous
for both SKUs**. The assertion checks the ghost stamp captured on the
same STATUS address handshake as the data that software subsequently
consumes. The stamp records the accepted STOP identifier only when
`core_draining && drain_complete` is sampled. It follows the same
register stages as the DUT's core activity and draining status bits,
and is cleared during the next active core epoch. It drives no DUT input.

VC Formal used the existing 20/16/9 digital clock grid. The proof removes
the frontend arithmetic and permits arbitrary `drain_complete`, since
freshness is a property of which drain event reaches the software
response. All concrete frontend and drain traces are included in that
model. Removing source payload stability eliminates the unrelated data
history and further widens the model. The proof has zero constraints
beyond the run setup and reset initialization. It leaves the RTL STATUS
read, core activity latch, synchronizers, CSR handshakes and software
state machine in the cone. The native engine `e7` closed the assertion
for both SKUs. The case reaches the qualifying STATUS response at depth
35 for both SKUs. This proof identifies the drain event. The storage
obligation below checks what that event implies for the real FIFO.
The same unconstrained-control projection separately proves
`a_waiting_keeps_run_low` for both SKUs, including the pre-update
sample at the accepted RUN write.

## Empty inventory and accepted RUN

The storage proof retains the actual FIFO, gearbox residual, CDC pointers,
outstanding counter and native Drain predicate. It permits arbitrary
frontend feedback and source validity. It checks actual write/read Gray
pointer equality, FIFO read-empty, gearbox-empty, no core-valid and zero
outstanding inventory. Ingress closure and the two stages of the source
RUN synchronizer are checked at the idle response. The observation window
continues through the sampled acceptance edge. The local lemmas check
that core activity cannot fall without drain, that closed ingress preserves
the write pointer, that closed ingress stays closed with no incoming RUN,
and that an empty quiescent core with steady pointer inventory stays empty
across its next edge. Each promoted lemma is independently proved in the
same model.

| Storage obligation | EF1 | Pipelined MASH11 |
| --- | --- | --- |
| Idle response implies actual storage empty and source RUN settled | Inconclusive, depth 103 | Inconclusive, depth 79 |
| Actual storage remains empty through the accepted RUN write | Inconclusive, depth 75 | Inconclusive, depth 90 |
| Tagged idle followed by a four-cycle wait and empty accepted RUN | Covered, depth 46 | Covered, depth 46 |

The remaining proof obligation is to derive the full quiescent storage
predicate at the captured idle response. In particular, a real Drain
decision uses the read-clock FIFO empty flag. The proof still needs to
connect the last source-domain write to both synchronized Gray-pointer
stages and to the write/read events of this exact STOP. No counterexample
was reported by the completed storage runs.

The base-case checks use three models. The ingress projection allows
arbitrary source ready and allows a drain only after the real synchronized
ingress-closed signal. The FIFO projection retains the actual FIFO and
allows a drain whenever that signal and FIFO read-empty are both set.
The complete base-case job retains the native drain predicate and
checks all quiescence conditions together. Each projection widens the
native model. The clocks keep the fixed 20/16/9 schedule throughout.

| Independent base-case target | EF1 | Pipelined MASH11 |
| --- | --- | --- |
| Source closed and RUN settled at idle STATUS | Inconclusive, depth 400 | Inconclusive, depth 427 |
| Real FIFO empty and both synchronized Gray stages aligned at idle STATUS | Inconclusive, depth 179 | Inconclusive, depth 194 |
| Full quiescence invariant at idle STATUS | Inconclusive, depth 342 | Inconclusive, depth 347 |

The base-case targets are non-vacuous. Both focused projections cover
tagged idle at depth 35, and the native-drain model covers the tagged
idle-to-restart sequence at depth 46. Operational reset, independent
physical clock phase/metastability and arbitrary COMMIT traffic are
outside the formal result.

VC Formal setup checks flag the read-side and write-side reset groups
because the internal synchronized resets can still be active at the
start of the formal run. Three subsequent checks on the native reset
paths are unbounded and non-vacuous for both SKUs. Each reset releases
within two edges of its own clock after the common external reset is
released, and both are released when software receives idle STATUS.
Each domain releases on its own clock.

The standard full base-case jobs reached depths 168 and 160.
The deeper results in the table came from a separate orchestration
using engines `e1`, `e7`, `e4` and `b6`. Neither run closed the
inductive base or reported a counterexample. A separate composition
proved nine non-vacuous guarantees in each SKU before promoting them,
including FIFO reset release at idle, closure preventing writes,
write-pointer synchronization, no-pop read-pointer stability and
STATUS capture. With those guarantees the base case was inconclusive
at depths 277 and 285. The 12 Restart occupancy bins remain open,
EF1 `F005–F010` and MASH11 `F024–F029`.

The induction condition used for the narrower preservation check includes
both source and core RUN synchronizer stages low, ingress closed,
the FIFO pointers and both read-side write pointer pipeline stages equal,
and empty gearbox and outstanding inventory. If no RUN write is
accepted, the CSR keeps RUN low. Closed ingress blocks the only FIFO
write path. The empty read side suppresses a pop. Disabled core activity
holds the gearbox idle, and any abstract output release at zero inventory
is clamped at zero by the existing counter logic. These transitions
establish the preservation invariant. `a_quiescent_step_without_run`
is unbounded proven and non-vacuous on both SKUs. The positive cover
reaches acceptance with the invariant true at depth 40. Since the
RUN-low control proof applies through acceptance, repeated application
of the step proves preservation for any length of the stopped interval
at AXI-Lite sampling edges once quiescence is established. The recurrence
ends at the pre-update sample of the accepting edge. The storage
initialization at the idle response remains the missing base case.
Separate source-clock and core-clock induction checks stayed
inconclusive at depth 207 for EF1 and 193 for Pipelined MASH11.
These checks track empty storage between AXI-Lite samples.

A direct conditional interval proof from the preliminary, weaker
quiescence predicate was inconclusive at depths 278 and 243. The
later one-step proof includes the first core RUN synchronizer stage
in the invariant.

## Concrete UVM replay

Both SKUs passed four fresh VCS/UVM runs. The stimulus requests STOP with
unequal Generic FIFO pointers, observes one real core drain and consumes
the corresponding idle STATUS. The test holds for 4, 16, 64 or 256 core
cycles while the next packet waits at the source. On every core tick in the
hold window, the test checks real FIFO pointer equality, FIFO/gearbox
empty and outstanding inventory zero. It reads STATUS again before RUN
and checks the actual acceptance edge. Two runs per SKU also exercise a
legal identity COMMIT. Each log records 112 ordered four-plane oracle
matches and zero UVM errors/fatals. The original stop/restart invocation
without the idle-hold option also passed for both SKUs.

The replays are separate from the product regression and coverage
totals. The [evidence index](EVIDENCE.json) records the run and source
hashes. Raw tool logs and generated models are stored under the listed
local `runs/` paths.

## Reproduction

Run each VC Formal mode in a new output directory. Set
`THERMO5_RESTART_DSM_ARCH` to `1` for EF1 or `3` for Pipelined MASH11.
Set `THERMO5_FINAL_FORMAL_MODE` to `restart_epoch_fresh`,
`restart_epoch_stop`, `restart_epoch_step`, `restart_epoch_ingress`,
`restart_epoch_fifo`, `restart_epoch_base`, `restart_epoch_reset`,
or `restart_epoch_domains` and source
`verification/uvm/formal/run_thermo5_v18_final_formal.tcl` with
`vc_static_shell -f`. The native disposition and engine are recorded
in `properties.txt` and `engines.txt`.

From the repository root, run the VCS replay using a fresh dual-SKU
AXI-Lite build under `BUILD_ROOT`.

```sh
python3 verification/regression/run_v18_candidate_targets.py runs/restart-epoch-replay \
  --parallel-root "$BUILD_ROOT" --axil-root "$BUILD_ROOT" --restart-epoch
```
