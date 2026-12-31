`timescale 1ns/1ps
`ifndef V21_SEC_IMPL
`define V21_SEC_IMPL 1
`endif
// Compare the actual registered prefix and residual update against a scalar
// integer accumulation model. No candidate intermediate prefix is reused.
module prefix_math(input logic clk,rst_n,runtime_reset,in_valid,gt_ready,
                   input logic [511:0] i_vec,q_vec);
  localparam int D = `V21_SEC_IMPL == 2 ? 8 : 2;
  wire rn = rst_n && !runtime_reset;
  wire ready,valid;
  wire [63:0] data;
  tid32_ef1_prefix_gt_tx #(.EF1_IMPL(`V21_SEC_IMPL)) dut(.clk(clk),.rst_n(rn),.in_valid(in_valid),
    .in_i_poly_vec(i_vec),.in_q_poly_vec(q_vec),.in_ready(ready),.gt_valid(valid),.gt_ready(gt_ready),.gt_data(data));
  logic [511:0] captured[2];
  logic pending;
  logic [16:0] prefix_ref[0:D-1][2][32];
  logic [16:0] accum_ref[2][32];
  logic [15:0] remainder_ref[2];
  always_ff @(posedge clk or negedge rn) begin
    if(!rn) begin
      pending<=0;
      foreach(captured[a]) captured[a]<='0;
      foreach(prefix_ref[s,a,l]) prefix_ref[s][a][l]<='0;
      foreach(accum_ref[a,l]) accum_ref[a][l]<='0;
      foreach(remainder_ref[a]) remainder_ref[a]<='0;
    end else if(ready) begin
      pending<=in_valid;
      captured[0]<=i_vec;captured[1]<=q_vec;
      if(pending) begin
        for(int a=0;a<2;a++) begin
          logic [16:0] sum;
          sum=0;
          for(int l=0;l<32;l++) begin
            sum=sum+{1'b0,captured[a][16*l+:16]^16'h8000};
            prefix_ref[0][a][l]<=sum;
            accum_ref[a][l]<=prefix_ref[D-1][a][l]+{1'b0,remainder_ref[a]};
          end
          remainder_ref[a]<=prefix_ref[D-1][a][31][15:0]+remainder_ref[a];
        end
        for(int s=1;s<D;s++) foreach(captured[a]) for(int l=0;l<32;l++) prefix_ref[s][a][l]<=prefix_ref[s-1][a][l];
      end
    end
  end
  for(genvar a=0;a<2;a++) begin : g_axis
    a_residue: assert property (@(posedge clk) disable iff(!rn) dut.residual[a]==remainder_ref[a]);
    for(genvar l=0;l<32;l++) begin : g_lane
      a_prefix: assert property (@(posedge clk) disable iff(!rn) dut.stage[D-1][a][l]==prefix_ref[D-1][a][l]);
      a_value: assert property (@(posedge clk) disable iff(!rn) dut.v[a][l]==accum_ref[a][l]);
    end
  end
endmodule
