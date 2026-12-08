`timescale 1ns/1ps
`default_nettype none

module thermo5_v18_mash11_internal_check (
  input logic clk,
  input logic rst_n,
  input logic in_valid,
  input logic signed [32*16-1:0] in_i_vec,
  input logic signed [32*16-1:0] in_q_vec,
  input logic [3:0] pa_ready
);
  logic in_ready;
  logic [3:0] pa_valid;
  logic [63:0] pa_data [0:3];

  tid32_mash11_weighted_pa_tx #(
    .W(16), .CHANNELS(32), .ACC_W(18), .IN_SHIFT(0), .SATURATE(1'b1)
  ) dut (
    .clk(clk), .rst_n(rst_n),
    .in_valid(in_valid), .in_ready(in_ready),
    .in_i_vec(in_i_vec), .in_q_vec(in_q_vec),
    .pa_valid(pa_valid), .pa_data(pa_data), .pa_ready(pa_ready)
  );

  // Ghost 6-stage pipeline counter matching u_mash_core:
  // s1.tid_valid + s1.u_raw_boundary.gt_valid + s1_to_s2_valid +
  // s2.tid_valid + s2.u_raw_boundary.gt_valid + output_fifo_active
  // (plus reset_phase_words < 2 absorbs first 2 s2_valid words without popping fifo)
  logic [2:0] core_pipe_sum;
  always_comb begin
    core_pipe_sum =
      {2'd0, dut.u_mash_core.u_stage1.tid_valid} +
      {2'd0, dut.u_mash_core.s1_valid} +
      {2'd0, dut.u_mash_core.s1_to_s2_valid} +
      {2'd0, dut.u_mash_core.u_stage2.tid_valid} +
      {2'd0, dut.u_mash_core.s2_valid} +
      {2'd0, (dut.u_mash_core.reset_phase_words == 2'd2) && (dut.u_mash_core.output_fifo_count == 2'd2) ? 1'b0 : 1'b0};
  end

  // Helper: 1-cycle inductive stage ready & reset_phase_words invariants
  a_h_stage_always_ready: assert property (@(posedge clk) disable iff (!rst_n)
    dut.u_mash_core.u_stage1.gt_ready && dut.u_mash_core.u_stage1.in_ready &&
    dut.u_mash_core.u_stage1.tid_ready &&
    dut.u_mash_core.u_stage1.u_raw_boundary.gt_ready &&
    dut.u_mash_core.u_stage1.u_raw_boundary.in_ready &&
    dut.u_mash_core.u_stage1.u_raw_boundary.u_bridge.gt_ready &&
    dut.u_mash_core.u_stage1.u_raw_boundary.u_bridge.in_ready &&
    dut.u_mash_core.u_stage2.gt_ready && dut.u_mash_core.u_stage2.in_ready &&
    dut.u_mash_core.u_stage2.tid_ready &&
    dut.u_mash_core.u_stage2.u_raw_boundary.gt_ready &&
    dut.u_mash_core.u_stage2.u_raw_boundary.in_ready &&
    dut.u_mash_core.u_stage2.u_raw_boundary.u_bridge.gt_ready &&
    dut.u_mash_core.u_stage2.u_raw_boundary.u_bridge.in_ready &&
    dut.u_mash_core.in_ready && dut.u_mash_core.s1_in_ready && dut.u_mash_core.s2_in_ready);

  a_h_reset_phase_fifo: assert property (@(posedge clk) disable iff (!rst_n)
    (dut.u_mash_core.reset_phase_words <= 2'd2) &&
    (dut.u_mash_core.output_fifo_count == dut.u_mash_core.reset_phase_words));

  // Target assertions
  a_core_pending_lt_8: assert property (@(posedge clk) disable iff (!rst_n)
    dut.core_pending_q <= 4'd7);
  a_reserved_slots_le_17: assert property (@(posedge clk) disable iff (!rst_n)
    dut.reserved_slots <= 6'd17);
  a_fifo_count_le_16: assert property (@(posedge clk) disable iff (!rst_n)
    dut.fifo_count_q <= 5'd16);
  a_reset_phase_2_implies_fifo_2: assert property (@(posedge clk) disable iff (!rst_n)
    (dut.u_mash_core.reset_phase_words == 2'd2) |-> (dut.u_mash_core.output_fifo_count == 2'd2));

  // Non-vacuity covers
  c_pa_valid: cover property (@(posedge clk) disable iff (!rst_n) |pa_valid);
  c_fifo_backpressure: cover property (@(posedge clk) disable iff (!rst_n)
    (dut.fifo_count_q > 0) && (dut.u_mash_core.reset_phase_words == 2'd2));
  c_full_reserved: cover property (@(posedge clk) disable iff (!rst_n)
    dut.reserved_slots == 6'd17);
endmodule

`default_nettype wire
