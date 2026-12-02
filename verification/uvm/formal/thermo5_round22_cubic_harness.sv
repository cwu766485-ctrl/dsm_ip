`timescale 1ns/1ps
`default_nettype none

// Local Stage-2 interface model. Markers and source stalls obey ready/valid.
// A frame has at least two real vectors and terminates with a tail vector.
module thermo5_round22_cubic_harness (
  input logic clk, rst_n, offer, close_frame, out_ready,
  input logic [255:0] in_i, in_q
);
  logic first_edge, held;
  typedef enum logic [1:0] {FIRST, SECOND, BODY, TAIL} frame_state_t;
  frame_state_t state;
  wire in_valid = first_edge && (offer || held);
  wire in_start = state == FIRST;
  wire in_tail = state == TAIL;
  wire in_ready;
  wire out_valid, out_start, out_end, out_tail;
  wire [511:0] out_i, out_q;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      first_edge <= 0;
      held <= 0;
      state <= FIRST;
    end else begin
      first_edge <= 1;
      held <= in_valid && !in_ready;
      if (in_valid && in_ready) begin
        case (state)
          FIRST: state <= SECOND;
          SECOND, BODY: state <= close_frame ? TAIL : BODY;
          TAIL: state <= FIRST;
        endcase
      end
    end
  end
  as_payload_stable: assume property (@(posedge clk) disable iff (!rst_n)
      in_valid && !in_ready |=> $stable({in_i, in_q}));

  dsm_interp_x2_centered_cubic_vector #(
    .W(16), .LANES(16), .APPEND_TAIL_VECTOR(1'b0)
  ) dut (
    .clk, .rst_n, .enable(1'b1),
    .in_valid, .in_ready, .in_frame_start(in_start),
    .in_frame_end(in_tail), .in_tail, .in_i_vec(in_i), .in_q_vec(in_q),
    .out_valid, .out_frame_start(out_start), .out_frame_end(out_end),
    .out_tail, .out_ready, .out_i_vec(out_i), .out_q_vec(out_q)
  );

  wire target = dut.q_count != 2 && dut.q1_start;
  a_c3_local: assert property (@(posedge clk) disable iff (!rst_n) !target);
  c_c3_local: cover property (@(posedge clk) disable iff (!rst_n) target);
  a_c3_pop_without_replacement: assert property (@(posedge clk) disable iff (!rst_n)
      dut.q_count == 2 && dut.q1_start && dut.pop_head && !dut.push_input
      |=> dut.q_count == 1 && dut.q0_start && dut.q1_start);
  c_c3_pop_without_replacement: cover property (@(posedge clk) disable iff (!rst_n)
      dut.q_count == 2 && dut.q1_start && dut.pop_head && !dut.push_input
      ##1 target);
  c_frame_stall: cover property (@(posedge clk) disable iff (!rst_n)
      out_valid && out_start && !out_ready);
  c_frame_end: cover property (@(posedge clk) disable iff (!rst_n)
      out_valid && out_end && out_ready);
endmodule

`default_nettype wire
