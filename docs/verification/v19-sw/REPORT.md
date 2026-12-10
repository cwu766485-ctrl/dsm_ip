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
| V1.9 regression (`make v19-sw-regression`) | **120/120** runs, 12 families × 2 SKUs (EF1, MASH11) |
| Example application on real RTL (`example`) | 6/6 runs: `examples/tx_basic.c` drives both epochs, bit-true |
| Fault visibility and recovery (`recover`) | 6/6 runs: real `core_underflow` read by the application, `thermo5_recover`, clean bit-true epoch |
| Legal lifecycle through the C driver | 40/40 runs (20 seeds × 2 SKUs), bit-true, no sticky core error |
| Constrained-random firmware | 20/20 sims (1,322 random calls, each predicted by a C reference model) and 400 host seeds (16,264 calls) |
| Software-misuse suite | 42/42 runs (7 kinds × 3 seeds × 2 SKUs); every run recovers to a bit-true epoch |
| Restart-gap characterization | 6/6 runs bit-true; sticky `core_underflow` set in 6/6 (expected, finding 2) |
| Functional coverage (URG merge of 120 runs) | `t5_sw_fw_coverage` 100%, `sw_misuse_cg` 100%, `sw_restart_fifo_cg` 100% |
| Host software quality (`make v19-sw-quality`) | 32,390 checks pass; gcov 100% driver lines, 92.3% branches taken; valgrind 0 errors, 0 leaks (unit test and example); strict warnings clean; bus-fault sweep 39/39; recover restore faults 29/29; mutation 23/23 killed |
| Portability | public headers self-contained as C99 and C++11, C++ link test, `-m32` unit test and example PASS |
| Performance | start ≤ 200 ns, runtime commit ≤ 840 ns, drain ≤ 975 ns, ≤ 11 polls (guide §9) |
| Testpoint check (`tools/hw/check_v19_testpoints.py`) | 17 testpoints, 0 errors |
| V1.8 non-regression | stateful lifecycle 4/4; `make v15-infrastructure` 50/50 |

## Findings

1. **The hardware does not enforce the software contract.** The RTL accepts
   `CONTROL.RUN=1` while the core is draining (SPEC §3.1 item 2 forbids it).
   The driver enforces the contract: a forbidden call returns
   `THERMO5_E_STATE` and issues no bus access (V19-SW-05, V19-SW-12).
2. **Integration constraint after a drained restart (V19-SW-11).** After a
   drained restart the ingress is closed until `RUN`. The datapath then
   starts after a 2-beat prefill, and the source rate equals the core rate.
   Any source gap in the first beats after `RUN` underflows the ingress FIFO.
   That latches `core_underflow` until reset, and on the ASIC top also
   `rf_stream_fault` (RF mute). This happens with fully legal software:
   - Random 1–2 cycle gaps on the first 8 beats set the underflow in 6/6
     runs.
   - The same gaps in the middle of a packet do not.
   - A gapless source never does.

   Programming guide §8 states the resulting SoC rule.
3. **Corrected attribution.** The first V1.9 draft reported that a STOP
   before `RUN_ACTIVE` followed by a no-reset restart sets `core_underflow`.
   An A/B experiment showed that the source gaps of finding 2 caused it:
   - With a gapless source, recovery without reset is clean.
     `raw_run_toggle_noreset` now requires no sticky error, and it passed
     6/6.
   - With gaps, a fully legal restart fails the same way.
4. **RUN during DRAINING at three FIFO levels (V19-SW-08).** With PA held and
   the packet open, the ingress FIFO was brought to empty, partial or full
   before the raw `RUN` write (`sw_restart_fifo_cg` 3/3). In all three cases
   the device stays active (`self_idle=0`). `core_underflow` sets for empty
   and partial, because the source has already stopped when `RUN` returns.
   It does not set for full. A common reset recovers bit-true.
