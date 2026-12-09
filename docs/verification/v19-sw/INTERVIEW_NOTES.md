# V1.9 Software-Driver Verification: One-Page Notes

**What:** verify the Thermo5 IP the way firmware uses it. A portable C99
driver runs inside the UVM testbench through DPI-C. Every register access is
a real AXI-Lite transaction, checked by the same scoreboards as V1.8. RTL is
frozen (`c4033e0`); V1.8 signoff stays on `dsm_v1.8_dv_consolidation`.

```mermaid
flowchart LR
  subgraph C["C side (sw/thermo5_driver)"]
    FW["Firmware scenarios<br/>legal / misuse / random"] --> DRV["thermo5_drv<br/>state machine + contract guards"]
    RND["Constrained-random calls"] --> DRV
    MDL["Reference model<br/>predicts rc, bus traffic, state"] -.checks.-> RND
    DRV --> HAL["HAL: write32 / read32 / wait"]
  end
  HAL -- "DPI-C export tasks" --> AGT["UVM AXI-Lite agent"]
  AGT --> DUT["Thermo5 DUT<br/>(EF1 / MASH11)"]
  SRC["AXI-Stream source"] --> DUT
  DUT --> SB["PA + unified scoreboards<br/>(bit-true vs Python oracle)"]
  AGT --> RP["Register predictor + RAL"]
  FW -. "tb hooks: sync + checks only" .-> SB
```

**Five layers of evidence**

| Layer | Result |
| --- | --- |
| Legal lifecycle (2 epochs, 4 commits, reset during parked commit) | 40/40 runs, bit-true, both SKUs |
| Misuse: A hardware rejects, C driver guards, B undefined sequences | 42/42 runs; every B case recovers to a bit-true epoch |
| Constrained-random firmware with a C reference model | 20/20 sims + 400 host seeds; call x phase x rc coverage 100% |
| Software quality | 100% driver line coverage (gcov), valgrind clean, strict warnings clean, 16/16 mutants killed |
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

**V1.8 waived bins.** The V1.8 restart-FIFO partial/full bins are
unreachable in legal use (sampling requires idle, and idle implies an empty
FIFO; all 80 legal drained restarts confirm it). V1.9 reaches them only through the
out-of-contract `raw_restart_{partial,full}` cases, which is why they stay
waived for V1.8 signoff.

**Limits:** DPI-C, not a CPU model or board; hooks see signals firmware
cannot; RTL simulation evidence only.

Reproduce: `make v19-sw-quality`, `make v19-sw-regression
V19_SW_OUT=runs/<dir>`, `python3 tools/hw/check_v19_testpoints.py`.
