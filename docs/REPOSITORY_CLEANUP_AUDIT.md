# Repository cleanup audit

Audit baseline `ea07b489`, 2026-12-19. Scope includes the isolated V1.11
working tree and the parent local `thermo5` working tree including ignored
run data and vendor trees. The two filesystem partitions are disjoint.
The parent branch already had seven modified CSVs and two deleted historical
PID files. Those changes remain owned by the user.

## Inventory and decisions

The before inventory has 1,585 tracked V1.11 files, 93,987,576 logical bytes
(89.63 MiB). The complete V1.11 filesystem snapshot has 1,836 files,
99,606,305 bytes. The local parent initial scan counted 155,332 files,
36,599,732,993 bytes with 222 long-path enumeration errors. The retry with
Windows extended-length paths found 155,603 files, 36,606,725,742 bytes and
zero enumeration errors. The latter includes new audit files and remains
a separate partition from V1.11. Two absent tracked parent PID files were
already deleted at entry. Git object databases are outside these file
inventories; nested repositories are included as local filesystem files
and their Git metadata is excluded. Logical file lengths can differ from
allocated disk space.

| Category | V1.11 before files | Logical bytes | Disposition |
| --- | ---: | ---: | --- |
| ACTIVE | 676 | 4,745,634 | Retain canonical inputs and entry points |
| RELEASE_EVIDENCE | 962 | 90,620,518 | Preserve historical and signed evidence |
| LEGACY_REFERENCED | 162 | 2,678,311 | Retain link, compatibility and earlier flow dependencies |
| ORPHAN_CANDIDATE | 14 | 1,379,675 | Review only |
| REGENERABLE | 22 | 182,167 | Deleted individual ignored Python bytecode files with tracked source |
| LOCAL_PRIVATE | 0 | 0 | Parent local private files remain local |

The final audit contains a per-file path, byte size, Git status, category,
lexical references, reason and restoration field. Git status distinguishes
tracked, untracked and ignored/nested paths relative to the parent repo.
The dependency search indexes tracked Makefiles, CI, Tcl/XDC/SDC, filelists,
Python, MATLAB, HDL, C, scripts, configuration and documentation. It scans
1,314 V1.11 and 1,118 parent text inputs before changes, resolving filename
and source identifier references. A lexical miss is only a candidate;
dynamic Tcl/Python paths, HDL elaboration, tool-generated names, included
filelists and offline history can add dependencies. The [project index](PROJECT_INDEX.md)
records the canonical entry points.

The local candidate ledger includes 14 V1.11 review-only files (nine tracked,
five local), the 22 deleted caches, and 2,228 parent review-only files.
Private path details and generated inventory CSVs remain in the local audit
directory `D:/DSM_release_backup/ea07b489/audit/`. It contains
`v111-before-inventory.csv`, `v111-after-inventory.csv`,
`main-before-inventory.csv`, `main-after-inventory.csv`,
the matching `*-candidates.csv`, `*-tree.txt`,
`*-duplicates.json`, `before-summary.json`, `after-summary.json`
and `deletion-audit.csv`. Initial unrefined inventories are also retained.
The before and after CSVs give individual file lengths and the tree files
give directory-level totals. The final snapshot is taken after documentation
is staged. The parent tree is read-only during cleanup; audit artifacts
under its ignored runs directory are additions.

## Tracked review candidates

The following paths have no lexical incoming reference in the scanned inputs.
They may be invoked manually or by historical workflows. Retain as review-only;
Git baseline `ea07b489` is the recovery source for each.

| Path | Bytes | Incoming lexical references | Review reason |
| --- | ---: | --- | --- |
| `fpga/zu15eg/scripts/probe_thermo5_qsfp_gt14_ip.tcl` | 1571 | None found | Historical OOC/GT entry; manual invocation possible |
| `syn/audit_thermo5_qsfp_gt14_final.tcl` | 660 | None found | Historical OOC/GT entry; manual invocation possible |
| `syn/audit_thermo5_qsfp_gt14_routed.tcl` | 942 | None found | Historical OOC/GT entry; manual invocation possible |
| `syn/audit_thermo5_qsfp_package.tcl` | 1121 | None found | Historical OOC/GT entry; manual invocation possible |
| `syn/holdfix_thermo5_qsfp_gt14_parent.ps1` | 941 | None found | Historical OOC/GT entry; manual invocation possible |
| `syn/RUN_OOC.md` | 798 | None found | Historical OOC/GT entry; manual invocation possible |
| `syn/run_ooc_tid32_thermo5_frontend_tx.ps1` | 889 | None found | Historical OOC/GT entry; manual invocation possible |
| `syn/run_ooc_tid32_thermo5_fs4_multipa_tx.ps1` | 1214 | None found | Historical OOC/GT entry; manual invocation possible |
| `syn/run_resume_ooc_tid32_thermo5_axis_frontend_tx.ps1` | 2644 | None found | Historical OOC/GT entry; manual invocation possible |

## Dependency findings

- The root [Makefile](../Makefile) invokes the current verification and GLS
  entry points, and [CI](../.github/workflows/thermo5-dv.yml) requires
  the UVM filelist, Python reference tests and static checks. The
  `verification/`, `tests/`, `asic/`, `tools/`, `rtl/`, `models/`
  and `sw/` inputs remain protected. The `dv` and `matlab` compatibility
  symlinks are retained; POSIX and Windows representations differ.
- [Gate 2 constraints](../fpga/zu15eg/gate2/apply_constraints.tcl)
  source [Gate 1B](../fpga/zu15eg/gate1b/apply_constraints.tcl), which sources
  [Gate 1A](../fpga/zu15eg/gate1a/apply_gate0.tcl), which sources the
  [Gate 0 XDC](../fpga/zu15eg/ZU15EG_PIN_MAPPING.xdc).
  [Gate 2 project](../fpga/zu15eg/gate2/project.tcl) also imports the Gate 1B
  harness/reset and Gate 1A synthesis/report Tcl. Gate 2 compare and
  Gate 3 oracle import [Gate 1A golden.py](../fpga/zu15eg/gate1a/golden.py).
  Keep all of these paths.
- Exact Git blob grouping found 12 duplicate groups in V1.11 and 28 in
  the parent index. No group contained two source files with extensions
  .v/.sv/.svh/.tcl/.py/.c/.h/.m. Historical formal/coverage snapshots
  preserve traceability even when content hashes coincide.
- Individual Python caches were the only automatically qualified deletion
  candidates. Each had a tracked adjacent source, was outside protected
  run/release trees and was untracked/ignored. The deletion ledger names
  the source recovery method (normal Python import/compilation). No other
  cache, journal, waveform, generated IP, vendor collateral or source was
  deleted. A temporary failed audit clone was moved to the local audit
  directory during recovery.

All Gate 1B/2/3 archives are retained; the final Gate 3 ZIP has a verified
independent copy on D:. No blanket clean or directory-level deletion was
performed. See the [release readiness report](RELEASE_READINESS_REPORT.md).
