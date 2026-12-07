# V1.8 final 100% closure attempt

The target remains 100% for applicable code, functional and cross bins.
The engineering status is **OPEN**. The original four product
denominators remain in the native URG union. No waiver has been approved
or activated in URG.

## Raw hit additions

All 48 signed-gain scenarios passed. Each configuration ran 12 seeds
with alternating positive and negative signed Q2.14 gain, oracle
comparison, aligned frame boundaries, source gaps and PA backpressure.
The four existing product coverage builds used the frozen design
sources. Native URG added **36 Toggle hits per configuration**, with
unchanged denominators and no new gaps. All instrumented FSM states
and transitions remain covered.

| Scope | Raw Toggle | Remaining code items requiring evidence |
| --- | ---: | ---: |
| EF1 Parallel | 85,780/90,334 | 131 |
| EF1 AXI-Lite | 96,376/96,554 | 65 |
| MASH11 Parallel | 86,084/90,932 | 186 |
| MASH11 AXI-Lite | 96,682/97,152 | 118 |

## Newly qualified code candidates

| Scope | Open raw bins mapped to evidence | Basis |
| --- | ---: | --- |
| MASH11 Stage 1 companion path | 512 | The actual core ties the input to zero. VC Formal proves the registered output remains zero and covers real payload acceptance. |
| AXI-Lite one-tap selector and committed images | 288 | VC Formal proves the admitted Mailbox, pending, active and selected tap image remain at one with arbitrary register requests in the shared configuration block at `MAX_TAPS=1`. Runtime apply is covered. The writable shadow tap register is outside the exclusion. |
| Parallel DPD saturation flags | 192 | Reuse the proved identity clamp equations at all mapped lanes. The aggregate flag ORs the two corresponding clamp flags. |
| Centered-Cubic tail profiles | 140 | The two exact stage parameterizations prove Stage 1 cannot receive an incoming tail and Stage 2 cannot generate an appended tail. Both transfer covers are reachable. The mapped expressions and polarities remain in the ledger. |

There are now **10,840 raw code gaps**, including 10,340 scoped technical
recommendations and **500** requiring a witness or a matching proof.
The 1,132 new recommendations are separate from the 144 measured hits.
The preceding review's executable formal flow is preserved at
`55637b7`. This increment adds the bridge job to the current runner.

## Functional and Cross

Functional coverage remains **400/420 (95.24%)** and Cross remains
**192/210 (91.43%)**. Twenty-four of the 38 unhit bins still have scoped
technical recommendations. Twelve require the live Restart proof.
Two require the upstream common-reset implementation and verification.
The delivered ASIC top exposes independent reset pins. The existing
independent-reset counterexample remains relevant to that boundary.

Both Restart configurations proved four non-vacuous helpers before using
them in the conservative feedback model. Ingress closure prevents a FIFO
write, the STATUS read captures the actual mux value, a stable source
Gray pointer propagates through the two read-domain synchronizer stages,
and a no-pop edge preserves the read pointer. Both covered idle STATUS
followed by accepted RUN with FIFO empty at depth 40.

The remaining properties are actual pointer convergence at Drain,
FIFO empty at the qualifying STATUS response and FIFO empty at accepted
RUN. All three stayed inconclusive at depth 145 for EF1 and 143 for
MASH11 in this decomposition. The previous focused endpoint checks
reached depths 164 and 156 under their respective proof decomposition.
No run in this increment provides an unbounded exclusion for the 12
Restart bins. A cross-domain freshness proof must connect the source's
last permitted write, the core Drain observation and the particular
STATUS response consumed by software. The current harness covers the
serialized CONTROL/STATUS flow on its fixed digital clock grid, with
COMMIT traffic and operational parent reset outside the composition.

## Evidence

Run `run_product_scenarios.py --signed-gain-seeds 12` with clean
coverage-enabled product builds. Merge its accepted scenarios with the
preceding verified population and regenerate the native reports. The
standalone Formal entry points for the one-tap, MASH11 Companion and
Interpolator proofs are in `verification/uvm/formal`. Run the Restart
entry point in a separate directory for each SKU with
`THERMO5_FINAL_FORMAL_MODE=restart_bridge` and
`THERMO5_RESTART_DSM_ARCH=1` or `3`.

[Exact code ledger](CODE_BIN_CLOSURE.csv.gz) ·
[Raw metrics](CODE_COVERAGE.json) · [Native reports and SHA-256](EVIDENCE.json) ·
[Functional/Cross ledger](../v18-final-formal/COVERAGE_BIN_CLOSURE_LEDGER.csv)
