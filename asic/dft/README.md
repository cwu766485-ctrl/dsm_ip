# Thermo5 V1.7 lightweight scan

The flow consumes the hash-verified V1.6.1 release inputs. It uses Design
Compiler for scan insertion and emits Verilog, DDC, SDC, SVF, and STIL
protocol files for each implementation. Other stages use the scan run
manifest to bind their results to that export.

| Mode | `test_se` (ICG bypass) | `test_reset_disable` (derived reset/set override) | `scan_enable` |
| --- | ---: | ---: | ---: |
| Functional | 0 | 0 | 0 |
| Shift | 1 | 1 | 1 |
| Capture | 1 | 1 | 0 |

The three existing clocks receive tester pulses. Chains use dedicated
scan-out ports, remain in a single clock domain and edge, and request
lockup latches where required. The test period is 100 ns, with a 45–55 ns
clock pulse, a 90 ns shift output strobe, and a 40 ns capture output
strobe. The stage runner derives this tester protocol from the bound DC
protocol.
It forces the independent ICG bypass high through capture and holds
`scan_enable` low during capture.
The shift STA only assigns tester I/O timing to scan ports. Capture STA
assigns tester timing to functional ports. The three clock domains retain
their asynchronous relationship in these analyses.

## Run a product SKU

Configure the licensed Synopsys tool environment and the standard-cell
NLDM and simulation model paths. Set `DC_SHELL`, `FM_SHELL`, `PT_SHELL`,
`TMAX`, `STIL2VERILOG` and `VCS` when the tools are outside `PATH`.
The TestMAX wrapper also needs access to its installed `snps_platform`.
Set `SYNOPSYS_TMAX` to the TestMAX installation when calling the
standalone `stil2verilog` binary directly.
Use Python 3.9 or later.

```bash
sku=ef1
out=$(mktemp -d "$PWD/runs/v17_dft.XXXXXX")
python3 asic/dft/run_scan.py --sku "$sku" --out-dir "$out/scan"
for stage in audit lec sta atpg; do
  python3 asic/dft/verify_scan.py --sku "$sku" --stage "$stage" \
    --scan-dir "$out/scan" --out-dir "$out/$stage"
done
python3 asic/dft/verify_scan.py --sku "$sku" --stage sim \
  --scan-dir "$out/scan" --out-dir "$out/sim" \
  --patterns "$out/atpg/atpg/serial_validation.stil"
```

Use `sku=mash11` for the second product. Review pre/post DRC, the ICG
test-enable audit, the chain inventory, the functional LEC compare-point
reports, STA violations, TestMAX rule and coverage reports, and serial
VCS mismatches. A completed tool invocation only establishes that a tool
produced its results. The release report records the disposition of
violations and remaining checks.

## Round 2 replay and targeted refresh

Use each SKU's hash-bound Round 1 scan export and original serial STIL
from the [Round 1 manifest](../../docs/asic/data/thermo5-v17-dft-release-manifest.json).
Resolve the absolute paths to those inputs, then start with a shift-only
probe in a new local run directory.

```bash
repo=$PWD
probe=$(mktemp -d "$repo/runs/v17_shift_probe.XXXXXX")
out=$(mktemp -d "$repo/runs/v17_replay.XXXXXX")
python3 asic/dft/shift_probe.py --scan-dir "$scan_dir" > "$probe/shift_tb.sv"
(
  cd "$probe" || exit
  vcs -full64 -sverilog +delay_mode_zero -debug_access+pp shift_tb.sv \
    "$scan_dir/scan.v" -v "$TSMC28_STD_CELL_VERILOG" -top shift_tb &&
  ./simv > simulation.log
)
python3 asic/dft/verify_scan.py --sku "$sku" --stage sim \
  --scan-dir "$scan_dir" --patterns "$serial_stil" \
  --sim-waveform --out-dir "$out/replay"
```

The shift-only scoreboard accounts for the SPF's `ScanInversion` and
compares each filled chain against its independently driven serial data.
The replay uses the original cell model with VCS `+nospecify` for
zero-delay logic. Use `--sim-specify` to reproduce the Round 1
timing-enabled profile. The full replay requires an eight-pattern
summary with zero mismatches and no early stop. V1.8 runs timing-aware
GLS with the matching implementation SDF.

Round 2 used `--stage atpg --atpg-abort-limit 50` for its single
optimization and `--stage sta --sta-mode shift` for the shift refresh.
The [DFT Lite final report](../../docs/asic/THERMO5_V17_DFT_LITE_FINAL_REPORT.md)
records these results and the candidate release criteria.

For the targeted MASH11 ECO, `size_mash11_scan.tcl` reads the bound
scan DDC with `DSM_DFT_SCAN_DDC`, `DSM_DFT_DB` and `DSM_DFT_MIN_DB`.
It changes the single DPD lane 11 inverter and exports the candidate
with fresh DRC, scan inventory and area reports. Run it in an isolated
run folder. The functional LEC and all six mode/corner STA checks
then use the ECO Verilog.

`replay_frozen_faults.tcl` reads the bound tester protocol and reuses
the already exported full stuck-at STIL and eight-pattern serial STIL
through `DSM_DFT_STUCK_AT` and `DSM_DFT_SERIAL`. It runs fault simulation
with the existing fault universe. Execute it on both implementations
with the same cell model and protocol before comparing detection counts.

The V1.8 entry is `make v18-gls-inputs GLS_SKU=mash11` or
`GLS_SKU=ef1`. The resolver verifies the post-DFT netlist, tester
protocol, serial STIL and mode SDC hashes from the Round 2 manifest.
For an open handoff, explicitly request the investigation inputs
with `python3 asic/release_inputs.py --stage gls --sku mash11 --allow-candidate`.
