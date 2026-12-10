// Start AXI-Stream on the first legal cycle after external source reset, while
// the DUT's two-flop local reset synchronizer is still releasing. This checks
// that READY does not acknowledge a beat the FIFO cannot yet store.
class thermo5_sku_axil_reset_release_source_test extends thermo5_sku_axil_product_identity_test;
  `uvm_component_utils(thermo5_sku_axil_reset_release_source_test)

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  virtual function void configure_case();
    super.configure_case();
    // The shared 56-word Golden vector contains three legal frame-start
    // markers. Keep the configuration aligned with that immutable vector;
    // this test exercises one AXIS packet spanning those DSP frames.
    if (cfg.core_words!=56 || cfg.source_beats!=32)
      `uvm_fatal("RESET_EDGE_WORDS",
        "Use CORE_WORDS=56 for one legal 32-beat product packet")
  endfunction

  virtual task run_phase(uvm_phase phase);
    bit [1:0] resp;
    int unsigned wait_cycles;
    phase.raise_objection(this);
    fork
      begin
        fork
          send_source(cfg.source_beats);
          begin
            wait(vif.src_rst_n && !vif.core_rst_n);
            wait(vif.src_valid);
            if (vif.cdc_source_reset_released !== 1'b0)
              `uvm_fatal("RESET_EDGE_WINDOW",
                "Source stimulus did not overlap the CDC local reset-release window")
            if (vif.src_ready !== 1'b0)
              `uvm_fatal("RESET_EDGE_READY",
                "CDC acknowledged AXIS data before its source-domain FIFO reset released")
            while (!vif.cdc_source_reset_released) begin
              @(negedge vif.src_clk);
              if (!vif.cdc_source_reset_released &&
                  vif.src_valid && vif.src_ready)
                `uvm_fatal("RESET_EDGE_HANDSHAKE",
                  "AXIS transfer was acknowledged while the source FIFO remained in reset")
            end
            wait(vif.core_rst_n);
            wait_axil_reset_release();
            wait(env.source.monitor.accepted_beats>=4);
            axil_write(8'h00,32'h1,2,0,resp);
            if (resp!=2'b00) `uvm_fatal("RESET_EDGE_RUN","RUN request failed")
            wait(env.source.monitor.accepted_beats>=20);
            axil_write(8'h00,32'd0,0,1,resp);
            if (resp!=2'b00) `uvm_fatal("RESET_EDGE_STOP","STOP request failed")

            wait_cycles=0;
            while (env.scoreboard.checked<cfg.core_words && wait_cycles<12000) begin
              @(posedge vif.core_clk);
              wait_cycles++;
            end
            if (env.scoreboard.checked!=cfg.core_words)
              `uvm_fatal("RESET_EDGE_STREAM_TIMEOUT",
                $sformatf("reset-window stream checked %0d/%0d words",
                  env.scoreboard.checked,cfg.core_words))
            check_full();
            if (vif.protocol_error || vif.underflow ||
                env.coverage.cdc_frame_end_events!=1)
              `uvm_fatal("RESET_EDGE_STATUS",
                $sformatf("protocol=%b underflow=%b cdc_frame_end=%0d",
                  vif.protocol_error,vif.underflow,
                  env.coverage.cdc_frame_end_events))
            `uvm_info("SKU_PASS",
              "THERMO5_AXIL_RESET_RELEASE_SOURCE_UVM_PASS: early legal AXIS valid was backpressured through local reset release; 32 beats and all 56 four-plane output words matched",
              UVM_NONE)
          end
        join
      end
      begin
        repeat(18000) @(posedge vif.core_clk);
        `uvm_fatal("RESET_EDGE_TIMEOUT","Thermo5 reset-release source test timed out")
      end
    join_any
    disable fork;
    phase.drop_objection(this);
  endtask
endclass
