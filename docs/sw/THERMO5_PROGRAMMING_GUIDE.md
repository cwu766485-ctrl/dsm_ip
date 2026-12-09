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
| `RUN=1` then `RUN=0` before `RUN_ACTIVE` | `STATUS` shows `RUN_ACTIVE` and `DRAINING` briefly, then returns to idle within 2 polls | Without reset, data stays bit-true, but the next `RUN` sets the sticky `core_underflow` pin. Apply a common reset. |
| `RUN=1` while `DRAINING` (packet open, PA back-pressured) | The device does not return to idle; `core_underflow` sets | Common reset. The historical reproducer also shows four-plane data errors for this sequence. |

After any contract violation, apply the common reset, run `thermo5_init`,
and reprogram the configuration.
