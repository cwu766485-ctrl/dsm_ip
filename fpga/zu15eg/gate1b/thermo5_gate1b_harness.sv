`timescale 1ns/1ps
module thermo5_gate1b_harness #(
  parameter int ARCH = 1,
  parameter int ORDER = 1,
  parameter int STEP = 7168,
  parameter bit USE_XPM = 1'b0
) (
  input wire axil_clk, src_clk, core_clk, reset_n,
  input wire [7:0] axil_awaddr,
  input wire axil_awvalid,
  output wire axil_awready,
  input wire [31:0] axil_wdata,
  input wire [3:0] axil_wstrb,
  input wire axil_wvalid,
  output wire axil_wready,
  output wire [1:0] axil_bresp,
  output wire axil_bvalid,
  input wire axil_bready,
  input wire [7:0] axil_araddr,
  input wire axil_arvalid,
  output wire axil_arready,
  output wire [31:0] axil_rdata,
  output wire [1:0] axil_rresp,
  output wire axil_rvalid,
  input wire axil_rready,
  input wire use_rom, rom_enable, rom_repeat,
  input wire ext_valid, ext_last, ext_start,
  input wire [223:0] ext_i, ext_q,
  input wire [15:0] ext_gain,
  output wire ext_ready,
  input wire stall,
  input wire [6:0] capture_addr,
  output logic [255:0] capture_data,
  output logic [7:0] capture_count,
  output logic capture_overflow,
  output wire src_valid, src_ready, src_last,
  output logic [7:0] accepted,
  output wire [3:0] pa_valid,
  output wire [255:0] pa_word,
  output wire pa_fire, underflow, protocol_error, tx_active,
  output wire cfg_busy, cfg_done, cfg_error
);
  if (!((ARCH == 1 && ORDER == 1 && STEP == 7168) ||
        (ARCH == 3 && ORDER == 2 && STEP == 5120))) begin : g_invalid_sku
    unsupported_gate1b_sku invalid_sku();
  end

  wire axil_rst_n, src_rst_n, core_rst_n;
  dsm_reset_sync ctrl_reset (axil_clk, reset_n, axil_rst_n);
  dsm_reset_sync src_reset (src_clk, reset_n, src_rst_n);
  dsm_reset_sync core_reset (core_clk, reset_n, core_rst_n);

  // Source controls are source-clocked. Select the input path while in reset.
  (* ram_style = "block" *) logic [447:0] stimulus [0:63];
  initial $readmemh("stimulus.mem", stimulus);
  logic [5:0] index;
  logic [447:0] rom_word;
  logic rom_valid, rom_finished;
  wire rom_fire = rom_valid && use_rom && src_ready;
  wire [5:0] rom_read_addr = rom_fire ? index + 6'd1 : index;
  always_ff @(posedge src_clk)
    if (!rom_valid || rom_fire)
      rom_word <= stimulus[rom_read_addr];

  always_ff @(posedge src_clk) begin
    if (!src_rst_n) begin
      index <= 0;
      rom_valid <= 0;
      rom_finished <= 0;
      accepted <= 0;
    end else begin
      if (use_rom && !rom_valid && !rom_finished && rom_enable)
        rom_valid <= 1;
      if (rom_fire) begin
        index <= index + 1'b1;
        if (!rom_enable || (!rom_repeat && index == 31))
          rom_valid <= 0;
        if (!rom_repeat && index == 31)
          rom_finished <= 1;
      end
      if (src_valid && src_ready && accepted != 8'hff)
        accepted <= accepted + 1'b1;
    end
  end

  assign ext_ready = !use_rom && src_ready;
  assign src_valid = use_rom ? rom_valid : ext_valid;
  assign src_last = use_rom ? (&index[4:0]) : ext_last;
  wire src_start = use_rom ? (index[4:0] == 0) : ext_start;
  wire [223:0] src_i = use_rom ? rom_word[223:0] : ext_i;
  wire [223:0] src_q = use_rom ? rom_word[447:224] : ext_q;
  wire [15:0] src_gain = use_rom ? 16'd16384 : ext_gain;

  wire [63:0] pa_data [0:3];
  assign pa_word = {pa_data[3], pa_data[2], pa_data[1], pa_data[0]};
  assign pa_fire = (&pa_valid) && !stall;
  (* ram_style = "block" *) logic [255:0] capture_mem [0:127];
  always_ff @(posedge core_clk) begin
    capture_data <= capture_mem[capture_addr];
    if (core_rst_n && pa_fire && !capture_count[7])
      capture_mem[capture_count[6:0]] <= pa_word;
  end
  always_ff @(posedge core_clk)
    if (!core_rst_n) begin
      capture_count <= 0;
      capture_overflow <= 0;
    end else if (pa_fire) begin
      if (!capture_count[7]) capture_count <= capture_count + 1'b1;
      else capture_overflow <= 1;
    end

  tid32_thermo5_axi_lite_axis_frontend_tx #(
    .DSM_ARCH(ARCH), .TIDSM_ORDER(ORDER), .STEP(STEP), .W(16), .GAIN_W(16),
    .DPD_MAX_TAPS(1), .INTERP_TAPS(2), .INTERP_CENTERED_CUBIC(1'b1), .BYPASS_DPD(1'b0),
    .FPGA_USE_XPM_FIFO(USE_XPM), .MASH_ACC_W(18), .MASH_IN_SHIFT(0), .MASH_SATURATE(1'b1)
  ) dut (
    .s_axil_aclk(axil_clk), .s_axil_aresetn(axil_rst_n),
    .s_axil_awaddr(axil_awaddr),
    .s_axil_awvalid(axil_awvalid),
    .s_axil_awready(axil_awready),
    .s_axil_wdata(axil_wdata),
    .s_axil_wstrb(axil_wstrb),
    .s_axil_wvalid(axil_wvalid),
    .s_axil_wready(axil_wready),
    .s_axil_bresp(axil_bresp),
    .s_axil_bvalid(axil_bvalid),
    .s_axil_bready(axil_bready),
    .s_axil_araddr(axil_araddr),
    .s_axil_arvalid(axil_arvalid),
    .s_axil_arready(axil_arready),
    .s_axil_rdata(axil_rdata),
    .s_axil_rresp(axil_rresp),
    .s_axil_rvalid(axil_rvalid),
    .s_axil_rready(axil_rready),
    .s_axis_aclk(src_clk), .s_axis_aresetn(src_rst_n),
    .s_axis_tvalid(src_valid), .s_axis_tready(src_ready), .s_axis_tlast(src_last),
    .s_axis_i_vec(src_i), .s_axis_q_vec(src_q), .s_axis_tuser_frame_start(src_start),
    .s_axis_tuser_frame_gain(src_gain), .s_axis_fifo_full(),
    .core_clk(core_clk), .core_aresetn(core_rst_n),
    .core_underflow(underflow), .core_protocol_error(protocol_error),
    .core_run_request(), .core_tx_active(tx_active),
    .pa_valid(pa_valid), .pa_data(pa_data), .pa_ready({4{!stall}}),
    .cfg_busy(cfg_busy), .cfg_done(cfg_done), .cfg_error(cfg_error)
  );
endmodule
