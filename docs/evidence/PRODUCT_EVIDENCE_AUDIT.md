# Thermo5 V1.8 Product evidence audit

Audit entry `c4033e0fb4c6333058d90314283b31dbaa1d9da3`. The current
worktree was reconciled on the existing
`dsm_v1.8_asic_gls_final_release` branch. The academic publication snapshot
is `thermo5-v1.8-academic` at `618b7638f0120ca171147efbfb8d3b1057a2a797`.
RTL, filelists and SKU configuration bytes match the audit entry. The
DFT/ATPG decision remains `DFT_QUALIFICATION_COMPLETE_OPEN`.
[Product Metrics](PRODUCT_METRICS.md)
[Exact source and selected candidate identity](PRODUCT_BASELINE.json)

## Audit scope and disposition

Inventory at the audit entry covered 1,375 tracked paths, including
592 documentation paths, 368 verification paths, 66 RTL paths, seven
filelists, two SKU configuration files, and 69 ASIC paths. The evidence
review covered public summaries and specs, current filelist selection,
current and legacy testbenches and proof harnesses, ASIC stage manifests,
and the historical Update Log. The ledger classifies 38 evidence families.
Individual unreviewed historical statements and raw-bin reachability
questions remain unverified. Historical report content stays at its
original checkpoint. Scope notes identify the current reference and the
subsequent evidence where needed.
[Reconciliation ledger](METRIC_RECONCILIATION.csv)
[EF2 historical recovery and source audit](ef2-round23/README.md)
[Matched communication and initial verification snapshot](V18_SPECIAL_A_B.md)
[Latest mapped regression, proof and cross results](V18_VERIFICATION_CLOSURE.md)

| Classification | Meaning |
| --- | --- |
| CURRENT_VALID | Exact current-input evidence for the stated measurement. Result or closure may still be open. |
| HISTORICAL_VALID | Original claim supported for the archived configuration and measurement. |
| INVALIDATED | Claim's proposed applicability conflicts with the current binding or the measurement method. |
| SUPERSEDED | Later bound evidence replaces the earlier status. |
| PENDING_REFRESH | A specific current evidence task remains open. |
| UNVERIFIED | An original measurement or transferable proof has yet to be established. |
| ANALYSIS_ONLY | Calculated, design-derived or what-if evidence. |

The selected netlist hashes were recomputed from the local Round 1 EF1 and
sized MASH11 artifacts. The frozen release manifest describes files at the
tag. The branch verification summary and Digital/RF spec carry updated
scope notes. The original release report SHA-256 checks use the tagged
paths and bytes.
[Frozen release manifest](../../asic/release/manifest/thermo5-v18-release-manifest.json)
[Current evidence manifest](EVIDENCE_MANIFEST.json)

## Regression

VCS freshly compiled the current DUT through
`dsm_v13_multi_sku_uvm_tb` per SKU and configuration. MASH11 compiled
the pipelined Cartesian stages, core, credit-governed output adapter and
four-plane encoder. The same UVM platform drives and monitors both DUTs
using distinct seeds and SKU-specific vector inputs. The unified
scoreboard tracks source and CDC transactions, the intermediate
pre-DSM words and output words. Its historical `ef2_*` monitor and
counter labels also occur in current product logs for that intermediate
tap. The four final planes use the selected product's oracle.
[UVM compiled inputs and parameters](PRODUCT_BASELINE.json)
[Case manifests with simulator, scoreboard and vector identity](PRODUCT_METRICS.json)

Per SKU, the parallel mode ran nine cases covering bit-true streams,
backpressure, FIFO full/empty boundaries, reset/recovery and constrained
random traffic. The AXI-Lite mode ran 14 covering configuration,
register responses, coefficient transport, random source/PA behavior,
stop/drain/restart, starvation, reset and framing errors. The directed
plan exercises all seven existing `thermo5-vcs-regression` scenarios
and the added product matrix. Specialized historical campaigns
including pointer/counter soak, nonlinear DPD range sweeps, and the
entire V1.4/EF2 verification matrix remain outside this run.

