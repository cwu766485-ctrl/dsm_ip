# Thermo5 V1.5 Round 1 report

## Revision and scope

| Item | Value |
| --- | --- |
| Branch | `integration/thermo5-v1.5_asic_syn_pt_sta` |
| V1.4 integrated base | `7f6548606a7d92e40ce151be37562d0be6d8d8f5` |
| Baseline with local DV | `fc6912aabc96b3f6c314a076933d48067a61d07f` |
| Independent refactoring checkpoint | `118b4527b0ba02a285cfe4183ffeb39f56de8286` |
| Final implementation commit | `58a6fe6601bd1e797e596d9ab08688e3c965249f` |

A documentation commit adds this report and the evidence index after
the verified implementation. The Round 1 scope is repository refactoring
and the Digital/RF contract and ASIC Top.

## Changes

The [migration ledger](../exec-plans/active/physical-migration-map.json)
resolves all 1,234 tracked baseline paths and maps 429 physical file moves.
The source changes within moved files are path consumer updates, including
removal of four stale entries for already absent files from the inherited
frozen ASIC filelist. All moved production HDL is byte-identical to baseline.
No release reports, historical waiver objects, or proof evidence under
`docs/verification/data` changed. See the
[baseline and migration report](THERMO5_V15_ROUND1_BASELINE_AND_MIGRATION.md).

The [ASIC Top](../../rtl/top/asic/thermo5_asic_tx_top.sv) fixes the shared
AXI-Lite product parameters for each SKU. It exposes inherited AXI-Stream
I/Q, frame gain and TLAST, inherited AXI-Lite and DPD status, and a
core-domain 256-bit parallel RF port with payload, mute, link qualification
and sticky fault. The four RF lanes are clocked in common at 218.75 MHz and
serialize bit 0 first. The design uses the existing continuous raw-64
registered word adapter. The added boundary detects link-epoch faults,
requests mute on invalid or faulted words, and requires a common reset
after a fault. DSP, DSM, DPD, interpolation, FIFO and FPGA algorithms and
module names are preserved. No additional FIFO, CDC, generated clock
or FPGA primitive is introduced into the ASIC elaboration.

The [interface specification](../interface/THERMO5_DIGITAL_RF_INTERFACE_SPEC.md)
defines the shared code format, the MASH cancellation and weight derivation,
clock/reset ownership, and the safe output contract. The rate is 14 Gb/s
per lane and 14 GS/s for the reconstructed real stream. The nominal
Fs/4 center remains 3.5 GHz. The aggregate raw wire traffic is 56 Gb/s
across the four simultaneous lanes. This is the existing operating point.

## Newly executed evidence

| Check | EF1 | Four-plane MASH11 |
| --- | --- | --- |
| VCS, new FPGA parallel filelist, Generic FIFO | PASS | PASS |
| Existing core/AXI-Lite UVM including STOP/restart | PASS | PASS |
| ASIC-only filelist, VCS elaboration with SYNTHESIS | PASS | PASS |
| ASIC directed I/Q, registered output, serialization, COMMIT and STOP/restart | PASS, 112 words and 7,168 bits per lane | PASS, 112 words and 7,168 bits per lane |
| ASIC common reset of an accepted AW, underflow mute, sticky RF link loss and reset recovery | PASS | PASS |
| ASIC ideal 256-QAM OFDM, seed 281001, one symbol plus guard/padding | PASS, 1,232 words and 78,848 bits per lane | PASS, 1,232 words and 78,848 bits per lane |
| Generated GT or physical Vivado compile, XSim or board test | NOT_RUN | NOT_RUN |

The ASIC expected words are produced by the existing independent Python
fixed-point model. Parallel words and raw bit order are compared on all
four planes, with the appropriate ideal RF weights. The QAM smoke
establishes bit-true ideal reconstruction for that input. Physical EVM,
ACLR, BER, phase and mute timing remain outside the simulation model.

Other checks include two infrastructure tests, 47 hardware utility tests,
and the inherited scoped VC Formal `cdc_data_empty` smoke. All passed.
The SpyGlass legacy source load initially failed because four files listed
in the V1.4 frozen source list were already absent. After that list repair,
the inherited lint elaboration and goal ran. It reported 0 fatals and
one `InferLatch` error for `lp_source_frame_open_q` in the unchanged legacy
AXI-Stream wrapper. That static result is **FAIL**. The RTL is unchanged
and there is no new waiver. Historical Formal and SpyGlass collateral
retains its scope. This round did not rerun the entire formal suite,
full CDC/RDC, or apply a historical waiver to the new ASIC hierarchy.

## Evidence boundaries and remaining acceptance items

EF1 historical FPGA evidence includes the distinct optimized cubic candidate
in `299010b`. The separate MASH evidence at `964ed98` uses a two-PA 1:2
research architecture. The FPGA parallel elaborations in this round exercise
the integrated product RTL, Generic FIFO and correct SKU parameters.
They are not generated GT implementation or full FPGA timing signoff. No
matching full FPGA timing/GT run was found for both exact four-plane SKU
configurations. Vivado, XSim and Windows PowerShell are unavailable on
this host. Full FPGA regression acceptance and the inherited static finding
remain open.

Round 22 and Round 23 EF2 reports stay checkpoint-specific. No coverage
approval or historical RF result is transferred to the two ASIC SKUs.
The full ASIC physical interface timing remains provisional. Round 2
requires the selected technology and corner library identities,
parallel capture phase and uncertainty, input/output budgets, load and
slew, serializer/mute skew, reset sequencing and the parent CDC contract.
See the physical timing table in the interface specification.

V1.5 formal SDC, DC optimization, PrimeTime multicorner analysis, Formality,
power, DFT/ATPG and GLS were outside Round 1 and remain NOT_RUN.

## Reproduction

From the root with VCS on PATH, run `make v15-infrastructure`,
`make v15-core-regression V15_OUT=<fresh-run>`, and
`make -j2 v15-asic-smoke V15_OUT=<fresh-run>`. See the
[evidence manifest](data/thermo5-v15-round1-evidence.json) for the compact
revision and SHA-256 index. Native logs are in the ignored
`runs/v15_round1/` directory.
