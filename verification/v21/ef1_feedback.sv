`timescale 1ns/1ps
`ifndef V21_SEC_IMPL
`define V21_SEC_IMPL 1
`endif
module ef1_feedback(input logic clk,rst_n,runtime_reset,in_valid,gt_ready,
                    input logic [511:0] i_vec,q_vec);
  localparam int IMPL=`V21_SEC_IMPL;
  wire rn=rst_n&&!runtime_reset;
  wire ready,valid;
  wire [63:0] data;
  if(IMPL==0) begin:g_a0
    tid32_cartesian_fs4_gt_tx dut(.clk(clk),.rst_n(rn),.in_valid(in_valid),
      .in_i_poly_vec(i_vec),.in_q_poly_vec(q_vec),.in_ready(ready),
      .gt_valid(valid),.gt_ready(gt_ready),.gt_data(data));
    a_bank_atomic: assert property (@(posedge clk) disable iff(!rn)
      dut.bank_enable=={8{dut.bank_enable[0]}});
    for(genvar b=0;b<8;b++) begin:g_bank
      a_i_equal: assert property (@(posedge clk) disable iff(!rn)
        dut.v_i_feedback_local[b]==dut.v_i[31][15:0]);
      a_q_equal: assert property (@(posedge clk) disable iff(!rn)
        dut.v_q_feedback_local[b]==dut.v_q[31][15:0]);
    end
    for(genvar l=0;l<32;l++) begin:g_result
      a_i_update: assert property (@(posedge clk) disable iff(!rn)
        ready&&dut.bank_enable[l/4] |=> dut.v_i[l]==$past(dut.a_i[l][31]+{1'b0,dut.v_i_feedback_local[l/4]}));
      a_q_update: assert property (@(posedge clk) disable iff(!rn)
        ready&&dut.bank_enable[l/4] |=> dut.v_q[l]==$past(dut.a_q[l][31]+{1'b0,dut.v_q_feedback_local[l/4]}));
      a_hold: assert property (@(posedge clk) disable iff(!rn)
        !(ready&&dut.bank_enable[l/4]) |=> $stable(dut.v_i[l])&&$stable(dut.v_q[l]));
    end
  end else begin:g_candidate
    localparam int D=IMPL==2?8:2;
    tid32_ef1_prefix_gt_tx #(.EF1_IMPL(IMPL)) dut(.clk(clk),.rst_n(rn),.in_valid(in_valid),
      .in_i_poly_vec(i_vec),.in_q_poly_vec(q_vec),.in_ready(ready),
      .gt_valid(valid),.gt_ready(gt_ready),.gt_data(data));
    for(genvar a=0;a<2;a++) begin:g_axis
      a_residual_equal: assert property (@(posedge clk) disable iff(!rn)
        dut.residual[a]==dut.v[a][31][15:0]);
      a_residual_update: assert property (@(posedge clk) disable iff(!rn)
        ready&&dut.bank |=> dut.residual[a]==$past(dut.stage[D-1][a][31][15:0]+dut.residual[a]));
      a_residual_hold: assert property (@(posedge clk) disable iff(!rn)
        !(ready&&dut.bank) |=> $stable(dut.residual[a]));
      for(genvar l=0;l<32;l++) begin:g_result
        a_update: assert property (@(posedge clk) disable iff(!rn)
          ready&&dut.bank |=> dut.v[a][l]==$past(dut.stage[D-1][a][l]+{1'b0,dut.residual[a]}));
        a_hold: assert property (@(posedge clk) disable iff(!rn)
          !(ready&&dut.bank) |=> $stable(dut.v[a][l]));
      end
    end
  end
endmodule
