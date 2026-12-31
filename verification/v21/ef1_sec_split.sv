`timescale 1ns/1ps
module ef1_sec_split(input logic clk,rst_n,runtime_reset,in_valid,gt_ready,
                     input logic [511:0] i_vec,q_vec);
  wire rn=rst_n&&!runtime_reset;
  wire ar,av,br,bv;
  wire [63:0] ad,bd;
  tid32_cartesian_fs4_gt_tx ref_dut(.clk(clk),.rst_n(rn),.in_valid(in_valid),.in_i_poly_vec(i_vec),.in_q_poly_vec(q_vec),.in_ready(ar),.gt_valid(av),.gt_ready(gt_ready),.gt_data(ad));
  tid32_ef1_prefix_gt_tx #(.EF1_IMPL(1)) cand_dut(.clk(clk),.rst_n(rn),.in_valid(in_valid),.in_i_poly_vec(i_vec),.in_q_poly_vec(q_vec),.in_ready(br),.gt_valid(bv),.gt_ready(gt_ready),.gt_data(bd));
  for(genvar i=0;i<64;i++) begin : g_bit
    a_bit: assert property (@(posedge clk) disable iff(!rn) av |-> ad[i]==bd[i]);
  end
  logic [6:0] advances;
  always_ff @(posedge clk or negedge rn) begin
    if(!rn) advances<=0;
    else if(ref_dut.tid_ready && ref_dut.bank_enable[0] && advances<127) advances<=advances+1'b1;
  end
  c_64_advances: cover property (@(posedge clk) rn && advances>=64 && av && ad[0]);
endmodule
