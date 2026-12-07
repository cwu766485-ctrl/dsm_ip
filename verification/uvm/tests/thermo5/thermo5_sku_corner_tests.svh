// Compatibility include hub for full-IP scenario tests.
// Parallel scenarios are included in their original declaration order.
  `include "reset/thermo5_sku_fifo_reset_phase_test.svh"
  `include "reset/thermo5_sku_fifo_full_reset_test.svh"
  `include "flow_control/thermo5_flow_control_test.svh"
  `include "flow_control/thermo5_sku_interp1_empty_blocked_test.svh"
  `include "datapath/thermo5_sku_long_counter_test.svh"
  `include "datapath/thermo5_sku_sustained_test.svh"
  `include "datapath/thermo5_sku_ef2_corner_test.svh"
  `include "reset/thermo5_sku_reset_test.svh"
  `include "reset/thermo5_sku_reset_sweep_test.svh"
  `include "negative/thermo5_sku_illegal_frame_test.svh"
