# Thermo5 signoff status reconciliation (V1.10, closed 2026-12-12)

This page is the current signoff status of the Thermo5 IP. An external
read-only review on 2026-12-11 (findings F1 to F13 below) found that the
repository held two versions of the truth: the V1.8 release package
still listed items as OPEN or NOT_RUN, while later documents reported
"0 OPEN". This page resolves that conflict.

## Which document is authoritative

| Scope | Authoritative source | Status |
| --- | --- | --- |
| Current status of every gate and issue | This page | Current |
| VPLAN exit gates `V18-SYS-06/07/11` | [OPEN_GATE_CLOSURE.md](../v18-audit/OPEN_GATE_CLOSURE.md) | Current, 2026-12-11 |
| Evidence binding (hashes of inputs, sources and private tool output) | [V110_EVIDENCE_MANIFEST.json](../../evidence/V110_EVIDENCE_MANIFEST.json), `python3 tools/hw/build_v110_evidence_manifest.py --check` | Current |
| V1.8 release package: [register](../../../asic/release/known_issues/OPEN_ISSUES_REGISTER.csv), [release manifest](../../../asic/release/manifest/thermo5-v18-release-manifest.json), V1.8 signoff summaries | Frozen 2026-12-05 snapshot | Historical; superseded where this page differs |
| [EVIDENCE_MANIFEST.json](../../evidence/EVIDENCE_MANIFEST.json) | DV evidence snapshot of 2026-12-07 | Historical; its drift is listed in the V1.10 manifest |

"0 OPEN" in the README, VPLAN and CHANGELOG means **0 open VPLAN exit
gates**. The release register below still has open backend, DFT and
integration items. It is not a claim of ASIC signoff. Every timing and
GLS result in this repository is **pre-layout**: ideal clocks, no
extracted parasitics.

## Release position

The V1.10 close is a **pre-layout digital IP release**: frozen RTL, SDC
and SGDC; RTL lint/CDC/RDC; five-corner Post-DFT STA with bounded CDC
crossings; RTL-to-netlist LEC; zero-delay and timed GLS. DFT closure, FPGA
refresh, physical implementation and silicon power are not part of it.

## V1.8 release register, current status

The register is frozen at 2026-12-05 with all 15 items OPEN. Current
status at the V1.10 close (2026-12-12): 7 closed, 2 partially closed
(the SoC reset contract and Post-P&R SDF), 4 out of scope by owner
decision (DFT), 2 open outside this repository (final power, physical
implementation).