5. **V1.8 waived restart-FIFO bins.** The V1.8 `restart_fifo_config_cg`
   partial/full bins (F005–F010, F024–F029) cannot be hit in legal use:
   - The coverage model samples them only after idle `STATUS`.
   - It raises `AXIL_RESTART_STATUS_FIFO` if the FIFO is not empty at that
     point.
   - All 80 legal drained restarts in V1.9 (40 runs × 2) found the FIFO
     empty.

   The non-empty levels are reachable only out of contract (finding 4), so
   the V1.8 waiver stands.
6. **The random firmware found a constraint bug in the testbench.** A random
   shadow-coefficient write made while a commit was parked survived into the
   next runtime commit. The unified scoreboard flagged it at word 420. The
   fix has two parts:
   - The constraint now allows random shadow writes only when no commit is
     pending.
   - The host test now checks every applied coefficient after every commit.
     It had checked only C1 after the runtime commit.
7. **Driver-visible RTL details.**
   - Every `CONTROL` write sets `RUN`, so a commit must carry the current
     `RUN` bit.
   - `IP_ID` writes return DECERR.
   - An illegal `TAPS` value is accepted at write time and rejected only at
     `COMMIT`.
   - The mailbox snapshots the shadow bank at `COMMIT`, so shadow writes
     while `BUSY` do not affect the pending commit.

8. **Usability gaps found by writing an example from the guide
   (V19-SW-15..17).** An application written only from the programming
   guide could not detect the underflow of finding 2, had no call for the
   "full reinitialization" the guide asked for, could not include the
   headers from C++, and had no rule for the coefficient word order. The
   driver now has `thermo5_get_faults` and `thermo5_recover` through two
   optional HAL hooks (`read_faults`, `common_reset`), `extern "C"` guards
   and a documented word order (guide §2, §6, §10). In the `recover` family
   the application detects a real `core_underflow`, recovers, reads back the
   restored C1 and runs a bit-true epoch with no sticky error.

The [programming guide](../../sw/THERMO5_PROGRAMMING_GUIDE.md) documents the
resulting software and integration rules.

## Method

| Layer | Files |
| --- | --- |
| Driver | `thermo5_regs.h`, `thermo5_hal.h`, `thermo5_drv.{h,c}` (C99, no allocation, polling only) |
| Random firmware | `thermo5_fw_random.{h,c}`: seeded call generator, constraint table, independent reference model |
| Example application | `examples/tx_basic.{h,c}` (public API only; SoC parts as `tx_platform_t` callbacks), `examples/tx_basic_host.c` |
| Host test | `tests/test_thermo5_drv.c`, `tests/thermo5_mock.{h,c}` (register-level mock with fault pins and common reset, not cycle-accurate), `tests/cxx_api_check.cpp`, `tests/mutate.py` |
| DPI-C bridge | `verification/uvm/env/thermo5/sw/thermo5_sw_dpi.svh`: HAL exports, testbench hooks, perf probes, firmware covergroup |
| Firmware scenarios | `sw/thermo5_driver/dpi/thermo5_dpi.c` |
| Tests | `thermo5_sku_axil_sw_driver_test` (`+SW_RANDOM_FW`, `+SW_EXAMPLE`, `+SW_RECOVER`, `+SW_RECORD_UNDERFLOW`, `+SW_SOURCE_GAP_*`), `thermo5_sku_axil_sw_misuse_test` (`+SW_MISUSE=<kind>`) |
| Runner and checks | `verification/regression/run_v19_sw_driver.py`, `tools/hw/check_v19_testpoints.py` |

Pass criteria for the legal lifecycle match the V1.8 stateful lifecycle test:

- zero scoreboard mismatches and drained expected queues;
- zero register-predictor mismatches;
- every driver call returns its expected code;
- no SLVERR or DECERR;
- no sticky core error at any drain.

