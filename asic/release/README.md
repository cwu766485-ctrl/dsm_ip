# Thermo5 ASIC release

The current engineering release is **V1.8 Academic/Portfolio** for
EF1 and MASH11. The DFT status is `DFT_QUALIFICATION_COMPLETE_OPEN`.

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
files as released at that revision. The V1.8 branch carries the ASIC layout and R0 audit. Generated release archives live in the
repository-root `release/` directory.

## GitHub publication snapshot

The V1.8 publication review checked 18 existing GitHub branch tips on
2026-12-06 SGT.

| Ref | Commit | Scope |
| --- | --- | --- |
| GitHub default main | 8d260dac | Full DSM repository |
| GitHub dsm_v1.5_asic_syn_pt_sta and integration/thermo5-v1.5_asic_syn_pt_sta | a457be10 | Same V1.5 ASIC baseline and newest tip before V1.8 publication |
| V1.8 branch dsm_v1.8_asic_gls_final_release | Branch tip | Directory migration and R0 follow-up |
| Academic freeze tag thermo5-v1.8-academic | 618b763 | Original V1.8 release source and package identity |

[V1.8 branch](https://github.com/cwu766485-ctrl/dsm_ip/tree/dsm_v1.8_asic_gls_final_release)
[Academic freeze tag](https://github.com/cwu766485-ctrl/dsm_ip/tree/thermo5-v1.8-academic)
[GitHub branch list](https://github.com/cwu766485-ctrl/dsm_ip/branches)
[V1.5 published baseline](https://github.com/cwu766485-ctrl/dsm_ip/commit/a457be10e415147944eb99ad0bf80949c9614834)

The GitHub V1.3 MASH11 UVM round branches and the published V1.4 coverage
tip are ancestors of the V1.5 ASIC baseline. The CDC/RDC line at 0c871909
and its Round 12b review at e6c32225 diverged before V1.5. Their branch
history contains different AFIFO, gearbox and AXI-Lite crossing RTL,
plus verification helpers such as tools/hw/thermo5_final_cdc_urg.py.
The Round 12b tip adds a review of reported results and carries no
Round 12b implementation. Use the differing paths as review inputs for
R1 against the V1.8 product configuration.
[CDC/RDC review](https://github.com/cwu766485-ctrl/dsm_ip/commit/e6c32225)

The published thermo5 and individual EF1, EF2 and MASH11 branches
also diverge. They retain runtime product, variant FPGA/OOC and
verification work. Keep qualification tied to each exact configuration.
The local Round 23 EF2 proof and exclusions have their own evidence
scope and are outside the EF1/MASH11 academic ASIC release.
