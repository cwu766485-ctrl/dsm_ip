# thermo5 Digital Transmitter IP

## Current release — V1.11 half-rate prototype complete

The two frozen product SKUs are EF1 (DSM_ARCH=1) and Pipelined MASH11
(DSM_ARCH=3). V1.10 ASIC pre-layout release is frozen at `2c81f4b`.
V1.11 Gate 2 (`8cd311de`) has offline-qualified half-rate PS/DDR/DMA images
using Generic FIFO, AXIS 62.5 MHz and Core 109.375 MHz. Both SKUs passed
half-rate XCZU15EG board and A53 bare-metal software validation at
`0236fbf1`. Cold power-on with the repaired BIT/ELF pair for each SKU
remains NOT_RUN.

Start with the [project index](docs/PROJECT_INDEX.md),
[release matrix](docs/RELEASE_MATRIX.md),
[board validation report](fpga/zu15eg/gate3_closure/REPORT.md), and
[deployment entry](fpga/zu15eg/README.md).
The historic ASIC/DV metrics below retain their original scope.

## At a glance

A synthesizable digital RF transmitter IP (Verilog RTL, AXI-Stream data,
AXI-Lite control) with two product SKUs, EF1 and pipelined MASH11, and a
SystemVerilog/UVM verification environment run on Synopsys VCS. The
repository covers the work from MATLAB bit-true model to a gate-level ASIC
release: requirements, VPLAN, UVM, formal, coverage closure, GLS and a
software driver.

| Area | Result |
| --- | --- |
| Regression | 39 base cases per SKU, 100 Gate 3 seeds (692,715,520 checked output bits) and 24 lifecycle seeds, 0 mismatches |
| Coverage | 100% approved adjusted code and group coverage on 4 builds of the frontend (`tid32_thermo5_axi_lite_axis_frontend_tx`); raw 400/420 functional and 192/210 cross bins, with signed scoped waivers. The ASIC top boundary is checked by smoke, GLS and LEC, without code coverage |
| Formal | 66 VC Formal harnesses; 13 testpoints closed by proof |
| Traceability | 12 requirements → 36 features → 46 testpoints, each linked to a checker |
| ASIC (pre-layout) | Five-corner Post-DFT STA 30/30 positive; 780 bounded CDC crossings per SKU; RTL-to-netlist LEC (EF1 183,039 / MASH11 116,128 points); GLS 6 scenarios × 2 SKUs zero-delay and SDF Max/Min, 36/36 bit-true |
| Software | C driver in UVM via DPI-C: 160/160 VCS runs; found a latched `core_underflow` after a drained restart; example app from the guide, fault read-out and one-call recovery; bus errors absorbed with `thermo5_resync`; mid-call resets reported (`E_LOST`) |
| DV refactor | V1.9 restructure checked by an 11-gate equivalence script (same RTL, same coverage text, 108 runs equal) |

The three former open gates closed on 2026-12-11: Lint/CDC (`V18-SYS-06`,
reviewed line waivers), parent reset/RDC (`V18-SYS-07`, on a reference
parent) and timed SDF GLS (`V18-SYS-11`, Pre-layout SDF, 16/16). "0 OPEN"
counts VPLAN exit gates only. All timing and GLS results are pre-layout;
there is no Post-P&R SDF, and the SoC must implement the reset contract.
V1.10 (2026-12-12) adds five-corner STA, bounded CDC crossing STA and
24/24 timed GLS with six scenarios. Of the 15 V1.8 release register items,
7 are closed, 2 partly closed (SoC reset contract, Post-P&R SDF), 4 (DFT)
out of scope by owner decision and 2 open outside this repository (final
power, physical implementation). This is a pre-layout IP release, not an
ASIC tape-out signoff; see the
[status reconciliation](docs/verification/v110-review/STATUS_RECONCILIATION.md). 10,829 code bins are waived with a written
reason.

Start here: [VPLAN](docs/VPLAN.md) ·
[Completeness audit](docs/verification/v18-audit/COMPLETENESS_AUDIT.md) ·
[Coverage closure](docs/evidence/v18-cov100-closure/REPORT.md) ·
[V1.9 driver report](docs/verification/v19-sw/REPORT.md) ·
[Repository map](docs/ai-native/repository-map.md). The pre-2026-12
multi-SKU tree is on branch `dsm_multi_sku_main`.

## Naming

