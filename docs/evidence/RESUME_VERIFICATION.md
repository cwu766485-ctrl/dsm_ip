# Résumé evidence — verification

- Closed the scoped DPD arithmetic cross to 60/60 and the COMMIT ×
  Boundary × Stall cross to 2/2 for each SKU. Added 3,425 native
  AXI-Lite Toggle hits per SKU through directed legal tests.
  [Final DV report](V18_FINAL_DV_CLOSURE.md#round-1--coverage-disposition)
- Reached a nonempty FIFO → drained STATUS → accepted RUN Formal
  witness on both product builds. Proved local Gray pointer
  stability and synchronization properties. The unbounded
  end-to-end proof remains open.
  [Formal evidence](V18_FINAL_DV_CLOSURE.md#round-2--drained-restart-formal)
- Traced 12 functional requirements to 41 checked testpoints and Formal witnesses.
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
release remains Academic/Portfolio. [Remaining open issues](v18-dv-final/REMAINING_OPEN_ISSUES.md)
