`timescale 1ns/1ps
module a0_pipeline(input logic clk,rst_n,runtime_reset,in_valid,gt_ready,
                   input logic [511:0] i_vec,q_vec);
  wire rn=rst_n&&!runtime_reset;
  wire ready,valid;
  wire [63:0] data;
  tid32_cartesian_fs4_gt_tx dut(.clk(clk),.rst_n(rn),.in_valid(in_valid),
    .in_i_poly_vec(i_vec),.in_q_poly_vec(q_vec),.in_ready(ready),
    .gt_valid(valid),.gt_ready(gt_ready),.gt_data(data));
  a_input: assert property (@(posedge clk) disable iff(!rn)
    ready |=> dut.in_i_pipe==$past(i_vec)&&dut.in_q_pipe==$past(q_vec));
  a_bank: assert property (@(posedge clk) disable iff(!rn)
    ready |=> dut.bank_enable=={8{$past(in_valid)}});
  a_valid: assert property (@(posedge clk) disable iff(!rn)
    ready |=> dut.tid_valid==$past(dut.bank_enable[0]));
  for(genvar q=0;q<32;q++) begin:g_stage
    for(genvar b=0;b<8;b++) begin:g_bank
      wire [135:0] actual,expected;
      for(genvar l=0;l<4;l++) begin:g_lane
        localparam int P=4*b+l;
        assign actual[34*l+:34]={dut.a_i[P][q],dut.a_q[P][q]};
        if(q==0) begin:g_input
          assign expected[34*l+:34]={{1'b0,dut.in_i_pipe[16*P+:16]^16'h8000},
                                    {1'b0,dut.in_q_pipe[16*P+:16]^16'h8000}};
        end else if(P==q) begin:g_add
          wire [16:0] exp_i=dut.a_i[P-1][q-1]+dut.a_i[P][q-1];
          wire [16:0] exp_q=dut.a_q[P-1][q-1]+dut.a_q[P][q-1];
          assign expected[34*l+:34]={exp_i,exp_q};
        end else begin:g_copy
          assign expected[34*l+:34]={dut.a_i[P][q-1],dut.a_q[P][q-1]};
        end
      end
      a_update: assert property (@(posedge clk) disable iff(!rn)
        ready&&dut.bank_enable[b] |=> actual==$past(expected));
      a_hold: assert property (@(posedge clk) disable iff(!rn)
        !(ready&&dut.bank_enable[b]) |=> $stable(actual));
    end
  end
endmodule
