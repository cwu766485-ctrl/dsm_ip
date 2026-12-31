`timescale 1ns/1ps
module v20_shared_group #(parameter int G=4,STEP=7168)(
 input logic signed [15:0] x[0:G-1],input logic [16:0] prev[0:3],
 output logic [16:0] p[0:3][0:G-1],output logic [3:0] active);
 integer low[0:G-1],corr[0:3][0:G-1],hi[0:3][0:G-1];
 integer lowsum,hs,cs,t,u;
 always_comb begin
  active='0;
  for(int l=0;l<G;l++) begin
   u=$signed(x[l])+32768; low[l]=u&1023;
   for(int b=0;b<4;b++) begin
    t=(u>>>10)+(3-2*b)*(STEP/1024);
    if(t<0)begin hi[b][l]=0;corr[b][l]=-low[l];end
    else if(t>=64)begin hi[b][l]=63;corr[b][l]=1023-low[l];end
    else begin hi[b][l]=t;corr[b][l]=0;end
    if(corr[b][l]!=0)active[b]=1;
   end
  end
  for(int b=0;b<4;b++) begin
   lowsum=0;hs=0;cs=0;
   for(int l=0;l<G;l++) begin
    lowsum+=low[l];hs+=hi[b][l];cs+=active[b]?corr[b][l]:0;
    p[b][l]=(prev[b]+(hs<<10)+lowsum+cs)&131071;
   end
  end
 end
endmodule

// Comparable group-only combinational synthesis boundary; not an integrated DSM.
module v20_group_compare #(parameter int G=4,SHARED=0)(
 input logic [16*G-1:0] data,input logic [4*17-1:0] prior,
 output logic [4*G*17-1:0] result);
 wire signed [15:0] x[0:G-1];wire [16:0] prev[0:3];wire [16:0] p[0:3][0:G-1];
 for(genvar l=0;l<G;l++)assign x[l]=data[l*16+:16];
 for(genvar b=0;b<4;b++)begin:g_pack
  assign prev[b]=prior[17*b+:17];
  for(genvar l=0;l<G;l++)assign result[(b*G+l)*17+:17]=p[b][l];
 end
 if(SHARED)begin:g_shared
  v20_shared_group #(.G(G),.STEP(7168)) impl(.x(x),.prev(prev),.p(p),.active());
 end else begin:g_independent
  for(genvar b=0;b<4;b++)begin:g_b
   for(genvar l=0;l<G;l++)begin:g_l
    wire signed [16:0] t=$signed(x[l])+(3-2*b)*7168;
    wire [15:0] clipped=t>32767?16'h7fff:t< -32768?16'h8000:t[15:0];
    assign p[b][l]=(l==0?prev[b]:p[b][l-1])+{1'b0,clipped^16'h8000};
   end
  end
 end
endmodule
