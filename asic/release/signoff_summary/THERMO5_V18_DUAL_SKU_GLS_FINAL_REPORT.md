# Thermo5 V1.8 dual-SKU GLS final report

> **Frozen V1.8 snapshot (2026-12-05).** Where this page differs, the
> current status is the [status reconciliation](../../../docs/verification/v110-review/STATUS_RECONCILIATION.md).

**Academic/Portfolio Release.** The functional runs target the frozen
Round 1 EF1 Post-DFT and sized MASH11 Post-DFT netlists at
`thermo5_asic_tx_top`. The inherited DFT status is
`DFT_QUALIFICATION_COMPLETE_OPEN`.

## Baseline audit

Verified 604 path/hash reference records across the inherited manifests
with zero missing or mismatched references. V1.6 LEC/power has a separate
summary manifest. Its local proof and power files are checked through the
V1.6.1 final-audit inventory. Verified all 23 handoff payload checksums
and both netlists against the qualification records, which also bind
native and tester SPF, representative STIL, six SDCs per SKU and the
selected LEC, PrimeTime and TestMAX evidence. The licensed standard-cell
model matches both ATPG model digests. The candidate selection is
Post-DFT for each of the default GLS targets.
[V1.8 evidence manifest](../manifest/thermo5-v18-release-manifest.json)
[V1.7 qualification](../../../docs/asic/THERMO5_V17_DFT_LITE_FINAL_REPORT.md)

## Zero-delay functional regression

Synopsys VCS V-2023.12-SP1 with the original cell model and UVM 1.1d
uses `+nospecify` for the zero-delay profile. A common assert and
domain-specific release reset the ASIC. The existing UVM source and
AXI-Lite agents, PA monitor and four-plane scoreboard exercise the
mapped top. The shared integer oracle uses the existing seeded 256-QAM
OFDM waveform, one-tap unity DPD, EF1 STEP=7168 and MASH11 STEP=5120.
The run uses 100 MHz AXI-Lite, 125 MHz ingress and nominal 218.75 MHz
core clocks. The monitor checks functional control/response Xs and every
bit of each emitted 256-bit payload.

| Case per SKU | EF1 | MASH11 | Functional observations |
| --- | --- | --- | --- |
| Configuration and stream | PASS, 1,232 words | PASS, 1,232 words | Common reset, ID/readback, frame-boundary commit, one enabled AXI-Lite write-data gate pulse after idle gating, four ingress stall cycles |
| Starvation | PASS, 1,207 words | PASS, 1,203 words | Full 704-beat ingress and one TLAST. Delivered prefix matches all four planes and the fault mutes RF |
| Reset during stream | PASS, 34 prefix + 1,232 recovered words | PASS, 30 prefix + 1,232 recovered words | Common reset during active RF payload and after 48 incomplete-frame source beats |
| Scan switch | PASS, 1,232 recovered words | PASS, 1,232 recovered words | Eight shift gate edges and two capture gate edges, then functional reset and recovery |

Both SKUs pass 4/4 cases. The eight cases compare 9,866 four-plane
words, with zero oracle mismatches and zero UVM errors or fatals.
These counts include the two matched interrupted prefixes. Archived
V1.7 serial replay patterns are counted separately.

The boundary VCD for each testcase records the clocks, functional
reset, AXI-Lite activity, ingress valid/ready/TLAST/full, configuration
busy/done/error, RF payload/mute/fault/data, and the scan controls and
observed gate. The raw paths are
`runs/v18_frozen_gls/<sku>/<case>/boundary.vcd` and
`runs/v18_frozen_gls/<sku>/<case>/simulation.log`. The package carries
all eight VCDs and logs under `evidence/gls/`, with hashes in the
release manifest.

| Waveform event | EF1 (ns) | MASH11 (ns) |
| --- | ---: | ---: |
| Configuration busy / done | 325 / 625 | 325 / 625 |
| Starvation fault and RF mute asserted together | 5,917.714 | 5,917.714 |
| Midstream reset and RF mute / first new payload | 558.714 / 934.857 | 558.714 / 953.143 |
| Shift / capture / functional controls | 150 / 230 / 250 | 150 / 230 / 250 |

The scan-control exercise produces temporary internal-state-dependent
RF fault Xs during test mode and its return-to-reset transition. RF
payload stays low in that window. The post-reset functional monitor
finds no RF, AXI or configuration control Xs in any completed case.

The starvation test leaves RUN high after the 704-beat TLAST and checks
the matched prefix before the boundary mutes. The first harness instead
waited for all 1,232 RF words and timed out on both SKUs. The rerun checks
the documented mute-on-underflow behavior and checks post-TLAST ordering,
the transmitted prefix and the sticky fault. The reset testcase compares
the active prefix and the entire fresh epoch. The scan-switch testcase
checks eight shift and two capture bypass pulses on the observed ICG,
returns all three mode controls to functional and resets before comparing
normal data. Shift and capture in this case exercise mode controls and
recovery under the UVM clocks. V1.7's independent serial replay exercises
the dedicated tester pulse and strobe protocol with eight completed
patterns and zero mismatches per candidate.

## Timing GLS

**NOT_RUN_NO_MATCHED_SDF.** The frozen handoff and candidate directories
contain no SDF for either final netlist. Max/Min executions, annotation
coverage, timing notifier behavior, timed X propagation and simulated
setup/hold violations are unmeasured. The STA evidence uses pre-layout
constraints. Any SDF produced from these implementations before P&R
would support **Pre-layout Timing GLS**. The earlier unannotated
specify-path VCS discrepancies remain in the V1.7 evidence.
[Reproducibility guide](THERMO5_V18_REPRODUCIBILITY_GUIDE.md)
