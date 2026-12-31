`timescale 1ns/1ps
module tb_group_compare;
 for(genvar i=0;i<2;i++)begin:g
  localparam G=i==0?4:8;
  logic [16*G-1:0] data;logic [67:0] prior;wire [4*G*17-1:0] a,b;
  v20_group_compare #(.G(G),.SHARED(0)) independent(.data(data),.prior(prior),.result(a));
  v20_group_compare #(.G(G),.SHARED(1)) shared(.data(data),.prior(prior),.result(b));
  initial begin
   for(int trial=0;trial<4096;trial++)begin
    for(int l=0;l<G;l++)data[16*l+:16]=$urandom;
    for(int k=0;k<4;k++)prior[17*k+:17]=$urandom;
    #1;if(a!==b)$fatal(1,"GROUP_COMPARE_DIFF G=%0d trial=%0d",G,trial);
   end
   $display("GROUP_COMPARE_PASS G=%0d comparisons=%0d",G,4096*4*G);
  end
 end
 initial begin #4097;$finish;end
endmodule
