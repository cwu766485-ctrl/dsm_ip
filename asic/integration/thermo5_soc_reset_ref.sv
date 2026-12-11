`timescale 1ns/1ps
`default_nettype none

// Reference SoC parent reset for thermo5_asic_tx_top (V18-SYS-07).
//
// This is not product RTL. It implements the integration contract that the
// IP relies on, so RDC and simulation can check the IP under it:
//   - one parent reset source (por_n) drives all three IP reset pins;
//   - assertion is asynchronous and common to the three domains;
//   - release is synchronized per domain by dsm_reset_sync, so the three
//     domains leave reset in any order, separated by up to two local cycles.
// A SoC that resets one domain alone (for example AXI-Lite only) is outside
// this contract; see V18-BLK-12.
module thermo5_soc_reset_ref (
  input  wire logic                por_n,

  input  wire logic                s_axil_aclk,
  input  wire logic [7:0]          s_axil_awaddr,
  input  wire logic                s_axil_awvalid,
  output wire logic                s_axil_awready,
  input  wire logic [31:0]         s_axil_wdata,
  input  wire logic [3:0]          s_axil_wstrb,
  input  wire logic                s_axil_wvalid,
  output wire logic                s_axil_wready,
  output wire logic [1:0]          s_axil_bresp,
  output wire logic                s_axil_bvalid,
  input  wire logic                s_axil_bready,
  input  wire logic [7:0]          s_axil_araddr,
  input  wire logic                s_axil_arvalid,
  output wire logic                s_axil_arready,
  output wire logic [31:0]         s_axil_rdata,
  output wire logic [1:0]          s_axil_rresp,
  output wire logic                s_axil_rvalid,
  input  wire logic                s_axil_rready,

  input  wire logic                s_axis_aclk,
  input  wire logic                s_axis_tvalid,
  output wire logic                s_axis_tready,
  input  wire logic                s_axis_tlast,
  input  wire logic signed [223:0] s_axis_i_vec,
  input  wire logic signed [223:0] s_axis_q_vec,
  input  wire logic                s_axis_tuser_frame_start,
  input  wire logic signed [15:0]  s_axis_tuser_frame_gain,
  output wire logic                s_axis_fifo_full,

  input  wire logic                core_clk,
  output wire logic                core_underflow,
  output wire logic                core_protocol_error,
  input  wire logic                rf_link_ready,
  output wire logic [255:0]        rf_parallel_data,
  output wire logic                rf_payload,
  output wire logic                rf_mute_request,
  output wire logic                rf_stream_fault,
  output wire logic                cfg_busy,
  output wire logic                cfg_done,
  output wire logic                cfg_error,

  // Synchronized resets, exported so a testbench can observe release order.
  output wire logic                axil_rst_n,
  output wire logic                src_rst_n,
  output wire logic                core_rst_n
);
  dsm_reset_sync u_axil_rst (.clk(s_axil_aclk), .arst_n(por_n), .srst_n(axil_rst_n));
  dsm_reset_sync u_src_rst  (.clk(s_axis_aclk), .arst_n(por_n), .srst_n(src_rst_n));
  dsm_reset_sync u_core_rst (.clk(core_clk),    .arst_n(por_n), .srst_n(core_rst_n));

  thermo5_asic_tx_top u_ip (
    .s_axil_aclk, .s_axil_aresetn(axil_rst_n),
    .s_axil_awaddr, .s_axil_awvalid, .s_axil_awready,
    .s_axil_wdata, .s_axil_wstrb, .s_axil_wvalid, .s_axil_wready,
    .s_axil_bresp, .s_axil_bvalid, .s_axil_bready,
    .s_axil_araddr, .s_axil_arvalid, .s_axil_arready,
    .s_axil_rdata, .s_axil_rresp, .s_axil_rvalid, .s_axil_rready,
    .s_axis_aclk, .s_axis_aresetn(src_rst_n),
    .s_axis_tvalid, .s_axis_tready, .s_axis_tlast,
    .s_axis_i_vec, .s_axis_q_vec,
    .s_axis_tuser_frame_start, .s_axis_tuser_frame_gain, .s_axis_fifo_full,
    .core_clk, .core_aresetn(core_rst_n),
    .core_underflow, .core_protocol_error,
    .rf_link_ready, .rf_parallel_data, .rf_payload, .rf_mute_request,
    .rf_stream_fault, .cfg_busy, .cfg_done, .cfg_error
  );
endmodule

`default_nettype wire
