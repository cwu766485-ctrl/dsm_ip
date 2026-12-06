# Zero-delay GLS evidence

The V1.8 frozen regression passed four UVM cases per SKU with zero
oracle mismatches. The [final report](../../../release/signoff_summary/THERMO5_V18_DUAL_SKU_GLS_FINAL_REPORT.md)
summarizes the checks. The [release manifest](../../../release/manifest/thermo5-v18-release-manifest.json)
binds individual VCS logs and VCDs. New runs produce results at
`GLS_OUT/<sku>/summary.json` and `GLS_OUT/<sku>/<case>/`.
