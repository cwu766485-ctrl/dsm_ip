`timescale 1ns/1ps
`default_nettype none

module thermo5_v18_interp_profile #(
  parameter bit APPEND = 1'b1,
  parameter int LANES = APPEND ? 8 : 16
) (
  input wire clk, rst_n, enable, in_valid, out_ready, in_frame_start, in_frame_end, in_tail,
  input wire [16*LANES-1:0] in_i, in_q
);
  wire out_valid, out_tail, in_ready;
  dsm_interp_x2_centered_cubic_vector #(.LANES(LANES), .APPEND_TAIL_VECTOR(APPEND)) dut (
    .clk(clk), .rst_n(rst_n), .enable(enable), .in_valid(in_valid), .in_ready(in_ready),
    .in_frame_start(in_frame_start), .in_frame_end(in_frame_end), .in_tail(APPEND ? 1'b0 : in_tail),
    .in_i_vec(in_i), .in_q_vec(in_q), .out_valid(out_valid), .out_ready(out_ready),
    .out_i_vec(), .out_q_vec(), .out_frame_start(), .out_frame_end(), .out_tail(out_tail)
  );
  generate
    if (APPEND) begin : g_profile
      a_no_incoming_tail: assert property (@(posedge clk) disable iff (!rst_n)
        !dut.in_tail && !dut.q0_tail && !dut.q1_tail && !dut.drop_head_tail);
    end else begin : g_profile
      a_no_appended_tail: assert property (@(posedge clk) disable iff (!rst_n)
        !dut.tail_pending_q && !dut.tail_output && !dut.tail_fire && !out_tail);
    end
  endgenerate
  c_transfer: cover property (@(posedge clk) disable iff (!rst_n)
    in_valid && in_ready ##[1:8] out_valid && out_ready);
endmodule

`default_nettype wire
