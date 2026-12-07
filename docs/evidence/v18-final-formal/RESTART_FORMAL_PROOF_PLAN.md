# Restart Formal Proof Plan

The endpoint is the monitor's actual accepted RUN CSR write after software
has observed successful STOP and an idle STATUS response. The 12 target bins
are partial/full occupancy and its reset-image and applied-COMMIT crosses
in each AXI-Lite SKU.

1. Check binary/Gray updates, synchronized flag equations, reset state,
   global digital occupancy bounds and physical transaction guards.
2. Check software state encoding, consumption of idle STATUS, CONTROL
   write decode, request transition and pending AXI slot retirement.
3. Prove helpers before endpoint composition in the same abstraction.
4. Prove read-domain FIFO empty at the qualifying write. Full-path safety
   additionally requires real pointer equality, gearbox residual and
   outstanding traffic.
5. Replay the nonempty STOP through accepted RUN witness on both concrete SKUs.

The source can prefill before first RUN. After RUN has been seen, the
source finishes an open TLAST quantum before closing ingress. Core idle
follows drain and crosses into AXI-Lite before software reads STATUS.
The raw FIFO occupancy observer uses modulo-32 pointer distance for the
16-entry FIFO. The coverage monitor uses registered read-domain empty
and write-domain full through their respective domain views.

[Assumptions](FORMAL_ASSUMPTION_AUDIT.md) · [Results](RESTART_UNBOUNDED_PROOF_REPORT.md)
