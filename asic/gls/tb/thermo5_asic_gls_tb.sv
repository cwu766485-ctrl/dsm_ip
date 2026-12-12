`timescale 1ns/1fs

module thermo5_asic_gls_tb;
  import uvm_pkg::*;
  import thermo5_sku_uvm_pkg::*;
  `include "uvm_macros.svh"

  logic src_clk=0, core_clk=0, axil_clk=0;
  logic axil_rst_n=0, rf_link_ready=0, test_se=0, test_reset_disable=0, scan_enable=0;
  always #4 src_clk=~src_clk;
  always #2.285714 core_clk=~core_clk;
  always #5 axil_clk=~axil_clk;

  thermo5_sku_if bus(src_clk, core_clk);
  thermo5_axil_if axil(axil_clk, axil_rst_n);
  wire [255:0] rf_parallel_data;
  wire rf_payload, rf_mute_request, rf_stream_fault;
  wire gate_clk = dut.g_product_u_core.u_cfg.clk_gate_wdata_q_reg.ENCLK;
  // Top-scope aliases keep this small VCD portable across VCS releases.
  wire [8:0] stream_trace = {bus.src_rst_n,bus.src_valid,bus.src_ready,bus.src_last,bus.fifo_full,
                             bus.core_rst_n,bus.underflow,bus.cfg_busy,bus.cfg_done};
  wire cfg_error_trace = bus.cfg_error;
  wire [7:0] awaddr_trace = axil.awaddr, araddr_trace = axil.araddr;
  wire [31:0] wdata_trace = axil.wdata, rdata_trace = axil.rdata;
  wire [13:0] axil_trace = {axil.awvalid,axil.awready,axil.wvalid,axil.wready,
                            axil.bvalid,axil.bready,axil.bresp,axil.arvalid,axil.arready,
                            axil.rvalid,axil.rready,axil.rresp};
  int gate_edges;
  always @(posedge gate_clk) gate_edges++;
  // Ingress async FIFO entry-0 write clock gate (same instance in both SKUs):
  // it opens only when a source beat is written to entry 0.
  wire fifo_gate_clk =
    dut.g_product_u_core.u_cdc.g_generic_fifo_u_async_fifo.clk_gate_mem_reg_0_.ENCLK;
  int fifo_gate_edges;
  always @(posedge fifo_gate_clk) fifo_gate_edges++;

  thermo5_asic_tx_top dut (
    .s_axil_aclk(axil_clk), .s_axil_aresetn(axil_rst_n),
    .s_axil_awaddr(axil.awaddr), .s_axil_awvalid(axil.awvalid), .s_axil_awready(axil.awready),
    .s_axil_wdata(axil.wdata), .s_axil_wstrb(axil.wstrb), .s_axil_wvalid(axil.wvalid), .s_axil_wready(axil.wready),
    .s_axil_bresp(axil.bresp), .s_axil_bvalid(axil.bvalid), .s_axil_bready(axil.bready),
    .s_axil_araddr(axil.araddr), .s_axil_arvalid(axil.arvalid), .s_axil_arready(axil.arready),
    .s_axil_rdata(axil.rdata), .s_axil_rresp(axil.rresp), .s_axil_rvalid(axil.rvalid), .s_axil_rready(axil.rready),
    .s_axis_aclk(src_clk), .s_axis_aresetn(bus.src_rst_n),
    .s_axis_tvalid(bus.src_valid), .s_axis_tready(bus.src_ready), .s_axis_tlast(bus.src_last),
    .s_axis_i_vec(bus.src_i), .s_axis_q_vec(bus.src_q),
    .s_axis_tuser_frame_start(bus.frame_start), .s_axis_tuser_frame_gain(bus.frame_gain),
    .s_axis_fifo_full(bus.fifo_full), .core_clk(core_clk), .core_aresetn(bus.core_rst_n),
    .core_underflow(bus.underflow), .core_protocol_error(bus.protocol_error),
    .rf_link_ready, .rf_parallel_data, .rf_payload, .rf_mute_request, .rf_stream_fault,
    .cfg_busy(bus.cfg_busy), .cfg_done(bus.cfg_done), .cfg_error(bus.cfg_error),
    .test_mode(1'b0), .test_reset_disable, .scan_enable, .test_se,
    `include "scan_inputs.svh"
  );

  assign bus.pa_valid = {4{rf_payload}};
  assign bus.pa_ready = 4'hf;
  for (genvar lane=0; lane<4; lane++)
    assign bus.pa_data[lane] = rf_parallel_data[64*lane+:64];

  bit expect_underflow;
  always @(posedge core_clk) if (bus.core_rst_n && !test_se) begin
    if ($isunknown({rf_payload, rf_mute_request, rf_stream_fault, bus.underflow, bus.protocol_error,
                    bus.cfg_busy, bus.cfg_done, bus.cfg_error, rf_parallel_data}))
      $fatal(1, "Unknown on functional RF or status interface");
    if (bus.underflow && rf_payload)
      $fatal(1, "RF payload remained enabled during underflow");
    if (rf_mute_request !== !rf_payload || bus.protocol_error ||
        (rf_stream_fault && !(expect_underflow && bus.underflow)))
      $fatal(1, "Unexpected RF fault, framing error or mute");
  end
  always @(posedge src_clk) if (bus.src_rst_n && !test_se)
    if ($isunknown({bus.src_ready, bus.fifo_full})) $fatal(1, "Unknown AXI-Stream control");
  always @(posedge axil_clk) if (axil_rst_n && !test_se)
    if ($isunknown({axil.awready, axil.wready, axil.arready, axil.bvalid, axil.rvalid}) ||
        (axil.bvalid && $isunknown(axil.bresp)) ||
        (axil.rvalid && $isunknown({axil.rresp, axil.rdata})))
      $fatal(1, "Unknown AXI-Lite response");

  task automatic require_muted();
    if ({rf_mute_request,rf_payload} !== 2'b10 ||
        rf_parallel_data !== {4{64'haaaa_aaaa_aaaa_aaaa}})
      $fatal(1, "Expected muted idle transport");
  endtask

  task automatic reset_epoch();
    // Common assertion, then release off each domain's active edge.
    #1;
    axil_rst_n=0; bus.src_rst_n=0; bus.core_rst_n=0; rf_link_ready=0;
    repeat (8) @(negedge axil_clk);
    require_muted();
    axil_rst_n=1;
    @(negedge src_clk); bus.src_rst_n=1;
    @(negedge core_clk); bus.core_rst_n=1;
    repeat (5) @(negedge core_clk);
    rf_link_ready=1;
    require_muted();
  endtask

  `include "thermo5_asic_gls_test.svh"

  initial begin
    bus.src_rst_n=0; bus.core_rst_n=0;
    if ($test$plusargs("WAVE")) begin
      $dumpfile("boundary.vcd");
      $dumpvars(1,thermo5_asic_gls_tb);
    end
    uvm_config_db#(virtual thermo5_sku_if)::set(null,"uvm_test_top*","vif",bus);
    uvm_config_db#(virtual thermo5_axil_if)::set(null,"uvm_test_top.control.*","vif",axil);
    run_test("thermo5_asic_gls_test");
  end

  initial begin
    #100000;
    $fatal(1,"GLS watchdog expired");
  end
endmodule
