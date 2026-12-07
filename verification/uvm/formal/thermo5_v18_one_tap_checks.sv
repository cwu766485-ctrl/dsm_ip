`timescale 1ns/1ps
`default_nettype none

module thermo5_v18_one_tap_checks #(parameter int CFG_W=387) (
  input wire s_axil_aclk, s_axil_aresetn, core_clk, core_aresetn,
  input wire cfg_req_q, cfg_pending_valid, dpd_config_boundary,
  input wire [CFG_W-1:0] cfg_mailbox_q, cfg_pending_core, cfg_active_core, cfg_for_dpd,
  input wire [2:0] dpd_active_taps
);
  a_mailbox_one_tap: assert property (@(posedge s_axil_aclk) disable iff (!s_axil_aresetn)
    cfg_mailbox_q[CFG_W-1 -: 3] == 3'd1);
  a_product_image_one_tap: assert property (@(posedge core_clk) disable iff (!core_aresetn)
    {cfg_pending_core[CFG_W-1 -: 3], cfg_active_core[CFG_W-1 -: 3],
     cfg_for_dpd[CFG_W-1 -: 3], dpd_active_taps} == {4{3'd1}});
  c_runtime_apply: cover property (@(posedge core_clk) disable iff (!core_aresetn)
    cfg_pending_valid && dpd_config_boundary);
endmodule

bind thermo5_dpd_axi_lite_cfg thermo5_v18_one_tap_checks #(.CFG_W(CFG_W)) one_tap_checks (.*);

`default_nettype wire
