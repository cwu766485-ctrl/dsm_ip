# Thermo5 signoff status reconciliation (V1.10, 2026-12-11)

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

## V1.8 release register, current status

The register is frozen at 2026-12-05 with all 15 items OPEN. Current
status: 1 closed, 4 partially closed, 10 open.

| ID | Current | Basis | What remains, and when |
| --- | --- | --- | --- |
| R0-SG-01 | CLOSED (RTL) | `V18-SYS-06`: lint with the exact product inputs, 0 errors, 117 reviewed line waivers accepted by the owner | Lint on the Post-DFT netlist: phase 2 (F4) |
| CDC-01 | OPEN | Structural CDC passes at RTL | The 99 held-data mailbox endpoints are cut by `set_clock_groups -asynchronous`; bound them with `set_max_delay -datapath_only`: phase 2 (F4) |
| CDC-FIFO-01 | PARTIAL | `Ac_conv02` and `Reset_sync04` reviewed in the SpyGlass ledger | Gray pointer skew is not bounded in STA (`set_bus_skew`): phase 2 (F4) |
| RDC-01 | PARTIAL | `V18-SYS-07`: 0 unwaived RDC on the reference parent, groups RDC-01 to RDC-05 accepted, 32/32 parent simulations | Removal checks on asynchronous pins are not annotated in GLS; the real SoC must implement the reset contract: phase 2 (F5) and SoC |
| R1-ICG-01 | OPEN | None | ICG bypass and reset override tester-mode correlation |
| DFT-04 | OPEN | None | 21 to 42 max-transition/max-capacitance rows per SKU; physical reset-net distribution |
| R2-COV-01 | OPEN | None | Post-DFT STA covers two -40 °C corners per mode; tt, ssg 125 °C and ffg 125 °C: phase 2 |
| DFT-02 | OPEN | None | 811 Post-DFT DRC warnings per SKU (C17, C18, C26) |
| DFT-05 | OPEN | 96% Lite floor met (EF1 96.48%, MASH11 97.26%) | Original 99% stuck-at target |
| R4-LEC-01 | OPEN | RTL to CG and CG to scan chains pass | Direct golden RTL to final Post-DFT LEC |
| GLS-01 | PARTIAL | `V18-SYS-11`: Pre-layout SDF timed GLS 16/16 bit-true | Reset-window violation classifier and unannotated removal checks under review (F5); no Post-P&R SDF |
| R5-MATRIX-01 | OPEN | 4 scenarios × 2 SKUs × zero-delay/Max/Min | Gated-wakeup and FIFO back-pressure scenarios of the six-function matrix: phase 2 (F5) |
| GLS-02 | PARTIAL | Pipelined MASH11: 100% approved adjusted coverage, live-alignment formal, CDC/RDC through `V18-SYS-06/07` | XSim and FPGA OOC refresh of the pipelined core (the archived OOC top has no source here): phase 3 (F10) |
| PPA-01 | OPEN | Pre/post-CG matched-window power | Final Post-DFT power and measured Fmax |
| PHY-01 | OPEN | Outside the repository | CTS, routed parasitics, parent I/O, RF macro and board |

## Review findings

| ID | Finding | Status | Resolution or plan |
| --- | --- | --- | --- |
| F1 | MASH11 ssg setup slack documented as +0.009308 ns and as -0.010 ns | RESOLVED | PrimeTime rerun on 2026-12-11 with the frozen sized netlist (`9b7f6142…`), the frozen `mode.sdc`, the same library (`a4dea6a6…`) and derate (0.95/1.05) gives setup **+0.009308 ns** at `q_gr_s7_reg_0__63_`, hold +0.107915 ns, identical to the frozen report. -0.010 ns was the pre-ECO Round 1 state carried into the 2026-12-11 documents; they are corrected. EF1 keeps +0.001548 ns at the same corner, a thin pre-layout margin. Missing corners: R2-COV-01 |
| F2 | Two signoff truths | RESOLVED | This page; banners on the frozen V1.8 summaries and register; PRODUCT_METRICS historical sections marked |
| F3 | Manifest drift, 2026-12-11 runs unbound, raw reports absent | PARTIAL | The V1.10 manifest binds frozen inputs, sources and 2026-12-11 tool output by SHA-256 and lists every drifted entry with the commits that changed it. Raw tool output stays private because PT, DC and TestMAX reports carry foundry library content; the hashes let a reviewer with access check it. The V1.8 GLS VCDs and logs are in the private release package (`release/thermo5-v1.8-academic.tar.gz`, `evidence/gls/`). The 100% closure ran at `59b3655` and includes every TB change up to then (the 2026-12-07 manifest was already older than the closure). After it, `ff709c3` and `13df631` added the V1.9 DPI driver layer and changed the AXI-Lite register predictor (26 lines); changes after `13df631` are proven neutral by Gate 6 of the refactor equivalence check (adjusted coverage text equal at `62cc2a1`). A full coverage rerun at the current TB is due: phase 3 |
| F4 | Asynchronous clock groups without datapath bounds; minimal SGDC; CDC on RTL only | OPEN | Phase 2 |
| F5 | Timed GLS reset-window classifier, unannotated removal checks, four scenarios | OPEN | Phase 2 |
| F6 | UVM Makefile and licensed CI default to experimental EF2 | OPEN | Phase 3. The product regression (`verification/regression/`) sets EF1 and MASH11 explicitly |
| F7 | UVM DUT is not the ASIC top | OPEN | Phase 3. The 100% coverage scope is `tid32_thermo5_axi_lite_axis_frontend_tx` and the parallel frontend; `thermo5_asic_tx_top` and `thermo5_raw64_continuous_tx` are covered by directed smoke and GLS only |
| F8 | MASH11 SKU manifest and contract describe the legacy core; duplicate module name | OPEN | Phase 3 (documents, rename); preheat output check by simulation |
| F9 | SKU selection spread over four sources with silent defaults | OPEN | Phase 3 consistency test. Failing the ASIC top without an explicit SKU changes RTL: design-level item |
| F10 | Legacy MASH source revision in a regression target; register versus metrics on pipelined MASH11 | OPEN | Phase 3 |
| F11 | Sticky `core_underflow` after a source gap at restart | OPEN, design level | Recorded by V1.9 (finding 2). A fix changes the frozen RTL and restarts the signoff chain; not planned for this release |
| F12 | DFT and LEC not closed; no native ATPG on the sized MASH11 netlist | OPEN | Already in the register (DFT-02, DFT-05, R4-LEC-01) |
| F13 | Tracked `vivado.pid` | RESOLVED | Removed. The thermo3 OOC reports stay: `docs/THERMO3_THERMO5_ROUTED_PPA.md` cites them |

## Reproduce

```
python3 tools/hw/build_v110_evidence_manifest.py --check
```

On a machine without `runs/` and `release/`, the check verifies the
frozen inputs and reports the private evidence as not present.
