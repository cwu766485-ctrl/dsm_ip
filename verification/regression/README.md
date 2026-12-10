# Thermo5 Product Regression

Run the licensed VCS/URG flow from the repository root. The base runner
compiles EF1 and Pipelined MASH11 separately in Parallel and AXI-Lite mode.
It saves tool logs, per-case VDBs, vector hashes, seeds and one native URG
report per build.

```bash
out=$(mktemp -d "$PWD/runs/thermo5-product.XXXXXX")
python3 verification/regression/run_v18_product_refresh.py "$out/base"
python3 verification/regression/run_product_scenarios.py "$out/campaign" \
  --build-root "$out/base" --jobs 8
python3 verification/regression/run_v18_dpd_gap_targets.py "$out/dpd" \
  --build-root "$out/base" --all-arithmetic-bins
python3 verification/regression/merge_product_scenarios.py "$out/expanded" \
  --base "$out/base" --campaign "$out/campaign" --directed-dpd "$out/dpd"
```

[Base case inventory](TEST_INVENTORY.csv) records 39 cases per SKU across
the two modes. For the full V1.8 suite inventory across Base, Gate 3, Stateful,
Directed DPD, Formal, ASIC Smoke, and GLS, see
[V1.8 Test Case Inventory](../../docs/verification/v18-audit/TEST_CASE_INVENTORY.csv)
and [VPLAN](../../docs/VPLAN.md). Each test name continues to work with the existing VCS
Make target and plusargs.

| Random family | Mode | Seeds per SKU | Stimulus |
| --- | --- | ---: | --- |
| Dataflow | AXI-Lite | 100 | Seeded IQ, 64–256 source beats, source gap and four-plane PA stall |
| Control | AXI-Lite | 100 | RUN, STOP, COMMIT, early/late frame boundary and AW/W timing |
| Reset | AXI-Lite | 100 | Clock phases, observed FIFO occupancy or a pending coefficient image |
| DSP bit-true | AXI-Lite | 100 | Signed Q2.14 coefficients, gain and input profile with a fresh Python oracle |
| Boundary | Parallel | 100 | Real FIFO full, reset from full or expected sticky underflow |

Use --seeds-per-family 5 for a short pilot. The base includes its existing
negative scenarios. The campaign results mark expected underflow separately.
Each family has an independent native report. The expanded product merge
adds positive campaign VDBs and directed arithmetic VDBs to the matching
base elaboration. Historical VDBs remain bound to their source revision.

For path equivalence, run the base regression on the published tag and
this branch in separate Git worktrees. Then run the comparison from this
branch.

```bash
python3 verification/regression/compare_product_runs.py \
  /path/to/tag-base /path/to/refactor-base "$out/comparison.json"
```

The comparison checks per-case options, vector hashes, expected diagnostics
and native RTL code, assertion, functional and cross-bin report text. It
normalizes mapped source paths and checkout roots. Waveforms, VDBs and
simulator logs are kept under the ignored run directory.

[Consolidation audit](../../docs/verification/THERMO5_V18_DV_CONSOLIDATION.md)

[Final product functional-bin review](../../docs/evidence/V18_FUNCTIONAL_COVERAGE_CLOSURE.md)
reproduces the merged raw report, exact bin inventory and zero-error audit.

[Targeted product coverage closure](../../docs/evidence/v18-targeted-closure/REPORT.md)
records the rail-biased DPD, interpolator and MASH11 FIFO-reset cases.
The code ledger retains native raw results and instance-scoped waiver
recommendations.

[Signed-gain and final proof attempt](../../docs/evidence/v18-last-mile/REPORT.md)
records the additional Toggle hits and scoped Formal evidence.

## Shared helpers

`thermo5_regression_lib.py` holds the paths, the two SKU configurations,
the coverage metrics, the logged subprocess call, the frontend vector
generator, the product VCS build and the file digest. Every runner imports
them from there.

## Supplementary product cases

`run_supplementary_cases.py` runs four product tests that are outside the
78-case base on both SKUs. Pass `--build-root <base output>` to reuse the
base builds. Coverage is merged into a separate native report per build and
never into the signed base report.

| Test | Mode | Expectation |
| --- | --- | --- |
| `thermo5_sku_axil_cdc_end_remaining_test` | AXI-Lite | STOP during an open packet drains the CDC residual; bit-true PASS |
| `thermo5_sku_axil_product_identity_interframe_gap_test` | AXI-Lite | Two packets with an inter-frame gap; bit-true PASS |
| `thermo5_sku_cdc_end_remaining_generic_test` | Parallel | Generic-FIFO end-of-packet residual; bit-true PASS |
| `thermo5_sku_axil_early_restart_reproducer_test` | AXI-Lite | Raw RUN while DRAINING, partial FIFO: exactly one PA scoreboard `[BITTRUE]` fatal |

## V1.9 software-driver suite

`run_v19_sw_driver.py` builds both product SKUs with `THERMO5_SW_DRIVER=1`
and runs these families on each SKU:

| Family | Seeds per SKU | Purpose |
| --- | --- | --- |
| `legal` | 20 | C-driver lifecycle; also the performance samples |
| `random_fw` | 10 | constrained-random driver calls checked by a C reference model |
| `example` | 3 | the example application (`examples/tx_basic.c`) drives both epochs |
| `recover` | 3 | real `core_underflow`, fault read through the HAL, `thermo5_recover`, clean epoch |
| `bus_fault` | 12 | the example application with lost/landed bus errors, CPU gaps and slow handshakes injected in the DPI HAL |
| `reset_midcall` | 8 | one common reset between two driver accesses; reported or harmless, then recovery and a strict epoch |
| `restart_gap` | 3 | characterization: source gaps right after a drained restart |
| `hw_rejects`, `driver_guards` | 3 each | A and C misuse classes |
| `raw_run_toggle`, `raw_run_toggle_noreset` | 3 each | STOP before RUN_ACTIVE, with and without reset |
| `raw_restart_empty`, `raw_restart_partial`, `raw_restart_full` | 3 each | RUN during DRAINING at three ingress FIFO levels |

```bash
make v19-sw-quality                                   # host: unit, example, portability, gcov, valgrind, warnings, mutation
make v19-sw-regression V19_SW_OUT=runs/v19_sw_reset_final
python3 tools/hw/check_v19_testpoints.py              # testpoints vs evidence
```

The base inventory above is unchanged. V1.9 testpoints and results are in
[docs/verification/v19-sw/](../../docs/verification/v19-sw/REPORT.md).
