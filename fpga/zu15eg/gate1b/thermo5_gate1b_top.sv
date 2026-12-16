`timescale 1ns/1ps
module thermo5_gate1b_top #(
  parameter int ARCH = 1, ORDER = 1, STEP = 7168,
  parameter int RATE_DIV = 2,
  parameter bit USE_XPM = 1'b0
)(input wire refclk_p, refclk_n);
  wire refclk, feedback, src_raw, core_raw;
  wire src_clk, core_clk, locked;
  wire axil_clk = core_clk;
  // Reuse the diagnostic 200 MHz -> 875 MHz VCO and exact 7:4 ratio.
  IBUFDS ref_input (.I(refclk_p), .IB(refclk_n), .O(refclk));
  MMCME4_BASE #(
    .CLKIN1_PERIOD(5.0), .DIVCLK_DIVIDE(8), .CLKFBOUT_MULT_F(35.0),
    .CLKOUT0_DIVIDE_F(7.0 * RATE_DIV), .CLKOUT1_DIVIDE(4 * RATE_DIV)
  ) clocks (
    .CLKIN1(refclk), .CLKFBIN(feedback), .CLKFBOUT(feedback),
    .CLKOUT0(src_raw), .CLKOUT1(core_raw), .LOCKED(locked),
    .PWRDWN(1'b0), .RST(1'b0)
  );
  BUFG src_buffer (.I(src_raw), .O(src_clk));
  BUFG core_buffer (.I(core_raw), .O(core_clk));

  wire release_reset, play, repeat_frame, stall;
  wire [6:0] capture_addr;
  wire [255:0] capture_data, pa_word;
  wire [7:0] capture_count, accepted;
  wire [3:0] pa_valid;
  wire src_valid, src_ready, src_last, pa_fire, underflow, protocol_error;
  wire tx_active, busy, done, cfg_error, overflow, jtag_reset_n;
  wire reset_n;
  thermo5_gate1b_reset epoch (
    .core_clk(core_clk), .locked(locked),
    .release_reset(release_reset), .reset_n(reset_n)
  );
  dsm_reset_sync jtag_reset (axil_clk, reset_n, jtag_reset_n);

  (* ASYNC_REG = "TRUE" *) logic [1:0] play_sync = '0, repeat_sync = '0;
  always_ff @(posedge src_clk) begin
    play_sync <= {play_sync[0], play};
    repeat_sync <= {repeat_sync[0], repeat_frame};
  end
  wire [31:0] axil_awaddr;
  wire axil_awvalid;
  wire axil_awready;
  wire [31:0] axil_wdata;
  wire [3:0] axil_wstrb;
  wire axil_wvalid;
  wire axil_wready;
  wire [1:0] axil_bresp;
  wire axil_bvalid;
  wire axil_bready;
  wire [31:0] axil_araddr;
  wire axil_arvalid;
  wire axil_arready;
  wire [31:0] axil_rdata;
  wire [1:0] axil_rresp;
  wire axil_rvalid;
  wire axil_rready;
  gate1a_jtag_axi host (
    .aclk(axil_clk), .aresetn(jtag_reset_n),
    .m_axi_awaddr(axil_awaddr),
    .m_axi_awvalid(axil_awvalid),
    .m_axi_awready(axil_awready),
    .m_axi_wdata(axil_wdata),
    .m_axi_wstrb(axil_wstrb),
    .m_axi_wvalid(axil_wvalid),
    .m_axi_wready(axil_wready),
    .m_axi_bresp(axil_bresp),
    .m_axi_bvalid(axil_bvalid),
    .m_axi_bready(axil_bready),
    .m_axi_araddr(axil_araddr),
    .m_axi_arvalid(axil_arvalid),
    .m_axi_arready(axil_arready),
    .m_axi_rdata(axil_rdata),
    .m_axi_rresp(axil_rresp),
    .m_axi_rvalid(axil_rvalid),
    .m_axi_rready(axil_rready)
  );

  thermo5_gate1b_harness #(.ARCH(ARCH), .ORDER(ORDER), .STEP(STEP), .USE_XPM(USE_XPM)) replay (
    .axil_clk(axil_clk), .src_clk(src_clk), .core_clk(core_clk), .reset_n(reset_n),
    .axil_awaddr(axil_awaddr[7:0]),
    .axil_awvalid(axil_awvalid),
    .axil_awready(axil_awready),
    .axil_wdata(axil_wdata),
    .axil_wstrb(axil_wstrb),
    .axil_wvalid(axil_wvalid),
    .axil_wready(axil_wready),
    .axil_bresp(axil_bresp),
    .axil_bvalid(axil_bvalid),
    .axil_bready(axil_bready),
    .axil_araddr(axil_araddr[7:0]),
    .axil_arvalid(axil_arvalid),
    .axil_arready(axil_arready),
    .axil_rdata(axil_rdata),
    .axil_rresp(axil_rresp),
    .axil_rvalid(axil_rvalid),
    .axil_rready(axil_rready),
    .use_rom(1'b1), .rom_enable(play_sync[1]), .rom_repeat(repeat_sync[1]),
    .ext_valid(1'b0), .ext_last(1'b0), .ext_start(1'b0), .ext_ready(),
    .ext_i('0), .ext_q('0), .ext_gain('0), .stall(stall),
    .capture_addr(capture_addr), .capture_data(capture_data), .capture_count(capture_count),
    .capture_overflow(overflow), .src_valid(src_valid), .src_ready(src_ready),
    .src_last(src_last), .accepted(accepted), .pa_valid(pa_valid), .pa_word(pa_word),
    .pa_fire(pa_fire), .underflow(underflow), .protocol_error(protocol_error),
    .tx_active(tx_active), .cfg_busy(busy), .cfg_done(done), .cfg_error(cfg_error)
  );
  gate1a_core_ila core_ila (.clk(core_clk), .probe0(pa_valid), .probe1(pa_word),
    .probe2(capture_count), .probe3({pa_fire, underflow, protocol_error, overflow, tx_active}));
  gate1a_source_ila source_ila (.clk(src_clk), .probe0(src_valid),
    .probe1({src_ready, src_last}), .probe2(accepted));
  gate1a_vio controls (.clk(core_clk), .probe_out0(release_reset),
    .probe_out1(play), .probe_out2(repeat_frame), .probe_out3(stall),
    .probe_out4(capture_addr), .probe_in0(capture_data), .probe_in1(capture_count),
    .probe_in2({locked, underflow, protocol_error, overflow, tx_active}));
endmodule