`thermo5` is the platform namespace of this repository. It comes from the
first SKU, a four-branch thermometer-coded five-level transmitter, and does
not name the modulation of every SKU.

| SKU | Datapath | Output levels | PA combining |
| --- | --- | --- | --- |
| EF1 | Four independent first-order EF1 DSM branches with offsets {+3, +1, -1, -3} × `STEP` (`tid32_thermo5_fs4_multipa_tx`) | Five: {-4, -2, 0, +2, +4} (thermometer, "Thermo5") | Equal weights [1, 1, 1, 1] |
| MASH11 | Two cascaded first-order stages with digital noise cancellation, y = q1 + q2 - q2[n-1] (`thermo5_mash_fourplane_encoder`) | Four: {-3, -1, +1, +3}, no zero level | Signed weights [-3, -1, +1, +3], one-hot code plane per level |

Both SKUs drive the same 4 × 64-bit digital/RF interface, so the PA monitor
and the DV platform are shared. The analog PA combining contract differs:
the SKUs are not interchangeable at the RF back end.

Names that read as a modulation but are platform names:

| Current name | Meaning | Name a future revision could use |
| --- | --- | --- |
| `thermo5_mash11_core` | MASH11 SKU core (four-level, weighted) | `mash11_tid_core` |
| `thermo5_mash_fourplane_encoder` | MASH11 weighted four-plane encoder | `mash11_weighted_pa_encoder` |
| `thermo5_mash_cartesian_stage` | Pipelined first-order Cartesian TIDSM stage (L = 32), used twice by MASH11 | `tid32_cartesian_stage` |
| `thermo5_source_agent`, `thermo5_axil_agent`, `thermo5_pa_sink_agent`, `thermo5_control_agent` | Shared AXI-Stream, AXI-Lite, PA sink and control agents | `tx_axis_agent`, `tx_axil_agent`, `tx_pa_sink_agent`, `tx_control_agent` |
| `thermo5_sku_env`, `thermo5_sku_config` | Shared UVM environment and its SKU configuration | `tx_env`, `tx_env_config` |
| `thermo5_pa_scoreboard`, `thermo5_unified_scoreboard` | Bit-true PA scoreboard and transaction scoreboard | `tx_bittrue_scoreboard`, `tx_transaction_scoreboard` |
| `thermo5_trace_recorder`, `thermo5_transaction_event_bus`, `thermo5_dsp_boundary_monitor` | Shared DV infrastructure | `tx_trace_recorder`, `tx_event_bus`, `tx_dsp_boundary_monitor` |

`tid32_thermo5_fs4_multipa_tx` keeps its name: it is the five-level
thermometer datapath. The names are not changed in this release. RTL module
names are bound to the frozen netlists, LEC, SDF instance paths, SpyGlass
waivers and coverage exclusions, and a DV rename would need the full
regression and coverage closure again.

## V1.9 software-driver verification (closed 2026-12-11, tag `thermo5-v1.9-final`)

A portable C reference driver runs inside the UVM environment through DPI-C
and drives the real AXI-Lite agent, so the existing scoreboards and register
predictor check its traffic. The RTL is unchanged.

- 160/160 VCS runs on EF1 and MASH11: legal lifecycle (40), constrained-random
  firmware checked by a C reference model (20), the example application (6),
  fault detection and recovery (6), bus-error and timing injection (24),
  mid-call resets (16),
  software misuse with recovery (42) and a restart-gap characterization (6).
  V1.9 covergroups 100%.
- Host quality: 100% driver line coverage (gcov), valgrind clean, strict
  warnings clean, 40/40 mutants killed; headers usable from C++ and 32-bit.
- Usability: an example application written from the programming guide runs
  on the real RTL; software now reads the fault pins
  (`thermo5_get_faults`) and recovers with one call (`thermo5_recover`).
- Bus errors: after a lost or landed access the driver resynchronizes from
  the registers (`thermo5_resync`). One fault at every access of a run, lost
  or landed, ends bit-exact (260/260 on the host; repeating the failed call
  broke 16/140). On the RTL, 220 injected faults with CPU gaps and slow
  handshakes were all absorbed bit-true.
- Mid-call resets: a reset during `wait_idle`, or between a shadow write and
  an idle `COMMIT`, used to go unreported. The driver now reports
  `THERMO5_E_LOST` (`thermo5_verify`, `RUN_ACTIVE` checks, reset-aware
  `resync`). On the host, 0 of 260 resets went unreported, versus 8 of 140
  without the readbacks.
