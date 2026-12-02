`timescale 1ns/1ps
`default_nettype none

// Round 23 Task 1: Control-Only Sequential Equivalence Miter for C3
// (dsm_interp_x2_centered_cubic_vector, Stage 2: W=16, LANES=16, APPEND_TAIL_VECTOR=0).
//
// Proves unboundedly (zero assumptions, exact product parameters) that:
//  1. Perturbing/clearing q1_start whenever q_count != 2 does not affect any
//     valid control signal, valid metadata, datapath MUX select, history
//     update trigger, tail control, or stored payload/history register.
//  2. Whenever Q1 becomes valid (q_count == 2), original.q1_start originates
//     strictly from the legal input transaction (in_frame_start), never from
//     stale invalid-slot state.
//  3. Compositional output equivalence: because out_i_vec / out_q_vec is a
//     pure combinational function of (can_emit_head, q0_start, same_frame_next,
//     tail_output, history_i/q, q0_i/q, q1_i/q) and both instances share
//     identical combinational arithmetic, proving all inputs to that function
//     unboundedly equal implies unbounded valid output equivalence.
//
// NOTE: This supports an INVALID_SLOT_OBSERVATIONAL_IRRELEVANCE waiver
// candidate — NOT an unreachability claim (c_c3_bin_hit_on_original proves
// q_count != 2 && q1_start is locally reachable).
module thermo5_round23_c3_ctrl_miter (
  input logic         clk,
  input logic         rst_n,
  input logic         enable,
  input logic         in_valid,
  input logic         in_frame_start,
  input logic         in_frame_end,
  input logic         in_tail,
  input logic         out_ready,
  input logic         perturb_invalid_q1_start,
  input logic [255:0] in_i_vec,
  input logic [255:0] in_q_vec
);
  wire logic [4:0] orig_io, norm_io, pert_io;
  wire logic [511:0] orig_out_i, orig_out_q;
  wire logic [511:0] norm_out_i, norm_out_q;
  wire logic [511:0] pert_out_i, pert_out_q;

  dsm_interp_x2_centered_cubic_vector #(
    .W(16), .LANES(16), .APPEND_TAIL_VECTOR(1'b0)
  ) orig (
    .clk(clk), .rst_n(rst_n), .enable(enable),
    .in_valid(in_valid), .in_ready(orig_io[0]),
    .in_frame_start(in_frame_start), .in_frame_end(in_frame_end), .in_tail(in_tail),
    .in_i_vec(in_i_vec), .in_q_vec(in_q_vec),
    .out_valid(orig_io[1]), .out_frame_start(orig_io[2]),
    .out_frame_end(orig_io[3]), .out_tail(orig_io[4]),
    .out_ready(out_ready), .out_i_vec(orig_out_i), .out_q_vec(orig_out_q)
  );

  // Variant 1: Normalized model (clears q1_start whenever q_count != 2)
  thermo5_r23_cubic_norm #(
    .W(16), .LANES(16), .APPEND_TAIL_VECTOR(1'b0)
  ) norm (
    .clk(clk), .rst_n(rst_n), .enable(enable),
    .in_valid(in_valid), .in_ready(norm_io[0]),
    .in_frame_start(in_frame_start), .in_frame_end(in_frame_end), .in_tail(in_tail),
    .in_i_vec(in_i_vec), .in_q_vec(in_q_vec),
    .out_valid(norm_io[1]), .out_frame_start(norm_io[2]),
    .out_frame_end(norm_io[3]), .out_tail(norm_io[4]),
    .out_ready(out_ready), .out_i_vec(norm_out_i), .out_q_vec(norm_out_q)
  );

  // Variant 2: Arbitrary-perturbation model (drives q1_start with a free
  // unconstrained bit whenever q_count transitions to != 2)
  thermo5_r23_cubic_pert #(
    .W(16), .LANES(16), .APPEND_TAIL_VECTOR(1'b0)
  ) pert (
    .clk(clk), .rst_n(rst_n), .enable(enable),
    .in_valid(in_valid), .in_ready(pert_io[0]),
    .in_frame_start(in_frame_start), .in_frame_end(in_frame_end), .in_tail(in_tail),
    .perturb_invalid_q1_start(perturb_invalid_q1_start),
    .in_i_vec(in_i_vec), .in_q_vec(in_q_vec),
    .out_valid(pert_io[1]), .out_frame_start(pert_io[2]),
    .out_frame_end(pert_io[3]), .out_tail(pert_io[4]),
    .out_ready(out_ready), .out_i_vec(pert_out_i), .out_q_vec(pert_out_q)
  );

  // 1. Valid queue state & marker equivalence (orig == norm == pert)
  a_queue_ctrl_eq_norm: assert property (@(posedge clk) disable iff (!rst_n)
    orig.q_count == norm.q_count &&
    orig.q0_start == norm.q0_start &&
    orig.q0_end == norm.q0_end &&
    orig.q0_tail == norm.q0_tail &&
    orig.q1_end == norm.q1_end &&
    orig.q1_tail == norm.q1_tail &&
    orig.tail_pending_q == norm.tail_pending_q &&
    (orig.q_count != 2'd2 || orig.q1_start == norm.q1_start));

  a_queue_ctrl_eq_pert: assert property (@(posedge clk) disable iff (!rst_n)
    orig.q_count == pert.q_count &&
    orig.q0_start == pert.q0_start &&
    orig.q0_end == pert.q0_end &&
    orig.q0_tail == pert.q0_tail &&
    orig.q1_end == pert.q1_end &&
    orig.q1_tail == pert.q1_tail &&
    orig.tail_pending_q == pert.tail_pending_q &&
    (orig.q_count != 2'd2 || orig.q1_start == pert.q1_start));

  // 2. When Q1 becomes valid (transition from q_count != 2 to q_count == 2),
  //    q1_start strictly equals the legal input in_frame_start from that push.
  a_q1_reload_from_legal_input: assert property (@(posedge clk) disable iff (!rst_n)
    (orig.q_count != 2'd2) ##1 (orig.q_count == 2'd2) |->
      ($past(enable && in_valid && orig.in_ready) &&
       (orig.q1_start == $past(in_frame_start))));

  // 3. All I/O handshakes and valid metadata equal
  a_io_ctrl_and_meta_eq: assert property (@(posedge clk) disable iff (!rst_n)
    (orig_io == norm_io) && (orig_io == pert_io));

  // 4. Every datapath MUX select, history-update trigger, and tail control equal
  a_datapath_mux_and_hist_ctrl_eq: assert property (@(posedge clk) disable iff (!rst_n)
    ({orig.can_emit_head, orig.same_frame_next, orig.next_is_boundary,
      orig.head_final, orig.drop_head_tail, orig.pop_head, orig.push_input,
      orig.tail_output, orig.tail_fire} ==
     {norm.can_emit_head, norm.same_frame_next, norm.next_is_boundary,
      norm.head_final, norm.drop_head_tail, norm.pop_head, norm.push_input,
      norm.tail_output, norm.tail_fire}) &&
    ({orig.can_emit_head, orig.same_frame_next, orig.next_is_boundary,
      orig.head_final, orig.drop_head_tail, orig.pop_head, orig.push_input,
      orig.tail_output, orig.tail_fire} ==
     {pert.can_emit_head, pert.same_frame_next, pert.next_is_boundary,
      pert.head_final, pert.drop_head_tail, pert.pop_head, pert.push_input,
      pert.tail_output, pert.tail_fire}));

  // 5. History registers and all 16 lanes of q0/q1 payload equal
  a_history_eq: assert property (@(posedge clk) disable iff (!rst_n)
    ({orig.history_i, orig.history_q} == {norm.history_i, norm.history_q}) &&
    ({orig.history_i, orig.history_q} == {pert.history_i, pert.history_q}));

  for (genvar lane = 0; lane < 16; lane++) begin : g_slot
    a_slot_payload_eq: assert property (@(posedge clk) disable iff (!rst_n)
      ({orig.q0_i[lane], orig.q0_q[lane], orig.q1_i[lane], orig.q1_q[lane]} ==
       {norm.q0_i[lane], norm.q0_q[lane], norm.q1_i[lane], norm.q1_q[lane]}) &&
      ({orig.q0_i[lane], orig.q0_q[lane], orig.q1_i[lane], orig.q1_q[lane]} ==
       {pert.q0_i[lane], pert.q0_q[lane], pert.q1_i[lane], pert.q1_q[lane]}));
  end

  // Non-vacuity and local reachability witness covers
  c_c3_bin_hit_on_orig: cover property (@(posedge clk) disable iff (!rst_n)
    orig.q_count != 2'd2 && orig.q1_start);
  c_divergent_invalid_slot: cover property (@(posedge clk) disable iff (!rst_n)
    orig.q_count != 2'd2 && orig.q1_start && !norm.q1_start);
  c_q1_reloaded_after_diverge: cover property (@(posedge clk) disable iff (!rst_n)
    (orig.q_count != 2'd2 && orig.q1_start && !norm.q1_start) ##[1:4]
    (orig.q_count == 2'd2 && orig.q1_start == norm.q1_start));
  c_observable_transfer: cover property (@(posedge clk) disable iff (!rst_n)
    orig_io[1] && out_ready);
endmodule

`default_nettype wire
