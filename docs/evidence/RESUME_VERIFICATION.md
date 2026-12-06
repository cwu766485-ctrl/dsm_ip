# Résumé evidence — verification

- Traced 12 functional requirements to 32 testpoints and checker
  mappings per product SKU. All 37 expanded VCS/UVM executions
  passed for EF1 and Pipelined MASH11. Tracked raw functional and
  cross bins independently, including unhit bins.
  [Latest regression](V18_COVERAGE_FOLLOWUP.md)
- Qualified five checker fault classes through direct SystemVerilog
  event injection. Replayed two historical AXI-Lite Commit failure
  mechanisms and validated fixed behavior with VCS waveforms.
  [Checker and waveform evidence](V18_VERIFICATION_CLOSURE.md#checker-qualification)
- Proved 12 scoped adapter assertions for the full-width Pipelined
  MASH11 path. Proved transaction conservation and no unaccepted
  retirement independently, then reused them for the 17-credit bound.
  [Formal evidence](V18_VERIFICATION_CLOSURE.md#mash11-adapter-proof)
- Correlated zero-delay GLS against the frozen EF1 Round 1 and sized
  MASH11 Post-DFT netlists. Four cases per SKU completed with zero
  mismatches. [Original GLS report](../../asic/release/signoff_summary/THERMO5_V18_DUAL_SKU_GLS_FINAL_REPORT.md)
  [Candidate SHA-256 and RTL source binding](PRODUCT_BASELINE.json)

Functional and cross coverage signoff remains open. The product
release remains Academic/Portfolio. [Open coverage](V18_VERIFICATION_CLOSURE.md#lifecycle-coverage)
