# Thermo5 V1.5 Round 1 baseline and repository migration

The branch is `integration/thermo5-v1.5_asic_syn_pt_sta`. It starts at
`fc6912aa`, the committed EF1/MASH-capable V1.4 merge `7f65486` with local
Round 22 verification work. Round 22 leaves production RTL unchanged. The
separate local Round 23 EF2 approval `1188e77` is retained on its original
branch and is historical EF2 evidence. The existing dirty V1.4 worktree and
the current EF2 worktree were isolated from the migration.

## Product evidence

The configuration source for the integrated four-plane SKUs is the
`dsm-v13-ef1-axil-config` and `dsm-v13-mash11-axil-config` targets.
The shared AXI-Lite product, Generic FIFO and centered-cubic chain are active
in each. See the two manifests in `configs/sku/`.

The fetched EF1 branch endpoint `299010b` documents positive core-only routed
WNS for a different optimized cubic candidate and negative whole-model
cross-clock WNS. The fetched MASH branch endpoint `964ed98` binds QAM
evidence for a different two-PA 1:2 candidate and explicitly leaves full-top
routed PPA open. No matching complete physical FPGA signoff manifest was
found for both exact four-plane integration configurations. The historical
reports are identifiable by branch and revision. A fresh Vivado run and
physical RF validation are still required.

## Migration inventory

The machine-readable ledger is
`docs/exec-plans/active/physical-migration-map.json`. It records original
and final paths, SKU applicability, known literal consumers, status and
checks. The predecessor ledger is preserved under `docs/exec-plans/completed/`.

- Product RTL has canonical common, control, interface, datapath, RF,
  core and FPGA homes. EF2 sits under `rtl/datapath/dsm/experimental/ef2`.
  Each moved production RTL blob preserves its original bytes.
- UVM and directed verification moved under `verification/`. Formal jobs
  remain colocated in `verification/uvm/formal/` with their current
  invocation depth, helper scripts, and evidence assumptions.
- MATLAB source moved under `models/`. The Python oracle remains in the
  UVM tree for existing script imports and is shared by the new integration.
- Existing POSIX source and command aliases preserve entry paths used by
  external invocations, dynamic Python/Tcl joins and historical assertions.
  Active literal script/filelist references use the canonical paths.
  Legacy callers should use one filelist entry point and resolve source
  links on platforms that support them. Direct source manifests avoid
  compiling an alias and its canonical file together.
- Revision-bound coverage exclusions, proofs, manifests and historical
  reports retain historical names, paths and bytes. A historical path is
  not permission to apply a waiver. Historical OOC scripts remain under `syn/`. The inherited ASIC flow
  moved to `asic/legacy_frozen/`, with its established `syn/asic` alias. No inherited licensed, generated or vendor content was
  imported from another worktree.

## Baseline and migration checks

VCS V-2023.12-SP1 ran the following before and after migration in separate
ignored output directories, using the legacy Make invocation to exercise
the entry alias.

- EF1 `dsm-v13-ef1-regression dsm-v13-ef1-axil-config` passed including
  AXI-Lite commit, randomized packet and STOP/restart bit-true checks.
- MASH11 `dsm-v13-mash11-product-regression dsm-v13-mash11-axil-config`
  passed including the Product and AXI-Lite four-plane checks.
- Existing `tools/hw/tests` passed 47 tests post-migration.
- Vivado, XSim and Windows PowerShell are unavailable on this host.
  Generated GT and physical Vivado implementation are NOT_RUN.

Logs are under `runs/v15_round1/`. The Round 1 final report records the
FPGA parallel filelist, ASIC wrapper and additional checks.
