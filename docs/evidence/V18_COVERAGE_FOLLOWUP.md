# Thermo5 V1.8 lifecycle coverage follow-up

The V1.8 integration and evidence branch is
`dsm_v1.8_asic_gls_final_release`. The separately frozen release tag
`thermo5-v1.8-academic` points to `618b763` and records the
Academic/Portfolio snapshot. Formal engineering signoff remains open.
Outstanding gates include parent CDC/RDC, electrical constraints,
timed GLS, direct RTL-to-final equivalence and physical implementation.
The DFT status remains `DFT_QUALIFICATION_COMPLETE_OPEN`.
[Release status](../../asic/release/README.md)
[Product source and frozen candidate hashes](PRODUCT_BASELINE.json)

## Dual-SKU regression

Four independent VCS builds accepted 37/37 cases per SKU, split into
9 parallel and 28 AXI-Lite cases. All 32 mapped testpoints passed,
including the 21 original testpoints. The seven new scenarios cover
mailbox reset before pending capture and at ACK, empty-stream STOP,
reset with PA backpressure at each of the three FIFO occupancy levels,
and STOP+COMMIT before a later frame boundary. Both full-FIFO
scenarios compare the 112-word post-reset replay with the SKU oracle.
The EF1 and MASH11 full-FIFO setup prefixes are respectively 33 and 41
source beats. These differences are explicit stimulus parameters.
[Case logs, hashes and URG output](v18-coverage-followup/EVIDENCE.json)
[Requirement-to-checker trace](v18-coverage-followup/TRACEABILITY.csv)

| AXI-Lite raw metric | Previous EF1 | Current EF1 | Previous MASH11 | Current MASH11 |
| --- | ---: | ---: | ---: | ---: |
| Original functional bins | 113/115 | 113/115 | 121/129 | 121/129 |
| Original cross bins | 42/44 | 42/44 | 46/49 | 46/49 |
| Functional bins with lifecycle groups | 139/144 | 140/144 | 147/158 | 148/158 |
| Cross bins with lifecycle groups | 60/74 | 66/74 | 64/79 | 70/79 |

| Measured lifecycle cross | Before, each SKU | After, each SKU |
| --- | ---: | ---: |
| COMMIT × RUN × frame boundary | 7/8 | 8/8 |
| Reset × pending COMMIT × mailbox state | 2/6 | 4/6 |
| FIFO occupancy × backpressure × reset | 4/6 | 6/6 |
| STOP × TLAST × outstanding | 3/4 | 4/4 |
| Restart × FIFO state × configuration epoch | 2/6 | 2/6 |

All raw denominators are retained. The restart cross samples software
RUN after a drained-idle STATUS read. Empty FIFO is checked in that
sequence and is observed in both configuration epochs. Full and
partial FIFO points remain outside that legal restart scenario. The
shared mailbox proof establishes mutual exclusion of pending and ACK.
The pending/idle mailbox property remains inconclusive through depth 10
after the extended Formal effort. The previous MASH11 proof rules out the old
dual-bit startup code and even numerical levels after undoing the Fs/4
polarity. The corresponding raw bins remain visible. Approved
exclusion count is zero.

[Native cross counts](v18-coverage-followup/LIFECYCLE_CROSSES.csv)
[All remaining AXI-Lite raw-bin dispositions](v18-coverage-followup/AXI_LITE_BIN_DISPOSITIONS.csv)
[Mailbox property report](v18-coverage-followup/MAILBOX_PROPERTIES.txt)
[Extended mailbox property report](v18-coverage-followup/MAILBOX_EXTENDED_PROPERTIES.txt)
[Earlier MASH encoder proof](v18-refresh/mash11_encoder_properties.txt)

## Reproduction

Run the current regression from the project root with the VCS/URG
environment loaded. Each SKU/control mode records its own case VDBs
and raw URG report.

```sh
mkdir -p runs
run=$(mktemp -d "$PWD/runs/v18-coverage-followup.XXXXXX")
python3 verification/uvm/sim/run_v18_product_refresh.py "$run/uvm"
repo=$PWD
mkdir "$run/mailbox"
(cd "$run/mailbox" && "$VC_STATIC_HOME/bin/vc_static_shell" \
  -f "$repo/verification/uvm/formal/run_thermo5_v18_mailbox_bins.tcl")
make v15-infrastructure
make -j2 v15-asic-smoke V15_OUT="$run/asic_smoke"
make v18-gls-inputs
```
