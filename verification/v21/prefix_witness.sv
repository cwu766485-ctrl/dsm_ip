`timescale 1ns/1ps
// Auxiliary reachability witness using the actual candidate DUT under
// explicit full-load traffic. Arbitrary-stall control and SEC are separate.
module prefix_witness(input logic clk,rst_n);
  wire ready,valid;wire [63:0] data;
  tid32_ef1_prefix_gt_tx #(.EF1_IMPL(1)) dut(.clk(clk),.rst_n(rst_n),.in_valid(1'b1),.in_i_poly_vec({32{16'h0000}}),.in_q_poly_vec({32{16'h0000}}),.in_ready(ready),.gt_valid(valid),.gt_ready(1'b1),.gt_data(data));
  logic [6:0] advances;
  always_ff @(posedge clk or negedge rst_n) begin
    if(!rst_n) advances<=0;
    else if(dut.bank&&ready&&advances<127) advances<=advances+1'b1;
  end
  c_witness: cover property (@(posedge clk) rst_n && advances>=64 && valid && data!=64'h6666666666666666);
endmodule
