`timescale 1ns/1ps
`default_nettype none

// Candidate for an observational-irrelevance review. The reference and
// variant share all external inputs, including enable, payload and markers.
module thermo5_round22_cubic_miter (
  input logic clk, rst_n, enable, in_valid, in_start, in_end, in_tail, out_ready,
  input logic [255:0] in_i, in_q
);
  wire [4:0] original_handshake, variant_handshake;
  wire [511:0] original_i, original_q, variant_i, variant_q;

  dsm_interp_x2_centered_cubic_vector #(
    .W(16), .LANES(16), .APPEND_TAIL_VECTOR(1'b0)
  ) original (
    .clk, .rst_n, .enable, .in_valid, .out_ready, .in_tail,
    .in_frame_start(in_start), .in_frame_end(in_end), .in_i_vec(in_i), .in_q_vec(in_q),
    .in_ready(original_handshake[0]), .out_valid(original_handshake[1]),
    .out_frame_start(original_handshake[2]), .out_frame_end(original_handshake[3]),
    .out_tail(original_handshake[4]), .out_i_vec(original_i), .out_q_vec(original_q)
  );

  thermo5_round22_cubic_variant #(
    .W(16), .LANES(16), .APPEND_TAIL_VECTOR(1'b0)
  ) variant (
    .clk, .rst_n, .enable, .in_valid, .out_ready, .in_tail,
    .in_frame_start(in_start), .in_frame_end(in_end), .in_i_vec(in_i), .in_q_vec(in_q),
    .in_ready(variant_handshake[0]), .out_valid(variant_handshake[1]),
    .out_frame_start(variant_handshake[2]), .out_frame_end(variant_handshake[3]),
    .out_tail(variant_handshake[4]), .out_i_vec(variant_i), .out_q_vec(variant_q)
  );

  a_count_and_valid_marker: assert property (@(posedge clk) disable iff (!rst_n)
      original.q_count == variant.q_count &&
      (original.q_count != 2 || original.q1_start == variant.q1_start));
  a_all_handshake_and_markers: assert property (@(posedge clk) disable iff (!rst_n)
      original_handshake == variant_handshake);
  // State/input equalities form a separate sequential proof cone. None uses
  // output payload equality or assumes any result of the output comparison.
  a_arithmetic_selectors_equal: assert property (@(posedge clk) disable iff (!rst_n)
      {original.can_emit_head, original.q0_start, original.same_frame_next} ==
      {variant.can_emit_head, variant.q0_start, variant.same_frame_next});
  a_history_equal: assert property (@(posedge clk) disable iff (!rst_n)
      {original.history_i, original.history_q} == {variant.history_i, variant.history_q});
  for (genvar lane=0; lane<16; lane++) begin : g_slot
    a_samples_equal: assert property (@(posedge clk) disable iff (!rst_n)
        {original.q0_i[lane], original.q0_q[lane], original.q1_i[lane], original.q1_q[lane]} ==
        {variant.q0_i[lane], variant.q0_q[lane], variant.q1_i[lane], variant.q1_q[lane]});
  end
  a_all_output_bits: assert property (@(posedge clk) disable iff (!rst_n)
      {original_i, original_q} == {variant_i, variant_q});
  c_divergent_invalid_marker: cover property (@(posedge clk) disable iff (!rst_n)
      original.q_count != 2 && original.q1_start && !variant.q1_start);
  c_observable_transfer: cover property (@(posedge clk) disable iff (!rst_n)
      original_handshake[1] && out_ready);
endmodule

`default_nettype wire
