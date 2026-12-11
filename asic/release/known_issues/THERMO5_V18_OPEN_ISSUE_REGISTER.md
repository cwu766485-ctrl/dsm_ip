# Thermo5 V1.8 open issue register

> **Frozen V1.8 snapshot (2026-12-05).** Where this page differs, the
> current status is the [status reconciliation](../../../docs/verification/v110-review/STATUS_RECONCILIATION.md).

Release disposition is **Academic/Portfolio**. The DFT status remains
`DFT_QUALIFICATION_COMPLETE_OPEN`. These items require evidence for
formal ASIC handoff and sign-off.

| ID | Scope | Remaining condition and closeout evidence |
| --- | --- | --- |
| DFT-02 | Both | 811 native Post-DFT DRC warnings per SKU. C17 (1) points to external core_aresetn in the RF mute/payload logic. C18 (1) observes both reset-as-clock and newly captured state at rf_payload. C26 (809) maps to frame-gain CP/D points reached by reset through the data cone. TestMAX reproduced 809 C26 findings per SKU and reports B7/B8/B9/B10/N20 separately. Require tester reset/capture correlation and reviewed dispositions. |
| DFT-04 | Both | Functional ingress FIFO max-transition and max-capacitance rows persist under ideal-clock/pre-layout loading. Require physical reset-net distribution and extracted electrical checks. |
| DFT-05 | Both | The 96% Lite floor is met. The 98% preference and original 99% stuck-at target remain unmet. Retain the original ATPG and sized MASH11 external fault classification scopes. |
| GLS-01 | Both | Matched final SDF and setup/hold timing simulation, annotation coverage and notifier-driven X checks remain open. Unannotated specify-path serial replay previously mismatched on the first pre-pulse comparison. |
| CDC-01 | Both | The inherited async groups exclude 121 endpoints per setup/hold check, including 99 mailbox bits. Require parent held-data constraints, reset reconciliation and parent CDC/RDC runs. The CG screen observed 13 CDC warnings each and 19,672 EF1 / 19,658 MASH11 RDC findings, including four additional mailbox bits in the block model. |
| RDC-01 | Both | Require common assertion, domain-local release and reset recovery/removal closure with the integrated parent. V1.5 EF1 fast-corner removal and pre-CTS slew/fanout are historical risks. Constant/reset untested arcs and minimum pulse widths require physical closure. |
| GLS-02 | MASH11 | Refresh pipelined implementation coverage/URG, standalone FPV, CDC/RDC, Windows XSim and FPGA OOC under the new hierarchy. Legacy combinational MASH11 coverage is historical. |
| PPA-01 | Both | Matched-window Post-DFT dynamic/leakage power, full five-corner functional timing on the selected scan netlists and measured maximum frequency remain open. |
| PHY-01 | Both | P&R, CTS, extracted parasitics, layout timing, parent I/O and RF macro interfaces, and board/physical RF validation are outside this freeze. |

[V1.7 DFT Lite disposition](../../../docs/asic/THERMO5_V17_DFT_LITE_FINAL_REPORT.md)
[V1.6.1 audit](../../../docs/asic/THERMO5_V16_1_FINAL_AUDIT.md)
[V1.5 physical handoff](../../../docs/asic/THERMO5_V15_ROUND8_1_FINAL_HANDOFF_AUDIT.md)
