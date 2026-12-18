`timescale 1ns/1ps
module thermo5_gate2_top #(
  parameter int ARCH=1, ORDER=1, STEP=7168
)(
  input wire refclk_p, refclk_n
);
  wire refclk, feedback, src_raw, core_raw, src_clk, core_clk, locked;
  wire ps_clk, ps_reset_n, system_n, core_bus_n, src_data_n;
  IBUFDS ref_input (.I(refclk_p), .IB(refclk_n), .O(refclk));
  MMCME4_BASE #(
    .CLKIN1_PERIOD(5.0), .DIVCLK_DIVIDE(8), .CLKFBOUT_MULT_F(35.0),
    .CLKOUT0_DIVIDE_F(14.0), .CLKOUT1_DIVIDE(8)
  ) clocks (
    .CLKIN1(refclk), .CLKFBIN(feedback), .CLKFBOUT(feedback),
    .CLKOUT0(src_raw), .CLKOUT1(core_raw), .LOCKED(locked), .PWRDWN(1'b0), .RST(1'b0)
  );
  BUFG src_buffer (.I(src_raw), .O(src_clk));
  BUFG core_buffer (.I(core_raw), .O(core_clk));

  wire [31:0] dsm_awaddr;
  wire dsm_awvalid;
  wire dsm_awready;
  wire [31:0] dsm_wdata;
  wire [3:0] dsm_wstrb;
  wire dsm_wvalid;
  wire dsm_wready;
  wire [1:0] dsm_bresp;
  wire dsm_bvalid;
  wire dsm_bready;
  wire [31:0] dsm_araddr;
  wire dsm_arvalid;
  wire dsm_arready;
  wire [31:0] dsm_rdata;
  wire [1:0] dsm_rresp;
  wire dsm_rvalid;
  wire dsm_rready;
  wire [31:0] board_awaddr;
  wire board_awvalid;
  wire board_awready;
  wire [31:0] board_wdata;
  wire [3:0] board_wstrb;
  wire board_wvalid;
  wire board_wready;
  wire [1:0] board_bresp;
  wire board_bvalid;
  wire board_bready;
  wire [31:0] board_araddr;
  wire board_arvalid;
  wire board_arready;
  wire [31:0] board_rdata;
  wire [1:0] board_rresp;
  wire board_rvalid;
  wire board_rready;
  wire [511:0] dma_data;
  wire [63:0] dma_keep;
  wire dma_valid, dma_last, dma_ready, dma_irq;
  wire [255:0] pa_word;
  wire [3:0] pa_valid;
  wire pa_fire, stream_valid, stream_ready, stream_last;

  soc fabric (
    .ps_clk(ps_clk), .ps_resetn(ps_reset_n), .core_clk(core_clk), .src_clk(src_clk),
    .core_resetn(core_bus_n), .src_data_resetn(src_data_n), .ps_data_resetn(system_n),
    .dma_irq(dma_irq), .STREAM_tdata(dma_data), .STREAM_tkeep(dma_keep),
    .STREAM_tlast(dma_last), .STREAM_tvalid(dma_valid), .STREAM_tready(dma_ready),
    .DSM_awaddr(dsm_awaddr),
    .DSM_awvalid(dsm_awvalid),
    .DSM_awready(dsm_awready),
    .DSM_wdata(dsm_wdata),
    .DSM_wstrb(dsm_wstrb),
    .DSM_wvalid(dsm_wvalid),
    .DSM_wready(dsm_wready),
    .DSM_bresp(dsm_bresp),
    .DSM_bvalid(dsm_bvalid),
    .DSM_bready(dsm_bready),
    .DSM_araddr(dsm_araddr),
    .DSM_arvalid(dsm_arvalid),
    .DSM_arready(dsm_arready),
    .DSM_rdata(dsm_rdata),
    .DSM_rresp(dsm_rresp),
    .DSM_rvalid(dsm_rvalid),
    .DSM_rready(dsm_rready),
    .BOARD_awaddr(board_awaddr),
    .BOARD_awvalid(board_awvalid),
    .BOARD_awready(board_awready),
    .BOARD_wdata(board_wdata),
    .BOARD_wstrb(board_wstrb),
    .BOARD_wvalid(board_wvalid),
    .BOARD_wready(board_wready),
    .BOARD_bresp(board_bresp),
    .BOARD_bvalid(board_bvalid),
    .BOARD_bready(board_bready),
    .BOARD_araddr(board_araddr),
    .BOARD_arvalid(board_arvalid),
    .BOARD_arready(board_arready),
    .BOARD_rdata(board_rdata),
    .BOARD_rresp(board_rresp),
    .BOARD_rvalid(board_rvalid),
    .BOARD_rready(board_rready)
  );
  thermo5_gate2_logic #(.ARCH(ARCH), .ORDER(ORDER), .STEP(STEP)) integration (
    .core_clk(core_clk), .src_clk(src_clk), .ps_reset_n(ps_reset_n), .locked(locked),
    .system_n(system_n), .core_bus_n(core_bus_n), .source_bus_n(), .src_data_n(src_data_n),
    .dsm_awaddr(dsm_awaddr[11:0]),
    .dsm_awvalid(dsm_awvalid),
    .dsm_awready(dsm_awready),
    .dsm_wdata(dsm_wdata),
    .dsm_wstrb(dsm_wstrb),
    .dsm_wvalid(dsm_wvalid),
    .dsm_wready(dsm_wready),
    .dsm_bresp(dsm_bresp),
    .dsm_bvalid(dsm_bvalid),
    .dsm_bready(dsm_bready),
    .dsm_araddr(dsm_araddr[11:0]),
    .dsm_arvalid(dsm_arvalid),
    .dsm_arready(dsm_arready),
    .dsm_rdata(dsm_rdata),
    .dsm_rresp(dsm_rresp),
    .dsm_rvalid(dsm_rvalid),
    .dsm_rready(dsm_rready),
    .board_awaddr(board_awaddr[11:0]),
    .board_awvalid(board_awvalid),
    .board_awready(board_awready),
    .board_wdata(board_wdata),
    .board_wstrb(board_wstrb),
    .board_wvalid(board_wvalid),
    .board_wready(board_wready),
    .board_bresp(board_bresp),
    .board_bvalid(board_bvalid),
    .board_bready(board_bready),
    .board_araddr(board_araddr[11:0]),
    .board_arvalid(board_arvalid),
    .board_arready(board_arready),
    .board_rdata(board_rdata),
    .board_rresp(board_rresp),
    .board_rvalid(board_rvalid),
    .board_rready(board_rready),
    .dma_data(dma_data), .dma_keep(dma_keep), .dma_valid(dma_valid), .dma_last(dma_last),
    .dma_error_irq(dma_irq), .dma_ready(dma_ready), .pa_word(pa_word), .pa_valid(pa_valid),
    .pa_fire(pa_fire), .stream_valid(stream_valid), .stream_ready(stream_ready),
    .stream_last(stream_last)
  );
  gate2_ila core_ila (.clk(core_clk), .probe0(pa_valid), .probe1(pa_word),
                      .probe2({pa_fire, locked, core_bus_n}));
  gate2_src_ila source_ila (.clk(src_clk),
                            .probe0({stream_valid, stream_ready, stream_last, dma_valid, dma_ready}));
endmodule
