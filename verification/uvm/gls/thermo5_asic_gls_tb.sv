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

  class thermo5_asic_gls_test extends uvm_test;
    `uvm_component_utils(thermo5_asic_gls_test)
    thermo5_source_agent source;
    thermo5_axil_agent control;
    thermo5_pa_monitor output_monitor;
    thermo5_pa_scoreboard scoreboard;
    thermo5_sku_config cfg;
    string scenario;

    function new(string name, uvm_component parent); super.new(name,parent); endfunction

    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      cfg=thermo5_sku_config::type_id::create("cfg");
      if (!$value$plusargs("VECTORS=%s",cfg.vector_dir) ||
          !$value$plusargs("WORDS=%d",cfg.core_words) ||
          !$value$plusargs("SCENARIO=%s",scenario) ||
          cfg.core_words < 112 || cfg.core_words % 56 != 0)
        `uvm_fatal("ARGS","Expected VECTORS, SCENARIO and packet-aligned WORDS >= 112")
      cfg.source_beats=cfg.core_words*4/7;
      cfg.expect_pa=1;
      uvm_config_db#(thermo5_sku_config)::set(this,"*","cfg",cfg);
      source=thermo5_source_agent::type_id::create("source",this);
      control=thermo5_axil_agent::type_id::create("control",this);
      output_monitor=thermo5_pa_monitor::type_id::create("output_monitor",this);
      scoreboard=thermo5_pa_scoreboard::type_id::create("scoreboard",this);
    endfunction

    function void connect_phase(uvm_phase phase);
      super.connect_phase(phase);
      source.monitor.ap.connect(scoreboard.source_imp);
      output_monitor.ap.connect(scoreboard.pa_imp);
    endfunction

    task access_reg(bit write_reg, bit [7:0] addr, bit [31:0] data, output bit [31:0] result);
      thermo5_axil_access_sequence seq=thermo5_axil_access_sequence::type_id::create("access_seq");
      seq.is_write=write_reg;
      seq.addr=addr;
      seq.data=data;
      seq.w_delay=1;
      seq.start(control.sequencer);
      if (seq.resp != 0) `uvm_fatal("AXIL","Unexpected AXI-Lite response")
      result=seq.rdata;
    endtask

    task write_reg(bit [7:0] addr, bit [31:0] data);
      bit [31:0] unused;
      access_reg(1,addr,data,unused);
    endtask

    task read_reg(bit [7:0] addr, output bit [31:0] data);
      access_reg(0,addr,0,data);
    endtask

    task send(int count, bit complete);
      thermo5_source_sequence seq=thermo5_source_sequence::type_id::create("source_seq");
      seq.cfg=cfg;
      seq.beat_count=count;
      seq.mark_last=complete;
      seq.start(source.sequencer);
    endtask

    task check_idle_and_id();
      bit [31:0] result;
      require_muted();
      read_reg(8'h0c,result);
      if (result !== 32'h54483501) `uvm_fatal("ID","Unexpected ASIC AXI-Lite ID")
    endtask

    task stream(bit starve);
      int stalls_start=source.monitor.stall_cycles;
      expect_underflow=starve;
      fork
        send(cfg.source_beats,1);
        begin
          wait (bus.accepted_beats>=12);
          write_reg(0,1);
          if (!starve) begin
            wait (bus.accepted_beats>=cfg.source_beats-12);
            write_reg(0,0);
          end else begin
            while (source.monitor.accepted_last_count==0) begin
              @(negedge core_clk);
              if (bus.underflow && source.monitor.accepted_last_count==0)
                `uvm_fatal("EARLY_UNDERFLOW","Ingress starved before TLAST")
            end
          end
        end
      join
      if (starve) begin
        wait (bus.underflow===1'b1);
        // The ASIC mutes on ingress underflow. Compare every transmitted
        // word through the cutoff, which must occur in the final quantum.
        if (scoreboard.checked < cfg.core_words-56)
          `uvm_fatal("STARVE_PREFIX","Starvation occurred before the last output quantum")
      end else begin
        wait (scoreboard.checked==cfg.core_words);
      end
      repeat (16) @(negedge core_clk);
      require_muted();
      if ({bus.underflow,rf_stream_fault} !== {starve,starve} ||
          scoreboard.source_checked!=cfg.source_beats || source.monitor.accepted_last_count!=1 ||
          source.monitor.stall_cycles==stalls_start)
        `uvm_fatal("STREAM","Source, stall, TLAST or underflow outcome mismatch")
    endtask

    task check_scan_switch();
      int edges_at_start;
      @(negedge axil_clk);
      // Enter shift with reset overrides asserted and deassert in the low phase.
      scan_enable=1; test_reset_disable=1; test_se=1; rf_link_ready=0;
      edges_at_start=gate_edges;
      repeat (8) @(negedge axil_clk);
      if (gate_edges-edges_at_start != 8) `uvm_fatal("ICG_BYPASS","Expected eight bypass edges")
      scan_enable=0; // Capture controls, including ICG and reset bypass.
      edges_at_start=gate_edges;
      repeat (2) @(negedge axil_clk);
      if (gate_edges-edges_at_start != 2) `uvm_fatal("ICG_CAPTURE","Expected two bypass edges")
      test_se=0; test_reset_disable=0;
      reset_epoch();
      check_idle_and_id();
    endtask

    task run_phase(uvm_phase phase);
      int aborted_words, aborted_beats;
      int edges_at_start;
      bit [31:0] result;
      phase.raise_objection(this);
      reset_epoch();
      check_idle_and_id();
      case (scenario)
        "config": begin
          @(negedge axil_clk);
          edges_at_start=gate_edges;
          repeat (8) @(negedge axil_clk);
          if (gate_edges!=edges_at_start || gate_clk!==0)
            `uvm_fatal("ICG_IDLE","AXI-Lite write-data gate did not stop at idle")
          write_reg(8'h10,32'h4000);
          if (gate_edges-edges_at_start!=1)
            `uvm_fatal("ICG_WRITE","Expected one functional W-handshake gate pulse")
          read_reg(8'h10,result);
          if (result!==32'h4000) `uvm_fatal("READBACK","Unity coefficient readback mismatch")
          write_reg(0,2);
          repeat (10) @(negedge core_clk);
          if ({bus.cfg_busy,bus.cfg_done,bus.cfg_error}!==3'b100)
            `uvm_fatal("COMMIT","Expected pending configuration until frame boundary")
          stream(0);
          if ({bus.cfg_busy,bus.cfg_done,bus.cfg_error}!==3'b010)
            `uvm_fatal("COMMIT","Frame boundary did not apply the pending configuration")
        end
        "starvation": stream(1);
        "reset_stream": begin
          fork
            send(48,0);
            begin
              wait (bus.accepted_beats>=12);
              write_reg(0,1);
            end
          join
          wait (scoreboard.checked>=8);
          @(negedge core_clk);
          aborted_words=scoreboard.checked;
          aborted_beats=scoreboard.source_checked;
          if (!rf_payload || aborted_words>=cfg.core_words || source.monitor.accepted_last_count!=0)
            `uvm_fatal("RESET_WINDOW","Reset must interrupt active payload before TLAST")
          reset_epoch();
          check_idle_and_id();
          stream(0);
        end
        "scan_switch": begin
          check_scan_switch();
          stream(0);
        end
        default: `uvm_fatal("SCENARIO",scenario)
      endcase
      `uvm_info("GLS_RESULT",$sformatf(
        "THERMO5_GLS_PASS scenario=%s beats=%0d words=%0d stalls=%0d gate_edges=%0d abort_beats=%0d abort_words=%0d underflow=%b",
        scenario,scoreboard.source_checked,scoreboard.checked,source.monitor.stall_cycles,
        gate_edges,aborted_beats,aborted_words,bus.underflow),UVM_NONE)
      phase.drop_objection(this);
    endtask
  endclass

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
