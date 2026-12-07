# Formal Assumption Audit

| Scope | Restriction | Effect |
| --- | --- | --- |
| Wrapper safety | Driver serializes CONTROL and STATUS, polls active and then idle after STOP. AW/W follow the driver schedule. B/R are always ready. | Defines the audited software policy. Independent AW/W delay, response backpressure, COMMIT traffic and arbitrary overlapping CSR accesses are outside this harness. The applied-COMMIT cross needs an explicit independence argument or an extended proof. |
| Wrapper safety | AXIS valid and payload hold while stalled. Accepted beat phase generates TLAST and frame start. One common initial reset drives the three inputs. | Arbitrary legal source gaps and PA backpressure remain possible. Independent operational reset and its release skew require separate evidence. |
| Positive wrapper witness | Finite 32-beat source, zero data, scheduled RUN/STOP and PA stall until STOP response. | Reachability only. Safety uses arbitrary source inputs. |
| FIFO unit | Actual FIFO with real local reset synchronizers and arbitrary write valid/read ready. One-bit payload has no fan-in to pointer, flag or handshake logic. | Isolates the digital FIFO control while keeping both clock and reset domains. |
| Clock model | Fixed AXI-Lite/source/core digital timing grid 20/16/9. | Arbitrary phase, drift, metastability and physical CDC/RDC remain separate evidence obligations. |
| ASIC boundary | The three reset inputs stay independent. | Constrains only what the delivered IP implements. |
| Composition | Named helpers must be native unbounded proven and non-vacuous in the independent job before promotion. | No endpoint or bounded result becomes an assumption. |

The previous Mailbox block proof uses simultaneous assertion and separate
synchronized local releases. This is a modeled contract. The new
ASIC-boundary harness lets each reset pin change independently.
The free-feedback endpoint cover and each concrete nonempty witness
exercise the qualifying RUN antecedent. Separate check of per-domain
release skew at the actual parent remains open.