- Findings: the RTL does not enforce the RUN/STOP contract, so the driver
  does. After a drained restart, any early source gap latches
  `core_underflow` (RF mute on the ASIC top) until reset, even with legal
  software; the programming guide states the integration rule and the
  measured timeouts.

[Report](docs/verification/v19-sw/REPORT.md) ·
[One-page notes](docs/verification/v19-sw/INTERVIEW_NOTES.md) ·
[Programming guide](docs/sw/THERMO5_PROGRAMMING_GUIDE.md) ·
`make v19-sw-quality` · `make v19-sw-regression`

## Latest status — V1.8 DV consolidation (2026-12-08)

V1.8 signoff branch: `dsm_v1.8_dv_consolidation`. It holds the complete
V1.8 history: the ASIC GLS release followed by the DV consolidation.
The product RTL is unchanged from
the frozen V1.8 baseline `c4033e0`.

- **Coverage:** 100.00% approved adjusted Line, Condition, Branch, Toggle,
  FSM and Group coverage on all four product builds (EF1 and MASH11, each
  in Parallel and AXI-Lite mode), checked with `urg -full64 -excl_strict`.
  Raw coverage is kept as well: 400/420 functional bins and 192/210 cross
  bins. Signed scoped waivers cover 10,829 code bins and 38
  functional/cross bins.
- **Traceability:** 12 requirements and 36 features trace to 46
  deduplicated testpoints (20 Block, 14 Subsystem, 12 IP/System), every
  one linked to a checker. Status: 13 PROVEN, 30 PASS and 3 APPROVED_WAIVER;
  0 OPEN. The audit reconciles all 108 historical and 41 product
  testpoints. Run `python3 tools/hw/audit_v18_vplan_traceability.py --check`.
- **Regression:** each SKU passed 39 base cases, 100 Gate 3 seeds
  (692,715,520 checked output bits) and 24 stateful lifecycle seeds, all
  with zero mismatches. The 1,000-seed consolidation campaign produced
  no unexpected errors.
- **Open:** SpyGlass Lint/CDC warning disposition, SoC parent
  common-reset and RDC, and Timed SDF GLS.

