# V1.9 Software-Driver Verification: One-Page Notes

**What:** verify the Thermo5 IP the way firmware uses it. A portable C99
driver runs inside the UVM testbench through DPI-C. Every register access is
a real AXI-Lite transaction, checked by the same scoreboards as V1.8. RTL is
frozen (`c4033e0`); V1.8 signoff stays on `dsm_v1.8_dv_consolidation`.

```mermaid
flowchart LR
  subgraph C["C side (sw/thermo5_driver)"]
    APP["Example app tx_basic.c<br/>(written from the guide)"] --> DRV
    FW["Firmware scenarios<br/>legal / misuse / random"] --> DRV["thermo5_drv<br/>state machine + contract guards<br/>get_faults / recover / resync / verify"]
    RND["Constrained-random calls"] --> DRV
    MDL["Reference model<br/>predicts rc, bus traffic, state"] -.checks.-> RND
    DRV --> HAL["HAL: write32 / read32 / wait<br/>+ read_faults / common_reset<br/>(+ bus-fault / gap injection)"]
  end
  HAL -- "DPI-C export tasks" --> AGT["UVM AXI-Lite agent"]
  AGT --> DUT["Thermo5 DUT<br/>(EF1 / MASH11)"]
  SRC["AXI-Stream source"] --> DUT
  DUT --> SB["PA + unified scoreboards<br/>(bit-true vs Python oracle)"]
  AGT --> RP["Register predictor + RAL"]
  FW -. "tb hooks: sync + checks only" .-> SB
  HAL -. "fault pins, common reset" .-> DUT
```

**Eight layers of evidence**

| Layer | Result |
| --- | --- |
| Legal lifecycle (2 epochs, 4 commits, reset during parked commit) | 40/40 runs, bit-true, both SKUs |
| Misuse: A hardware rejects, C driver guards, B undefined sequences | 42/42 runs; every B case recovers to a bit-true epoch |
| Constrained-random firmware with a C reference model | 20/20 sims + 400 host seeds; call x phase x rc coverage 100% |
| Software quality | 100% driver line coverage (gcov), valgrind clean, strict warnings clean, 40/40 mutants killed |
| Usability: example app, C++/32-bit portability, fault visibility and recovery | example 6/6 and recover 6/6 sims on real RTL; host example, C++ link and `-m32` PASS |
| Bus errors: lost/landed faults, CPU gaps, slow handshakes | host: one fault at every access, 260/260 bit-exact (naive retry 16/140 fail); RTL: 24/24 sims, 220 faults absorbed |
| Mid-call resets | host: a reset at every access, 0/260 unreported (8/140 without readbacks); RTL: 16/16 sims, reported or harmless, then a bit-true epoch |
| Performance | commit apply, drain and poll counts measured; timeouts derived (guide section 9) |

**Three findings worth telling**

1. **The RTL does not enforce the software contract.** It accepts `RUN`
   while draining. The driver enforces it: forbidden calls return
   `E_STATE` with zero bus traffic (proved per call by bus counters).
2. **A root cause I corrected.** A first draft blamed a sticky underflow on
   a STOP-before-RUN_ACTIVE misuse. A controlled A/B experiment (source gaps
   on/off) showed the real cause: after a drained restart the core starts
   after a 2-beat prefill while source rate equals core rate, so any early
   source gap underflows the FIFO and mutes RF until reset. This also
   happens with fully legal software. It is now an integration rule in the
   programming guide, characterized by the `restart_gap` family.
3. **The random firmware found a bug in my own constraint.** A shadow
   coefficient written while a commit was parked leaked into the next
   runtime commit; the unified scoreboard caught it at word 420. Fixing the
   constraint (and tightening the host check that missed it) is the lesson:
   the checker has to see every word the mailbox can carry.

**Then I used it like a customer would (usability follow-up).** I wrote an
example application from the programming guide alone. Every place I got
stuck became a fix:

- Software could not see `core_underflow`. Added an optional `read_faults`
  HAL hook and `thermo5_get_faults()`.
- "Reinitialize" had no API. Added `thermo5_recover()`: common reset,
  re-init, fault pins must clear, last committed bundle restored.
- No `extern "C"`. Headers now compile on their own as C99 and C++11, a C++
  program links against them, and the tests pass with `-m32`.
- Coefficient word order and partial writes were undocumented.

The same `tx_basic.c` runs on the host mock and on the real RTL in UVM. In
the `recover` family a real underflow is detected by the application,
recovered, and followed by a bit-true epoch.

**Then I broke the bus on purpose (bus-error follow-up).** An error response
does not tell the CPU whether the access reached the IP. I swept one fault
over every access of a two-packet run, in two kinds: lost (nothing changed)
and landed (the write took effect, only the response was bad). Repeating the
failed call broke 16 of 140 runs: after a landed `RUN=1` the driver still
said IDLE, so a second `start` got `E_BUSY`. The fix is
`thermo5_resync()`. It only reads, and it rebuilds the driver view from
`STATUS`, `CONTROL` and the shadow bank. The application then retries a step
only if that view shows it did not take effect. Result: 140/140 bit-exact.
On the RTL, the DPI HAL injected 220 faults, 1,844 CPU gaps and slow
handshakes across 24 sims, and every one was absorbed bit-true. I kept one honest
limit: injection pauses between `RUN` and stop, because the oracle fixes the
frame of the runtime commit. The host sweep covers that window.

**Then I reset it in the middle of a call.** The CSR block has no reset
flag, so a reset during `wait_idle` just looked like a finished drain, and a
reset between a shadow write and an idle `COMMIT` parked the reset image:
the run reported success with the wrong C1 (8 of 140 host resets). The fix
is a new code, `THERMO5_E_LOST`. While running, a reset clears `RUN`, which
the driver already reads, so that part costs no extra access. While idle,
only a readback works, so the application verifies after every idle commit
and every drain, reading `STATUS` last. One more readback, after the runtime
commit, was tried and removed: it pushed the stop past `TLAST`. The unified
scoreboard flagged that within one smoke run. Result: 0 of 260 resets
unreported. On the RTL I reset between driver accesses in the two windows
the UVM agents can survive. The honest recommendation is hardware: a sticky
"reset seen" bit would make detection one read.

**V1.8 waived bins.** The V1.8 restart-FIFO partial/full bins are
unreachable in legal use (sampling requires idle, and idle implies an empty
FIFO; all 80 legal drained restarts confirm it). V1.9 reaches them only through the
out-of-contract `raw_restart_{partial,full}` cases, which is why they stay
waived for V1.8 signoff.

**Limits:** DPI-C, not a CPU model or board; hooks see signals firmware
cannot; RTL simulation evidence only.

Reproduce: `make v19-sw-quality`, `make v19-sw-regression
V19_SW_OUT=runs/<dir>`, `python3 tools/hw/check_v19_testpoints.py`.
