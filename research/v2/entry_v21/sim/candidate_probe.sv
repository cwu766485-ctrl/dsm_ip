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
bind v20_prefix_core v21_candidate_probe #(.D(D),.PAD(PAD)) u_v21_state(.*);
