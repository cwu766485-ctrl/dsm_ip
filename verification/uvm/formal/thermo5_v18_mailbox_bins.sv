`timescale 1ns/1ps
`default_nettype none

// Bind to the existing MAX_TAPS=1 AXI-Lite formal top. These properties
// describe sampled core-clock mailbox states for both product SKUs.
module thermo5_v18_mailbox_bins (
  input wire clk,
  input wire rst_n,
  input wire request,
  input wire pending,
  input wire ack
);
  default clocking cb @(posedge clk); endclocking
  a_no_pending_ack: assert property (disable iff (!rst_n) !(pending && ack));
  a_pending_has_request: assert property (disable iff (!rst_n) pending |-> request);
  c_request_before_pending: cover property (disable iff (!rst_n) request && !pending && !ack);
  c_pending_request: cover property (disable iff (!rst_n) request && pending && !ack);
  c_completed_ack: cover property (disable iff (!rst_n) !pending && ack);
endmodule

bind thermo5_dpd_axi_lite_cfg thermo5_v18_mailbox_bins v18_mailbox_bins (
  .clk(core_clk), .rst_n(core_aresetn), .request(cfg_req_sync2),
  .pending(cfg_pending_valid), .ack(cfg_ack_core)
);

`default_nettype wire
