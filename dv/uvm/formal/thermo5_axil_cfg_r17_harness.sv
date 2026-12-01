`timescale 1ns/1ps
`default_nettype none

// Exact reachability proofs for the remaining OPEN bins in
// thermo5_dpd_axi_lite_cfg.sv (MAX_TAPS=1 product configuration):
//  1. Line 190 branch: write_fire && write_resp==OKAY && case(write_addr) default
//  2. Line 93 cond 0/1/1: s_axil_bvalid && (aw_pending||aw_take) && (w_pending||w_take)
//  3. Line 333 cond 0/1/1: !cfg_req_sync2 && cfg_pending_valid && dpd_config_boundary
//  4. Line 333 cond 1/0/1: cfg_req_sync2 && !cfg_pending_valid && dpd_config_boundary (Cover)
module thermo5_axil_cfg_r17_harness (
  input logic axil_clk,
  input logic core_clk,
  input logic rst_n,
  input logic [7:0] awaddr,
  input logic awvalid,
  input logic [31:0] wdata,
  input logic [3:0] wstrb,
  input logic wvalid,
  input logic bready,
  input logic [7:0] araddr,
  input logic arvalid,
  input logic rready,
  input logic dpd_config_boundary,
  input logic core_tx_active,
  input logic core_draining
);
  logic awready, wready, bvalid;
  logic [1:0] bresp;
  logic arready, rvalid;
  logic [31:0] rdata;
  logic [1:0] rresp;
  logic core_enable, cfg_busy, cfg_done, cfg_error;
  logic run_request;
  logic [2:0] active_taps;
  logic signed [63:0] c1_re, c1_im, c3_re, c3_im, c5_re, c5_im;

  thermo5_dpd_axi_lite_cfg #(.MAX_TAPS(1)) dut (
    .s_axil_aclk(axil_clk), .s_axil_aresetn(rst_n),
    .s_axil_awaddr(awaddr), .s_axil_awvalid(awvalid), .s_axil_awready(awready),
    .s_axil_wdata(wdata), .s_axil_wstrb(wstrb), .s_axil_wvalid(wvalid),
    .s_axil_wready(wready), .s_axil_bresp(bresp), .s_axil_bvalid(bvalid),
    .s_axil_bready(bready), .s_axil_araddr(araddr), .s_axil_arvalid(arvalid),
    .s_axil_arready(arready), .s_axil_rdata(rdata), .s_axil_rresp(rresp),
    .s_axil_rvalid(rvalid), .s_axil_rready(rready), .core_clk(core_clk),
    .core_aresetn(rst_n), .dpd_config_boundary(dpd_config_boundary),
    .core_tx_active(core_tx_active), .core_draining(core_draining),
    .core_enable(core_enable), .run_request(run_request),
    .dpd_active_taps(active_taps), .c1_re(c1_re), .c1_im(c1_im),
    .c3_re(c3_re), .c3_im(c3_im), .c5_re(c5_re), .c5_im(c5_im),
    .cfg_busy(cfg_busy), .cfg_done(cfg_done), .cfg_error(cfg_error)
  );

  // Valid write addresses explicitly handled in the case statement.
  wire logic addr_in_case =
    (dut.write_addr == 8'h00) || (dut.write_addr == 8'h04) || (dut.write_addr == 8'h08) ||
    (dut.write_addr == 8'h10) || (dut.write_addr == 8'h14) || (dut.write_addr == 8'h18) ||
    (dut.write_addr == 8'h1c) || (dut.write_addr == 8'h20) || (dut.write_addr == 8'h24) ||
    (dut.write_addr == 8'h28) || (dut.write_addr == 8'h2c) || (dut.write_addr == 8'h30) ||
    (dut.write_addr == 8'h34) || (dut.write_addr == 8'h38) || (dut.write_addr == 8'h3c);

  // 1. Line 190 default branch is unreachable when write_fire && write_resp == OKAY.
  a_line190_write_case_default_unreachable:
    assert property (@(posedge axil_clk) disable iff (!rst_n)
      (dut.write_fire && (dut.write_resp == 2'b00)) |-> addr_in_case);

  c_line190_write_case_default:
    cover property (@(posedge axil_clk) disable iff (!rst_n)
      dut.write_fire && (dut.write_resp == 2'b00) && !addr_in_case);

  // 2. Line 93 cond 0/1/1: BVALID excludes both pending/take terms being 1.
  a_line93_bvalid_excludes_tuple:
    assert property (@(posedge axil_clk) disable iff (!rst_n)
      bvalid |-> !((dut.aw_pending || dut.aw_take) && (dut.w_pending || dut.w_take)));

  c_line93_tuple:
    cover property (@(posedge axil_clk) disable iff (!rst_n)
      bvalid && (dut.aw_pending || dut.aw_take) && (dut.w_pending || dut.w_take));

  // 3. Line 333 cond 0/1/1: cfg_pending_valid implies cfg_req_sync2 under shared reset.
  a_line333_pending_implies_req_sync2:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      dut.cfg_pending_valid |-> dut.cfg_req_sync2);

  c_line333_0_1_1:
    cover property (@(posedge core_clk) disable iff (!rst_n)
      !dut.cfg_req_sync2 && dut.cfg_pending_valid && dpd_config_boundary);

  // 4. Line 333 cond 1/0/1: check reachability.
  c_line333_1_0_1:
    cover property (@(posedge core_clk) disable iff (!rst_n)
      dut.cfg_req_sync2 && !dut.cfg_pending_valid && dpd_config_boundary);

  // Non-vacuity witness covers.
  c_write_fire_okay:
    cover property (@(posedge axil_clk) disable iff (!rst_n)
      dut.write_fire && (dut.write_resp == 2'b00));
  c_bvalid:
    cover property (@(posedge axil_clk) disable iff (!rst_n) bvalid);
  c_commit_apply:
    cover property (@(posedge core_clk) disable iff (!rst_n)
      dut.cfg_req_sync2 && dut.cfg_pending_valid && dpd_config_boundary);
endmodule

`default_nettype wire
