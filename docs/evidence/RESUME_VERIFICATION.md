# Résumé evidence — verification

- Traced 12 functional requirements to 37 checker-linked testpoints.
  EF1 and Pipelined MASH11 each passed 39 base executions, 100 Gate 3
  seeds and 24 multistage lifecycle seeds. The packet tiers of Gate 3
  checked 692,715,520 output bits per SKU with zero mismatches.
  [Regression evidence and traceability](V18_DV_PORTFOLIO_CANDIDATE.md#software-lifecycle-and-regression-populations)
- Applied 192 DPD configurations per SKU through real AXI-Lite
  traffic in the stateful campaign. Checked the RAL mirror, independent
  configuration predictor, reset recovery and 6,078,464 output bits
  per SKU with zero mismatches.
  [Stateful case records](v18-dv-candidate/STATEFUL_CASES.csv)
- Qualified six faults at the SystemVerilog event boundary. Checked an
  additional single-bit fault at the PA sample boundary and replayed
  two historical AXI-Lite COMMIT defects with VCS.
  [Checker qualification](V18_FINAL_DV.md#register-model-and-checker-qualification)
- Proved 12 scoped adapter assertions for the full-width Pipelined
  MASH11 path. Proved transaction conservation and no unaccepted
  retirement independently, then reused them for the 17-credit bound.
  [Formal evidence](V18_VERIFICATION_CLOSURE.md#mash11-adapter-proof)
- Correlated zero-delay GLS against the frozen EF1 Round 1 and sized
  MASH11 Post-DFT netlists. Four cases per SKU completed with zero
  mismatches. [Original GLS report](../../asic/release/signoff_summary/THERMO5_V18_DUAL_SKU_GLS_FINAL_REPORT.md)
  [Candidate SHA-256 and RTL source binding](PRODUCT_BASELINE.json)

Functional and cross coverage signoff remains open. The product
release remains Academic/Portfolio. [Open coverage](V18_DV_PORTFOLIO_CANDIDATE.md#coverage-dispositions)
