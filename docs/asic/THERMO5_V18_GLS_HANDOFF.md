# Thermo5 V1.8 GLS handoff from V1.7 DFT Lite

The dual-SKU handoff is `DFT_QUALIFICATION_COMPLETE_OPEN`. Use it for
pre-layout functional and scan GLS investigation. The
[DFT Lite final report](THERMO5_V17_DFT_LITE_FINAL_REPORT.md) and
[release manifest](data/thermo5-v17-dft-lite-release-manifest.json)
carry the remaining DRC, timing and verification findings.

The local package is `runs/v17_round2/v18_gls_handoff_final/`. From that
directory, run `sha256sum -c SHA256SUMS` before use.

The normal ASIC entry is `make v18-gls-inputs GLS_SKU=ef1` or
`make v18-gls-inputs GLS_SKU=mash11`. An open handoff requires the
explicit investigation command below. It selects the post-DFT fields
from the V1.7 manifest and checks their file hashes.

```bash
python3 asic/release_inputs.py --stage gls --sku ef1 --allow-candidate
python3 asic/release_inputs.py --stage gls --sku mash11 --allow-candidate
```

| Per-SKU file | Purpose |
| --- | --- |
| `scan.v` | Gate-level scan candidate, top `thermo5_asic_tx_top` |
| `functional_*.sdc` | Released functional analysis constraints |
| `shift_*.sdc` | Round 2 shift analysis with nominal load on all outputs |
| `capture_*.sdc` | Released pre-pulse capture analysis constraints |
| `scan_native.spf` | Native Design Compiler protocol |
| `scan_tester.spf` | Exact TestMAX tester protocol for both pattern sets |
| `round1_serial_validation.stil` | The eight frozen independent replay patterns |
| `round2_serial_validation.stil` | The eight patterns selected from the single abort-limit optimization |

The release manifest separately indexes the DDC, SVF, complete ATPG
pattern sets, cell-model hash and run evidence. Use the matching
licensed standard-cell simulation model locally. The package contains
no cell-library model, license configuration or SDF.

| Mode | `test_se` | `test_reset_disable` | `scan_enable` |
| --- | ---: | ---: | ---: |
| Functional | 0 | 0 | 0 |
| Shift | 1 | 1 | 1 |
| Capture | 1 | 1 | 0 |

The inherited `test_mode` input is unused. Functional GLS should apply
the parent reset sequence and compare the 307 functional outputs.
Scan replay uses a 100 ns tester cycle, a 45–55 ns clock pulse,
a 90 ns shift strobe, and a 40 ns capture strobe. Start with the
[documented replay commands](../../asic/dft/README.md) and preserve
both shift-only results and the first full-pattern comparison.
For timing-aware GLS, annotate SDF only from the corresponding
implementation and library corner.
