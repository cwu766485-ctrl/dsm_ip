`timescale 1ns/1ps
`ifndef V21_SEC_IMPL
`define V21_SEC_IMPL 1
`endif
module ef1_sec(input logic clk, rst_n, runtime_reset, in_valid, gt_ready,
               input logic [511:0] i_vec, q_vec);
  wire dut_rst_n = rst_n && !runtime_reset;
  wire ar, av, br, bv;
  wire [63:0] ad, bd;
  tid32_cartesian_fs4_gt_tx ref_dut(.clk(clk), .rst_n(dut_rst_n), .in_valid(in_valid),
    .in_i_poly_vec(i_vec), .in_q_poly_vec(q_vec), .in_ready(ar), .gt_valid(av), .gt_ready(gt_ready), .gt_data(ad));
  tid32_ef1_prefix_gt_tx #(.EF1_IMPL(`V21_SEC_IMPL)) cand_dut(.clk(clk), .rst_n(dut_rst_n), .in_valid(in_valid),
    .in_i_poly_vec(i_vec), .in_q_poly_vec(q_vec), .in_ready(br), .gt_valid(bv), .gt_ready(gt_ready), .gt_data(bd));
  // Both DUTs receive identical freely chosen input and readiness. No DUT
  // output is constrained to agree with the other one.
  a_ready: assert property (@(posedge clk) disable iff(!dut_rst_n) ar == br);
  a_valid: assert property (@(posedge clk) disable iff(!dut_rst_n) av == bv);
  a_payload: assert property (@(posedge clk) disable iff(!dut_rst_n) av |-> ad == bd);
  a_stall: assert property (@(posedge clk) disable iff(!dut_rst_n) bv && !gt_ready |=> bv && $stable(bd));
  logic [6:0] accepted;
  always_ff @(posedge clk or negedge dut_rst_n) begin
    if(!dut_rst_n) accepted<=0;
    else if(in_valid && ar && accepted<127) accepted<=accepted+1'b1;
  end
  c_nonzero_64: cover property (@(posedge clk) dut_rst_n && accepted>=64 && av && ad!=64'h6666666666666666);
  c_stall_release: cover property (@(posedge clk) disable iff(!dut_rst_n) (av && !gt_ready)[*7] ##1 (av && gt_ready));
  c_reset_stall: cover property (@(posedge clk) dut_rst_n && av && !gt_ready ##1 runtime_reset ##1 dut_rst_n);
endmodule
