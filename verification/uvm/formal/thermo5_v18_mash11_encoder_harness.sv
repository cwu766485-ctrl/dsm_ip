`timescale 1ns/1ps
`default_nettype none

module thermo5_v18_mash11_encoder_harness (
  input wire clk,
  input wire rst_n,
  input wire in_valid,
  input wire out_ready,
  input wire [63:0] in_stage1_data,
  input wire [63:0] in_stage2_data
);
  wire in_ready, out_valid;
  wire [63:0] out_pa_data [0:3];

  thermo5_mash_fourplane_encoder #(.CHANNELS(32)) dut (.*);

  for (genvar pos = 0; pos < 64; pos++) begin : g_bit
    localparam bit NEGATED = ((pos % 4) == 1 || (pos % 4) == 2);
    wire [3:0] canonical = {out_pa_data[3][pos], out_pa_data[2][pos],
                           out_pa_data[1][pos], out_pa_data[0][pos]} ^ {4{NEGATED}};
    a_valid_code_is_onehot: assert property (@(posedge clk) disable iff (!rst_n)
      out_valid |-> $onehot(canonical));
  end

  c_first_output: cover property (@(posedge clk) disable iff (!rst_n)
    in_valid && in_ready ##1 out_valid);
endmodule

`default_nettype wire
