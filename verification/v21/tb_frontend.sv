`timescale 1ns/1ps
module tb_frontend #(parameter int EF1_IMPL=0);
 logic s_axis_aclk=0,core_clk=0; always #4 s_axis_aclk=~s_axis_aclk; initial forever begin for(int k=0;k<7;k++) begin #(k<5?2.286:2.285) core_clk=~core_clk; end end
 logic s_axis_aresetn=0,core_aresetn=0,core_enable=0;
 logic s_axis_tvalid=0,s_axis_tlast=0,s_axis_tuser_frame_start=0;
 wire s_axis_tready,s_axis_fifo_full,core_underflow,core_protocol_error;
 logic [223:0] s_axis_i_vec=0,s_axis_q_vec=0;
 logic [15:0] s_axis_tuser_frame_gain=16384;
 logic [2:0] dpd_active_taps=1;
 logic [63:0] c1_re=16384,c1_im=0,c3_re=0,c3_im=0,c5_re=0,c5_im=0;
 wire [3:0] pa_valid; wire [63:0] pa_data[0:3]; logic [3:0] pa_ready=15;
 tid32_thermo5_axis_frontend_tx #(.STEP(7168),.TIDSM_ORDER(1),.DSM_ARCH(1),.EF1_IMPL(EF1_IMPL),.DPD_MAX_TAPS(1),.INTERP_TAPS(2),.FPGA_USE_XPM_FIFO(0),.BYPASS_DPD(0)) dut(.*);
 integer fd,fo,fs,accepted=0,outputs=0,source_beats=0,nbeats=0,gain=16384; longint cycle=0;
 logic [223:0] mem_i[0:4095],mem_q[0:4095];
 string file,path;
 wire d1v=dut.u_frontend.g_tidsm_product.u_tid.in_valid;
 wire d1r=dut.u_frontend.g_tidsm_product.u_tid.in_ready;
 wire [511:0] di=dut.u_frontend.g_tidsm_product.u_tid.in_i_poly_vec,dq=dut.u_frontend.g_tidsm_product.u_tid.in_q_poly_vec;
 always @(posedge core_clk) begin
  cycle++;
  if(core_aresetn) begin
   if(d1v&&d1r) begin $fdisplay(fd,"%0d,%0d,%h,%h",cycle,accepted,di,dq); accepted++; end
   if(pa_valid==4'hf) begin $fdisplay(fo,"%0d,%0d,%h,%h,%h,%h",cycle,outputs,pa_data[0],pa_data[1],pa_data[2],pa_data[3]); outputs++; end
   if(core_protocol_error) $fatal(1,"protocol error");
   if(core_underflow && source_beats<nbeats) $fatal(1,"underflow before all source accepted");
  end
 end
 initial begin
  if(!$value$plusargs("INPUT=%s",file)||!$value$plusargs("OUT=%s",path))$fatal(1,"input/out required");
  void'($value$plusargs("GAIN=%d",gain));s_axis_tuser_frame_gain=gain;
  fs=$fopen(file,"r"); if(!fs)$fatal(1,"input open");
  while(!$feof(fs) && nbeats<4096) if($fscanf(fs,"%h %h\n",mem_i[nbeats],mem_q[nbeats])==2)nbeats++;
  $fclose(fs); if(!nbeats||nbeats%32) $fatal(1,"unaligned frames");
  fd=$fopen({path,"/d1_packed.csv"},"w");fo=$fopen({path,"/d4_packed.csv"},"w");
  $fdisplay(fd,"cycle,id,i,q");$fdisplay(fo,"cycle,id,p0,p1,p2,p3");
  repeat(8) @(negedge s_axis_aclk);s_axis_aresetn=1;core_aresetn=1;
  for(int b=0;b<nbeats;b++) begin
   @(negedge s_axis_aclk);s_axis_tvalid=1;s_axis_tuser_frame_start=(b==0);s_axis_tlast=(b==nbeats-1);s_axis_i_vec=mem_i[b];s_axis_q_vec=mem_q[b];
   do @(posedge s_axis_aclk);while(!s_axis_tready);
   source_beats++;
   if(b==7) core_enable=1;
  end
  @(negedge s_axis_aclk);s_axis_tvalid=0;s_axis_tlast=0;
  wait(accepted==nbeats*14/8 && outputs==nbeats*14/8);
  @(negedge core_clk);$fclose(fd);$fclose(fo);
  $display("V20_FRONTEND_PASS beats=%0d accepted=%0d outputs=%0d gain=%0d tail_underflow=%b",nbeats,accepted,outputs,gain,core_underflow);$finish;
 end
 initial #20000000 $fatal(1,"watchdog source=%0d accepted=%0d outputs=%0d",source_beats,accepted,outputs);
endmodule
