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
- `core_underflow` and `core_protocol_error` are SoC-level pins, not
  `STATUS` bits. Software cannot read or clear them; only reset clears them.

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

Calls made in a forbidden state return `THERMO5_E_STATE` and issue **no bus
access**. Other return codes: `E_INVAL` (bad argument), `E_BUSY` (hardware
busy, nothing written), `E_TIMEOUT`, `E_BUS` (SLVERR/DECERR, see
`dev->last_resp`), `E_NODEV` (wrong `IP_ID`), `E_HW` (unexpected `STATUS`).
The driver also refuses `commit_request` while DRAINING. This is a driver
policy, not a SPEC rule.

**Porting:** implement `thermo5_hal_t` (`write32` and `read32` returning the
AXI response, `wait_cycles` for polling gaps). On a CPU, map them to volatile
MMIO accesses and to your bus-fault handler. The UVM build maps them to
DPI-C tasks
([`thermo5_sw_dpi.svh`](../../verification/uvm/env/thermo5/sw/thermo5_sw_dpi.svh)).

## 7. Behavior after contract violations

These results come from the V1.9 misuse suite. They describe the frozen RTL
`c4033e0` and are observations, not SPEC guarantees.

| Violation | Observed behavior | Recovery |
| --- | --- | --- |
| `RUN=1` then `RUN=0` before `RUN_ACTIVE` | `STATUS` shows `RUN_ACTIVE` and `DRAINING` for at most one poll, then returns to idle within 2 polls | Either a common reset, or the normal drained-restart flow: with a gapless source the next transmission is bit-true and `core_underflow` stays clear. |
| `RUN=1` while `DRAINING` (packet open, PA back-pressured), ingress FIFO empty, partial or full | The device does not return to idle. `core_underflow` sets when the FIFO is empty or partial, because the source has already stopped when `RUN` is reasserted. | Common reset. The historical reproducer also shows four-plane data errors for this sequence. |

After a contract violation that leaves the device active, apply the common
reset, run `thermo5_init`, and reprogram the configuration.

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
Software cannot see or clear either pin.

Evidence (V19-SW-11, `restart_gap` family): legal driver calls, random
1–2 cycle source gaps on the first 8 beats after the restart, underflow set
in every run on both SKUs. The same gaps in the middle of a packet do not
cause underflow, and a gapless source after the restart never does.

Rules for the SoC integrator:

1. Have the stream source ready with data **before** software writes
   `RUN=1` after a drained restart, and keep `TVALID` high without gaps for at
   least the first packet quantum (32 beats).
2. If the source cannot guarantee this, treat a restart as a full
   reinitialization: common reset, `thermo5_init`, configuration.
3. Monitor `core_underflow` / `rf_stream_fault` at the SoC level. They are
   the only indication of this failure.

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
