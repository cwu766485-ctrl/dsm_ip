# Thermo5 Test Families

| Directory | Tests |
| --- | --- |
| thermo5/base | Shared setup and public AXI-Lite tasks |
| thermo5/smoke | Virtual-sequence integration smoke |
| thermo5/protocol | AXI-Lite access, coefficient transport, timing and outstanding limits |
| thermo5/datapath | Four-plane bit-true verification, DPD profiles and experimental SKU cases |
| thermo5/flow_control | FIFO full/empty, legal PA backpressure and quiet empty startup |
| thermo5/lifecycle | RUN/STOP/drain, repeated restart and stateful control |
| thermo5/reset | Residual, full-FIFO, pending-COMMIT and reset phase scenarios |
| thermo5/negative | Malformed frame, early TLAST, mailbox fault, early restart and starvation |
| thermo5/random | Parallel and AXI-Lite random packet scenarios |
| checker_unit | Checker mutation cases |

UVM class names remain stable for replay with +UVM_TESTNAME. Legal FIFO
backpressure and intentional underflow have independent acceptance checks.

[Product case inventory](../../regression/TEST_INVENTORY.csv) ·
[Verification plan](../../../docs/VPLAN.md)
