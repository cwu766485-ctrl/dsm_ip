`timescale 1ns/1ps
`ifndef V21_SEC_IMPL
`define V21_SEC_IMPL 1
`endif
// Structural arithmetic proof obligations on actual generated comb cutpoints.
// These establish each local recurrence; complete external SEC is separate.
module prefix_local(input logic clk,rst_n,runtime_reset,in_valid,gt_ready,
                    input logic [511:0] i_vec,q_vec);
  localparam int IMPL=`V21_SEC_IMPL;
  localparam int D=IMPL==2?8:2;
  wire rn=rst_n&&!runtime_reset;
  wire ready,valid;
  wire [63:0] data;
  tid32_ef1_prefix_gt_tx #(.EF1_IMPL(IMPL)) dut(.clk(clk),.rst_n(rn),.in_valid(in_valid),.in_i_poly_vec(i_vec),.in_q_poly_vec(q_vec),.in_ready(ready),.gt_valid(valid),.gt_ready(gt_ready),.gt_data(data));
  for(genvar a=0;a<2;a++) begin:g_axis
    for(genvar l=0;l<32;l++) begin:g_lane
      wire [16:0] z={1'b0,(a==0?dut.pipe_i[16*l+:16]:dut.pipe_q[16*l+:16])^16'h8000};
      if(IMPL==1) begin:g_group
        if(l%8==0) begin:g_first
          a_init: assert property (@(posedge clk) dut.g_s[0].next_value[a][l]==z);
        end else begin:g_follow
          a_local: assert property (@(posedge clk) dut.g_s[0].next_value[a][l]==17'(dut.g_s[0].next_value[a][l-1]+z));
        end
        logic [16:0] total;
        always_comb begin
          total=dut.stage[0][a][l];
          for(int g=0;g<l/8;g++) total=total+dut.stage[0][a][8*g+7];
        end
        a_offset: assert property (@(posedge clk) dut.g_s[1].next_value[a][l]==total);
      end else if(IMPL==2) begin:g_compact
        for(genvar s=0;s<D;s++) begin:g_stage
          wire [16:0] input_value;
          if(s==0) assign input_value=z;
          else assign input_value=dut.stage[s-1][a][l];
          if(l>s*4 && l<=(s+1)*4) begin:g_add
            a_step: assert property (@(posedge clk) dut.g_s[s].next_value[a][l]==17'(input_value+dut.g_s[s].next_value[a][l-1]));
          end else begin:g_copy
            a_copy: assert property (@(posedge clk) dut.g_s[s].next_value[a][l]==input_value);
          end
        end
      end else begin:g_balanced
        for(genvar s=0;s<2;s++) begin:g_stage
          localparam int LEVELS=s==0?3:2;
          for(genvar j=0;j<LEVELS;j++) begin:g_stride
            localparam int STRIDE=1<<(j+(s==0?0:3));
            if(l>=STRIDE) begin:g_add
              a_stride: assert property (@(posedge clk) dut.g_s[s].g_balanced.level[j+1][a][l]==17'(dut.g_s[s].g_balanced.level[j][a][l]+dut.g_s[s].g_balanced.level[j][a][l-STRIDE]));
            end else begin:g_copy
              a_copy: assert property (@(posedge clk) dut.g_s[s].g_balanced.level[j+1][a][l]==dut.g_s[s].g_balanced.level[j][a][l]);
            end
          end
        end
      end
      a_value_update: assert property (@(posedge clk) disable iff(!rn) dut.bank && dut.tid_ready |=> dut.v[a][l]==$past(17'(dut.stage[D-1][a][l]+{1'b0,dut.residual[a]})));
    end
    a_res_update: assert property (@(posedge clk) disable iff(!rn) dut.bank && dut.tid_ready |=> dut.residual[a]==$past(16'(dut.stage[D-1][a][31][15:0]+dut.residual[a])));
  end
endmodule
