# Thermo5 ASIC release

The current engineering release is **V1.8 Academic/Portfolio** for
EF1 and MASH11. The DFT status is `DFT_QUALIFICATION_COMPLETE_OPEN`.

The files in `manifest/`, `known_issues/` and `signoff_summary/` are the
frozen V1.8 snapshot of 2026-12-05. For the current status of every
gate and issue, read the
[status reconciliation](../../docs/verification/v110-review/STATUS_RECONCILIATION.md);
the [V1.10 evidence manifest](../../docs/evidence/V110_EVIDENCE_MANIFEST.json)
binds it to exact bytes.

- [Final DV portfolio evidence and remaining gates](../../docs/evidence/V18_FINAL_DV_CLOSURE.md)
- [Current RTL Product Metrics](../../docs/evidence/PRODUCT_METRICS.md)
- [Release manifest](manifest/thermo5-v18-release-manifest.json)
- [Signoff summaries and reproducibility guide](signoff_summary/)
- [Open issue register](known_issues/THERMO5_V18_OPEN_ISSUE_REGISTER.md)
- [Historical ASIC evidence](../../docs/asic/archive/README.md)

The R0 engineering audit records stage-specific evidence, regenerated
Pre-layout SDF candidates and remaining engineering gates.

- [Frontend signoff matrix](signoff_summary/FRONTEND_SIGNOFF_MATRIX.md)
- [Baseline artifact manifest](manifest/BASELINE_ARTIFACT_MANIFEST.json)
- [R0 issue register](known_issues/OPEN_ISSUES_REGISTER.csv)

The manifest holds the evidence paths and hashes for the frozen
`thermo5-v1.8-academic` Git tag. Its paths and hashes describe the
files as released at that revision. The V1.8 branch carries the ASIC
layout and R0 audit. Generated release archives live in the repository-root
`release/` directory.

## GitHub branches and release milestones

The version rows below identify engineering milestones. Refer to Git
ancestry for dependencies. V1.8 has a single signoff branch,
`dsm_v1.8_dv_consolidation`. `main` is not fast-forwarded because it keeps
the original multi-SKU tree. `dsm_v1.9_sw_driver_dv` carries the
V1.9 software-driver verification.

