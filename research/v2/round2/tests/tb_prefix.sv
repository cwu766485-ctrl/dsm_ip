`timescale 1ns/1ps
module tb_prefix;
 logic clk=0,rst_n=0,in_valid=0; always #2.286 clk=~clk;
 logic [511:0] in_i_poly_vec='0,in_q_poly_vec='0;
 logic [3:0] pa_ready=15;
 wire [4:0] ready;wire [3:0] valid[0:4];wire [63:0] data[0:4][0:3];
 tid32_thermo5_fs4_multipa_tx #(.STEP(7168),.TIDSM_ORDER(1)) a0(.clk(clk),.rst_n(rst_n),.in_valid(in_valid),.in_ready(ready[0]),.in_i_poly_vec(in_i_poly_vec),.in_q_poly_vec(in_q_poly_vec),.pa_valid(valid[0]),.pa_data(data[0]),.pa_ready(pa_ready));
 for(genvar k=1;k<=4;k++) begin:g_test
  localparam K=k==1?2:k==2?4:2;localparam G=k==3?4:k==4?8:0;
  v20_prefix_four #(.K(K),.G(G)) dut(.clk(clk),.rst_n(rst_n),.in_valid(in_valid),.in_ready(ready[k]),.in_i_poly_vec(in_i_poly_vec),.in_q_poly_vec(in_q_poly_vec),.pa_valid(valid[k]),.pa_data(data[k]),.pa_ready(pa_ready));
 end
 int cycles=0,compared=0,accepted=0,fd,words=0,limit=0,mode=0;
 string file;
 logic [511:0] iwords[0:65535],qwords[0:65535];
 always @(posedge clk) if(rst_n) begin
  cycles++;
  if(ready!=={5{ready[0]}}) $fatal(1,"DIFF ready cycle=%0d %b",cycles,ready);
  if(in_valid&&ready[0]) accepted++;
  for(int k=1;k<=4;k++) begin
   if(valid[k]!==valid[0]) $fatal(1,"DIFF valid cycle=%0d candidate=%0d",cycles,k);
   if(valid[0]===4'hf) for(int b=0;b<4;b++) if(data[k][b]!==data[0][b]) $fatal(1,"DIFF word cycle=%0d candidate=%0d branch=%0d reference=%h got=%h",cycles,k,b,data[0][b],data[k][b]);
  end
  if(valid[0]===4'hf && (&pa_ready)) compared++;
 end
 task automatic packet(input int n,input int profile);
  @(negedge clk);rst_n=0;in_valid=0;pa_ready=15;#1;rst_n=1;
  for(int j=0;j<n;j++) begin
   @(negedge clk);
   if(profile!=0 && j%7==3) begin in_valid=0;repeat(2) @(negedge clk);end
   in_valid=1;in_i_poly_vec=iwords[j%words];in_q_poly_vec=qwords[j%words];
   pa_ready=profile!=0 && j%5==2?4'b0111:15;
   @(posedge clk);
   while(!ready[0]) begin @(negedge clk);pa_ready=15;@(posedge clk);end
  end
  @(negedge clk);in_valid=0;pa_ready=15;repeat(5) @(negedge clk);
 endtask
 initial begin
  if(!$value$plusargs("INPUT=%s",file)) $fatal(1,"INPUT required");
  fd=$fopen(file,"r"); if(!fd)$fatal(1,"open input");
  while(!$feof(fd) && words<65536) if($fscanf(fd,"%h %h\n",iwords[words],qwords[words])==2) words++;
  $fclose(fd); if(!words)$fatal(1,"empty input");
  repeat(3) @(negedge clk);
  packet(1,0);packet(2,1);packet(31,0);packet(32,1);packet(33,1);packet(63,0);packet(64,1);packet(65,1);packet(words,0);packet(words,1);
  $display("V20_PREFIX_PASS words=%0d accepted=%0d consumed=%0d cycles=%0d candidate_plane_bits=%0d",words,accepted,compared,cycles,compared*4*4*64);$finish;
 end
 initial #100000000 $fatal(1,"watchdog");
endmodule