The AXI-Lite illegal-frame test triggered the expected CDC alignment
assertion, raised the sticky protocol error and cleared it by public
reset. Parallel-config seed 4 triggers the same alignment assertion,
then raises `centered cubic frame-end vector was followed by same-frame
data` from the first interpolator in both SKUs. The test intentionally
combines a misaligned frame start with early TLAST while feeding the
rest of the stream. Both executions logged zero UVM errors/fatals and
reported sticky recovery. The additional RTL assertion fails the
regression's exact negative-event check. Keep both cases and their
coverage VDBs outside the accepted population. Split the two malformed
stimuli and review downstream data handling before deciding whether the
second assertion warrants a stimulus correction or an RTL ECO.
[Parallel case manifests](v18-refresh/ef1_parallel_config_cases.json)
[MASH11 parallel cases](v18-refresh/mash11_parallel_config_cases.json)

## Coverage and Formal

The raw matrix includes all checked VDBs, including accepted AXI-Lite
negative cases. It keeps an independent denominator per SKU and mode.
Every raw open code bin is exported by exact DUT instance, source file,
metric and bin ID. Synthetic line-bin ordinals identify unhit statements
without implying a distinct RTL line. Each gap remains `OPEN`.
[COVERAGE_FINAL_MATRIX.csv](COVERAGE_FINAL_MATRIX.csv)
[Per-mode open bin inventories](v18-refresh/)

| Gap | Finding and next check |
| --- | --- |
| DPD toggles, conditions and branches | Most unhit toggles are in shared DPD arithmetic. Single-tap and identity-reset are configuration facts. Split unused higher-tap logic, reachable one-tap register programming and arithmetic limit cases before requesting any exclusions. |
| Reset and restart crosses | Both AXI-Lite populations miss two restart/FIFO-state bins and three reset/pending-configuration bins. Both parallel populations miss two reset/FIFO-state bins. Determine which legal scenario reaches each state and add a bounded sequence or prove that the state is unreachable under the applicable interface contract. |
| MASH11 startup and FSM | The legacy `startup_plus2_code` is unhit in both modes. A separate VC Formal harness proved that all 64 valid encoder bit positions are canonical one-hot after undoing Fs/4 polarity, with a first-output cover. That encoding excludes the former dual-bit +2 startup code. Its exact coverage binding still requires SKU-specific approval. One FSM bin also remains unhit per MASH11 mode. |
| MASH11 protocol proof | 11 of 12 full-width single-clock adapter properties and all four covers completed. Credit conservation, hold, no unaccepted retirement, and reset were proven. Capacity bounded to 17 credits remains inconclusive through depth 33. |
| EF1 scoped proof | The rerun proves 33 assertions with three covers for the shared one-tap DPD's payload and metadata hold and lane-valid lockstep. Full EF1 control, CDC, numerical equivalence and complete product formal remain open. |

The old unrolled MASH model and harness, the EF2 Round 23 waivers, and
formal properties derived for the older XPM/FPGA context retain that
historical scope. Shared DPD hold properties were rerun. Shared FIFO,
CDC visibility and lifecycle proof reuse requires a per-property check
of the top, parameter tuple, named instance, reset, clocks and statement.
No current waiver is approved. Inconclusive properties remain open.
[Property reports and exact source hashes](PRODUCT_METRICS.json)

## Static and physical limits

| Block | Audit result |
| --- | --- |
| Generic AFIFO E4 and Gray pointers | Both ASIC filelists elaborate a 16-beat generic dual-clock FIFO. Each side synchronizes the opposite Gray pointer through two registers. Full compares the wrapped Gray pointer and empty compares equality. SpyGlass reports reconvergence and reset warnings. The unreset FIFO payload array is a receiver in the open `Ar_resetcross01` reports. Review pointer timing and reset-relative data validity in the parent context. |
| Reset synchronizers | Per-domain async assertion and sync release are visible in the RTL/gearbox. The structural SGDC declares the three clocks and independent active-low resets. It contains no parent equivalence or reset-epoch constraint. Both RDC goal error populations consist of `Ar_resetcross01`. Parent reset assumptions require proof or owner-backed constraints. |
| Configuration mailbox | The request and ACK use two-flop synchronizers. The multi-bit configuration bus is captured under the request protocol and checked for hold in RTL. The structure report still has grouping/reconvergence warnings. Establish exact bundle hold/reconvergence and reset recovery coverage. |
| Clock gating | Current SpyGlass runs target Golden ASIC RTL before ICG insertion. The mapped clocks, test enables and separate pre-DFT Formality evidence are bound in R0. Final gated/scan mode control and physical clock closure remain open. |
| SDC and PPA | The archived comparison uses 28 nm HPC+ RVT, matched workload SAIF for power at corresponding corners, and stage-specific PrimeTime derates. The final two functional FIFO electrical issues and final Post-DFT activity provenance remain open. |

