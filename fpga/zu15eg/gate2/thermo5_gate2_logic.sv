`timescale 1ns/1ps
module thermo5_gate2_logic #(
  parameter int ARCH = 1, ORDER = 1, STEP = 7168,
  parameter int STAGE_W = 12
) (
  input wire core_clk, src_clk, ps_reset_n, locked,
  output wire system_n, core_bus_n, source_bus_n, src_data_n,
  input wire [11:0] dsm_awaddr,
  input wire dsm_awvalid,
  output wire dsm_awready,
  input wire [31:0] dsm_wdata,
  input wire [3:0] dsm_wstrb,
  input wire dsm_wvalid,
  output wire dsm_wready,
  output wire [1:0] dsm_bresp,
  output wire dsm_bvalid,
  input wire dsm_bready,
  input wire [11:0] dsm_araddr,
  input wire dsm_arvalid,
  output wire dsm_arready,
  output wire [31:0] dsm_rdata,
  output wire [1:0] dsm_rresp,
  output wire dsm_rvalid,
  input wire dsm_rready,
  input wire [11:0] board_awaddr,
  input wire board_awvalid,
  output wire board_awready,
  input wire [31:0] board_wdata,
  input wire [3:0] board_wstrb,
  input wire board_wvalid,
  output wire board_wready,
  output wire [1:0] board_bresp,
  output wire board_bvalid,
  input wire board_bready,
  input wire [11:0] board_araddr,
  input wire board_arvalid,
  output wire board_arready,
  output wire [31:0] board_rdata,
  output wire [1:0] board_rresp,
  output wire board_rvalid,
  input wire board_rready,
  input wire [511:0] dma_data,
  input wire [63:0] dma_keep,
  input wire dma_valid, dma_last, dma_error_irq,
  output wire dma_ready,
  output wire [255:0] pa_word,
  output wire [3:0] pa_valid,
  output wire pa_fire, stream_valid, stream_ready, stream_last
);
  wire reset_request, core_data_n;
  wire [31:0] epoch;
  thermo5_gate2_epoch supervisor (
    core_clk, src_clk, ps_reset_n, locked, reset_request,
    system_n, core_bus_n, source_bus_n, epoch
  );
  dsm_reset_sync core_data_reset (core_clk, system_n, core_data_n);
  dsm_reset_sync src_data_reset (src_clk, system_n, src_data_n);

  wire [3:0] source_control;
  (* ASYNC_REG = "TRUE" *) logic [2:0] source_meta, source_sync;
  always_ff @(posedge src_clk) begin
    if (!src_data_n) begin source_meta <= 0; source_sync <= 0; end
    else begin source_meta <= source_control[2:0]; source_sync <= source_meta; end
  end

  wire [447:0] iq;
  wire [15:0] gain;
  wire packet_start, packet_last, packet_valid, packet_ready, staged, packet_fault;
  wire [31:0] ingress_gray;
  thermo5_gate2_stage #(.ADDR_W(STAGE_W)) stage (
    .clk(src_clk), .reset_n(src_data_n), .release_packet(source_sync[0] && !source_sync[1]),
    .dma_data(dma_data), .dma_keep(dma_keep), .dma_valid(dma_valid), .dma_last(dma_last),
    .dma_ready(dma_ready), .iq(iq), .gain(gain), .start(packet_start), .last(packet_last),
    .valid(packet_valid), .ready(packet_ready), .staged(staged), .packet_fault(packet_fault),
    .transfers_gray(ingress_gray)
  );
  (* ASYNC_REG = "TRUE" *) logic [2:0] status_meta, status_sync;
  (* ASYNC_REG = "TRUE" *) logic [31:0] count_meta, count_sync;
  logic [31:0] output_count;
  logic dma_fault;
  always_ff @(posedge core_clk) begin
    if (!core_data_n) begin
      status_meta <= 0;
      status_sync <= 0;
      count_meta <= 0;
      count_sync <= 0;
      output_count <= 0;
      dma_fault <= 0;
    end else begin
      status_meta <= {dma_error_irq, packet_fault, staged};
      status_sync <= status_meta;
      count_meta <= ingress_gray;
      count_sync <= count_meta;
      if (pa_fire) output_count <= output_count + 1'b1;
      if (status_sync[2]) dma_fault <= 1;
    end
  end

  function automatic [31:0] gray_decode(input [31:0] gray);
    for (int i = 0; i < 32; i++) gray_decode[i] = ^(gray >> i);
  endfunction

  wire [6:0] capture_addr;
  wire [7:0] capture_count;
  wire [255:0] capture_data;
  wire capture_overflow, underflow, protocol_error, tx_active;
  wire active_awready, active_wready, active_arready;
  assign dsm_awready = core_data_n && active_awready;
  assign dsm_wready = core_data_n && active_wready;
  assign dsm_arready = core_data_n && active_arready;
  thermo5_gate2_status status (
    .clk(core_clk), .reset_n(core_bus_n),
    .awaddr(board_awaddr),
    .awvalid(board_awvalid),
    .awready(board_awready),
    .wdata(board_wdata),
    .wstrb(board_wstrb),
    .wvalid(board_wvalid),
    .wready(board_wready),
    .bresp(board_bresp),
    .bvalid(board_bvalid),
    .bready(board_bready),
    .araddr(board_araddr),
    .arvalid(board_arvalid),
    .arready(board_arready),
    .rdata(board_rdata),
    .rresp(board_rresp),
    .rvalid(board_rvalid),
    .rready(board_rready),
    .faults({27'b0, dma_fault, status_sync[1], 1'b0, protocol_error, underflow}),
    .epoch(epoch), .inputs(gray_decode(count_sync)), .outputs(output_count),
    .status_bits({26'b0, capture_overflow, tx_active, (ARCH == 3), status_sync[1],
                  status_sync[0], core_data_n}),
    .capture_count(capture_count), .capture_data(capture_data), .capture_addr(capture_addr),
    .source_control(source_control), .reset_request(reset_request)
  );

  thermo5_gate1b_harness #(.ARCH(ARCH), .ORDER(ORDER), .STEP(STEP), .USE_XPM(1'b0)) replay (
    .axil_clk(core_clk), .src_clk(src_clk), .core_clk(core_clk), .reset_n(system_n),
    .axil_awaddr(dsm_awaddr[7:0]),
    .axil_awvalid(dsm_awvalid && core_data_n),
    .axil_awready(active_awready),
    .axil_wdata(dsm_wdata),
    .axil_wstrb(dsm_wstrb),
    .axil_wvalid(dsm_wvalid && core_data_n),
    .axil_wready(active_wready),
    .axil_bresp(dsm_bresp),
    .axil_bvalid(dsm_bvalid),
    .axil_bready(dsm_bready),
    .axil_araddr(dsm_araddr[7:0]),
    .axil_arvalid(dsm_arvalid && core_data_n),
    .axil_arready(active_arready),
    .axil_rdata(dsm_rdata),
    .axil_rresp(dsm_rresp),
    .axil_rvalid(dsm_rvalid),
    .axil_rready(dsm_rready),
    .use_rom(source_sync[1]), .rom_enable(source_sync[0]), .rom_repeat(source_sync[2]),
    .ext_valid(packet_valid), .ext_last(packet_last), .ext_start(packet_start),
    .ext_i(iq[223:0]), .ext_q(iq[447:224]), .ext_gain(gain), .ext_ready(packet_ready),
    .stall(source_control[3]), .capture_addr(capture_addr), .capture_data(capture_data),
    .capture_count(capture_count), .capture_overflow(capture_overflow),
    .src_valid(stream_valid), .src_ready(stream_ready), .src_last(stream_last), .accepted(),
    .pa_valid(pa_valid), .pa_word(pa_word), .pa_fire(pa_fire), .underflow(underflow),
    .protocol_error(protocol_error), .tx_active(tx_active), .cfg_busy(), .cfg_done(), .cfg_error()
  );
endmodule