| Branch | Scope | Frozen reference |
| --- | --- | --- |
| [main](https://github.com/cwu766485-ctrl/dsm_ip/tree/main) | Original multi-SKU source tree and default repository entry | — |
| [dsm_v1.2_cdc_rdc](https://github.com/cwu766485-ctrl/dsm_ip/tree/dsm_v1.2_cdc_rdc) | V1.2 CDC/RDC | [thermo5-v1.2-cdc-rdc](https://github.com/cwu766485-ctrl/dsm_ip/tree/thermo5-v1.2-cdc-rdc) at e6c3222 |
| [dsm_v1.3_uvm_platform](https://github.com/cwu766485-ctrl/dsm_ip/tree/dsm_v1.3_uvm_platform) | V1.3 UVM platform | [thermo5-v1.3-uvm-platform](https://github.com/cwu766485-ctrl/dsm_ip/tree/thermo5-v1.3-uvm-platform) at 2d2364f |
| [dsm_v1.4_coverage_closure](https://github.com/cwu766485-ctrl/dsm_ip/tree/dsm_v1.4_coverage_closure) | V1.4 coverage closure | [thermo5-v1.4-coverage-closure](https://github.com/cwu766485-ctrl/dsm_ip/tree/thermo5-v1.4-coverage-closure) at 7f65486 |
| [dsm_v1.5_asic_syn_pt_sta](https://github.com/cwu766485-ctrl/dsm_ip/tree/dsm_v1.5_asic_syn_pt_sta) | V1.5 ASIC synthesis and STA | [thermo5-v1.5-asic-syn-pt-sta](https://github.com/cwu766485-ctrl/dsm_ip/tree/thermo5-v1.5-asic-syn-pt-sta) at a457be1 |
| [dsm_v1.6_asic_lec_power](https://github.com/cwu766485-ctrl/dsm_ip/tree/dsm_v1.6_asic_lec_power) | V1.6 LEC and power, promoted V1.6.1 inputs | [thermo5-v1.6-original-baseline](https://github.com/cwu766485-ctrl/dsm_ip/tree/thermo5-v1.6-original-baseline) at be56b5a |
| [dsm_v1.6.1_asic_clock_gating](https://github.com/cwu766485-ctrl/dsm_ip/tree/dsm_v1.6.1_asic_clock_gating) | V1.6.1 clock gating audit | [thermo5-v1.6.1-cg-audit](https://github.com/cwu766485-ctrl/dsm_ip/tree/thermo5-v1.6.1-cg-audit) at eaaf129 |
| [dsm_v1.7_asic_dft_atpg](https://github.com/cwu766485-ctrl/dsm_ip/tree/dsm_v1.7_asic_dft_atpg) | V1.7 DFT Lite and ATPG | [thermo5-v1.7-dft-atpg](https://github.com/cwu766485-ctrl/dsm_ip/tree/thermo5-v1.7-dft-atpg) at 19deda4 |
| [dsm_v1.8_dv_consolidation](https://github.com/cwu766485-ctrl/dsm_ip/tree/dsm_v1.8_dv_consolidation) | **V1.8 signoff.** ASIC GLS, R0 follow-up, frozen DV portfolio, DV consolidation, 100% approved adjusted coverage and VPLAN traceability audit | [thermo5-v1.8-dv-final](https://github.com/cwu766485-ctrl/dsm_ip/tree/thermo5-v1.8-dv-final) at 7e8f538; [thermo5-v1.8-dv-consolidation](https://github.com/cwu766485-ctrl/dsm_ip/tree/thermo5-v1.8-dv-consolidation) at fe691f3 |
| [dsm_v1.9_sw_driver_dv](https://github.com/cwu766485-ctrl/dsm_ip/tree/dsm_v1.9_sw_driver_dv) | V1.9 C reference driver over DPI-C: software misuse, constrained-random firmware, software quality and timing ([report](../../docs/verification/v19-sw/REPORT.md)) | tag `thermo5-v1.9-sw-driver` |

The `thermo5-v1.8-academic` tag (618b763) freezes the ASIC release
manifest, and `thermo5-v1.8-dv-portfolio-candidate` (14114ba) freezes the DV
candidate. On 2026-12-09 the two V1.8 branches were consolidated into
`dsm_v1.8_dv_consolidation`. `dsm_v1.8_asic_gls_final_release` (tip 7e8f538,
tag `thermo5-v1.8-dv-final`) and `refactor/thermo5-v1.8_dv_consolidation`
(tip fe691f3, tag `thermo5-v1.8-dv-consolidation`) were removed after the
fast-forward. Evidence files that name the old branches keep those names
as provenance records. Local working and backup branches are not published; tags
under `archive/` preserve earlier remote branch tips.

V1.6, V1.6.1 and V1.7 also have historical tags.

| Milestone | Tag | Commit |
| --- | --- | --- |
| V1.6 original LEC and power | [thermo5-v1.6-original-baseline](https://github.com/cwu766485-ctrl/dsm_ip/tree/thermo5-v1.6-original-baseline) | be56b5a |
| V1.6.1 clock gating audit | [thermo5-v1.6.1-cg-audit](https://github.com/cwu766485-ctrl/dsm_ip/tree/thermo5-v1.6.1-cg-audit) | eaaf129 |
| V1.7 DFT and ATPG | [thermo5-v1.7-dft-atpg](https://github.com/cwu766485-ctrl/dsm_ip/tree/thermo5-v1.7-dft-atpg) | 19deda4 |

### Historical architectures

| Archive tag | Scope | Original branch tip |
| --- | --- | --- |
| [archive/thermo5](https://github.com/cwu766485-ctrl/dsm_ip/tree/archive/thermo5) | Original architecture | 67d68ab |
| [archive/thermo5-ef1](https://github.com/cwu766485-ctrl/dsm_ip/tree/archive/thermo5-ef1) | EF1 FPGA implementation | 299010b |
| [archive/thermo5-ef2](https://github.com/cwu766485-ctrl/dsm_ip/tree/archive/thermo5-ef2) | Second-order DSM experiment | 37150ea |
| [archive/thermo5-mash11](https://github.com/cwu766485-ctrl/dsm_ip/tree/archive/thermo5-mash11) | MASH11 FPGA implementation | 964ed98 |

The V1.2 branch fast-forwarded from 0c87190 to e6c3222 for the Round 12b
review document. The GitHub cleanup removed the review alias, duplicate
CDC and V1.5 refs, and six MASH11 UVM work refs after verifying ancestry.
The four former architecture branches retain their exact history at the
archive tags above. All 19 starting branch tips are reachable through
the retained branches or these tags.
[Round 12b review](https://github.com/cwu766485-ctrl/dsm_ip/commit/e6c3222593a07b7cc9f8434521759064ba039b3e)

The CDC/RDC and architecture variants remain revision-specific inputs
for R1. Their qualification results apply to their recorded
configurations. The Round 23 EF2 proof and exclusions retain their
separate scope.
