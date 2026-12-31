`timescale 1ns/1ps
module v21_shadow #(parameter W=16,CHANNELS=32,STEP=7168,TIDSM_ORDER=1)(input wire clk,rst_n,in_valid,in_ready,input wire signed [CHANNELS*W-1:0] in_i_poly_vec,in_q_poly_vec,input wire [3:0] pa_valid,pa_ready,input wire [2*CHANNELS-1:0] pa_data[0:3]);
 wire ready;wire [3:0] valid;wire [2*CHANNELS-1:0] data[0:3];
 v21_a0_reference #(.W(W),.CHANNELS(CHANNELS),.STEP(STEP),.TIDSM_ORDER(TIDSM_ORDER)) reference_dut(.clk(clk),.rst_n(rst_n),.in_valid(in_valid),.in_ready(ready),.in_i_poly_vec(in_i_poly_vec),.in_q_poly_vec(in_q_poly_vec),.pa_valid(valid),.pa_ready(pa_ready),.pa_data(data));
 integer words=0,cycles=0;
 always @(posedge clk) if(rst_n) begin
  cycles++;if($isunknown({ready,in_ready,valid,pa_valid})||ready!==in_ready||valid!==pa_valid)$fatal(1,"V21_DIFF handshake cycle=%0d",cycles);
  for(int b=0;b<4;b++) if(valid[b] && ($isunknown({data[b],pa_data[b]}) || data[b]!==pa_data[b])) $fatal(1,"V21_DIFF data cycle=%0d b=%0d",cycles,b);
  if((&valid)&&(&pa_ready))words++;
 end
 final $display("V21_SHADOW words=%0d cycles=%0d",words,cycles);
endmodule
bind tid32_thermo5_fs4_multipa_tx v21_shadow #(.W(W),.CHANNELS(CHANNELS),.STEP(STEP),.TIDSM_ORDER(TIDSM_ORDER)) u_v21_shadow(.*);
