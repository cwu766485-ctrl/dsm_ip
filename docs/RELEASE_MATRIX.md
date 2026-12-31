# DSM release matrix

| Release / boundary | Revision or artifact | Status | Scope |
| --- | --- | --- | --- |
| ASIC V1.10 | `2c81f4b`, [evidence](verification/v110-review/STATUS_RECONCILIATION.md) | FROZEN | Pre-layout release with reviewed scope; P&R/SDF and physical signoff outside this result |
| Product RTL / DV / software | `2c81f4b`, [SKU manifests](../configs/sku), [VPLAN](VPLAN.md), [V1.9 software](verification/v19-sw/REPORT.md) | FROZEN | EF1 / pipelined MASH11, independent reference, UVM/GLS/formal and driver |
| Gate 1A | `86923d9d`, [report](verification/v111-gate1a/REPORT.md) | Historical baseline | Four original routed timing outcomes retained |
| Gate 1B | `8e53119a`, [report](verification/v111-gate1b/REPORT.md) | OFFLINE PASS (qualified profiles) | Generic FIFO half-rate; XPM restart underflow remains a known issue |
| Gate 2 EF1 | `8cd311de`, [evidence](verification/v111-gate2/evidence.json) | OFFLINE PASS | AXIS 62.5 / Core 109.375 MHz; WNS +0.341 ns, WHS +0.010 ns |
| Gate 2 MASH11 | `8cd311de`, [evidence](verification/v111-gate2/evidence.json) | OFFLINE PASS | AXIS 62.5 / Core 109.375 MHz; WNS +0.354 ns, WHS +0.010 ns |
| Gate 3 v1.0 | `ea07b489`, [pre-board audit](RELEASE_READINESS_REPORT.md) | FROZEN PRE-BOARD BASELINE | Original BIT/LTX/XSA, A53 ELFs, PS init and offline evidence |
| Gate 3 half-rate board and software | `0236fbf1`, [board report](../fpga/zu15eg/gate3_closure/REPORT.md) | COMPLETE | EF1 and Pipelined MASH11 passed JTAG deployment, DDR scratch and transfers, A53 bare-metal control, UART/ILA Golden comparison, fault recovery and 60-second stress |
| Cold power-on with repaired BIT/ELF | [power-cycle evidence](../fpga/zu15eg/gate3_closure/REPORT.md#power-cycle-scope) | NOT_RUN | Each SKU passed a separate cold power-on with its frozen Gate 2 BIT and corrected reference ELF |
| Full-rate FPGA | [Gate 1B report](verification/v111-gate1b/REPORT.md) | Deferred | AXIS125/Core218.75 MHz timing optimization; no current SoC full-rate signoff |
| Direct reference-clock measurement, GT/RF and PL DDR system | [board report](../fpga/zu15eg/gate3_closure/REPORT.md), [Gate 2 report](verification/v111-gate2/REPORT.md) | NOT_RUN | ILA clock-lock observations and separate offline MIG simulation are available |
| Linux deployment | [board entry](../fpga/zu15eg/README.md) | DEFERRED | Physical software validation covers the A53 bare-metal deployment |

The validated JTAG deployment package is local at
`runs/g4-closure/ZU15EG_Gate3_closure_20261230.zip`. See the
[board report](../fpga/zu15eg/gate3_closure/REPORT.md) for the SHA-256,
configured peak, measured burst and end-to-end rates, and evidence scope.
The archived [Gate 3 v1.0 manifest](verification/v111-gate3-ready/evidence.json)
continues to identify `runs/g3/ZU15EG_Gate3_deployment_v1.0.zip`.
