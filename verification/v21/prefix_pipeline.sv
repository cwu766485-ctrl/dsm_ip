`timescale 1ns/1ps
`ifndef V21_SEC_IMPL
`define V21_SEC_IMPL 1
`endif
module prefix_pipeline(input logic clk,rst_n,runtime_reset,in_valid,gt_ready,
                       input logic [511:0] i_vec,q_vec);
  localparam int IMPL=`V21_SEC_IMPL;
  localparam int D=IMPL==2?8:2;
  localparam int PAD=32-D;
  wire rn=rst_n&&!runtime_reset;
  wire ready,valid;wire [63:0] data;
  tid32_ef1_prefix_gt_tx #(.EF1_IMPL(IMPL)) dut(.clk(clk),.rst_n(rn),.in_valid(in_valid),.in_i_poly_vec(i_vec),.in_q_poly_vec(q_vec),.in_ready(ready),.gt_valid(valid),.gt_ready(gt_ready),.gt_data(data));
  a_bank: assert property (@(posedge clk) disable iff(!rn) ready |=> dut.bank==$past(in_valid));
  a_tid_valid: assert property (@(posedge clk) disable iff(!rn) ready |=> dut.tid_valid==$past(dut.bank));
  a_pipe_input: assert property (@(posedge clk) disable iff(!rn) ready |=> dut.pipe_i==$past(i_vec) && dut.pipe_q==$past(q_vec));
  for(genvar s=0;s<D;s++) begin:g_stage
    for(genvar a=0;a<2;a++) begin:g_axis
      for(genvar l=0;l<32;l++) begin:g_lane
        a_update: assert property (@(posedge clk) disable iff(!rn) dut.bank&&ready |=> dut.stage[s][a][l]==$past(dut.g_s[s].next_value[a][l]));
        a_hold: assert property (@(posedge clk) disable iff(!rn) !(dut.bank&&ready) |=> $stable(dut.stage[s][a][l]));
        if(IMPL==3) begin:g_p2
          localparam int LEVELS=s==0?3:2;
          if(s==0) begin:g_input
            a_input: assert property (@(posedge clk) dut.g_s[s].g_balanced.level[0][a][l]=={1'b0,(a==0?dut.pipe_i[16*l+:16]:dut.pipe_q[16*l+:16])^16'h8000});
          end else begin:g_input
            a_input: assert property (@(posedge clk) dut.g_s[s].g_balanced.level[0][a][l]==dut.stage[s-1][a][l]);
          end
          a_cut: assert property (@(posedge clk) dut.g_s[s].next_value[a][l]==dut.g_s[s].g_balanced.level[LEVELS][a][l]);
        end
      end
    end
  end
  for(genvar p=1;p<=PAD;p++) begin:g_pad
    a_update: assert property (@(posedge clk) disable iff(!rn) dut.bank&&ready |=> dut.pad_word[p]==$past(dut.pad_word[p-1]));
    a_hold: assert property (@(posedge clk) disable iff(!rn) !(dut.bank&&ready) |=> $stable(dut.pad_word[p]));
  end
  for(genvar l=0;l<32;l++) begin:g_map
    if(l==0) begin:g_first
      a_i: assert property (@(posedge clk) dut.raw[2*l]==dut.v[0][l][16]);
      a_q: assert property (@(posedge clk) dut.raw[2*l+1]==!dut.v[1][l][16]);
    end else begin:g_rest
      a_i: assert property (@(posedge clk) dut.raw[2*l]==(dut.v[0][l][16]^dut.v[0][l-1][16]^(l%2!=0)));
      a_q: assert property (@(posedge clk) dut.raw[2*l+1]==(dut.v[1][l][16]^dut.v[1][l-1][16]^(l%2==0)));
    end
  end
endmodule
