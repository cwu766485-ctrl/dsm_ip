# Thermo5 V1.8 reproducibility guide

Use Linux, Python 3.12, VCS V-2023.12-SP1 and its UVM library, and a licensed
local standard-cell Verilog model that matches the release manifest. The
regression uses the frozen V1.7 handoff, optionally at a portable path.
The baseline audit also needs the inherited raw artifact directories to
check the archived reports and input hashes.

## Regression

```bash
# Set GLS_CELL_MODEL to the licensed RVT Verilog model.
# Optionally set GLS_HANDOFF to the extracted package directory containing
# ef1/, mash11/, and SHA256SUMS.
make v18-gls-inputs
make v18-baseline-audit GLS_CELL_MODEL="$GLS_CELL_MODEL" \
  GLS_OUT="$PWD/runs/v18_baseline_audit"

make v18-gls GLS_CELL_MODEL="$GLS_CELL_MODEL" \
  GLS_OUT="$PWD/runs/v18_gls_fresh"
# Portable input layout
make v18-gls GLS_CELL_MODEL="$GLS_CELL_MODEL" GLS_HANDOFF="$GLS_HANDOFF" \
  GLS_OUT="$PWD/runs/v18_gls_portable"
make v15-infrastructure
```

The default GLS target runs EF1 and MASH11. Set `GLS_SKU=ef1` or
`GLS_SKU=mash11` to run one. Use a fresh output root. The compiler requires
the declared Post-DFT artifact, six candidate-specific mode SDCs, tester SPF,
representative STIL and cell-model hash to resolve. The SDCs and tester
patterns are provenance checks for this zero-delay UVM run. Inspect each
SKU's `summary.json`, `commands.json`, compile log, testcase log and boundary
VCD. The runner requires a successful compile, one explicit test completion
marker, zero UVM errors/fatals, and a populated VCD.

## Timing evidence

A timing run requires final-netlist and corner-matched SDF and a corresponding
timing-capable standard-cell model. Validate design, hierarchy, cell types,
corner, SDF timescale, and write/extraction provenance first. For representative
Max and Min, annotate the DUT instance with the appropriate SDF selection,
retain specify paths, timing checks and notifiers, and audit annotated vs.
eligible cell/interconnect delays and checks, failed and missing annotations,
setup/hold/recovery/removal violations, and resulting X events. Preserve
annotation logs and waveforms. An SDF derived before physical implementation
supports **Pre-layout Timing GLS**. The V1.8 timing result is currently
`NOT_RUN_NO_MATCHED_SDF`.

## Evidence and package

The [manifest](../manifest/thermo5-v18-release-manifest.json) identifies the frozen
baseline and checked results. Historical tool evidence is indexed by stage
in the [archive](../../../docs/asic/archive/README.md). The implementation archive includes
two selected netlists, mode SDCs, native and tester protocols and sample
STIL files. Its SHA-256 is in both the V1.7 and V1.8 manifests. Retain the
library locally under the applicable license.

The local release bundle contains the tagged source, implementation
handoff and release evidence. Extract the bundle, verify its top-level
`SHA256SUMS`, then extract the handoff archive for the portable regression.
The current package command is:

```bash
python3.12 asic/gls/scripts/build_release.py --tag thermo5-v1.8-academic \
  --output release/thermo5-v1.8-academic.tar.gz
```
