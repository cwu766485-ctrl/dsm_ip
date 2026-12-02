// Inject a single malformed TLAST. The normal packet boundaries and
// independently generated four-plane reference remain exact.
class thermo5_sku_axil_early_tlast_test extends thermo5_sku_axil_config_test;
  `uvm_component_utils(thermo5_sku_axil_early_tlast_test)

  int early_beat = 13;

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  virtual function void configure_case();
    super.configure_case();
    void'($value$plusargs("THERMO5_EARLY_TLAST_BEAT=%d",early_beat));
    if (early_beat < 0 || early_beat >= cfg.source_beats-1)
      `uvm_fatal("EARLY_TLAST_CFG",
        $sformatf("early TLAST beat %0d must precede the final beat %0d",
          early_beat,cfg.source_beats-1))
    cfg.expect_pa=1;
  endfunction

  task run_phase(uvm_phase phase);
    bit [1:0] resp;
    bit [31:0] status;
    bit drained;
    bit stalled;
    phase.raise_objection(this);
    env.register_predictor.expect_early_tlasts(1);
    fork
      begin
        fork
          send_source(cfg.source_beats,1'b0,-1,0,early_beat);
          begin
            wait(vif.src_rst_n && vif.core_rst_n);
            wait_axil_reset_release();
            wait(env.source.monitor.accepted_beats>=16);
            axil_write(8'h00,32'h1,0,0,resp);
            if (resp!=2'b00)
              `uvm_fatal("EARLY_TLAST_RUN","Could not start the early-TLAST stream")
            // STOP in the last quantum, ahead of its legal TLAST.
            wait(env.source.monitor.accepted_beats>=cfg.source_beats-16);
            axil_write(8'h00,32'd0,0,0,resp);
            if (resp!=2'b00 || env.source.monitor.accepted_beats>=cfg.source_beats)
              `uvm_fatal("EARLY_TLAST_STOP","Expected in-packet STOP")
            wait(env.source.monitor.accepted_beats==cfg.source_beats);
            env.pa_sink.set_ready(4'hd);
            stalled=0;
            for (int cycles=0;cycles<100 && !stalled;cycles++) begin
              @(posedge vif.core_clk);
              stalled=(vif.pa_valid==4'hf && vif.pa_ready==4'hd);
            end
            if (!stalled)
              `uvm_fatal("EARLY_TLAST_STALL","No drain output under partial PA readiness")
            repeat (4) @(posedge vif.core_clk);
            env.pa_sink.set_ready(4'hf);
            while (!scenario_stream_complete()) @(posedge vif.core_clk);
            drained=0;
            for (int polls=0;polls<1000 && !drained;polls++) begin
              axil_read(8'h04,status,resp);
              if (resp!=2'b00) `uvm_fatal("EARLY_TLAST_STATUS","STATUS read failed")
              drained=(status[4:3]==2'b00);
            end
            if (!drained || vif.protocol_error!==1'b1 || vif.underflow!==1'b0 ||
                env.coverage.cdc_frame_end_events!=cfg.source_beats/32 ||
                env.source.monitor.accepted_last_count!=1+cfg.source_beats/32 ||
                env.scoreboard.source_checked!=cfg.source_beats ||
                env.coverage.pa_words!=cfg.core_words ||
                env.register_predictor.observed_early_tlasts!=1 ||
                env.register_predictor.mismatches!=0 ||
                !env.unified_scoreboard.check_expected_queues_drained("early-tlast"))
              `uvm_fatal("EARLY_TLAST_STREAM","Early TLAST changed a checked boundary, drain, or diagnostic")
            env.control.reset_both();
            wait_axil_reset_release();
            if (vif.protocol_error!==1'b0)
              `uvm_fatal("EARLY_TLAST_RESET","Public reset did not clear sticky protocol error")
            `uvm_info("SKU_PASS",
              $sformatf("THERMO5_AXIL_EARLY_TLAST_UVM_PASS beat=%0d bittrue stop drain and sticky reset passed",
                early_beat),UVM_NONE)
          end
        join
      end
      begin
        repeat(10000) @(posedge vif.core_clk);
        `uvm_fatal("TIMEOUT","AXI-Lite early-TLAST scenario did not complete")
      end
    join_any
    disable fork;
    phase.drop_objection(this);
  endtask
endclass
