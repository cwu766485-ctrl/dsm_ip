`timescale 1ns/1ps

interface thermo5_sku_if(input logic src_clk, core_clk);
  int unsigned dsm_arch;
  logic src_rst_n = 0;
  logic core_rst_n = 0;
  logic src_valid = 0;
  logic src_ready;
  logic src_last = 0;
  logic signed [223:0] src_i = '0, src_q = '0;
  logic frame_start = 0;
  logic signed [15:0] frame_gain = 16'sd16384;
  logic fifo_full;
  logic fifo_empty;
  logic fifo_generic_pointers_available;
  logic fifo_generic_pointers_equal;
  logic [1:0] mash11_output_fifo_count;
  logic axil_run_write_fire;
  logic gearbox_empty;
  logic core_enable = 0;
  logic underflow, protocol_error;
  logic cfg_busy, cfg_done, cfg_error;
  logic cfg_pending_valid;
  logic core_run_request, core_tx_active, core_draining;
  logic core_drain_complete;
  logic cfg_ack_core;
  logic cfg_mailbox_request;
  logic [7:0] axil_outstanding_words;
  logic [2:0] dpd_active_taps;
  logic dpd_config_boundary;
  // Read-only AXI-Lite CDC payload observation for atomic-commit checking.
  logic [386:0] cfg_mailbox_payload, cfg_pending_payload, cfg_active_payload;
  logic [3:0] pa_valid;
  logic [63:0] pa_data [0:3];
  logic [3:0] pa_ready;
  int accepted_beats = 0;
  logic restart_source = 0;
  int restart_epoch = 0;
  logic [3:0] cdc_residual;
  logic cdc_core_valid, cdc_core_ready, cdc_frame_start, cdc_frame_end;
  logic signed [127:0] cdc_core_i_vec, cdc_core_q_vec;
  logic signed [15:0] cdc_core_frame_gain;
  logic cdc_end_pending, cdc_end_false_arm;
  logic cdc_source_reset_released;
  logic [4:0] cdc_end_remaining;
  logic [2:0] low_power_state;
  logic low_power_active;
  logic [7:0] low_power_outstanding;
  // Read-only vendor FIFO observation for the qualified FWFT reset test.
  logic [1:0] xpm_fwft_state;
  logic xpm_rd_rst_i;
  // Observation only: named pipeline combinations, never driven by UVM.
  logic interp1_empty_blocked, interp2_empty_blocked, dpd_empty_blocked;
  logic interp1_stage1_empty_blocked;
  logic interp1_stall_window;
  logic interp1_stage1_held, interp1_stage0_held, interp2_stage1_held;
  logic interp1_output_held, interp2_output_held;
  logic interp1_output_empty_blocked, interp2_stage1_empty_blocked;
  // Read-only exact event probes for the centered-cubic two-entry queues.
  logic interp1_centered_pop_push, interp2_centered_pop_push;
  logic [7:0] interp1_centered_state, interp2_centered_state;
  // Read-only frame-tail transaction probes for the centered-cubic product
  // stages. These expose protocol events, not DUT controls.
  logic interp1_tail_fire, interp2_tail_accept, interp2_tail_drop;
  logic interp1_tail_assert_context, interp2_tail_assert_context;
  logic interp1_q1_tail, interp2_q1_tail;
  wire [31:0] dpd_sample_count[0:15], dpd_saturation_count[0:15];
  // Read-only observation of real EF2 saturation, held input, and state.
  logic centered_cubic_enabled;
  logic ef2_order2_enabled;
  logic [3:0] ef2_pos_clamp_event, ef2_neg_clamp_event;
  logic [3:0] ef2_pos_clamp_candidate, ef2_neg_clamp_candidate;
  logic [3:0] ef2_state_at_rail, ef2_state_zero;
  // SKU-neutral state observation for shared reset tests. EF2-specific
  // corner checks continue to use ef2_state_zero above.
  logic [3:0] tidsm_state_zero;
  logic ef2_clamp_stalled, ef2_tidsm_stalled;
  logic signed [19:0] ef2_err1_i[0:3], ef2_err2_i[0:3];
  logic signed [19:0] ef2_err1_q[0:3], ef2_err2_q[0:3];
  // Transaction-level observation immediately before the four EF2 branches.
  logic ef2_input_valid, ef2_input_ready;
  logic signed [511:0] ef2_input_i_vec, ef2_input_q_vec;
endinterface
