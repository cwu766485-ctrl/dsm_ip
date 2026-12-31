`timescale 1ns/1ps
// Standalone research core. Fixed external accepted-word timing mirrors EF1.
module v20_prefix_core #(parameter int K=2, G=0)(
 input logic clk,rst_n,in_valid,input logic [511:0] in_i_poly_vec,in_q_poly_vec,
 output logic in_ready,gt_valid,input logic gt_ready,output logic [63:0] gt_data);
 localparam int D=G!=0?2:K==0?32:(31+K-1)/K;
 localparam int PAD=32-D;
 logic [511:0] pipe_i,pipe_q;
 logic bank,tid_valid;
 logic [16:0] stage[0:D-1][0:1][0:31];
 logic [15:0] residual[0:1];
 logic [16:0] v[0:1][0:31];
 logic [63:0] raw,pad_word[0:PAD];
 logic tid_ready;
 assign in_ready=tid_ready;
 always_ff @(posedge clk or negedge rst_n) begin
  if(!rst_n) begin pipe_i<='0;pipe_q<='0;bank<=0;tid_valid<=0;end
  else if(tid_ready) begin pipe_i<=in_i_poly_vec;pipe_q<=in_q_poly_vec;bank<=in_valid;tid_valid<=bank;end
 end
 for(genvar s=0;s<D;s++) begin: g_s
  logic [16:0] next_value[0:1][0:31];
  always_comb begin
   for(int a=0;a<2;a++) begin
    for(int l=0;l<32;l++) begin
     if(s==0) next_value[a][l]={1'b0,(a==0?pipe_i[l*16+:16]:pipe_q[l*16+:16])^16'h8000};
     else next_value[a][l]=stage[s-1][a][l];
    end
    if(G!=0) begin
     if(s==0) begin
      for(int l=1;l<32;l++) if(l%G!=0) next_value[a][l]=next_value[a][l]+next_value[a][l-1];
     end else begin
      // Exclusive offset of preceding groups, using previous-level group totals.
      for(int l=0;l<32;l++) begin
       for(int t=G-1;t<((l/G)*G);t+=G) next_value[a][l]=next_value[a][l]+stage[s-1][a][t];
      end
     end
    end else if(K==0) begin
     if(s>0) next_value[a][s]=next_value[a][s]+next_value[a][s-1];
    end else begin
     for(int l=1;l<32;l++) if(l>s*K && l<=(s+1)*K) next_value[a][l]=next_value[a][l]+next_value[a][l-1];
    end
`ifdef V20_MUTATION
    if($test$plusargs("FAULT_GROUP") && G!=0 && s==1) next_value[a][G]=next_value[a][G]+1;
    if($test$plusargs("FAULT_SIGN") && s==0) next_value[a][0][16]=next_value[a][0][15];
`endif
   end
  end
  always_ff @(posedge clk or negedge rst_n) begin
   if(!rst_n) for(int a=0;a<2;a++) for(int l=0;l<32;l++) stage[s][a][l]<='0;
   else if(bank && (tid_ready
`ifdef V20_MUTATION
    || $test$plusargs("FAULT_STALL")
`endif
   )) for(int a=0;a<2;a++) for(int l=0;l<32;l++) stage[s][a][l]<=next_value[a][l];
  end
 end
 always_ff @(posedge clk or negedge rst_n) begin
  if(!rst_n) begin
   for(int a=0;a<2;a++) begin residual[a]<='0;for(int l=0;l<32;l++) v[a][l]<='0;end
  end else if(tid_ready && bank) begin
   for(int a=0;a<2;a++) begin
    for(int l=0;l<32;l++) v[a][l]<=stage[D-1][a][l]+{1'b0,residual[a]};
    residual[a]<=stage[D-1][a][31][15:0]+residual[a];
   end
  end
 end
 always_comb begin
  for(int l=0;l<32;l++) begin
   raw[2*l]=v[0][l][16]^(l==0?1'b0:v[0][l-1][16])^(l%2!=0);
   raw[2*l+1]=v[1][l][16]^(l==0?1'b0:v[1][l-1][16])^(l%2==0);
  end
`ifdef V20_MUTATION
  if($test$plusargs("FAULT_Q")) raw[1]=~raw[1];
`endif
 end
 assign pad_word[0]=raw;
 for(genvar p=1;p<=PAD;p++) begin:g_pad
  always_ff @(posedge clk or negedge rst_n) begin
   if(!rst_n) pad_word[p]<=64'h6666666666666666;
   else if(tid_ready && bank) pad_word[p]<=pad_word[p-1];
  end
 end
 gt_tx_raw64_boundary u_boundary(.clk(clk),.rst_n(rst_n),.in_valid(tid_valid),.in_ready(tid_ready),.in_data(pad_word[PAD]),.gt_valid(gt_valid),.gt_ready(gt_ready),.gt_data(gt_data));
endmodule

module v20_prefix_four #(parameter int K=2,G=0,STEP=7168)(
 input logic clk,rst_n,in_valid,input logic [511:0] in_i_poly_vec,in_q_poly_vec,
 output logic in_ready,output logic [3:0] pa_valid,input logic [3:0] pa_ready,output wire [63:0] pa_data[0:3]);
 wire [3:0] ready;
 assign in_ready=&ready;
 function automatic logic [15:0] sat(input logic signed [15:0] x,input integer offset);
  integer full; full=$signed(x)+offset; return full>32767?16'h7fff:full< -32768?16'h8000:full[15:0];
 endfunction
 for(genvar b=0;b<4;b++) begin:g_branch
  wire [511:0] i_vec,q_vec;
  for(genvar l=0;l<32;l++) begin:g_lane
   assign i_vec[16*l+:16]=sat(in_i_poly_vec[16*l+:16],(3-2*b)*STEP);
   assign q_vec[16*l+:16]=sat(in_q_poly_vec[16*l+:16],(3-2*b)*STEP);
  end
  v20_prefix_core #(.K(K),.G(G)) u_core(.clk(clk),.rst_n(rst_n),.in_valid(in_valid&&in_ready),.in_i_poly_vec(i_vec),.in_q_poly_vec(q_vec),.in_ready(ready[b]),.gt_valid(pa_valid[b]),.gt_ready(&pa_ready),.gt_data(pa_data[b]));
 end
endmodule
