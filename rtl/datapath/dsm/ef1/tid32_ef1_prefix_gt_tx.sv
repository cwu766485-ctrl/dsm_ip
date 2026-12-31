`timescale 1ns/1ps
// Compile-time EF1 prefix datapath. External timing matches the frozen A0 core.
module tid32_ef1_prefix_gt_tx #(parameter int EF1_IMPL=1)(
 input logic clk,rst_n,in_valid,input logic [511:0] in_i_poly_vec,in_q_poly_vec,
 output logic in_ready,gt_valid,input logic gt_ready,output logic [63:0] gt_data);
 // The grouped and balanced implementations share a two-stage wide path.
 localparam int D = EF1_IMPL == 2 ? 8 : 2;
 initial begin
   if (EF1_IMPL < 1 || EF1_IMPL > 3) $fatal(1, "Invalid EF1 prefix implementation");
`ifndef THERMO5_V21_ALLOW_P2
   if (EF1_IMPL == 3) $fatal(1, "P2 requires a research build");
`endif
 end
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
  localparam int PREVIOUS = s == 0 ? 0 : s-1;
  logic [16:0] next_value[0:1][0:31];
  if (EF1_IMPL == 3) begin : g_balanced
   // Each stride reads exclusively from the previous combinational layer.
   localparam int LEVELS = s == 0 ? 3 : 2;
   wire [16:0] level [0:LEVELS][0:1][0:31];
   for (genvar a=0; a<2; a++) begin : g_axis
    for (genvar l=0; l<32; l++) begin : g_lane
     if (s == 0) begin : g_input
      assign level[0][a][l] = {1'b0, (a==0 ? pipe_i[l*16+:16] : pipe_q[l*16+:16]) ^ 16'h8000};
     end else begin : g_previous
      assign level[0][a][l] = stage[PREVIOUS][a][l];
     end
     for (genvar j=0; j<LEVELS; j++) begin : g_stride
      localparam int STRIDE = 1 << (j + (s==0 ? 0 : 3));
      if (l >= STRIDE)
       assign level[j+1][a][l] = level[j][a][l] + level[j][a][l-STRIDE];
      else
       assign level[j+1][a][l] = level[j][a][l];
     end
     assign next_value[a][l] = level[LEVELS][a][l];
    end
   end
  end else begin : g_grouped_or_compact
   always_comb begin
    for (int a=0; a<2; a++) begin
     for (int l=0; l<32; l++) begin
      if (s==0) next_value[a][l]={1'b0,(a==0?pipe_i[l*16+:16]:pipe_q[l*16+:16])^16'h8000};
      else next_value[a][l]=stage[PREVIOUS][a][l];
     end
     if (EF1_IMPL==1) begin
      if (s==0) begin
       for (int l=1; l<32; l++) if (l%8!=0) next_value[a][l]=next_value[a][l]+next_value[a][l-1];
      end else begin
       for (int l=0; l<32; l++)
        for (int t=7; t<((l/8)*8); t+=8) next_value[a][l]=next_value[a][l]+stage[PREVIOUS][a][t];
      end
     end else begin
      for (int l=1; l<32; l++) if (l>s*4 && l<=(s+1)*4) next_value[a][l]=next_value[a][l]+next_value[a][l-1];
     end
    end
   end
  end
  always_ff @(posedge clk or negedge rst_n) begin
   if(!rst_n) for(int a=0;a<2;a++) for(int l=0;l<32;l++) stage[s][a][l]<='0;
   else if(bank && tid_ready) for(int a=0;a<2;a++) for(int l=0;l<32;l++) stage[s][a][l]<=next_value[a][l];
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