| ID | Current | Basis | What remains, and when |
| --- | --- | --- | --- |
| R0-SG-01 | CLOSED (RTL) | `V18-SYS-06`: lint with the exact product inputs, 0 errors, 117 reviewed line waivers accepted by the owner | None. Netlist lint is not planned: DFT is out of scope and the netlist is tied to the RTL by LEC (R4-LEC-01) |
| CDC-01 | CLOSED (pre-layout) | V1.10 bounded crossing STA on both Post-DFT netlists at ssg0p81vm40c and ssg0p81v125c: all 780 crossings per SKU bounded by the faster clock period and classified; the 99 mailbox held-data endpoints are direct register-to-register (0 cells, worst slack +4.387 ns) | Re-run with routed clocks and parasitics |
| CDC-FIFO-01 | CLOSED (pre-layout) | `Ac_conv02` and `Reset_sync04` reviewed in the SpyGlass ledger; V1.10 bounded STA: the 12 gray-pointer crossings are direct (0 cells, arrival at most 0.133 ns, so bit skew at most 0.133 ns against a 4.571 ns period); the 659 FIFO memory read paths have at most 6 cells and +3.870 ns worst slack | PrimeTime has no `set_bus_skew`; skew is bounded through the per-bit `set_max_delay`. Re-check with routed clocks |
| RDC-01 | PARTIAL | `V18-SYS-07`: 0 unwaived RDC on the reference parent, groups RDC-01 to RDC-05 accepted, 32/32 parent simulations. V1.10: the removal checks GLS cannot annotate are covered by PrimeTime at five corners (0 recovery/removal violations); the timed-GLS classifier checks reset-window violations against the accepted RDC destinations | The real SoC must implement the reset contract |
| R1-ICG-01 | OUT OF SCOPE (owner, 2026-12-12) | DFT closure is not part of this release (owner decision); the GLS `scan_switch` case checks ICG bypass and reset override in simulation | Tester-mode correlation by the integrator's DFT flow |
| DFT-04 | OUT OF SCOPE (owner, 2026-12-12) | DFT closure is not part of this release (owner decision) | The 21 to 42 functional max-transition and max-capacitance rows per SKU and the reset-net distribution are fixed by buffering in physical implementation (PHY-01) |
| R2-COV-01 | CLOSED (pre-layout) | V1.10 five-corner PrimeTime (ssg0p81vm40c, ssg0p81v125c, tt0p9v25c, ffg0p99vm40c, ffg0p99v125c) × functional/shift/capture × 2 SKUs: 30/30 setup and hold positive; the frozen corners reproduce to 5e-7 ns. ssg -40 °C is the worst setup corner (EF1 +0.001548 ns, MASH11 +0.009308 ns); worst hold +0.030 ns. Recovery and removal: 597,084 (EF1) and 329,440 (MASH11) checks each, 0 violated; the untested half are the scan-enable conditional arcs that functional mode disables | Electrical rows stay with DFT-04 |
| DFT-02 | OUT OF SCOPE (owner, 2026-12-12) | DFT closure is not part of this release (owner decision) | 811 Post-DFT DRC warnings per SKU (C17, C18, C26), for the integrator's DFT flow |
| DFT-05 | OUT OF SCOPE (owner, 2026-12-12) | DFT closure is not part of this release (owner decision); the scan netlists reach EF1 96.48% and MASH11 97.26% stuck-at | The original 99% stuck-at target, for the integrator's DFT flow |
| R4-LEC-01 | CLOSED (functional netlist) | Owner direction 2026-12-12: prove the frozen RTL against the functional (pre-DFT) netlist; DFT is out of scope. Formality V-2023.12-SP3, frozen RTL from `filelists/{sku}_asic.f` against the clock-gated netlists that the scan netlists were built from (`runs/v16p1_cg`, EF1 `a6a4bf08…`) with their SVF: EF1 183,039 and MASH11 116,128 passing points, 0 failing, 0 aborted, 0 black boxes. Unmatched: the ICG latches (implementation) and the 4 MASH11 `core_pending_q_reg[3:0]` that DC removes (OPT-1207). The V1.7 clock-gated to scan proofs (test inputs held at their functional constants) pass for both SKUs, so the STA and GLS netlists chain to the frozen RTL | Direct RTL to scan proof not run (DFT out of scope) |
| GLS-01 | PARTIAL | V1.10: Pre-layout SDF timed GLS 24/24 bit-true (6 scenarios × 2 SKUs × Max/Min) with the violation classifier inside `run_gls.py`; `other` = 0 in every case; removal timing from five-corner PrimeTime | Post-P&R SDF (PHY-01) |
| R5-MATRIX-01 | CLOSED (pre-layout) | V1.10: 6 scenarios (config, starvation, reset_stream, scan_switch, backpressure, gated_wakeup) × 2 SKUs × zero-delay/Max/Min, 36/36 bit-true. `backpressure` holds the ingress FIFO full for 32 cycles with TREADY low and the beat stable; `gated_wakeup` requires the FIFO entry-0 write clock gate to stay closed for 256 idle cycles and to open once per FIFO wrap | None |
| GLS-02 | CLOSED (ASIC scope) | Pipelined MASH11: 100% approved adjusted coverage, live-alignment formal, CDC/RDC through `V18-SYS-06/07`; V1.10 Post-DFT STA, timed GLS and RTL-to-netlist LEC on the ASIC netlist | XSim and FPGA OOC refresh are out of scope by owner decision on 2026-12-12 (the release targets the ASIC IP); the archived MASH11 OOC report has no source here and is not evidence |
| PPA-01 | OPEN, outside the repository | Pre/post-CG matched-window power (pre-layout) | Final power and measured Fmax after physical implementation |
| PHY-01 | OPEN | Outside the repository | CTS, routed parasitics, parent I/O, RF macro and board |

## Review findings

