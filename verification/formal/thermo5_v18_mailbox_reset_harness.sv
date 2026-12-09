`timescale 1ns/1ps
`default_nettype none

// Boot initializes both domains. After boot the reset inputs stay symbolic.
module thermo5_v18_mailbox_reset_harness #(
  parameter bit COMMON_RESET = 0,
  parameter bit COMMIT_ONLY = 0,
  parameter bit SYNCHRONIZED_RELEASE = 0
) (
  input logic axil_clk, core_clk, boot_n,
  input logic reset_axil, reset_core,
  input logic [7:0] awaddr,
  input logic awvalid,
  input logic [31:0] wdata,
  input logic [3:0] wstrb,
  input logic wvalid, bready,
  input logic [7:0] araddr,
  input logic arvalid, rready, dpd_config_boundary
);
  wire axil_reset_request_n = boot_n && !reset_axil;
  wire core_reset_request_n = boot_n && !(COMMON_RESET ? reset_axil : reset_core);
  wire axil_rst_n, core_rst_n;
  if (SYNCHRONIZED_RELEASE) begin : g_local_release
    dsm_reset_sync axil_reset (.clk(axil_clk), .arst_n(axil_reset_request_n), .srst_n(axil_rst_n));
    dsm_reset_sync core_reset (.clk(core_clk), .arst_n(core_reset_request_n), .srst_n(core_rst_n));
  end else begin : g_direct_reset
    assign axil_rst_n = axil_reset_request_n;
    assign core_rst_n = core_reset_request_n;
  end
  // The reduced experiment issues only a legal CONTROL.COMMIT transaction.
  // AWVALID/WVALID stay asserted independently until the DUT accepts them.
  logic aw_sent, w_sent;
  always_ff @(posedge axil_clk or negedge axil_rst_n) begin
    if (!axil_rst_n) begin
      aw_sent <= 0;
      w_sent <= 0;
    end else begin
      if (cfg.awready) aw_sent <= 1;
      if (cfg.wready) w_sent <= 1;
    end
  end

  thermo5_axil_cfg_coverage_harness cfg (
    .axil_clk(axil_clk), .core_clk(core_clk),
    .axil_rst_n(axil_rst_n), .core_rst_n(core_rst_n),
    .awaddr(COMMIT_ONLY ? 8'h00 : awaddr),
    .awvalid(COMMIT_ONLY ? !aw_sent : awvalid),
    .wdata(COMMIT_ONLY ? 32'h2 : wdata),
    .wstrb(COMMIT_ONLY ? 4'h1 : wstrb),
    .wvalid(COMMIT_ONLY ? !w_sent : wvalid),
    .bready(COMMIT_ONLY ? 1'b1 : bready),
    .araddr(araddr), .arvalid(COMMIT_ONLY ? 1'b0 : arvalid),
    .rready(rready), .dpd_config_boundary(dpd_config_boundary)
  );

  wire request = cfg.dut.cfg_req_sync2;
  wire pending = cfg.dut.cfg_pending_valid;
  wire ack = cfg.dut.cfg_ack_core;
  wire source_request = cfg.dut.cfg_req_q;
  default clocking cb @(posedge core_clk); endclocking

  a_no_pending_ack: assert property (disable iff (!core_rst_n) !(pending && ack));
  a_pending_has_request: assert property (disable iff (!core_rst_n) pending |-> request);
  a_pending_clears_after_request_fall: assert property (
    disable iff (!core_rst_n) pending && !request |=> !pending);
  a_capture_pending: assert property (disable iff (!core_rst_n)
    request && !ack && !pending |=> pending);
  c_pending: cover property (disable iff (!core_rst_n) pending && request);
  c_ack: cover property (disable iff (!core_rst_n) ack && !pending);
  c_core_active_source_reset: cover property (disable iff (!core_rst_n)
    pending && request && reset_axil && !source_request);
  c_pending_without_request: cover property (disable iff (!core_rst_n)
    pending && !request);
endmodule

`default_nettype wire
