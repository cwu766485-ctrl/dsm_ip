`timescale 1ns/1ps
`default_nettype none

module thermo5_v18_mash_companion_check #(parameter int CHANNELS=32) (
  input wire clk, rst_n, in_valid, in_ready,
  input wire [2*CHANNELS-1:0] stage1_input, stage1_output
);
  a_unused_companion_zero: assert property (@(posedge clk) disable iff (!rst_n)
    {stage1_input, stage1_output} == '0);
  c_payload_accepted: cover property (@(posedge clk) disable iff (!rst_n)
    in_valid && in_ready);
endmodule

bind thermo5_mash11_core thermo5_v18_mash_companion_check #(.CHANNELS(CHANNELS)) companion_check (
  .clk(clk), .rst_n(rst_n), .in_valid(in_valid), .in_ready(in_ready),
  .stage1_input(u_stage1.in_companion_data), .stage1_output(u_stage1.gt_companion_data)
);

`default_nettype wire
