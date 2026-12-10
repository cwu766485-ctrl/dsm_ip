# Thermo5 Programming Guide

This guide is for firmware engineers who integrate the Thermo5 transmitter
IP (EF1 or Pipelined MASH11) and program it over AXI4-Lite. It describes
the register-level programming sequence and the reference driver in
[`sw/thermo5_driver/`](../../sw/thermo5_driver/). Register definitions
follow [SPEC.md §3](../SPEC.md#3-axi4-lite-csr-map--software-contracts).

## 1. Key facts

- The device has no interrupt line. Software polls `STATUS`.
- The hardware does **not** enforce the software contract in SPEC §3.1. It
  accepts `CONTROL.RUN=1` while the core is still draining. The reference
  driver enforces the contract (section 6).
- Every write to `CONTROL` sets `RUN` from bit 0. A `COMMIT` request must
  carry the current `RUN` value, or it will also stop the transmitter.
- `core_underflow` and `core_protocol_error` (and `rf_stream_fault` on the
  ASIC top) are SoC-level pins, not `STATUS` bits. Only the common reset
  clears them. Software can see them only if the SoC routes them to a
  readable register; the driver reads them through the optional
  `read_faults` HAL hook (section 6).

## 2. Registers

| Offset | Name | Use |
| --- | --- | --- |
| `0x00` | `CONTROL` | bit 0 `RUN` (RW), bit 1 `COMMIT` (write-only request) |
| `0x04` | `STATUS` | bit 0 `BUSY`, bit 1 `DONE` (W1C), bit 2 `ERROR` (W1C), bit 3 `RUN_ACTIVE`, bit 4 `DRAINING` |
| `0x08` | `TAPS` | active DPD taps, legal range `1..DPD_MAX_TAPS` (1 in product builds) |
| `0x0C` | `IP_ID` | `0x5448_3501`; writes return DECERR |
| `0x10..0x3C` | coefficients | six 64-bit registers, low word first: `C1_RE`, `C1_IM`, `C3_RE`, `C3_IM`, `C5_RE`, `C5_IM` |

Each 64-bit coefficient register packs four signed Q2.14 taps; tap *k* is
bits `[16k+15:16k]`. Product builds use tap 0 only, so write the Q2.14 value
to bits `[15:0]` of the low word and zero elsewhere. Unity gain is `0x4000`.

Word order and atomicity: the low word (`+0`) and the high word (`+4`) are
independent 32-bit shadow words. Nothing reaches the datapath until `COMMIT`,
which copies the whole shadow bank (`TAPS` and all twelve coefficient words)
into the mailbox in one write. Writing low or high first therefore makes no
difference, and shadow writes while `BUSY=1` do not change the pending
commit. If only one half was written (for example after a bus error), the
register holds a mixed value until it is written again; rewrite it before the
next commit. Use 32-bit accesses: the register layout does not depend on CPU
endianness.

Bus responses:

- **SLVERR:** writing `COMMIT` while `BUSY=1`, or while `TAPS` is outside the
  legal range. The write also sets sticky `STATUS.ERROR` and leaves `RUN`
  unchanged.
- **DECERR:** any write to `IP_ID`, and any access to an unmapped address.
- **Accepted:** an illegal `TAPS` value is accepted at write time and only
  rejected at the next `COMMIT`.

## 3. Bring-up

1. Release the three resets together from one SoC reset source
   (`s_axil_aresetn`, `s_axis_aresetn`, `core_aresetn`; SPEC §3.1 item 1).
2. Read `IP_ID` and check `0x5448_3501`.
3. Read `STATUS` and expect `0`, then read `CONTROL` and expect `RUN=0`.
   Optionally check the reset image: `TAPS=1`, `C1_RE=0x4000`, all other
   coefficients `0`.

## 4. Configuration (atomic commit)

1. Write `TAPS` and the coefficient words. These are shadow registers and
   have no effect yet.
2. Read `STATUS`. If `BUSY=1`, do not commit; the previous commit is still in
   flight and the write would return SLVERR.
3. If `DONE=1`, clear it by writing `STATUS=0x2`.
4. Write `CONTROL = RUN | COMMIT`, where `RUN` is the current run state.
5. The whole bundle `{TAPS, C1, C3, C5}` applies at the next DPD frame
   boundary. A commit issued while stopped stays parked (`BUSY=1`) until
   transmission starts and reaches a frame boundary. Do not wait for `DONE`
   while stopped; it cannot arrive.
6. While running, poll `STATUS` until `BUSY=0` and `DONE=1`, then write
   `STATUS=0x2`. If `ERROR=1`, the commit was rejected; clear it by writing
   `STATUS=0x4`.

## 5. Start, stop and restart

- **Start:** require `RUN_ACTIVE=0` and `DRAINING=0`. Write `CONTROL=1` and
  poll until `RUN_ACTIVE=1`.
- **Stop:** require that `RUN_ACTIVE=1` has been observed. Write `CONTROL=0`.
  The core finishes the current packet (AXI-Stream packets must be a positive
  multiple of 32 beats) and drains. Poll until `RUN_ACTIVE=0` and
  `DRAINING=0`.
- **Restart:** only after the idle state above. After a stop, the stream
  ingress stays closed until the next `RUN`, so the first beats of the next
  packet are accepted only after `RUN=1`.

## 6. Reference driver

| Call | Allowed state | Effect |
| --- | --- | --- |
| `thermo5_init` | any | checks `IP_ID`, idle `STATUS`, `RUN=0`, optional reset image |
| `thermo5_set_taps` / `thermo5_set_coeff[_tap0]` | after init | shadow writes; rejects values outside `1..max_taps` or unused taps |
| `thermo5_commit_request` | IDLE or RUNNING | refuses while BUSY or with an illegal `TAPS` value, so it never causes SLVERR |
| `thermo5_commit_wait` | RUNNING, commit pending | polls for `DONE`, clears it |
| `thermo5_start` | IDLE | `RUN=1`, waits for `RUN_ACTIVE` |
| `thermo5_stop_request` | RUNNING | `RUN=0`, enters DRAINING |
| `thermo5_wait_idle` / `thermo5_stop` | DRAINING or IDLE | polls until idle |
| `thermo5_read_status` / `thermo5_clear_errors` | after init | `STATUS` read, `ERROR` W1C |
| `thermo5_get_faults` | after init | SoC fault pins as `THERMO5_FAULT_*` bits; `E_NOTSUP` without the `read_faults` hook |
| `thermo5_resync` | after a successful init | after `E_BUS`: reads `TAPS`, the 12 coefficient words, `CONTROL` and `STATUS` and rebuilds the driver state, `commit_pending` and the shadow copy (section 11). Read-only. `E_LOST` if a difference is not explained by the failed write (a reset, section 12); `E_HW` if `STATUS.ERROR` is set |
| `thermo5_verify` | after a successful init | read-only check that `CONTROL`, `STATUS`, `TAPS` and the coefficient words still match the driver view; `E_LOST` on a difference (section 12) |
| `thermo5_recover` | any, after an init call (even a failed one) | common reset, re-init with the reset-image check, fault pins must be clear, then `TAPS` and all coefficient words restored to the last committed bundle. The driver ends IDLE with no commit pending; call `commit_request` and `start` to resume. `E_NOTSUP` without the `common_reset` hook |

Calls made in a forbidden state return `THERMO5_E_STATE` and issue **no bus
access**. Other return codes: `E_INVAL` (bad argument), `E_BUSY` (hardware
busy, nothing written), `E_TIMEOUT`, `E_BUS` (SLVERR/DECERR, see
`dev->last_resp`; the failed access may or may not have taken effect, so
call `thermo5_resync`, section 11), `E_NODEV` (wrong `IP_ID`), `E_HW` (unexpected `STATUS`,
fault pins still set after a reset, or a failed reset hook), `E_NOTSUP`
(optional HAL hook missing), `E_LOST` (the hardware no longer matches the
driver: the IP was reset or another master wrote it; only `thermo5_recover`
helps, section 12). While running, `commit_request`, `commit_wait` and
`stop_request` return `E_LOST` when `RUN_ACTIVE` has dropped, and
`commit_wait` also when a pending commit vanished (neither `BUSY` nor
`DONE`).
The driver also refuses `commit_request` while DRAINING. This is a driver
policy, not a SPEC rule.

**Porting:** implement `thermo5_hal_t`:

| Member | Required | Map to |
| --- | --- | --- |
| `write32`, `read32` | yes | 32-bit volatile MMIO accesses; return the AXI response from your bus-fault handler |
| `wait_cycles` | recommended | a delay between `STATUS` polls |
| `read_faults` | optional | a GPIO or interrupt-status register that latches `core_underflow`, `core_protocol_error`, `rf_stream_fault` |
| `common_reset` | optional | the SoC reset controller: assert and release the three Thermo5 resets together |

Initialize the structure with designated initializers
(`.write32 = my_write32, ...`). The optional hooks were added at the end of
the structure; positional initializers still compile, but `-Wextra` warns
about the missing members. The headers have `extern "C"` guards and compile
on their own as C99 and C++11, and the driver builds and passes its tests as
a 32-bit program (`make -C sw/thermo5_driver portability`). The UVM build
maps the HAL to DPI-C tasks
([`thermo5_sw_dpi.svh`](../../verification/uvm/env/thermo5/sw/thermo5_sw_dpi.svh)).

Re-initializing is allowed: `thermo5_init` on an idle device reads the shadow
bank back into the driver copy. Ask for the reset-image check only right
after a reset; after `thermo5_recover` the shadow bank holds the restored
bundle, not the reset image.

## 7. Behavior after contract violations

These results come from the V1.9 misuse suite. They describe the frozen RTL
`c4033e0` and are observations, not SPEC guarantees.

| Violation | Observed behavior | Recovery |
| --- | --- | --- |
| `RUN=1` then `RUN=0` before `RUN_ACTIVE` | `STATUS` shows `RUN_ACTIVE` and `DRAINING` for at most one poll, then returns to idle within 2 polls | Either a common reset, or the normal drained-restart flow: with a gapless source the next transmission is bit-true and `core_underflow` stays clear. |
| `RUN=1` while `DRAINING` (packet open, PA back-pressured), ingress FIFO empty, partial or full | The device does not return to idle. `core_underflow` sets when the FIFO is empty or partial, because the source has already stopped when `RUN` is reasserted. | Common reset. The historical reproducer also shows four-plane data errors for this sequence. |

After a contract violation that leaves the device active, call
`thermo5_recover` (or apply the common reset, run `thermo5_init`, and
reprogram the configuration by hand).

An earlier V1.9 draft attributed a sticky `core_underflow` to the
`RUN`/`RUN=0` toggle itself. A controlled experiment showed that the
underflow came from source gaps after the restart (section 8): with a
gapless source it does not occur, and with source gaps it also occurs after
a fully legal drained restart.

## 8. Integration rule: stream source after a drained restart

After a drained restart the ingress is closed until `RUN=1`. The datapath
then starts after a prefill of only 2 beats (SPEC §2), and the AXI-Stream
source rate equals the core consumption rate. If the source inserts any
idle cycle (`TVALID=0`) during the first beats after `RUN`, the ingress FIFO
runs empty and the core latches the sticky `core_underflow` pin. On the ASIC
top this also latches `rf_stream_fault` (RF output muted) until reset.
Software cannot clear either pin; it can read them only through the SoC
(`thermo5_get_faults`).

Evidence (V19-SW-11, `restart_gap` family): legal driver calls, random
1–2 cycle source gaps on the first 8 beats after the restart, underflow set
in every run on both SKUs. The same gaps in the middle of a packet do not
cause underflow, and a gapless source after the restart never does.

Rules for the SoC integrator:

1. Have the stream source ready with data **before** software writes
   `RUN=1` after a drained restart, and keep `TVALID` high without gaps for at
   least the first packet quantum (32 beats).
2. If the source cannot guarantee this, treat a restart as a full
   reinitialization: `thermo5_recover`, then commit and start.
3. Route `core_underflow` / `rf_stream_fault` to a register the CPU can read
   and implement the `read_faults` hook. Call `thermo5_get_faults` after every
   stop (and periodically while running). They are the only indication of
   this failure.

Verified end to end (V19-SW-17, `recover` family): a source gap after the
packet-1 restart raises `core_underflow` on the real RTL. The example
application sees it through `thermo5_get_faults`, calls `thermo5_recover`
(common reset, fault pins clear, last committed C1 read back from the shadow
register), and the next epoch is bit-true with no sticky error.

The first start after reset differs: the ingress is open before `RUN`, so
the source can fill the 16-beat FIFO before software writes `RUN=1`. The
verified legal flow lets at least 8 beats arrive first. Software cannot read
the FIFO level, so the SoC must provide that ordering (for example, start
the source, then wait a fixed time before `RUN=1`).

## 9. Measured timing and recommended timeouts

Measured by the driver itself over the V1.9 `legal` family (20 seeds × 2
packets per SKU, 80 samples per wait and SKU): simulation time from the call
to its successful return, and the number of `STATUS` reads it used.
Conditions: AXI-Lite 100 MHz, stream and core 125 MHz, driver `poll_gap=4`
AXI-Lite cycles (one poll ≈ 90–100 ns including the read), PA ready 60–78%
of the time (`STATEFUL_PA_STALL` 22–40%), and `STOP` issued 24 beats before
the packet's `TLAST`. RTL simulation, not silicon.

| Wait | EF1 median / max | MASH11 median / max | Max polls |
| --- | --- | --- | --- |
| `thermo5_start` (`RUN=1` → `RUN_ACTIVE`) | 160 / 200 ns | 160 / 200 ns | 1 |
| Parked commit applied after start (`commit_wait`) | 190 / 230 ns | 190 / 220 ns | 2 |
| Runtime commit (`commit_request` → `DONE`) | 620 / 840 ns | 550 / 770 ns | 8 |
| Drain (`stop_request` → idle) | 700 / 907 ns | 785 / 975 ns | 11 |

First start and drained restart give the same numbers within 20 ns. Full
per-SKU distributions are in
[RESULTS_SUMMARY.json](../verification/v19-sw/RESULTS_SUMMARY.json)
(`performance`).

Recommended timeouts. Set them as time budgets and convert to polls with
your own poll period. The margins cover CDC phase and bus jitter, not a
different traffic pattern.

| Wait | Budget | Reason |
| --- | --- | --- |
| Start | 2 µs | 10× the measured maximum; `RUN_ACTIVE` needs only the CDC |
| Commit, while running | 10 µs | the bundle applies at the next DPD frame boundary; about 12× the measured maximum |
| Drain | `remaining_beats × 8 ns / PA_ready_fraction + 2 µs` | the core finishes the current packet first, so drain time grows with the data still to send and with PA back-pressure |

The driver default (`poll_limit=20000`, about 2 ms) is a safe upper bound
for bring-up. A product port should use the budgets above, so that a stuck
device is reported quickly. A timeout is reported as `THERMO5_E_TIMEOUT`.
The driver state stays where it was (for example DRAINING), and the safe
recovery is the common reset.

## 10. Example application

[`sw/thermo5_driver/examples/tx_basic.c`](../../sw/thermo5_driver/examples/tx_basic.c)
was written from this guide and the public API only. It covers bring-up,
configuration, a parked and a runtime commit per packet, graceful stop,
drained restart, fault checks after every stop and recovery
(`tx_recover`). The SoC-specific parts are callbacks in `tx_platform_t`:
`source_ready` before every `RUN=1` (section 8) and `packet_tail` before the
stop. The same application code runs in three places:

| Build | Platform | Command |
| --- | --- | --- |
| Host | register-level mock; a fault pin is injected after packet 1, then recovery and resume | `make -C sw/thermo5_driver example` |
| UVM | real RTL through the AXI-Lite agent, both SKUs (`example` family) | `+SW_EXAMPLE` |
| UVM | real `core_underflow`, recovery, clean epoch (`recover` family) | `+SW_RECOVER` |
| UVM | bus errors, CPU gaps and slow handshakes injected in the HAL (`bus_fault` family, section 11) | `+SW_BUS_FAULT` |
| UVM | one common reset between two driver accesses (`reset_midcall` family, section 12) | `+SW_RESET_MIDCALL` |

Writing the application against this guide exposed these gaps. All are now
fixed in the driver or in this guide:

| Gap found while writing the example | Resolution |
| --- | --- |
| Software had no way to learn that `core_underflow` / `rf_stream_fault` fired | `read_faults` HAL hook and `thermo5_get_faults` (sections 6 and 8) |
| Section 8 said "treat a restart as a full reinitialization", but there was no call for it, and the configuration had to be rebuilt by hand | `thermo5_recover` restores the last committed bundle |
| Recovery after `E_TIMEOUT` or a failed `thermo5_init` (device not idle) was undocumented | `thermo5_recover` works from any state after an init call |
| Re-initialization and the reset-image check after a recovery were unspecified | section 6, porting note |
| C++ applications could not include the headers (no `extern "C"`) | guards added; C++ link test |
| Coefficient word order and partial-write behavior were unspecified | section 2 |
| Adding HAL members breaks positional initializers under `-Wextra` | designated initializers recommended (section 6) |
| A bus error (`E_BUS`) left the driver out of step with the hardware; repeating the call failed in 16 of 140 single-fault runs | `thermo5_resync` and the retry policy of section 11 |
| A reset during a call went unreported: `wait_idle` saw an idle device, `resync` accepted the reset image, a parked commit applied it | `E_LOST`, `thermo5_verify`, reset-aware `resync` and two readbacks per packet (section 12) |

## 11. Bus errors

A CPU can see an error response for two different events:

- **Lost access.** The interconnect dropped the access (decode error,
  timeout before the slave). Nothing changed in the IP.
- **Landed access.** The IP performed the access, but the response was lost
  or replaced by an error on the way back. A write took effect; read data
  is garbage.

The driver cannot tell the two apart. It returns `THERMO5_E_BUS` and keeps
its old view, which is wrong after a landed access: after a landed `RUN=1`
the driver still says IDLE, and after a landed `COMMIT` it has no commit
pending. Repeating the call is then wrong too: `thermo5_start` refuses with
`E_BUSY` (the device is running) and a repeated `thermo5_commit_wait` finds
no pending commit. In the host experiment (one fault at each of the 70
accesses of a two-packet run), repeating the failed call broke 6 of 70 runs
with lost faults and 10 of 70 with landed faults.

**Policy** (as in `examples/tx_basic.c`, `step()`):

1. On `E_BUS`, call `thermo5_resync`. It only reads, so repeat it if it also
   returns `E_BUS`.
2. Ask whether the failed step already took effect, from the resynchronized
   driver view:

   | Failed step | Took effect when |
   | --- | --- |
   | `thermo5_commit_request` | `dev->commit_pending` |
   | `thermo5_start` | `dev->state == THERMO5_STATE_RUNNING` |
   | `thermo5_commit_wait` | `!dev->commit_pending` |
   | `thermo5_stop_request` | `dev->state != THERMO5_STATE_RUNNING` |
   | `thermo5_wait_idle` | `dev->state == THERMO5_STATE_IDLE` |
   | `thermo5_init`, shadow writes, `thermo5_verify` | never assumed: repeat them (idempotent; init and verify only read, so they are repeated without a resync) |

   The table assumes the application's own order: no commit pending before
   `commit_request`, the device running before `stop_request`.
3. Otherwise repeat the step. Bound the retries (`TX_BUS_RETRIES = 4`); a
   persistent `E_BUS` is a platform problem, so stop and report it.
4. `thermo5_recover` starts with a reset, so on `E_BUS` repeat it whole.

`thermo5_resync` decides a commit whose `COMMIT` write failed from
`BUSY`/`DONE`: `commit_request` clears `DONE` before it writes `COMMIT`, so
either bit means the request landed, and the driver then records the bundle
as committed. A `DONE` that is still set while running counts as pending, so
`thermo5_commit_wait` clears it. If `RUN` landed, `resync` waits for
`RUN_ACTIVE` as `start` does. `STATUS.ERROR` returns `E_HW`: that is a real
SLVERR from a contract violation, not a lost response.

**Evidence.** The host unit test runs the two-packet example with one fault
at each of its 130 accesses, lost and landed (260 runs), and 2,000 runs with
random faults at 1 in 40 accesses. Every single-fault run ends bit-exact, with one
absorbed error. Each random run either ends bit-exact or stops with `E_BUS`
after four retries; none ends with wrong coefficients. On the RTL, the
`bus_fault` family injects lost and landed faults, gaps of up to 64 cycles
before an access and up to 12 extra handshake cycles through the DPI HAL.
There, the application absorbs every fault and all scoreboards stay
bit-true. The RTL injection pauses from the `RUN=1` write until the stop
write, because the oracle vectors fix the frame at which the runtime commit
applies and a retry would move it. That pause is a test-bench limit; the
host sweep covers those accesses.

## 12. Resets during a call

A reset can reach the IP while a driver call is in progress: a watchdog,
another master that owns the reset controller, or a power-domain event. The
CSR block has no reset indicator and no readback of the active
configuration. Software can only see that the registers went back to the
reset image (`RUN=0`, `TAPS=1`, C1 tap 0 = 1.0, all other words 0,
`STATUS=0`).

What a reset looks like to each call, and what the driver now does:

| Reset during | Without a check | Driver behavior |
| --- | --- | --- |
| `start`, after `RUN=1` | `RUN_ACTIVE` never comes | `E_TIMEOUT` after the poll budget |
| `commit_wait` | `BUSY` and `DONE` both 0: it would poll until the budget runs out | `E_LOST` at the first poll |
| `commit_request` while running | its `COMMIT` write would set `RUN` again without the source protocol | `E_LOST` before the write (`RUN_ACTIVE` is 0) |
| `stop_request` | `RUN_ACTIVE` is 0 | `E_LOST` |
| `wait_idle` | the device looks idle: **success** | only a readback shows it (`thermo5_verify`) |
| shadow writes or an idle `commit_request` | the commit parks the reset image for the words written before the reset: **wrong configuration, no error** | only a readback after `COMMIT` shows it |
| an access (the access errors too) | `resync` would accept the reset image as the truth | `resync` returns `E_LOST`: every difference must be explained by the failed write |

**Policy** (as in `examples/tx_basic.c`):

1. Call `thermo5_verify` after every idle `commit_request` (the parked
   bundle is snapshotted at `COMMIT`; if the readback still matches, no reset
   came between the shadow writes and the snapshot) and after every drain.
   `verify` and `resync` read `STATUS` last, so a reset during the call
   itself still shows as a vanished commit or a cleared `RUN`.
2. Do not read back between the runtime commit and the stop: the stop must
   come before `TLAST` (section 5). While running, a reset clears `RUN`, and
   `commit_request`, `commit_wait` and `stop_request` already check
   `RUN_ACTIVE`.
3. On `E_LOST` (or `E_TIMEOUT`), call `thermo5_recover` and restart the
   interrupted packet.

A reset after the last readback of a run cannot be seen inside that run;
the next driver call sees it. If the configuration equals the reset image,
a reset changes nothing the application relies on.

**Evidence.** The host unit test resets the IP before each of the 130
accesses of a two-packet run, and during each access (the access then
errors too): 260 resets. 48 were harmless (the run ended bit-exact), 199
were reported before any wrong commit (195 `E_LOST`, 4 `E_TIMEOUT`), and 13
came after the run's last comparison and were seen by the next call. None
went unreported, and no commit of the reset image happened. After every
reported reset, `tx_recover` and a restart of the interrupted packet ended
bit-exact. Without the two readbacks, 8 of 140 resets went unreported, all
between a shadow write and the idle `COMMIT`: the parked commit applied
C1 = 1.0 instead of the planned value, and the run returned success. On
the RTL, the `reset_midcall` family resets the IP between two driver
accesses, in the configuration window before the first source beat or after
the last source beat of an epoch. The application reports the reset or is
unaffected, recovers, and runs a strict, bit-true epoch. A reset during an
AXI-Lite transaction is not run on the RTL, because the UVM agent cannot
complete a transaction across a reset; the host sweep covers it as a bus
error plus a reset.

**Hardware note.** A sticky "reset seen" bit in `STATUS`, or a readback of
the active configuration, would let software detect every reset with one
read. Neither exists in the frozen RTL (`c4033e0`).
