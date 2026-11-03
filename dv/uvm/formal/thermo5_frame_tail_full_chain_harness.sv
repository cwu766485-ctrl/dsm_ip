`timescale 1ns/1ps
`default_nettype none

// Compose the product metadata route between the two centered-cubic stages:
// stage-1 tail/start tags, registered elastic FIFO, one-tap production DPD
// metadata pipeline, second registered elastic FIFO, and stage 2. Arithmetic
// data is tied to zero because the target is metadata reachability; ready/valid
// and metadata remain driven by the production RTL and arbitrary backpressure.
module thermo5_frame_tail_full_chain_harness (
  input logic clk, rst_n, in_valid, out_ready
);
  logic [2:0] frame_phase;
  logic [2:0] packet_frame;
  wire in_frame_start = (frame_phase == 0);
  wire in_packet_end = (frame_phase == 6) && (packet_frame == 7);
  wire source_fire;

  wire s1_ready, s1_valid, s1_start, s1_tail;
  wire fifo1_in_ready, fifo1_valid, fifo1_out_ready;
  wire [1:0] fifo1_meta;
  wire dpd_in_ready, dpd_valid, dpd_out_ready;
  wire [1:0] dpd_meta;
  wire fifo2_in_ready, fifo2_valid, fifo2_out_ready;
  wire [1:0] fifo2_meta;
  wire s2_ready, s2_valid, s2_start, s2_end, s2_tail;
  wire [255:0] s1_i, s1_q, fifo1_i, fifo1_q, dpd_i, dpd_q;
  wire [511:0] fifo2_i, fifo2_q, s2_i, s2_q;

  assign source_fire = in_valid && s1_ready;

  dsm_interp_x2_centered_cubic_vector #(
    .W(16), .LANES(8), .APPEND_TAIL_VECTOR(1'b1)
  ) u_interp1 (
    .clk, .rst_n, .enable(1'b1), .in_valid, .in_ready(s1_ready),
    .in_frame_start, .in_frame_end(in_packet_end), .in_tail(1'b0),
    .in_i_vec(128'b0), .in_q_vec(128'b0),
    .out_valid(s1_valid), .out_frame_start(s1_start),
    .out_frame_end(), .out_tail(s1_tail), .out_ready(fifo1_in_ready),
    .out_i_vec(s1_i), .out_q_vec(s1_q)
  );

  thermo5_vector_registered_ready_fifo #(.W(16), .LANES(16), .META_W(2))
  u_interp_to_dpd_elastic (
    .clk, .rst_n, .in_valid(s1_valid), .in_ready(fifo1_in_ready),
    .in_meta({s1_tail, s1_start}), .in_i_vec(s1_i[255:0]), .in_q_vec(s1_q[255:0]),
    .out_valid(fifo1_valid), .out_ready(dpd_in_ready), .out_meta(fifo1_meta),
    .out_i_vec(fifo1_i), .out_q_vec(fifo1_q)
  );

  dpd_vector16_memory_poly #(
    .W(16), .LANES(16), .COEFF_W(16), .COEFF_FRAC(14), .MAX_TAPS(1)
  ) u_memory_dpd (
    .clk, .rst_n, .active_taps(3'd1),
    .c1_re(16'sd16384), .c1_im(16'sd0),
    .c3_re(16'sd0), .c3_im(16'sd0), .c5_re(16'sd0), .c5_im(16'sd0),
    .in_valid(fifo1_valid), .in_ready(dpd_in_ready), .in_meta(fifo1_meta),
    .in_i_vec(fifo1_i), .in_q_vec(fifo1_q),
    .out_valid(dpd_valid), .out_ready(dpd_out_ready), .out_meta(dpd_meta),
    .out_i_vec(dpd_i), .out_q_vec(dpd_q)
  );

  thermo5_vector_registered_ready_fifo #(.W(16), .LANES(16), .META_W(2))
  u_dpd_to_interp_elastic (
    .clk, .rst_n, .in_valid(dpd_valid), .in_ready(dpd_out_ready),
    .in_meta(dpd_meta), .in_i_vec(dpd_i), .in_q_vec(dpd_q),
    .out_valid(fifo2_valid), .out_ready(s2_ready), .out_meta(fifo2_meta),
    .out_i_vec(fifo2_i), .out_q_vec(fifo2_q)
  );

  dsm_interp_x2_centered_cubic_vector #(
    .W(16), .LANES(16), .APPEND_TAIL_VECTOR(1'b0)
  ) u_interp2 (
    .clk, .rst_n, .enable(1'b1), .in_valid(fifo2_valid), .in_ready(s2_ready),
    .in_frame_start(fifo2_meta[0]), .in_frame_end(fifo2_meta[1]),
    .in_tail(fifo2_meta[1]), .in_i_vec(fifo2_i[255:0]), .in_q_vec(fifo2_q[255:0]),
    .out_valid(s2_valid), .out_frame_start(s2_start), .out_frame_end(s2_end),
    .out_tail(s2_tail), .out_ready, .out_i_vec(s2_i), .out_q_vec(s2_q)
  );

  // TX product contract: seven input vectors per 56-sample frame, eight
  // frames per 448-sample packet, and TLAST only on the packet's last vector.
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      frame_phase <= '0;
      packet_frame <= '0;
    end else if (source_fire) begin
      if (frame_phase == 6) begin
        frame_phase <= '0;
        packet_frame <= (packet_frame == 7) ? '0 : packet_frame + 1'b1;
      end else begin
        frame_phase <= frame_phase + 1'b1;
      end
    end
  end

  default clocking cb @(posedge clk); endclocking

  asm_source_valid_stable: assume property (disable iff (!rst_n)
    in_valid && !s1_ready |=> in_valid);

  a_stage1_active_bin_unreachable: assert property (disable iff (!rst_n)
    !(u_interp1.q_count == 2 && u_interp1.q0_end && !u_interp1.q1_start));
  a_stage2_active_bin_unreachable: assert property (disable iff (!rst_n)
    !(u_interp2.q_count == 2 && u_interp2.q0_end && !u_interp2.q1_start));

  c_source_frame_start: cover property (disable iff (!rst_n)
    source_fire && in_frame_start && packet_frame == 1);
  c_packet_end_accept: cover property (disable iff (!rst_n)
    source_fire && in_packet_end);
  c_dpd_metadata_start: cover property (disable iff (!rst_n)
    dpd_valid && dpd_meta[0]);
  c_dpd_metadata_tail: cover property (disable iff (!rst_n)
    dpd_valid && dpd_meta[1]);
  c_second_fifo_tail: cover property (disable iff (!rst_n)
    fifo2_valid && fifo2_meta[1]);
  c_stage2_tail_drop: cover property (disable iff (!rst_n)
    u_interp2.drop_head_tail);
  c_output_transfer: cover property (disable iff (!rst_n)
    s2_valid && out_ready);
  c_stage1_active_bin: cover property (disable iff (!rst_n)
    u_interp1.q_count == 2 && u_interp1.q0_end && !u_interp1.q1_start);
  c_stage2_active_bin: cover property (disable iff (!rst_n)
    u_interp2.q_count == 2 && u_interp2.q0_end && !u_interp2.q1_start);
endmodule

`default_nettype wire
