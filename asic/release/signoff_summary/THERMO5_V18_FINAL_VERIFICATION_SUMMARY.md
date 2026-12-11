# Thermo5 V1.8 final verification summary

> **Frozen V1.8 snapshot (2026-12-05).** Where this page differs, the
> current status is the [status reconciliation](../../../docs/verification/v110-review/STATUS_RECONCILIATION.md).

The table records verification at the original academic freeze. The current
RTL refresh is summarized in [Product Metrics](../../../docs/evidence/PRODUCT_METRICS.md).
The subsequent R0 audit exported four matched pre-layout SDF candidates.
Annotation and timed GLS remain open. [R0 audit](FRONTEND_SIGNOFF_MATRIX.md)

The release covers EF1 Round 1 Post-DFT and sized MASH11 Post-DFT at
the parallel Digital/RF ASIC boundary. V1.8 is an Academic/Portfolio
freeze. The DFT decision remains `DFT_QUALIFICATION_COMPLETE_OPEN`.

| Verification | EF1 | MASH11 | Evidence |
| --- | --- | --- | --- |
| Functional Formality | 188,635 passing points | 119,763 passing points | Inherited selected candidates, 307 functional outputs each |
| Stuck-at ATPG | 96.48% | 97.26% original ATPG, 97.21% sized external-pattern replay | V1.7 TestMAX; metrics use different undetectable classifications |
| Independent zero-delay serial replay | 8 patterns, 0 mismatches | 8 patterns, 0 mismatches | V1.7 VCS. Exact selected netlists and original Verilog cell model |
| Shift-only scan known-tail checks | 189,940, 0 mismatches | 123,987, 0 mismatches | V1.7 VCS. SPF scan polarity included |
| V1.8 functional GLS | 4/4 cases, 0 mismatches | 4/4 cases, 0 mismatches | VCS UVM, fixed-point vector oracle and ASIC boundary VCD |
| Timing GLS | No matched SDF | No matched SDF | Min/Max, annotation, notifiers and simulation timing violations remain open |

[Final GLS report](THERMO5_V18_DUAL_SKU_GLS_FINAL_REPORT.md)
[V1.7 DFT Lite report](../../../docs/asic/THERMO5_V17_DFT_LITE_FINAL_REPORT.md)

The functional regression pairs existing UVM AXI-Stream and AXI-Lite
agents and the existing four-plane scoreboard with a GLS-specific
pin adapter. It exercises reset and init, configuration with
frame-boundary commit, AXI-Stream payload, numerical and plane
consistency, ingress backpressure, underflow, ICG activity, reset amid a
transaction, and shift/capture/functional control switching. It uses the
ASIC's continuous RF sink contract. Ingress AXI-Stream READY supplies the
measured backpressure. The V1.7 full-pattern replay separately tests scan
chain data and capture responses.

The V1.5 ASIC smoke and core regression remain the inherited RTL context.
The older combinational MASH11 URG and FPV cover a different implementation.
For the pipelined version, updated coverage, dedicated FPV, integrated
CDC/RDC, XSim and FPGA OOC remain open. See the
[open issue register](../known_issues/THERMO5_V18_OPEN_ISSUE_REGISTER.md).