[VPLAN](docs/VPLAN.md) · [Completeness audit](docs/verification/v18-audit/COMPLETENESS_AUDIT.md) ·
[Coverage closure report](docs/evidence/v18-cov100-closure/REPORT.md) ·
[Branches and tags](asic/release/README.md#github-branches-and-release-milestones)

## V1.8 ASIC Academic/Portfolio Release

The Thermo5 digital ASIC products are EF1 and Pipelined MASH11. The V1.8
implementation pair is Round 1 EF1 Post-DFT and sized MASH11 Post-DFT.
DFT remains `DFT_QUALIFICATION_COMPLETE_OPEN`. Run `make v18-gls` with
the licensed cell model and the hash-checked candidate artifacts, as
described in the [reproducibility guide](asic/release/signoff_summary/THERMO5_V18_REPRODUCIBILITY_GUIDE.md).

- [Current product metrics and evidence](docs/evidence/PRODUCT_METRICS.md)
- [Final DV portfolio evidence](docs/evidence/V18_FINAL_DV_CLOSURE.md)
- [Release manifest](asic/release/manifest/thermo5-v18-release-manifest.json)
- [Dual-SKU GLS report](asic/release/signoff_summary/THERMO5_V18_DUAL_SKU_GLS_FINAL_REPORT.md)
- [PPA comparison](asic/release/signoff_summary/THERMO5_V18_FINAL_PPA.md)
- [Verification summary](asic/release/signoff_summary/THERMO5_V18_FINAL_VERIFICATION_SUMMARY.md)
- [ASIC implementation report](asic/release/signoff_summary/THERMO5_V18_ASIC_FLOW_SUMMARY.md)
- [Open issue register](asic/release/known_issues/THERMO5_V18_OPEN_ISSUE_REGISTER.md)

### R0 engineering follow-up

The R0 audit binds EF1 and MASH11 evidence to their exact Post-DFT
netlists. PrimeTime exported a slow- and fast-corner pre-layout SDF per
SKU. VCS SDF annotation, Min/Max timing GLS, and direct Golden RTL to
Post-DFT LEC remain open. The issue register tracks the Generic AFIFO
CDC/RDC review and FIFO electrical closure.
[R0 signoff matrix](asic/release/signoff_summary/FRONTEND_SIGNOFF_MATRIX.md)
[R0 open issues](asic/release/known_issues/OPEN_ISSUES_REGISTER.csv)
[Release and GitHub status](asic/release/README.md#github-publication-snapshot)

## V1.6.1 ASIC handoff

EF1 and MASH11 use the audited clock-gated Verilog, DDC, SDC and SVF
by default. This pre-layout release is **APPROVED_FOR_DFT_HANDOFF**.
The original V1.6 implementation remains the PPA reference under
`thermo5-v1.6-original-baseline`. See the [ASIC flow](asic/README.md)
and the [release manifest](docs/asic/data/thermo5-v16p1-release-manifest.json).

## V1.7 lightweight DFT

Both products have pre-layout scan candidates. The
[DFT Lite final report](docs/asic/THERMO5_V17_DFT_LITE_FINAL_REPORT.md) and
[Round 2 release manifest](docs/asic/data/thermo5-v17-dft-lite-release-manifest.json)
record the qualification results, open checks, and candidate hashes.
The [V1.8 GLS handoff](docs/asic/THERMO5_V18_GLS_HANDOFF.md) describes
the netlists, mode constraints and representative tester files.

## V1.5 ASIC integration

EF1 and four-plane MASH11 use a shared AXI-Lite digital core and separate
compile-time ASIC filelists. EF2 remains available for experiments.

| Location | Role |
| --- | --- |
| `rtl/core/`, `rtl/datapath/` | Shared and SKU-specific synthesizable RTL |
| `rtl/top/asic/`, `rtl/top/fpga/` | ASIC raw RF boundary and FPGA parent |
| `configs/sku/`, `filelists/` | EF1/MASH11 parameters and source sets |
| `models/`, `verification/` | MATLAB models and existing UVM, Formal and directed tests |
| `integration/rf_stub/`, `integration/tests/` | Ideal serializer and ASIC bit-true smoke |
| `asic/legacy_frozen/`, `syn/` | Historical ASIC flow and FPGA implementation |

Run from the repository root with VCS available and Python 3.12.

```sh
make v15-infrastructure
make v15-core-regression V15_OUT="$PWD/runs/v15_core"
make -j2 v15-asic-smoke V15_OUT="$PWD/runs/v15_asic"
```

The [Digital/RF contract](docs/interface/THERMO5_DIGITAL_RF_INTERFACE_SPEC.md)
defines output packing, weight profiles, word clocks, safe output, and
Round 2 timing inputs. The [Round 1 report](docs/asic/THERMO5_V15_ROUND1_REPORT.md)
lists current validation and historical evidence limits. Existing `dv`,
`matlab`, `syn/asic` and selected RTL aliases preserve POSIX entry paths.

This branch contains the thermo5 digital transmitter RTL, its verification
environment, and the scripts/evidence needed to reproduce its digital checks.
The full multi-SKU repository is preserved on the `dsm_multi_sku_main` branch; this branch intentionally
excludes unrelated transmitter architectures and board applications.

## Product RTL and verification

EF1 and Pipelined MASH11 share centered-cubic interpolation, one-tap identity
DPD at reset, and the Generic AFIFO. The product design conditions are
125 MHz AXI-Stream ingress, 100 MHz AXI-Lite control, and 218.75 MHz core/RF
parallel. EF2 and the XPM FIFO configurations are experimental or historical
verification scopes. [Product binding](docs/evidence/PRODUCT_BASELINE.json)
[Evidence audit and reproduction](docs/evidence/PRODUCT_EVIDENCE_AUDIT.md)

Run the current SKU regression with VCS and URG available.

```sh
python3 verification/regression/run_v18_product_refresh.py "$(mktemp -d "$PWD/runs/v18-refresh.XXXXXX")"
```

[Verification layout and campaign commands](verification/README.md)

## Timing evidence boundary

A historical Thermo5 AXI-Lite OOC route on ZU15EG reported
WNS/TNS/WHS/THS = `+0.198/0.000/+0.018/0.000 ns` at 218.75 MHz under the
modeled OOC constraints. This is not parent-level I/O, board, GT CDC/RDC, or
measured RF-output signoff. See `docs/exec-plans/active/execution-frontier.md`
and `docs/UPDATE_LOG.md` for the exact reports and remaining limitations.
