`timescale 1ns/1ps
module tb_step;
 logic clk=0,rst_n=0,in_valid=0;always #2.286 clk=~clk;
 logic [511:0] i='0,q='0;wire [3:0] ready;wire [3:0] valid[0:3];wire [63:0] data[0:3][0:3];
 logic [511:0] im[0:4095],qm[0:4095];logic [63:0] expected[0:65535];
 int count=0,n=0,fd,fe,checksum=0;string input_file,expected_file;
 for(genvar b=0;b<4;b++)begin:g_step
  tid32_thermo5_fs4_multipa_tx #(.STEP(7168-1024*b),.TIDSM_ORDER(1)) dut(.clk(clk),.rst_n(rst_n),.in_valid(in_valid),.in_ready(ready[b]),.in_i_poly_vec(i),.in_q_poly_vec(q),.pa_valid(valid[b]),.pa_ready(4'hf),.pa_data(data[b]));
 end
 always @(posedge clk) if(rst_n)begin
  if(ready!==4'hf)$fatal(1,"STEP ready disagreement");
  for(int s=0;s<4;s++)if(valid[s]!==valid[0])$fatal(1,"STEP valid disagreement");
  if(valid[0]==4'hf)begin
   for(int s=0;s<4;s++)for(int b=0;b<4;b++) if(data[s][b]!==expected[count*16+s*4+b])$fatal(1,"STEP_DIFF word=%0d step=%0d plane=%0d got=%h expected=%h",count,7168-s*1024,b,data[s][b],expected[count*16+s*4+b]);
   count++;
  end
 end
 initial begin
  if(!$value$plusargs("INPUT=%s",input_file)||!$value$plusargs("EXPECTED=%s",expected_file))$fatal(1,"inputs required");
  fd=$fopen(input_file,"r");while(!$feof(fd)&&n<4096)if($fscanf(fd,"%h %h\n",im[n],qm[n])==2)n++;$fclose(fd);
  if(n<1100)$fatal(1,"long trace required");$readmemh(expected_file,expected,0,n*16-1);
  repeat(4)@(negedge clk);rst_n=1;
  for(int k=0;k<n;k++)begin @(negedge clk);in_valid=1;i=im[k];q=qm[k];@(posedge clk);end
  @(negedge clk);in_valid=0;wait(count==n);@(negedge clk);
  $display("V20_STEP_RTL_PASS words=%0d compared_bits=%0d tagged_payload_words=%0d",n,n*16*64,n-32);$finish;
 end
 initial #30000000 $fatal(1,"STEP watchdog");
endmodule