| ID | Finding | Status | Resolution or plan |
| --- | --- | --- | --- |
| F1 | MASH11 ssg setup slack documented as +0.009308 ns and as -0.010 ns | RESOLVED | PrimeTime rerun on 2026-12-11 with the frozen sized netlist (`9b7f6142…`), the frozen `mode.sdc`, the same library (`a4dea6a6…`) and derate (0.95/1.05) gives setup **+0.009308 ns** at `q_gr_s7_reg_0__63_`, hold +0.107915 ns, identical to the frozen report. -0.010 ns was the pre-ECO Round 1 state carried into the 2026-12-11 documents; they are corrected. EF1 keeps +0.001548 ns at the same corner, a thin pre-layout margin. Missing corners: R2-COV-01 |
| F2 | Two signoff truths | RESOLVED | This page; banners on the frozen V1.8 summaries and register; PRODUCT_METRICS historical sections marked |
| F3 | Manifest drift, 2026-12-11 runs unbound, raw reports absent | RESOLVED, with a stated limit | The V1.10 manifest binds frozen inputs, sources and all 2026-12-11/12 tool output by SHA-256 (576 private files) and lists every drifted entry with the commits that changed it; `make dv-check` fails on any frozen-input change. Raw tool output stays private (foundry library content). Limit: the 100% coverage closure ran at `59b3655`; `ff709c3` and `13df631` later added the V1.9 DPI driver layer and changed the AXI-Lite register predictor (26 lines); changes after `13df631` are proven neutral by Gate 6 of the refactor equivalence check. No full coverage rerun at the current TB was made |
| F4 | Asynchronous clock groups without datapath bounds; minimal SGDC; CDC on RTL only | RESOLVED (pre-layout) | `asic/constraints/thermo5_asic_tx_top_cdc_bounds.pt.tcl` bounds every clock pair with `set_max_delay -ignore_clock_latency` (the faster period) in a PrimeTime check run, `asic/sta/run_v110_cdc_sta.py`, on both Post-DFT netlists: 780 crossings per SKU, each matched to a class in `asic/constraints/thermo5_cdc_crossing_classes.txt` with a cell limit, 0 unclassified, worst slack +3.870 ns. `asic/constraints/thermo5_asic_tx_top_ports.sgdc` gives every IP port its clock domain; SpyGlass on the IP top with it: message counts unchanged, 0 not fully constrained ports. The product SDC keeps `set_clock_groups`; the bounds are a check overlay. Structural SpyGlass CDC on the netlist is not run |
| F5 | Timed GLS reset-window classifier, unannotated removal checks, four scenarios | RESOLVED (pre-layout) | `run_gls.py` now classifies inside the run: a reset-window violation counts only on a flop with an asynchronous clear/set pin, an accepted RDC destination (`asic/gls/config/rdc_destinations.txt`, 44 signatures from the accepted parent waivers) or a clock-gate enable whose gated registers are one of those. Max reset_stream: EF1 165 reset_flop + 458 icg_gating + 1 sync, MASH11 18 + 654 + 1, 0 rdc_destination, 0 other. Removal checks: five-corner PrimeTime, 0 violated. Scenarios: R5-MATRIX-01 |
| F6 | UVM Makefile and licensed CI default to experimental EF2 | ACCEPTED, documented | The product regression (`verification/regression/`, `thermo5_regression_lib.py`) sets EF1 and MASH11 explicitly and is the only product evidence. The bare `thermo5-*` Make defaults and the licensed CI job (only on a `thermo5` branch, not enabled) expand EF2 and are not product evidence. In the UVM TB both `THERMO5_CENTERED_CUBIC` branches select centered cubic; the polyphase path is not built in UVM and is not a product option |
| F7 | UVM DUT is not the ASIC top | ACCEPTED, documented | The 100% coverage scope is `tid32_thermo5_axi_lite_axis_frontend_tx` and the parallel frontend. The ASIC boundary in `thermo5_asic_tx_top` (`link_fault_q`, `rf_payload`/`rf_mute_request` gating) and `thermo5_raw64_continuous_tx` are checked by the directed smoke, zero-delay and timed GLS (36/36) and the RTL-to-netlist LEC, without code coverage. The README states this scope |
| F8 | MASH11 SKU manifest and contract describe the legacy core; duplicate module name | ACCEPTED, documented | The ASIC MASH11 is the pipelined core (`tid32_mash11_weighted_pa_tx`, `thermo5_mash_cartesian_stage`), the one LEC proves. `MASH_ACC_W`, `MASH_IN_SHIFT` and `MASH_SATURATE` in `configs/sku/mash11.yaml` are declared but unused by that core (wrapping W+1-bit EFM, no saturation); `configs/` stays frozen. The V1.3 contract carries a historical banner pointing to the interface spec. `tid32_mash11_weighted_pa_tx_unrolled.sv` reuses the module name and is excluded from every filelist; do not collect sources by directory. The ~66-word pipeline warm-up after reset is in the Round 7 report |
| F9 | SKU selection spread over four sources with silent defaults | ACCEPTED, documented | The four sources (ASIC top literals, regression library, UVM Make targets, SKU yaml) agree today (checked by the review). The ASIC top selects EF1 without `THERMO5_ASIC_MASH11`; integrators must use `filelists/{sku}_asic.f`. Failing on a missing SKU define or an invalid `DSM_ARCH`/`TIDSM_ORDER` pair changes RTL: design-level item, not planned |
| F10 | Legacy MASH source revision in a regression target; register versus metrics on pipelined MASH11 | ACCEPTED, documented | `dsm-v13-multi-sku-regression` exports V1.3 sources from a historical commit and is a legacy target, not product evidence. The register/metrics conflict is resolved by GLS-02 above. The MASH11 FPGA OOC report and `dsm_core_mash11.sv` are legacy and outside the ASIC release |
| F11 | Sticky `core_underflow` after a source gap at restart | OPEN, design level | Recorded by V1.9 (finding 2). A fix changes the frozen RTL and restarts the signoff chain; not planned for this release |
| F12 | DFT and LEC not closed; no native ATPG on the sized MASH11 netlist | RESOLVED | DFT closure is out of scope by owner decision on 2026-12-12 (R1-ICG-01, DFT-02, DFT-04, DFT-05). LEC closed on the functional netlist (R4-LEC-01) |
| F13 | Tracked `vivado.pid` | RESOLVED | Removed. The thermo3 OOC reports stay: `docs/THERMO3_THERMO5_ROUTED_PPA.md` cites them |

## Reproduce

```
python3 tools/hw/build_v110_evidence_manifest.py --check
```

On a machine without `runs/` and `release/`, the check verifies the
frozen inputs and reports the private evidence as not present.