[Structural constraints](../../asic/constraints/thermo5_asic_tx_top_struct.sgdc)
[ASIC PPA comparison](../../asic/release/signoff_summary/THERMO5_V18_FINAL_PPA.md)
[Inherited signoff and issue register](../../asic/release/signoff_summary/FRONTEND_SIGNOFF_MATRIX.md)

## Reproduction

Load the licensed VCS V-2023.12-SP1, URG V-2023.12-SP1, SpyGlass
V-2023.12-SP1 and VC Formal V-2023.12-SP2 environment. Run from the project
root. Use an empty output directory under `runs/`. Raw logs, compiled
simulators and VDBs stay in the run area.

```sh
mkdir -p runs
refresh_run=$(mktemp -d "$PWD/runs/v18-refresh.XXXXXX")
python3 verification/uvm/sim/run_v18_product_refresh.py "$refresh_run"
```

The current strict regression exits nonzero for the two parallel-config
negative failures and still writes all four case and URG reports. To
rebuild the exact raw gap inventory, repeat this command per SKU and mode.

```sh
dut=dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut
mode_run="$refresh_run/ef1/uvm/axil_1"
python3 tools/hw/thermo5_coverage_open_inventory.py "$mode_run/urg_raw" \
  "$mode_run/open_bins.csv" --dut "$dut" --summary "$mode_run/open_bins.json"
make v15-infrastructure
make -j2 v15-asic-smoke V15_OUT="$refresh_run/asic_rtl_smoke"
make v18-gls-inputs
```

Use the same tooling for each independent block-static run.

```sh
repo=$PWD
for sku in ef1 mash11; do
  run="$refresh_run/$sku/spyglass"
  mkdir -p "$run"
  (cd "$run" && THERMO5_STATIC_RTL=1 THERMO5_LINT_SKU="$sku" THERMO5_LINT_RUN="$run" \
    "$SPYGLASS_HOME/bin/sg_shell" -tcl "$repo/verification/uvm/sim/run_thermo5_spyglass.tcl")
done
```

Run Formal from separate working directories. The installation's
`VC_STATIC_HOME` and `VCS_HOME` must be exported.

```sh
for job in protocol encoder; do
  run="$refresh_run/mash11/formal_$job"
  mkdir -p "$run"
  (cd "$run" && "$VC_STATIC_HOME/bin/vc_static_shell" \
    -f "$repo/verification/uvm/formal/run_thermo5_v18_mash11_${job}_fpv.tcl")
done
run="$refresh_run/ef1/formal_dpd"
mkdir -p "$run"
(cd "$run" && THERMO5_FORMAL_REPO="$repo" THERMO5_FORMAL_OUT="$run" \
  "$VC_STATIC_HOME/bin/vc_static_shell" -f "$repo/verification/uvm/formal/run_thermo5_dpd_payload_hold_fpv.tcl")
```

## Change summary and remaining gates

- Added the product baseline, metric catalog, raw coverage and historical
  reconciliation ledgers, evidence manifest, and two résumé summaries.
- Restored the EF2 Round 23 proof report, bound manifest, all three bin
  dispositions, and normalized machine-readable evidence. Revalidated the
  22 historical RTL hashes and the approved waiver file.
- Added the current SKU runner and MASH adapter/encoder proof harnesses.
  Updated the FIFO-empty oracle and exact negative-event checker for the
  active SKU paths. Generalized the coverage inventory to the selected DUT
  hierarchy and made the three SpyGlass goals reproducible.
- Reconciled the root and ASIC documentation, Digital/RF specification,
  legacy MASH scope, VPLAN, verification summary, R0 matrix, changelog,
  frontier and update log. The Digital/RF spec gives the four proved
  Pipelined MASH11 output levels and the reset history convention.
- Open work covers the two malformed-frame results, remaining code and
  functional bins, full formal, RDC/CDC, path electrical closure, timed
  GLS, direct RTL-to-final LEC, Post-DFT power, and current DSP
  characterization beyond the measured digital smoke conditions.

No ECO was warranted by the scoped evidence review. The negative-case
cascade and digital signoff gates require further investigation. Any
future RTL ECO requires affected UVM, coverage, LEC and implementation
evidence to be rebound or rerun.
