# Changelog

## V1.10 close (2026-12-12)

- Review findings F6 to F10 dispositioned in the status reconciliation
  (documented scope and legacy targets; no RTL or `configs/` change).
  GLS-02 closed for the ASIC scope; FPGA refresh out of scope by owner
  decision. Release position: pre-layout digital IP.

## V1.10 review remediation, phase 2 (2026-12-12)

- Five-corner PrimeTime on both Post-DFT netlists, 3 modes: 30/30 positive
  (R2-COV-01). Worst setup stays ssg -40 °C (EF1 +0.001548 ns, MASH11
  +0.009308 ns); recovery/removal 0 violated.
- Bounded CDC crossing STA: 780 classified crossings per SKU, worst slack
  +3.870 ns (CDC-01, CDC-FIFO-01). Port-domain SGDC for SpyGlass.
- Timed GLS classifier moved into `run_gls.py` with RDC destinations from the
  accepted parent waivers; new `backpressure` and `gated_wakeup` scenarios.
  Zero-delay 12/12, timed Max/Min 24/24, `other` = 0 (GLS-01, R5-MATRIX-01).
- DFT closure (DFT-02, DFT-04, DFT-05, R1-ICG-01) out of scope by owner
  decision. Pre-layout evidence only; RTL unchanged.
- Formality LEC from the frozen RTL to the functional netlists: EF1
  183,039 and MASH11 116,128 points equivalent, chained to the V1.7
  clock-gated to scan proofs (R4-LEC-01).
- [Status reconciliation](docs/verification/v110-review/STATUS_RECONCILIATION.md)

## V1.8 open-gate closure (2026-12-11)

- `V18-SYS-06` PASS: SpyGlass lint/CDC 0 errors and 0 unwaived warnings on
  EF1 and MASH11; 117 reviewed line-level waivers
  ([ledger](docs/verification/v18-audit/SPYGLASS_DISPOSITION_LEDGER.csv)).
- `V18-SYS-07` PASS on a reference parent reset
  (`asic/integration/thermo5_soc_reset_ref.sv`): RDC 0 unwaived, 32/32
  simulations with random release phase. The SoC keeps the contract.
- `V18-SYS-11` PASS: timed GLS on the Pre-layout SDF, EF1 and MASH11
  Max/Min 16/16 bit-true, every timing violation classified. MASH11 ssg
  setup slack is +0.009308 ns (corrected on 2026-12-11; an earlier draft
  carried the pre-ECO -0.010 ns).
- [Closure report](docs/verification/v18-audit/OPEN_GATE_CLOSURE.md)

## Thermo5 V1.9 Software Driver and DV Release (2026-12-11, `thermo5-v1.9-final`)

- Portable C reference driver (`sw/thermo5_driver/`) verified in UVM through
  DPI-C on the real AXI-Lite agent: 160/160 VCS runs, five covergroups
  100%, host quality gate (39,359 checks, 100% driver lines, mutation 40/40).
- Example application, fault read-out and one-call recovery, bus-error
  resync and retry policy, and reset-during-call detection (`E_LOST`,
  `thermo5_verify`).
- DV refactor checked by an 11-gate equivalence script; formal moved to
  `verification/formal/`.
- RTL unchanged (`c4033e0`). [Report](docs/verification/v19-sw/REPORT.md) ·
  [Programming guide](docs/sw/THERMO5_PROGRAMMING_GUIDE.md)

## Thermo5 V1.8 Academic/Portfolio Release

- Select Round 1 EF1 and sized MASH11 Post-DFT from V1.7 commit `19deda4`.
- Add hash-verified dual-SKU GLS, PPA and implementation reports, and a
  local release package recipe. DFT remains `DFT_QUALIFICATION_COMPLETE_OPEN`.
- [Release manifest](asic/release/manifest/thermo5-v18-release-manifest.json)

### Product evidence refresh

- Bind EF1 and Pipelined MASH11 verification results to the current RTL and
  preserve the independent EF2 Round 23 historical record.
- Correct the pipelined MASH11 output code domain in the specification and
  link current test, coverage, proof and implementation evidence.
  [Product Metrics](docs/evidence/PRODUCT_METRICS.md)

## V1.5 Round 1

- Reorganized the Thermo5 source tree and added traceable EF1 and MASH11 SKU
  configurations and platform filelists.
- Added the Digital/RF specification, ASIC Top and ideal serializer tests.
- Preserved V1.4 product algorithms and revision-specific verification
  evidence. See `docs/UPDATE_LOG.md` for the detailed record.
