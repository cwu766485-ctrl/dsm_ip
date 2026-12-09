# Thermo5 V1.9 Software-Driver Verification Report

Branch `dsm_v1.9_sw_driver_dv`, based on `dsm_v1.8_dv_consolidation`. The
product RTL is unchanged (`c4033e0`, `git diff --stat rtl/` empty).

## Summary

V1.9 verifies the IP from the software side. A portable C reference driver
([`sw/thermo5_driver/`](../../../sw/thermo5_driver/)) runs inside the UVM
environment through DPI-C. Its bus accesses go through the real AXI-Lite
agent, so the existing scoreboards, register predictor and RAL mirror check
every transaction and every output word.

| Item | Result |
| --- | --- |
| Driver host unit test | 78/78 checks pass; removing the drain guard makes 2 checks fail |
| Legal lifecycle through the C driver | 40/40 runs (20 seeds × EF1, MASH11); 19,712 PA words per SKU bit-true |
| Software-misuse suite | 30/30 runs (5 kinds × 3 seeds × 2 SKUs); every run recovers to a bit-true epoch |
| Misuse coverage `sw_misuse_cg` | all bins hit: kind 5/5, state 3/3, recovery 2/2, self-idle 2/2, underflow 2/2, kind×recovery 5/5 |
| Negative control | a wrong C1 written by the driver is caught by the unified scoreboard |
| V1.8 non-regression | stateful lifecycle 4/4; `make v15-infrastructure` 50/50 |

## Findings

1. **The hardware does not enforce the software contract.** The RTL accepts
   `CONTROL.RUN=1` while the core is draining (SPEC §3.1 item 2 forbids it).
   The driver enforces the contract: a forbidden call returns
   `THERMO5_E_STATE` and issues no bus access (V19-SW-05).
2. **STOP before RUN_ACTIVE (V19-SW-06/07).** After a back-to-back
   `RUN=1`/`RUN=0`, `STATUS` shows `RUN_ACTIVE|DRAINING` (`0x18`) for at most
   one poll and returns to idle within 2 polls. Without a reset the next
   transmission is bit-true, but the sticky `core_underflow` pin sets in 6/6
   runs. Software cannot read or clear that pin. Recovery therefore requires
   a common reset.
3. **RUN during DRAINING (V19-SW-08).** With an open packet and PA
   back-pressure, the device stays active (`self_idle=0` in 6/6 runs) and
   `core_underflow` sets. A common reset restores a clean reset image and a
   bit-true epoch. The four-plane data corruption from this sequence is
   already shown by `thermo5_sku_axil_early_restart_reproducer_test`.
4. **Driver-visible RTL details.** Every `CONTROL` write sets `RUN`, so a
   commit must carry the current `RUN` bit. `IP_ID` writes return DECERR. An
   illegal `TAPS` value is accepted at write time and rejected only at
   `COMMIT`.

The [programming guide](../../sw/THERMO5_PROGRAMMING_GUIDE.md) documents the
resulting software rules.

## Method

| Layer | Files |
| --- | --- |
| Driver | `thermo5_regs.h`, `thermo5_hal.h`, `thermo5_drv.{h,c}` (C99, no allocation, polling only) |
| Host test | `sw/thermo5_driver/tests/test_thermo5_drv.c`: a register-level mock of the RTL CSR rules (not cycle-accurate) |
| DPI-C bridge | `verification/uvm/env/thermo5/sw/thermo5_sw_dpi.svh` exports `t5_sv_write32/read32/wait_cycles` (HAL) and `t5_sv_tb_hook` (testbench synchronization and checks only) |
| Firmware scenarios | `sw/thermo5_driver/dpi/thermo5_dpi.c` |
| Tests | `thermo5_sku_axil_sw_driver_test`, `thermo5_sku_axil_sw_misuse_test` (`+SW_MISUSE=<kind>`) |
| Runner | `verification/regression/run_v19_sw_driver.py` |

Pass criteria for the legal lifecycle match the V1.8 stateful lifecycle test:
zero scoreboard mismatches, drained expected queues, zero register-predictor
mismatches, every driver call returns its expected code, and no SLVERR or
DECERR. Each misuse run must report its outcome and then pass a full legal
recovery epoch (4 commits, 560 PA words) checked bit-true.

Out-of-contract behavior is not hidden. During declared B-class windows
the register predictor excludes only `STATUS[4:3]`, which the SPEC does not
define after a violation, and counts every excluded read. `STATUS[2:0]`,
all other registers and all write responses stay checked. In `raw_restart`
the PA output is held, so no undefined PA word reaches the scoreboard. The
internal DPD stream is still compared: the scenario first replays the legal
parked commit, so that stream stays bit-true. The predictor API is
`begin_out_of_contract_lifecycle()` / `end_out_of_contract_lifecycle()`. It
is off by default.

Testpoints: [TESTPOINTS.csv](TESTPOINTS.csv). Per-case results and log
hashes: [RESULTS_SUMMARY.json](RESULTS_SUMMARY.json).

## Reproduce

```bash
make v19-sw-unit                                    # host unit test (gcc)
make v19-sw-regression V19_SW_OUT=runs/v19_sw_driver_final
python3 verification/regression/run_v18_stateful_lifecycle.py runs/v19_nonreg_stateful --count 2 --jobs 4
make v15-infrastructure
```

Environment: VCS V-2023.12-SP1 under WSL Rocky 8.10, generic FIFO,
`DPD_MAX_TAPS=1`, centered-cubic interpolation, product top
`dsm_v13_multi_sku_uvm_tb` with `THERMO5_SW_DRIVER=1`. This is RTL simulation
evidence only.

## Limitations

- The driver runs as DPI-C inside the simulator, not on a CPU model or board.
  Bus timing comes from the UVM agent, not from a processor interconnect.
- Testbench hooks synchronize the firmware with stimulus. For example, they
  wait until the commit reaches the core pending bank, a signal that real
  firmware cannot see.
- The packet-length contract (multiples of 32 beats) belongs to the stream
  source, not to the CSR driver, and is covered by the existing early-TLAST
  tests.
- The misuse coverage group is small and closes by construction; it records
  which misuse paths ran, not a closure target.
- V1.9 testpoints are tracked in this directory. The V1.8 traceability audit
  (`tools/hw/audit_v18_vplan_traceability.py`) is unchanged.
- No root cause is claimed for the sticky underflow after the RUN toggle;
  only the observable behavior is recorded.
