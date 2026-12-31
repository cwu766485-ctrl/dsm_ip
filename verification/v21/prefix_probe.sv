// Simulation-only starter. Check local hierarchy, port types and bind count first.
// Output files use the simv working directory. Clocks sampled before active edge.
`timescale 1ns/1ps
module dsm_v20_probe #(
  parameter int W=16, CHANNELS=32, STEP=7168, ORD=1
) (
  input wire clk,rst_n,in_valid,in_ready,
  input wire signed [CHANNELS*W-1:0] in_i_poly_vec,in_q_poly_vec,
  input wire [3:0] pa_valid,pa_ready,
  input wire [2*CHANNELS-1:0] pa_data[0:3],
  input wire signed [CHANNELS*W-1:0] i_vec[0:3],q_vec[0:3]
);
  wire [2*CHANNELS-1:0] p0=pa_data[0],p1=pa_data[1],p2=pa_data[2],p3=pa_data[3];
  wire [4*CHANNELS*W-1:0] d2i={i_vec[3],i_vec[2],i_vec[1],i_vec[0]},d2q={q_vec[3],q_vec[2],q_vec[1],q_vec[0]};
  clocking mon @(posedge clk);
    default input #1step;
    input rst_n,in_valid,in_ready,in_i_poly_vec,in_q_poly_vec,pa_valid,pa_ready,p0,p1,p2,p3,d2i,d2q;
  endclocking
  integer fd,fc,fe,fs;
  longint unsigned seq_id=0,cyc=0;
  integer epoch=0;
  bit in_reset=0, enabled=0;
  string stem;
  initial begin
    enabled=$test$plusargs("V20_CAPTURE") && (ORD==1);
    if (enabled) begin
      if (STEP!=7168) $display("V20 alternate STEP %0d",STEP);
      if (W!=16 || CHANNELS!=32) $fatal(1,"V20 requires W16 L32");
      stem=$sformatf("%m");
      fd=$fopen({stem,".d1.csv"},"w");
      fc=$fopen({stem,".cycles.csv"},"w");
      fe=$fopen({stem,".events.csv"},"w"); fs=$fopen({stem,".d2.csv"},"w");
      $fdisplay(fe,"time_ps,epoch,event");
      $fdisplay(fs,"epoch,id,b,ival,qval");
      if (fd==0 || fc==0) $fatal(1,"V20 output open failed");
      $display("V20_CAPTURE instance=%m step=%0d",STEP);
      $fwrite(fd,"epoch,id");
      for(int l=0;l<32;l++) $fwrite(fd,",i%0d",l);
      for(int l=0;l<32;l++) $fwrite(fd,",q%0d",l);
      $fwrite(fd,"\n");
      $fwrite(fc,"cycle,time_ps,epoch,rst_n,in_valid,in_ready,pa_valid,pa_ready,plane0,plane1,plane2,plane3\n");
    end
  end
  always @(negedge rst_n) begin
    epoch=epoch+1; seq_id=0;
    if(enabled) $fdisplay(fe,"%0.0f,%0d,async_reset",$realtime*1000.0,epoch);
  end
  always @(mon) begin
    if (enabled) begin
      $fwrite(fc,"%0d,%0.0f,%0d,%b,%b,%b,%b,%b,%016h,%016h,%016h,%016h\n",
        cyc,$realtime*1000.0,epoch,mon.rst_n,mon.in_valid,mon.in_ready,mon.pa_valid,mon.pa_ready,
        mon.p0,mon.p1,mon.p2,mon.p3);
      cyc=cyc+1;
      if (mon.rst_n===1'b0) begin
        
        in_reset=1; seq_id=0;
      end else if (mon.rst_n===1'b1) begin
        in_reset=0;
        if (mon.in_valid===1'b1 && mon.in_ready===1'b1) begin
          if (epoch<0) $fatal(1,"V20 no sampled reset before acceptance");
          if ($isunknown({mon.in_i_poly_vec,mon.in_q_poly_vec})) $fatal(1,"V20 X/Z accepted");
          $fwrite(fd,"%0d,%0d",epoch,seq_id);
          for(int l=0;l<32;l++) $fwrite(fd,",%0d",$signed(mon.in_i_poly_vec[l*W+:W]));
          for(int l=0;l<32;l++) $fwrite(fd,",%0d",$signed(mon.in_q_poly_vec[l*W+:W]));
          $fwrite(fd,"\n");
          for(int b=0;b<4;b++) $fdisplay(fs,"%0d,%0d,%0d,%h,%h",epoch,seq_id,b,mon.d2i[b*CHANNELS*W+:CHANNELS*W],mon.d2q[b*CHANNELS*W+:CHANNELS*W]);
          seq_id=seq_id+1;
        end
      end
    end
  end
  final begin
    if (fd>0) $fclose(fd);
    if (fc>0) $fclose(fc); if(fe>0) $fclose(fe); if(fs>0) $fclose(fs);
  end
endmodule
bind tid32_thermo5_fs4_multipa_tx dsm_v20_probe #(
  .W(W),.CHANNELS(CHANNELS),.STEP(STEP),.ORD(TIDSM_ORDER)
) u_v20_monitor (
  .clk(clk),.rst_n(rst_n),.in_valid(in_valid),.in_ready(in_ready),
  .in_i_poly_vec(in_i_poly_vec),.in_q_poly_vec(in_q_poly_vec),
  .pa_valid(pa_valid),.pa_ready(pa_ready),.pa_data(pa_data),.i_vec(i_vec),.q_vec(q_vec)
);

// Pre-NBA register state is sampled at the edge, with a separate post-NBA row.
module dsm_v20_state #(parameter W=16,L=32,B=8)(
 input wire clk,rst_n,accept_word,tid_ready,tid_valid,
 input wire [B-1:0] bank_enable,
 input wire signed [W:0] a_i[0:L-1][0:L-1],a_q[0:L-1][0:L-1],v_i[0:L-1],v_q[0:L-1],
 input wire [W-1:0] v_i_feedback_local[0:B-1],v_q_feedback_local[0:B-1]);
 integer fd; longint cyc=0; bit enable;
 initial begin
  enable=$test$plusargs("V20_CAPTURE");
  if(enable) begin
   fd=$fopen($sformatf("%m.d3.csv"),"w");
   $fdisplay(fd,"cycle,time_ps,phase,rst,accept,ready,bank,tid_valid,pi,pq,vi,vq,fi,fq");
  end
 end
 task automatic snapshot(input string phase);
  $fwrite(fd,"%0d,%0.0f,%s,%b,%b,%b,%h,%b,",cyc,$realtime*1000.0,phase,rst_n,accept_word,tid_ready,bank_enable,tid_valid);
  for(int k=L-1;k>=0;k--) $fwrite(fd,"%05h",a_i[k][L-1]); $fwrite(fd,",");
  for(int k=L-1;k>=0;k--) $fwrite(fd,"%05h",a_q[k][L-1]); $fwrite(fd,",");
  for(int k=L-1;k>=0;k--) $fwrite(fd,"%05h",v_i[k]); $fwrite(fd,",");
  for(int k=L-1;k>=0;k--) $fwrite(fd,"%05h",v_q[k]); $fwrite(fd,",");
  for(int k=B-1;k>=0;k--) $fwrite(fd,"%04h",v_i_feedback_local[k]); $fwrite(fd,",");
  for(int k=B-1;k>=0;k--) $fwrite(fd,"%04h",v_q_feedback_local[k]); $fwrite(fd,"\n");
 endtask
 always @(posedge clk) if(enable) begin snapshot("pre"); #0.001; snapshot("post"); cyc++; end
 final if(fd) $fclose(fd);
endmodule
bind tid32_cartesian_fs4_gt_tx dsm_v20_state #(.W(W),.L(CHANNELS),.B(VALID_BANKS)) u_v20_state(.*);

module dsm_v20_axis #(parameter W=16,GAIN_W=16)(
 input wire s_axis_aclk,s_axis_aresetn,s_axis_tvalid,s_axis_tready,s_axis_tlast,s_axis_tuser_frame_start,
 input wire signed [14*W-1:0] s_axis_i_vec,s_axis_q_vec,
 input wire signed [GAIN_W-1:0] s_axis_tuser_frame_gain,
 input wire core_clk,core_aresetn,
 input wire [2:0] dpd_active_taps,
 input wire signed [63:0] c1_re,c1_im,c3_re,c3_im,c5_re,c5_im,
 input wire [3:0] pa_valid,pa_ready,input wire [63:0] pa_data[0:3]);
 integer fd,fc,fp; bit enable;
 initial begin
  enable=$test$plusargs("V20_CAPTURE");
  if(enable) begin
   fd=$fopen($sformatf("%m.d0.csv"),"w"); fc=$fopen($sformatf("%m.config.csv"),"w"); fp=$fopen($sformatf("%m.outer.csv"),"w");
   $fdisplay(fd,"time_ps,rst,valid,ready,start,last,gain,i,q");
   $fdisplay(fc,"time_ps,rst,taps,c1_re,c1_im,c3_re,c3_im,c5_re,c5_im");
   $fdisplay(fp,"time_ps,rst,valid,ready,p0,p1,p2,p3");
  end
 end
 always @(posedge s_axis_aclk) if(enable) $fdisplay(fd,"%0.0f,%b,%b,%b,%b,%b,%0d,%h,%h",$realtime*1000.0,s_axis_aresetn,s_axis_tvalid,s_axis_tready,s_axis_tuser_frame_start,s_axis_tlast,$signed(s_axis_tuser_frame_gain),s_axis_i_vec,s_axis_q_vec);
 always @(posedge core_clk) if(enable) begin
  $fdisplay(fc,"%0.0f,%b,%h,%h,%h,%h,%h,%h,%h",$realtime*1000.0,core_aresetn,dpd_active_taps,c1_re,c1_im,c3_re,c3_im,c5_re,c5_im);
  $fdisplay(fp,"%0.0f,%b,%b,%b,%016h,%016h,%016h,%016h",$realtime*1000.0,core_aresetn,pa_valid,pa_ready,pa_data[0],pa_data[1],pa_data[2],pa_data[3]);
 end
 final if(enable) begin $fclose(fd);$fclose(fc);$fclose(fp);end
endmodule
bind tid32_thermo5_axis_frontend_tx dsm_v20_axis #(.W(W),.GAIN_W(GAIN_W)) u_v20_axis(.*);
bind tid32_thermo5_axi_lite_axis_frontend_tx dsm_v20_axis #(.W(W),.GAIN_W(GAIN_W)) u_v20_axis(.*);

// The second interpolator feeds D1 through a two-entry word FIFO.
module dsm_v20_pre_fifo #(parameter W=16,L=32)(
 input wire clk,rst_n,i2_valid,i2_ready,i2_fifo_valid,tid_ready,
 input wire signed [L*W-1:0] i2_i,i2_q,i2_fifo_i,i2_fifo_q);
 integer fd;bit enable;longint cycle=0;integer epoch=0;
 initial begin enable=$test$plusargs("V20_CAPTURE");if(enable)begin fd=$fopen($sformatf("%m.d1pre.csv"),"w");$fdisplay(fd,"cycle,time_ps,epoch,rst,put,get,put_i,put_q,get_i,get_q");end end
 always @(negedge rst_n) epoch++;
 always @(posedge clk) if(enable)begin
  $fdisplay(fd,"%0d,%0.0f,%0d,%b,%b,%b,%h,%h,%h,%h",cycle,$realtime*1000.0,epoch,rst_n,i2_valid&&i2_ready,i2_fifo_valid&&tid_ready,i2_i,i2_q,i2_fifo_i,i2_fifo_q);cycle++;
 end
 final if(fd)$fclose(fd);
endmodule
bind tid32_thermo5_frontend_tx dsm_v20_pre_fifo #(.W(W),.L(2*DPD_LANES)) u_v20_pre_fifo(.*);

`timescale 1ns/1ps
module v21_candidate_probe #(parameter D=2,PAD=30)(input wire clk,rst_n,bank,tid_valid,tid_ready,input wire [16:0] stage[0:D-1][0:1][0:31],v[0:1][0:31],input wire [15:0] residual[0:1],input wire [63:0] pad_word[0:PAD]);
 integer fd,cycle=0;bit enabled;
 initial begin enabled=$test$plusargs("V20_CAPTURE"); if(enabled)begin fd=$fopen($sformatf("%m.candidate.csv"),"w");$fdisplay(fd,"cycle,time_ps,phase,rst,bank,ready,valid,stage_i,stage_q,v_i,v_q,res_i,res_q,pad");end $display("V21_CANDIDATE %m D=%0d PAD=%0d",D,PAD);end
 task automatic sample(input string ph);
 $fwrite(fd,"%0d,%0.0f,%s,%b,%b,%b,%b,",cycle,$realtime*1000,ph,rst_n,bank,tid_ready,tid_valid);
 for(int a=0;a<2;a++)begin for(int l=31;l>=0;l--)$fwrite(fd,"%05h",stage[D-1][a][l]);$fwrite(fd,",");end
 for(int a=0;a<2;a++)begin for(int l=31;l>=0;l--)$fwrite(fd,"%05h",v[a][l]);$fwrite(fd,",");end
 $fdisplay(fd,"%04h,%04h,%016h",residual[0],residual[1],pad_word[PAD]);
 endtask
 always @(posedge clk) if(enabled)begin sample("pre");#0.001;sample("post");cycle++;end
 final if(fd)$fclose(fd);
endmodule
bind tid32_ef1_prefix_gt_tx v21_candidate_probe #(.D(D),.PAD(PAD)) u_v21_state(.*);
