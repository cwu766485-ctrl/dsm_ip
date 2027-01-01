`timescale 1ns/1ps
`default_nettype none

// Digital/RF parallel boundary for the two compile-time V1.5 products.
module thermo5_asic_tx_top #(
`ifdef THERMO5_ASIC_MASH11
  parameter int DSM_ARCH = 3
`else
  parameter int DSM_ARCH = 1
`endif
  , parameter int EF1_IMPL = 0,
    parameter bit DPD_IDLE_HOLD = 1'b0,
    parameter bit [2:0] DPD_ACTIVE_POWER = 3'b000
) (
  input  wire logic         s_axil_aclk,
  input  wire logic         s_axil_aresetn,
  input  wire logic [7:0]   s_axil_awaddr,
  input  wire logic         s_axil_awvalid,
  output wire logic         s_axil_awready,
  input  wire logic [31:0]  s_axil_wdata,
  input  wire logic [3:0]   s_axil_wstrb,
  input  wire logic         s_axil_wvalid,
  output wire logic         s_axil_wready,
  output wire logic [1:0]   s_axil_bresp,
  output wire logic         s_axil_bvalid,
  input  wire logic         s_axil_bready,
  input  wire logic [7:0]   s_axil_araddr,
  input  wire logic         s_axil_arvalid,
  output wire logic         s_axil_arready,
  output wire logic [31:0]  s_axil_rdata,
  output wire logic [1:0]   s_axil_rresp,
  output wire logic         s_axil_rvalid,
  input  wire logic         s_axil_rready,

  input  wire logic                            s_axis_aclk,
  input  wire logic                            s_axis_aresetn,
  input  wire logic                            s_axis_tvalid,
  output wire logic                            s_axis_tready,
  input  wire logic                            s_axis_tlast,
  input  wire logic signed [223:0]          s_axis_i_vec,
  input  wire logic signed [223:0]          s_axis_q_vec,
  input  wire logic                            s_axis_tuser_frame_start,
  input  wire logic signed [15:0]        s_axis_tuser_frame_gain,
  output wire logic                            s_axis_fifo_full,

  input  wire logic                            core_clk,
  input  wire logic                            core_aresetn,
  output wire logic                            core_underflow,
  output wire logic                            core_protocol_error,
  // Sampled in core_clk. The RF/clock owner must synchronize qualification.
  input  wire logic         rf_link_ready,
  output wire logic [255:0] rf_parallel_data,
  output wire logic         rf_payload,
  output wire logic         rf_mute_request,
  output wire logic         rf_stream_fault,
  output wire logic         cfg_busy,
  output wire logic         cfg_done,
  output wire logic         cfg_error
);
  wire logic [3:0] pa_valid, pa_ready;
  wire logic [63:0] pa_data [0:3];
  wire logic core_tx_active, send_payload, adapter_fault;
  logic link_fault_q;

  // Detect loss after RUN even if it precedes the first payload word. Reset
  // the common epoch before unmuting following any exceptional fault.
  always_ff @(posedge core_clk or negedge core_aresetn) begin
    if (!core_aresetn)
      link_fault_q <= 1'b0;
    else if (core_tx_active && !rf_link_ready)
      link_fault_q <= 1'b1;
  end

  assign rf_stream_fault = adapter_fault || link_fault_q ||
                           core_underflow || core_protocol_error;
  assign rf_payload = send_payload && core_aresetn && rf_link_ready && !rf_stream_fault;
  assign rf_mute_request = !rf_payload;

  if (DSM_ARCH == 1 || DSM_ARCH == 3) begin : g_product
    tid32_thermo5_axi_lite_axis_frontend_tx #(
      .W(16), .GAIN_W(16), .STEP(DSM_ARCH == 1 ? 7168 : 5120),
      .DPD_MAX_TAPS(1), .INTERP_TAPS(2), .INTERP_CENTERED_CUBIC(1'b1),
      .BYPASS_DPD(1'b0), .FPGA_USE_XPM_FIFO(1'b0),
      .TIDSM_ORDER(DSM_ARCH == 1 ? 1 : 2), .DSM_ARCH(DSM_ARCH), .EF1_IMPL(EF1_IMPL),
      .DPD_IDLE_HOLD(DPD_IDLE_HOLD), .DPD_ACTIVE_POWER(DPD_ACTIVE_POWER),
      .MASH_ACC_W(18), .MASH_IN_SHIFT(0), .MASH_SATURATE(1'b1)
    ) u_core (
      .s_axil_aclk, .s_axil_aresetn, .s_axil_awaddr, .s_axil_awvalid, .s_axil_awready,
      .s_axil_wdata, .s_axil_wstrb, .s_axil_wvalid, .s_axil_wready, .s_axil_bresp,
      .s_axil_bvalid, .s_axil_bready, .s_axil_araddr, .s_axil_arvalid, .s_axil_arready,
      .s_axil_rdata, .s_axil_rresp, .s_axil_rvalid, .s_axil_rready,
      .s_axis_aclk, .s_axis_aresetn, .s_axis_tvalid, .s_axis_tready, .s_axis_tlast,
      .s_axis_i_vec, .s_axis_q_vec, .s_axis_tuser_frame_start,
      .s_axis_tuser_frame_gain, .s_axis_fifo_full, .core_clk, .core_aresetn,
      .core_underflow, .core_protocol_error, .core_run_request(), .core_tx_active,
      .pa_valid, .pa_data, .pa_ready, .cfg_busy, .cfg_done, .cfg_error
    );
  end else begin : g_invalid_sku
    $error("thermo5_asic_tx_top requires DSM_ARCH=1 (EF1) or DSM_ARCH=3 (MASH11)");
  end

  // This is the existing synthesizable word adapter used by the FPGA
  // parent. Only the raw digital output crosses the ASIC IP boundary.
  thermo5_raw64_continuous_tx u_rf_word_boundary (
    .clk(core_clk), .rst_n(core_aresetn),
    .link_ready(rf_link_ready && !link_fault_q && !core_underflow && !core_protocol_error),
    .run_request(core_tx_active), .pa_valid, .pa_data, .pa_ready,
    .gt_txdata(rf_parallel_data), .pa_enable(send_payload), .stream_fault(adapter_fault)
  );
endmodule

`default_nettype wire
