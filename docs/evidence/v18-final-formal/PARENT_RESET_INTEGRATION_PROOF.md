# ASIC Parent Reset Integration

The delivered thermo5_asic_tx_top exposes three reset/clock pairs.
Its g_product.u_core receives them through named connections. The
configuration registers use AXI-Lite reset, and core reset controls
the core-side mailbox and RF adapter. Generic FIFO logic has separate
u_s_reset and u_c_reset synchronizers derived from its local domain
inputs. The SoC reset source and release synchronizers feeding the
ASIC pins are absent. All checked-in consumers of the ASIC top are the
integration, gate simulation and power testbenches.

The boundary bind checks core reset suppresses payload and asserts mute.
Both SKUs proved the mute property with non-vacuous status. Reset
followed by release reached depth 1 and AXI-Lite-only reset reached
depth 0 at the independent input pins. The ASIC smoke checks
common-reset and link-fault behavior with simulated stimulus.

The existing Mailbox reset-edge FPV and VCS results describe the
block model. Under common assertion and separately synchronized release
a pending sample requires a request. An independent AXI-Lite reset reaches
pending plus idle at depth 8. The actual parent must demonstrate the
common assertion, per-domain release and safe post-reset restart
before the two pending/idle bins can be recommended for exclusion.
The parent cover must include allowed reset release skew followed
by a legal restart. A reachable pending/idle case at that boundary
requires a directed integration test.

Run `run_thermo5_v18_boundary_reset.tcl` in a separate results directory
per SKU with `THERMO5_BOUNDARY_SKU=ef1` or `mash11`.

[Delivered ASIC wrapper](../../../rtl/top/asic/thermo5_asic_tx_top.sv) ·
[Proof ledger](RESTART_INVARIANT_MATRIX.csv) ·
[Witness mapping](FORMAL_WITNESS_TO_UVM_MATRIX.csv)
