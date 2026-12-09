`timescale 1ns/1ps
`default_nettype none

module thermo5_v18_coverage_cfg_checks #(parameter int CFG_W = 387) (
  input wire s_axil_aclk, s_axil_aresetn,
  input wire cfg_req_q, cfg_busy_q,
  input wire [CFG_W-1:0] cfg_mailbox_q
);
  logic tracking;
  logic [CFG_W-1:0] held_mailbox;

  // VC Formal reads with SYNTHESIS defined. Reproduce the simulation-only
  // monitor's sampling and clearing edges while observing the live DUT.
  always_ff @(posedge s_axil_aclk or negedge s_axil_aresetn) begin
    if (!s_axil_aresetn) begin
      tracking <= 0;
      held_mailbox <= '0;
    end else if (cfg_req_q && !tracking) begin
      tracking <= 1;
      held_mailbox <= cfg_mailbox_q;
    end else if (!cfg_req_q) begin
      tracking <= 0;
    end
  end

  a_request_implies_busy: assert property (@(posedge s_axil_aclk)
    disable iff (!s_axil_aresetn) cfg_req_q |-> cfg_busy_q);
  a_busy_holds_mailbox: assert property (@(posedge s_axil_aclk)
    disable iff (!s_axil_aresetn) cfg_busy_q |=> $stable(cfg_mailbox_q));
  a_capture_tracks_held_mailbox: assert property (@(posedge s_axil_aclk)
    disable iff (!s_axil_aresetn)
    cfg_req_q && !tracking |=> tracking && held_mailbox == $past(cfg_mailbox_q));

  a_mailbox_guard_unreachable: assert property (@(posedge s_axil_aclk)
    disable iff (!s_axil_aresetn)
    cfg_req_q && tracking |-> cfg_mailbox_q == held_mailbox);

  c_mailbox_guard_sampled: cover property (@(posedge s_axil_aclk)
    disable iff (!s_axil_aresetn) cfg_req_q && tracking);
endmodule

bind thermo5_dpd_axi_lite_cfg thermo5_v18_coverage_cfg_checks #(.CFG_W(CFG_W)) coverage_cfg_checks (.*);

`default_nettype wire