`random_fw` adds a reference-model check on every random call: return code,
bus writes and reads, rejected count, resulting state, `STATUS` value and
shadow readback. Random calls that touch the bus are chosen only while the
device is idle or draining, so the data timing stays within the legal
lifecycle.

Each misuse run must report its outcome. It must then pass a full legal
recovery epoch (4 commits, 560 PA words) checked bit-true.

Out-of-contract behavior is not hidden:

- During declared B-class windows, the register predictor excludes only
  `STATUS[4:3]`, which the SPEC does not define after a violation, and it
  counts every excluded read. `STATUS[2:0]`, all other registers and all
  write responses stay checked.
- The predictor API is `begin_out_of_contract_lifecycle()` /
  `end_out_of_contract_lifecycle()`. It is off by default.
- In `raw_restart_*` the PA output is held, so no undefined PA word reaches
  the scoreboard. The internal DPD stream is still compared. It stays
  bit-true because the scenario first replays the legal parked commit.
- `+SW_RECORD_UNDERFLOW` is used only by the `restart_gap` characterization
  family.

Testpoints: [TESTPOINTS.csv](TESTPOINTS.csv). Per-case results, perf
samples, log hashes and host metrics:
[RESULTS_SUMMARY.json](RESULTS_SUMMARY.json). One-page overview:
[INTERVIEW_NOTES.md](INTERVIEW_NOTES.md).

## Reproduce

```bash
make v19-sw-quality                                 # host: unit, example, portability, gcov, valgrind, warnings, mutation
make v19-sw-regression V19_SW_OUT=runs/v19_sw_usability_full
urg -full64 -f <list of runs/v19_sw_usability_full/*/*/*/case.vdb> -dbname merged.vdb -report urg_rep -format text
python3 tools/hw/check_v19_testpoints.py
python3 verification/regression/run_v18_stateful_lifecycle.py runs/v19_usability_nonreg_stateful --count 2 --jobs 4
make v15-infrastructure
```

Environment:

- VCS V-2023.12-SP1 under WSL Rocky 8.10.
- Generic FIFO, `DPD_MAX_TAPS=1`, centered-cubic interpolation.
- Product top `dsm_v13_multi_sku_uvm_tb` with `THERMO5_SW_DRIVER=1`.
- Host gcc 8.5.0, gcov, valgrind.

This is RTL simulation evidence only.

## Limitations

- The driver runs as DPI-C inside the simulator, not on a CPU model or board.
  Bus timing comes from the UVM agent, not from a processor interconnect.
- Testbench hooks synchronize the firmware with stimulus. For example, they
  wait until the commit reaches the core pending bank, a signal that real
  firmware cannot see.
- Not run, because the tool is unavailable:
  - `gcc -fanalyzer` (needs GCC 10+; the host has 8.5.0);
  - ASan/UBSan (runtime libraries not installed);
  - cppcheck and clang-tidy.

  Strict GCC warnings and valgrind are the substitutes.
- gcov measures the host test only, not the C code executed in the VCS runs.
- `read_faults` and `common_reset` are modeled by the testbench (fault pins
  read from the DUT ports, reset through the control agent). A real SoC must
  route the pins to a CPU-readable register and provide a reset controller.
- Portability is checked for x86-64 and 32-bit x86 with gcc/g++ 8.5 only; no
  cross compiler for an embedded target is installed.
- Performance numbers hold for the stated conditions: STOP 24 beats before
  `TLAST`, PA ready 60–78%. Drain time scales with the rest of the packet.
- The restart-gap rule is characterized only for 1–2 cycle gaps in the first
  8 beats. The minimum gap-free window is not bounded.
- The packet-length contract (multiples of 32 beats) belongs to the stream
  source, not to the CSR driver. The existing early-TLAST tests cover it.
- V1.9 testpoints are checked by `check_v19_testpoints.py`. The V1.8
  traceability audit (`tools/hw/audit_v18_vplan_traceability.py`) is
  unchanged.
