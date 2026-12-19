# DSM release matrix

| Release / boundary | Revision or artifact | Status | Scope |
| --- | --- | --- | --- |
| ASIC V1.10 | `2c81f4b`, [evidence](verification/v110-review/STATUS_RECONCILIATION.md) | FROZEN | Pre-layout release with reviewed scope; P&R/SDF and physical signoff outside this result |
| Product RTL / DV / software | `2c81f4b`, [SKU manifests](../configs/sku), [VPLAN](VPLAN.md), [V1.9 software](verification/v19-sw/REPORT.md) | FROZEN | EF1 / pipelined MASH11, independent reference, UVM/GLS/formal and driver |
| Gate 1A | `86923d9d`, [report](verification/v111-gate1a/REPORT.md) | Historical baseline | Four original routed timing outcomes retained |
| Gate 1B | `8e53119a`, [report](verification/v111-gate1b/REPORT.md) | OFFLINE PASS (qualified profiles) | Generic FIFO half-rate; XPM restart underflow remains a known issue |
| Gate 2 EF1 | `8cd311de`, [evidence](verification/v111-gate2/evidence.json) | OFFLINE PASS | AXIS 62.5 / Core 109.375 MHz; WNS +0.341 ns, WHS +0.010 ns |
| Gate 2 MASH11 | `8cd311de`, [evidence](verification/v111-gate2/evidence.json) | OFFLINE PASS | AXIS 62.5 / Core 109.375 MHz; WNS +0.354 ns, WHS +0.010 ns |
| Gate 3 v1.0 | `ea07b489`, [manifest](verification/v111-gate3-ready/evidence.json) | READY FOR BOARD BRING-UP | Matching BIT/LTX/XSA, original and diagnostic A53 ELFs, PS init and golden captures |
| Gate 3A?D board | [acceptance matrix](../fpga/zu15eg/gate3/VPLAN.md) | BLOCKED / NOT_RUN | Device identity, physical boot, AXI-Lite, DMA, exact PA, stress/recovery and performance |
| Full-rate FPGA | [Gate 1B report](verification/v111-gate1b/REPORT.md) | Deferred | AXIS125/Core218.75 MHz timing optimization; no current SoC full-rate signoff |
| Physical GT / RF and PL DDR system | [Gate 2 report](verification/v111-gate2/REPORT.md) | NOT_RUN | Separate MIG simulation evidence only; physical serial/analog metrics pending |

Local Gate 1B, Gate 2 and Gate 3 archives are excluded from Git.
The deployment ZIP is `runs/g3/ZU15EG_Gate3_deployment_v1.0.zip`,
10,460,134 bytes, SHA256
`6e223253bfed8526bb7dce14708ef659c35bf04a578aa729d308c78a817c789b`.
Use the [board manual](../fpga/zu15eg/gate3/BRINGUP.md) after the hardware
preconditions are met. All bandwidth figures in existing reports are
configured/theoretical until board evidence is captured.
