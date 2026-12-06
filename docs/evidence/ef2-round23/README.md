# EF2 Round 23 historical evidence

Scope is the experimental EF2 AXI-Lite configuration with centered-cubic
interpolation, one DPD tap, and the Generic AFIFO. The project owner approved
258 coverage waivers on 2026-12-02 in Git commit
`1188e77b3c37dc436664c19e24390fb5835e012b`. All 22 RTL SHA-256 entries in
the bound manifest match the corresponding historical Git blobs. The
historical test set included 501 positive VDBs and two accepted negative VDBs.
The four code metrics were reported by URG V-2023.12-SP1. The strict adjusted
report shows condition coverage of 626/626, compared with raw 626/677 and
626/629 at the earlier 255-waiver checkpoint.
[Approval and raw denominators](../../verification/data/thermo5-r23/thermo5_r23_bound_signoff_manifest.json)
[Strict adjusted export](strict_urg.json)

| Bin | Approved disposition | Proof boundary |
| --- | --- | --- |
| C1 | Six drain predicates eliminated under the modeled clock relationship | Two properties remain proven in the product-clock cross-check. Five are bounded at the tested phases. |
| C2 | FIFO startup visibility property proved under the modeled clock relationship | Product-clock cross-check holds through depth 75 at the tested phases. |
| C3 | Observational irrelevance of the invalid Q1 slot | The local bin is reachable at depth 6. The miter proves 22 assertions and reaches all four covers. |

[Machine-readable dispositions](FINAL_CONDITION_DISPOSITIONS.csv)
[Historical proof report](../../verification/thermo5-round23-final3-closure-20261202.md)
[SHA-256 recovery record](RECOVERY.json)

The proof report is preserved at its pre-approval checkpoint. The corresponding
proof source snapshots retain their historical paths and expect a checkout of
the experimental revision. The restored C3 tool script uses Python from
PATH and its original digest remains in the recovery record. The normalized waiver and candidate files remove the
workspace prefix from source annotations. `RECOVERY.json` identifies the
original and normalized bytes. URG approval was evaluated on the original
waiver file. The approval applies exclusively to that EF2 configuration.
