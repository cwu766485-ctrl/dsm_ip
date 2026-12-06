# Changelog

## Thermo5 V1.8 Academic/Portfolio Release

- Select Round 1 EF1 and sized MASH11 Post-DFT from V1.7 commit `19deda4`.
- Add hash-verified dual-SKU GLS, PPA and implementation reports, and a
  local release package recipe. DFT remains `DFT_QUALIFICATION_COMPLETE_OPEN`.
- [Release manifest](asic/release/manifest/thermo5-v18-release-manifest.json)

### Product evidence refresh

- Bind EF1 and Pipelined MASH11 verification results to the current RTL and
  preserve the independent EF2 Round 23 historical record.
- Correct the pipelined MASH11 output code domain in the specification and
  link current test, coverage, proof and implementation evidence.
  [Product Metrics](docs/evidence/PRODUCT_METRICS.md)

## V1.5 Round 1

- Reorganized the Thermo5 source tree and added traceable EF1 and MASH11 SKU
  configurations and platform filelists.
- Added the Digital/RF specification, ASIC Top and ideal serializer tests.
- Preserved V1.4 product algorithms and revision-specific verification
  evidence. See `docs/UPDATE_LOG.md` for the detailed record.
