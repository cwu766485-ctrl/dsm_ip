`timescale 1ns/1ps
module tb_shared;
 for(genvar gidx=0;gidx<2;gidx++) begin:g_group
  for(genvar sidx=0;sidx<4;sidx++) begin:g_step
   localparam G=gidx==0?4:8;localparam S=7168-sidx*1024;
   logic signed [15:0] x[0:G-1];logic [16:0] prev[0:3];wire [16:0] p[0:3][0:G-1];wire [3:0] active;
   v20_shared_group #(.G(G),.STEP(S)) dut(.*);
   integer expected,shifted,lo;bit act;int checks=0;
   initial begin
    for(int trial=0;trial<8192;trial++) begin
     for(int b=0;b<4;b++)prev[b]=trial==0?17'h1fffc:$urandom;
     for(int l=0;l<G;l++) case(trial%8)
      0:x[l]=-32768;1:x[l]=0;2:x[l]=32767;3:x[l]=-32768+1023;4:x[l]=32767-1023;5:x[l]=32767-3*S;6:x[l]=-32768+3*S;default:x[l]=$urandom;
     endcase
     #1;
     for(int b=0;b<4;b++)begin expected=prev[b];act=0;
      for(int l=0;l<G;l++) begin
       shifted=$signed(x[l])+32768+(3-2*b)*S;lo=($signed(x[l])+32768)&1023;
       if(shifted<0)begin shifted=0;act|=lo!=0;end
       if(shifted>65535)begin shifted=65535;act|=lo!=1023;end
       expected=(expected+shifted)&131071;
       if(p[b][l]!==17'(expected)) $fatal(1,"C2_DIFF G=%0d S=%0d trial=%0d b=%0d lane=%0d",G,S,trial,b,l);
       checks++;
      end
      if(active[b]!==act)$fatal(1,"C2_ACTIVE_DIFF");
     end
    end
    $display("V20_C2_PASS G=%0d STEP=%0d comparisons=%0d",G,S,checks);
   end
  end
 end
 initial begin #8193;$finish;end
endmodule
