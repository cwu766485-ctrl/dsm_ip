`timescale 1ns/1ps
`default_nettype none

module thermo5_v18_parallel_lp_off_check #(
  parameter int DSM_ARCH = 1
) (
  input logic src_clk,
  input logic core_clk,
  input logic rst_n,
  input logic s_axis_tvalid,
  input logic signed [14*16-1:0] s_axis_i_vec,
  input logic signed [14*16-1:0] s_axis_q_vec,
  input logic s_axis_tuser_frame_start,
  input logic s_axis_tlast,
  input logic signed [15:0] s_axis_tuser_frame_gain,
  input logic core_enable,
  input logic [3:0] pa_ready
);
  logic s_axis_tready, s_axis_fifo_full;
  logic core_underflow, core_protocol_error;
  logic [3:0] pa_valid;
  logic [63:0] pa_data [0:3];

  tid32_thermo5_axis_frontend_tx #(
    .W(16), .GAIN_W(16),
    .STEP(DSM_ARCH == 1 ? 7168 : 5120),
    .DPD_MAX_TAPS(1), .INTERP_TAPS(2), .INTERP_CENTERED_CUBIC(1'b1),
    .BYPASS_DPD(1'b0), .FPGA_USE_XPM_FIFO(1'b0),
    .ENABLE_LOW_POWER_CTRL(1'b0),
    .TIDSM_ORDER(DSM_ARCH == 1 ? 1 : 2),
    .DSM_ARCH(DSM_ARCH)
  ) dut (
    .s_axis_aclk(src_clk), .s_axis_aresetn(rst_n),
    .s_axis_tvalid(s_axis_tvalid), .s_axis_tready(s_axis_tready),
    .s_axis_i_vec(s_axis_i_vec), .s_axis_q_vec(s_axis_q_vec),
    .s_axis_tuser_frame_start(s_axis_tuser_frame_start),
    .s_axis_tlast(s_axis_tlast),
    .s_axis_tuser_frame_gain(s_axis_tuser_frame_gain),
    .s_axis_fifo_full(s_axis_fifo_full),
    .core_clk(core_clk), .core_aresetn(rst_n), .core_enable(core_enable),
    .core_underflow(core_underflow), .core_protocol_error(core_protocol_error),
    .dpd_active_taps(3'd1),
    .c1_re(64'sd16384), .c1_im(64'sd0),
    .c3_re(64'sd0), .c3_im(64'sd0), .c5_re(64'sd0), .c5_im(64'sd0),
    .pa_valid(pa_valid), .pa_data(pa_data), .pa_ready(pa_ready)
  );

  // Low-power disabled structural invariants (ENABLE_LOW_POWER_CTRL=0)
  a_lp_ingress_const: assert property (@(posedge src_clk) disable iff (!rst_n)
    dut.lp_ingress_enable == 1'b1);
  a_lp_frame_open_const: assert property (@(posedge src_clk) disable iff (!rst_n)
    dut.lp_source_frame_open_q == 1'b0);
  a_lp_pkt_ingress_const: assert property (@(posedge src_clk) disable iff (!rst_n)
    dut.lp_packet_ingress_enable == 1'b1);
  a_lp_state_const: assert property (@(posedge core_clk) disable iff (!rst_n)
    dut.lp_state == 3'd3);
  a_lp_outstanding_const: assert property (@(posedge core_clk) disable iff (!rst_n)
    dut.lp_outstanding == 8'd0);
  a_core_drain_const: assert property (@(posedge core_clk) disable iff (!rst_n)
    dut.u_cdc.core_drain == 1'b0);

  // CDC & Frontend metadata/enable invariants
  a_cdc_frame_start_requires_valid: assert property (@(posedge core_clk) disable iff (!rst_n)
    !(!dut.u_cdc.core_valid && dut.u_cdc.core_ready && dut.u_cdc.core_frame_start));
  a_frontend_in_valid_requires_enable: assert property (@(posedge core_clk) disable iff (!rst_n)
    !(dut.u_frontend.in_valid && !dut.u_frontend.enable));
  a_frontend_i1_buf_start_requires_valid: assert property (@(posedge core_clk) disable iff (!rst_n)
    !(!dut.u_frontend.i1_buf_valid && dut.u_frontend.i1_buf_frame_start));
  a_gain_markers_require_valid: assert property (@(posedge core_clk) disable iff (!rst_n)
    !dut.u_frontend.u_frame_gain.in_valid |->
      (!dut.u_frontend.u_frame_gain.in_frame_start && !dut.u_frontend.u_frame_gain.in_frame_end));
  a_interp2_no_tail_out: assert property (@(posedge core_clk) disable iff (!rst_n)
    !dut.u_frontend.i2_tail);
  a_i2_fifo_meta_zero: assert property (@(posedge core_clk) disable iff (!rst_n)
    (dut.u_frontend.u_interp2_to_tid_fifo.in_meta == 1'b0) &&
    (dut.u_frontend.u_interp2_to_tid_fifo.out_meta == 1'b0));
  a_interp1_enable_gates_valid: assert property (@(posedge core_clk) disable iff (!rst_n)
    !dut.u_frontend.g_interp1_centered.u_interp_1.enable |-> !dut.u_frontend.g_interp1_centered.u_interp_1.out_valid);
  a_interp2_enable_gates_valid: assert property (@(posedge core_clk) disable iff (!rst_n)
    !dut.u_frontend.g_interp2_centered.u_interp_2.enable |-> !dut.u_frontend.g_interp2_centered.u_interp_2.out_valid);
  a_interp1_append_tail_const: assert property (@(posedge core_clk) disable iff (!rst_n)
    dut.u_frontend.g_interp1_centered.u_interp_1.APPEND_TAIL_VECTOR == 1'b1);

  // Non-vacuity witness cover
  c_pa_valid: cover property (@(posedge core_clk) disable iff (!rst_n) |pa_valid);
endmodule

`default_nettype wire
