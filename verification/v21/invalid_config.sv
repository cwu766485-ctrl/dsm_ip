`timescale 1ns/1ps
module invalid_config #(parameter int CASE_ID=0);
  if(CASE_ID==0) begin : g_invalid_id
    tid32_thermo5_fs4_multipa_tx #(.TIDSM_ORDER(1),.STEP(7168),.EF1_IMPL(4)) dut();
  end else if(CASE_ID==1) begin : g_invalid_width
    tid32_thermo5_fs4_multipa_tx #(.W(15),.TIDSM_ORDER(1),.STEP(7168),.EF1_IMPL(1)) dut();
  end else if(CASE_ID==2) begin : g_p2_without_permission
    tid32_thermo5_fs4_multipa_tx #(.TIDSM_ORDER(1),.STEP(7168),.EF1_IMPL(3)) dut();
  end else begin : g_wrong_sku
    thermo5_asic_tx_top #(.DSM_ARCH(3),.EF1_IMPL(1)) dut();
  end
  initial begin #1; $display("INVALID_CONFIGURATION_SURVIVED"); $finish; end
endmodule
