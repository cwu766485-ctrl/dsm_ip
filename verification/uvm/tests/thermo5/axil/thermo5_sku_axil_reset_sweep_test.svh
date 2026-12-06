// Product-configured AXI-Lite reset sweep for the 14:8 CDC residual counter.
// Each reset is initiated through the common reset BFM after a legal source
// prefix and a public RUN-register write; a complete oracle replay checks the
// post-reset datapath.
class thermo5_sku_axil_reset_sweep_test extends thermo5_sku_axil_base_test;
  `uvm_component_utils(thermo5_sku_axil_reset_sweep_test)

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  task run_phase(uvm_phase phase);
    int target_residual[5]='{2,4,6,10,12};
    int partial_frame_beats[4]='{1,2,3,5};
    bit [1:0] resp;
    bit reset_during_stall;
    bit stop_before_traffic;
    int expected_reset_epochs;

    reset_during_stall=$test$plusargs("THERMO5_RESET_DURING_PA_STALL");
    stop_before_traffic=$test$plusargs("THERMO5_STOP_BEFORE_TRAFFIC");
    expected_reset_epochs=11+int'(reset_during_stall)+int'(stop_before_traffic);
    phase.raise_objection(this);
    env.pa_sink.set_ready(4'hf);
    wait(vif.src_rst_n && vif.core_rst_n);
    if (vif.dpd_active_taps!==3'd1)
      `uvm_fatal("PRODUCT_DPD_CONFIG",
        $sformatf("Expected product identity DPD with one active tap, got %0d",
          vif.dpd_active_taps))

    if (stop_before_traffic) begin
      axil_write(8'h00,32'h1,0,0,resp);
      if (resp!=2'b00)
        `uvm_fatal("STOP_BEFORE_TRAFFIC_RUN","RUN failed before the empty-stream STOP scenario")
      wait(vif.core_run_request);
      axil_write(8'h00,32'h0,0,0,resp);
      if (resp!=2'b00)
        `uvm_fatal("STOP_BEFORE_TRAFFIC_STOP","STOP failed before any input traffic")
      wait(!vif.core_run_request);
      @(negedge vif.core_clk);
      if (env.source.monitor.accepted_beats!=0 || vif.axil_outstanding_words!=0 ||
          vif.protocol_error || vif.underflow)
        `uvm_fatal("STOP_BEFORE_TRAFFIC_RESULT","Empty-stream STOP produced a transaction or fault")
      `uvm_info("STOP_BEFORE_TRAFFIC","Observed STOP before any accepted AXIS beat",UVM_NONE)
      env.control.reset_both();
    end

    if (reset_during_stall) begin
      bit stalled;
      int prefix_beats;
      int occupancy;
      prefix_beats=16;
      occupancy=-1;
      void'($value$plusargs("THERMO5_RESET_STALL_PREFIX=%d",prefix_beats));
      void'($value$plusargs("THERMO5_RESET_STALL_OCCUPANCY=%d",occupancy));
      if (prefix_beats<16 || prefix_beats>=cfg.source_beats ||
          !(occupancy inside {-1,0,1,2}))
        `uvm_fatal("RESET_STALL_ARGUMENTS","Use a legal finite prefix and a recognized occupancy")
      env.pa_sink.set_ready(4'hd);
      fork
        send_source(prefix_beats);
        begin
          wait(env.source.monitor.accepted_beats>=16);
          axil_write(8'h00,32'h1,0,0,resp);
          if (resp!=2'b00)
            `uvm_fatal("RESET_STALL_RUN","RUN failed before the reset-under-stall scenario")
        end
      join
      stalled=0;
      for (int cycles=0;cycles<2000 && !stalled;cycles++) begin
        @(negedge vif.core_clk);
        stalled=(vif.pa_valid==4'hf && vif.pa_ready==4'hd &&
          (occupancy<0 || occupancy==(vif.fifo_empty ? 0 : (vif.fifo_full ? 2 : 1))));
      end
      if (!stalled || env.scoreboard.checked!=0)
        `uvm_fatal("RESET_STALL_SETUP","Expected a held atomic PA word before reset")
      env.control.reset_both();
      env.pa_sink.set_ready(4'hf);
      if (vif.pa_valid!=4'h0 || !vif.fifo_empty)
        `uvm_fatal("RESET_STALL_CLEAR","Reset did not clear FIFO and held PA valid")
      `uvm_info("RESET_STALL","Observed PA backpressure at common reset",UVM_NONE)
    end

    // The public async FIFO is 16 source beats deep. Reset twice from its
    // observed full state with the DSM still at reset zero, once just after a
    // source edge and once just after a core edge. These are real occupancy
    // and clock-phase samples, not testbench-injected covergroup hits.
    send_source(16);
    wait(env.source.monitor.accepted_beats==16);
    for (int cycles=0;cycles<16 && !vif.fifo_full;cycles++) begin
      @(posedge vif.src_clk);
      #1ps;
    end
    if (!vif.fifo_full || vif.src_ready || vif.tidsm_state_zero!==4'hf)
      `uvm_fatal("RESET_SWEEP_FULL_SOURCE_SETUP",
        "Source-phase full-FIFO setup did not reach full FIFO/zero DSM")
    @(posedge vif.src_clk);
    #1ps;
    env.control.reset_both();
    if (!vif.fifo_empty || vif.tidsm_state_zero!==4'hf)
      `uvm_fatal("RESET_SWEEP_FULL_SOURCE_CLEAR",
        "Source-phase full-FIFO reset did not restore the reset state")

    send_source(16);
    wait(env.source.monitor.accepted_beats==16);
    for (int cycles=0;cycles<16 && !vif.fifo_full;cycles++) begin
      @(posedge vif.src_clk);
      #1ps;
    end
    if (!vif.fifo_full || vif.src_ready || vif.tidsm_state_zero!==4'hf)
      `uvm_fatal("RESET_SWEEP_FULL_CORE_SETUP",
        "Core-phase full-FIFO setup did not reach full FIFO/zero DSM")
    @(posedge vif.core_clk);
    #1ps;
    env.control.reset_both();
    if (!vif.fifo_empty || vif.tidsm_state_zero!==4'hf)
      `uvm_fatal("RESET_SWEEP_FULL_CORE_CLEAR",
        "Core-phase full-FIFO reset did not restore the reset state")

    // Reset after accepted AXIS prefixes that stop inside a 56-sample DSP
    // frame. RUN stays low so these recovery epochs cannot create a starvation
    // event; the dynamic trace oracle checks the causal PA prefix bound.
    foreach (partial_frame_beats[index]) begin
      send_source(partial_frame_beats[index]);
      wait(env.source.monitor.accepted_beats==partial_frame_beats[index]);
      repeat(4) @(posedge vif.core_clk);
      if (env.scoreboard.checked!=0)
        `uvm_fatal("PARTIAL_FRAME_RESET_OUTPUT",
          "PA output advanced while RUN was low during a partial-frame reset setup")
      env.control.reset_both();
      if (vif.cdc_residual!=0)
        `uvm_fatal("PARTIAL_FRAME_RESET_CLEAR",
          $sformatf("CDC residual did not clear after %0d-beat prefix",
            partial_frame_beats[index]))
    end

    for (int epoch=0;epoch<5;epoch++) begin
      fork
        send_source(24);
        begin
          wait(env.source.monitor.accepted_beats>=4);
          axil_write(8'h00,32'h1,0,0,resp);
          if (resp!=2'b00)
            `uvm_fatal("RESET_SWEEP_RUN",
              $sformatf("Could not start product stream for epoch %0d",epoch))
          wait(env.source.monitor.accepted_beats==24);
        end
      join

      begin
        bit target_seen;
        target_seen=0;
        for (int cycles=0;cycles<20000 && !target_seen;cycles++) begin
          @(negedge vif.core_clk);
          target_seen=(vif.cdc_residual==target_residual[epoch]);
        end
        if (!target_seen)
          `uvm_fatal("RESET_SWEEP_TIMEOUT",
            $sformatf("Did not reach residual state %0d",target_residual[epoch]))
      end
      env.control.reset_both();
      if (vif.cdc_residual!=0)
        `uvm_fatal("RESET_SWEEP_CLEAR",
          $sformatf("Residual did not clear for epoch %0d",epoch))
    end

    fork
      send_source(cfg.source_beats);
      begin
        wait(env.source.monitor.accepted_beats>=4);
        axil_write(8'h00,32'h1,0,0,resp);
        if (resp!=2'b00)
          `uvm_fatal("RESET_SWEEP_REPLAY_RUN",
            "Could not start the complete post-reset product replay")
        wait(env.source.monitor.accepted_beats>=20);
        axil_write(8'h00,32'h0,0,1,resp);
        if (resp!=2'b00)
          `uvm_fatal("RESET_SWEEP_REPLAY_STOP",
            "Could not request graceful drain for the complete replay")
        for (int cycles=0;cycles<20000 &&
             env.scoreboard.checked!=cfg.core_words;cycles++)
          @(posedge vif.core_clk);
        if (env.scoreboard.checked!=cfg.core_words)
          `uvm_fatal("RESET_SWEEP_REPLAY_TIMEOUT",
            $sformatf("Replay ended at %0d/%0d output words",
              env.scoreboard.checked,cfg.core_words))
      end
    join

    check_full(0);
    if (env.scoreboard.reset_epochs!=expected_reset_epochs ||
        env.coverage.reset_reassertions!=expected_reset_epochs)
      `uvm_fatal("RESET_SWEEP_COUNT",
        $sformatf("Expected %0d reset epochs; scoreboard=%0d monitor=%0d",
          expected_reset_epochs,env.scoreboard.reset_epochs,env.coverage.reset_reassertions))
    if (vif.protocol_error || vif.underflow)
      `uvm_fatal("RESET_SWEEP_DIAGNOSTIC",
        "Protocol error or underflow observed during reset sweep/replay")
    `uvm_info("SKU_PASS",
      "THERMO5_AXIL_RESET_SWEEP_UVM_PASS two full-FIFO phase resets, four partial-DSP-frame resets, five CDC residual resets, and complete four-plane bit-true replay",
      UVM_NONE)
    phase.drop_objection(this);
  endtask
endclass
