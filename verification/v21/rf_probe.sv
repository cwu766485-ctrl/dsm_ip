`timescale 1ps/1fs
module v21_rf_probe(input wire core_clk,core_aresetn,rf_link_ready,rf_payload,rf_mute_request,rf_stream_fault,core_underflow,core_protocol_error,cfg_busy,cfg_done,cfg_error,input wire [255:0] rf_parallel_data);
 integer fd;string path;integer cy=0;
 initial if($value$plusargs("V21_RF_TRACE=%s",path))begin fd=$fopen(path,"w");$fdisplay(fd,"cycle,time_fs,rst,link,payload,mute,fault,underflow,protocol,cfg_busy,cfg_done,cfg_error,data");end
 always @(posedge core_clk) if(fd)begin
 $fdisplay(fd,"%0d,%0t,%b,%b,%b,%b,%b,%b,%b,%b,%b,%b,%h",cy,$realtime,core_aresetn,rf_link_ready,rf_payload,rf_mute_request,rf_stream_fault,core_underflow,core_protocol_error,cfg_busy,cfg_done,cfg_error,rf_parallel_data);cy++;
 end
 final if(fd)$fclose(fd);
endmodule
bind thermo5_asic_tx_top v21_rf_probe u_v21_rf_probe(.*);
