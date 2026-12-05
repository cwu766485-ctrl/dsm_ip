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
