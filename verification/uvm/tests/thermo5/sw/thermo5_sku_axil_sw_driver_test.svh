// Software-driver lifecycle: the C reference driver (via DPI-C) runs the same
// two-epoch, two-packet, eight-commit flow as the stateful lifecycle test.
// All bus traffic goes through the UVM AXI-Lite agent. The existing PA
// scoreboard, unified scoreboard and register predictor check every word.
class thermo5_sku_axil_sw_driver_test extends thermo5_sku_axil_stateful_lifecycle_test;
  `uvm_component_utils(thermo5_sku_axil_sw_driver_test)

  int unsigned coefficient[4];
  // +SW_EXAMPLE: the example application (examples/tx_basic.c) drives each
  // epoch. +SW_RECOVER (implies +SW_EXAMPLE): a fixed source gap after the
  // packet-1 restart of epoch 0 raises core_underflow; the application must
  // see the fault pin, recover through thermo5_recover() and run epoch 1
  // bit-true with no sticky error.
  // +SW_BUS_FAULT (implies +SW_EXAMPLE): the DPI HAL injects lost and
  // landed bus errors, CPU gaps and slow handshakes (V19-SW-18); the
  // application must absorb every fault and stay bit-true.
  // +SW_RESET_MIDCALL (implies +SW_EXAMPLE): one common reset between two
  // driver accesses of epoch 0 (V19-SW-20); the application must report it
  // or be unaffected, then thermo5_recover() and a strict epoch 1.
  bit example_mode, recover_mode, bus_fault_mode, reset_mode;
  int fault_gap_beat=-1;

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  function void bind_bridge();
    t5_sw_env=env;
    t5_sw_vif=vif;
    t5_sw_packet_beats=cfg.source_beats/2;
    t5_sw_applied=0;
  endfunction

  task check_epoch_clean(int unsigned packet_beats);
    if (env.source.monitor.accepted_last_count!=2 ||
        env.scoreboard.source_checked!=2*packet_beats ||
        env.unified_scoreboard.ef2_data_mismatches!=0 ||
        !env.unified_scoreboard.check_expected_queues_drained("sw driver drain") ||
        env.register_predictor.mismatches!=0)
      `uvm_fatal("SW_SCOREBOARD","Expected data or configuration queue did not drain cleanly")
  endtask

  function void read_coefficients();
    foreach (coefficient[index]) begin
      string key;
      key=$sformatf("STATEFUL_C1_%0d=%%d",index);
      if (!$value$plusargs(key,coefficient[index]))
        `uvm_fatal("SW_VECTOR","The four oracle C1 coefficients are required")
    end
  endfunction

  function thermo5_source_sequence make_source(int unsigned beats, int unsigned packet_beats);
    thermo5_source_sequence source_sequence;
    source_sequence=thermo5_source_sequence::type_id::create("sw_source");
    source_sequence.cfg=cfg;
    source_sequence.beat_count=beats;
    source_sequence.packet_beats=packet_beats;
    source_sequence.random_gap_max_cycles=2;
    source_sequence.random_gap_limit_beats=8;
    // Experiments: +SW_SOURCE_GAP_MAX=<n> (default 2) and the gap window
    // +SW_SOURCE_GAP_FIRST/+SW_SOURCE_GAP_LIMIT (default beats [0,8)).
    void'($value$plusargs("SW_SOURCE_GAP_MAX=%d",source_sequence.random_gap_max_cycles));
    void'($value$plusargs("SW_SOURCE_GAP_FIRST=%d",source_sequence.random_gap_first_beat));
    void'($value$plusargs("SW_SOURCE_GAP_LIMIT=%d",source_sequence.random_gap_limit_beats));
    if (fault_gap_beat>=0) begin
      source_sequence.gap_before_beat=fault_gap_beat;
      source_sequence.gap_cycles=6;
    end
    return source_sequence;
  endfunction

  // One full legal epoch: init, two drained packets with four commits.
  // restart_first: the device is stopped with ingress closed (no reset since
  // a stop), so packet 0 also uses the drained-restart flow.
  // +SW_RECORD_UNDERFLOW (characterization runs only): record a sticky
  // core_underflow instead of failing; every other check still applies.
  task legal_epoch(string label, bit restart_first=0, int example_flags=0);
    int unsigned packet_beats;
    int record;
    packet_beats=cfg.source_beats/2;
    record=$test$plusargs("SW_RECORD_UNDERFLOW") ? 1 : 0;
    wait(vif.src_rst_n && vif.core_rst_n && env.axil.monitor.vif.aresetn);
    if (example_mode && (example_flags & T5_EX_RESET_MIDCALL)) begin
      // The source starts at source_ready() (WAIT_SOURCE_BEATS), so the
      // configuration window has no beat in flight; a reset reported there
      // ends the run before the source starts. The interrupted epoch is not
      // checked as a whole: the reset restarted the scoreboards.
      t5_sw_source_go=0;
      t5_sw_example_done=0;
      fork
        begin
          wait(t5_sw_source_go || t5_sw_example_done);
          if (t5_sw_source_go) make_source(cfg.source_beats,packet_beats).start(env.source.sequencer);
        end
        begin
          t5_sw_call({label," example application"},T5_SC_EXAMPLE,
                     int'(coefficient[0]|(coefficient[1]<<16)),
                     int'(coefficient[2]|(coefficient[3]<<16)),example_flags);
          t5_sw_example_done=1;
        end
      join
      return;
    end
    if (example_mode) begin
      fork
        make_source(cfg.source_beats,packet_beats).start(env.source.sequencer);
        t5_sw_call({label," example application"},T5_SC_EXAMPLE,
                   int'(coefficient[0]|(coefficient[1]<<16)),
                   int'(coefficient[2]|(coefficient[3]<<16)),example_flags);
      join
      check_epoch_clean(packet_beats);
      return;
    end
    t5_sw_call({label," init"},T5_SC_INIT);
    // +SW_RANDOM_FW: constrained-random driver calls around the legal flow,
    // seeded from the simulation seed so each run is reproducible.
    if ($test$plusargs("SW_RANDOM_FW"))
      t5_sw_call({label," random firmware"},T5_SC_FW_SEED,int'($urandom()|1));
    fork
      make_source(cfg.source_beats,packet_beats).start(env.source.sequencer);
      begin
        t5_sw_call({label," packet 0"},T5_SC_PACKET,
                   (int'(restart_first)<<8)|(record<<9),coefficient[0],coefficient[1]);
        t5_sw_call({label," packet 1"},T5_SC_PACKET,1|(record<<9),
                   coefficient[2],coefficient[3]);
      end
    join
    check_epoch_clean(packet_beats);
  endtask

  task run_phase(uvm_phase phase);
    int unsigned packet_beats, total_source, total_pa;
    phase.raise_objection(this);
    bind_bridge();
    packet_beats=cfg.source_beats/2;
    read_coefficients();
    recover_mode=$test$plusargs("SW_RECOVER");
    bus_fault_mode=$test$plusargs("SW_BUS_FAULT");
    reset_mode=$test$plusargs("SW_RESET_MIDCALL");
    example_mode=recover_mode || bus_fault_mode || reset_mode || $test$plusargs("SW_EXAMPLE");
    fork
      begin
        for (int epoch=0;epoch<2;epoch++) begin
          int flags;
          flags=T5_EX_RESET_IMAGE;
          if (recover_mode) begin
            // Epoch 0: gap after the drained restart's 2-beat prefill.
            // Epoch 1 follows thermo5_recover(), which restored the last
            // committed bundle, so the reset image is not expected.
            fault_gap_beat=(epoch==0) ? int'(packet_beats)+4 : -1;
            flags=(epoch==0) ? (T5_EX_RESET_IMAGE|T5_EX_EXPECT_FAULT) : 0;
          end
          // The injection seed comes from the simulation seed.
          if (bus_fault_mode) flags|=T5_EX_BUS_FAULTS|int'(($urandom()&24'hffffff)<<8);
          // Epoch 1 follows thermo5_recover(): restored bundle, no reset image.
          if (reset_mode) flags=(epoch==0) ?
            (T5_EX_RESET_IMAGE|T5_EX_RESET_MIDCALL|int'(($urandom()&24'hffffff)<<8)) : 0;
          if (reset_mode && epoch==1) t5_sw_applied=0;
          legal_epoch($sformatf("epoch %0d",epoch),0,flags);
          if (!reset_mode || epoch==1) begin
            total_source+=env.scoreboard.source_checked;
            total_pa+=env.scoreboard.checked;
          end
          if (epoch==0 && reset_mode) begin
            if (t5_sw_midcall_resets!=1 || t5_sw_reset_injected!=1)
              `uvm_fatal("SW_RESET_MIDCALL","The mid-call reset was not injected")
            t5_sw_call("example recover",T5_SC_EXAMPLE_RECOVER,-1);
            if (vif.underflow!==1'b0 || vif.protocol_error!==1'b0)
              `uvm_fatal("SW_RECOVER_PINS","Fault pins still set after thermo5_recover()")
            continue;
          end
          if (epoch==0 && recover_mode) begin
            if (!t5_sw_obs_underflow || t5_sw_example_fault_packet!=1 ||
                !(t5_sw_example_faults&1))
              `uvm_fatal("SW_RECOVER_FAULT",$sformatf(
                "Expected core_underflow after packet 1: pin=%0d faults=0x%0h fault_packet=%0d",
                t5_sw_obs_underflow,t5_sw_example_faults,t5_sw_example_fault_packet))
            t5_sw_call("example recover",T5_SC_EXAMPLE_RECOVER,int'(coefficient[3]));
            if (vif.underflow!==1'b0 || vif.protocol_error!==1'b0)
              `uvm_fatal("SW_RECOVER_PINS","Fault pins still set after thermo5_recover()")
          end else if (epoch==0) begin
            // Reset while a driver-issued commit is parked, then require a
            // clean reset image (checked by the driver) and bit-true replay.
            t5_sw_call("park commit",T5_SC_PARK,16384);
            wait(vif.cfg_pending_valid);
            repeat($urandom_range(0,5)) @(posedge vif.core_clk);
            if (env.event_bus.active_config_id!=4 || !vif.cfg_busy || vif.cfg_ack_core)
              `uvm_fatal("SW_RESET_PENDING","Reset target was not a parked, unapplied commit")
            env.control.reset_both(0,1'($urandom_range(0,1)));
          end
        end
        if (recover_mode && (t5_sw_common_resets!=1 || t5_sw_example_recoveries!=1 ||
                             t5_sw_example_status!=0))
          `uvm_fatal("SW_RECOVER_COUNTS",$sformatf(
            "common_resets=%0d recoveries=%0d final example status=%0d",
            t5_sw_common_resets,t5_sw_example_recoveries,t5_sw_example_status))
        if (bus_fault_mode && (t5_sw_bus_runs!=2 || t5_sw_bus_lost+t5_sw_bus_landed==0 ||
                               t5_sw_bus_errors!=t5_sw_bus_lost+t5_sw_bus_landed))
          `uvm_fatal("SW_BUS_FAULT",$sformatf(
            "runs=%0d lost=%0d landed=%0d absorbed bus errors=%0d",t5_sw_bus_runs,
            t5_sw_bus_lost,t5_sw_bus_landed,t5_sw_bus_errors))
        if (example_mode && t5_sw_example_status!=0)
          `uvm_fatal("SW_EXAMPLE","The example application did not finish its last epoch")
        // Reset mode counts epoch 1 only; its resets are the mid-call one and
        // the one inside thermo5_recover().
        if (t5_sw_applied!=(reset_mode ? 4 : 8) ||
            env.scoreboard.reset_epochs!=(reset_mode ? 2 : 1) ||
            (reset_mode && t5_sw_common_resets!=1) ||
            total_source!=(reset_mode ? 1 : 2)*cfg.source_beats ||
            total_pa!=(reset_mode ? 1 : 2)*cfg.core_words ||
            t5_sw_resp_count[2]!=0 || t5_sw_resp_count[3]!=0)
          `uvm_fatal("SW_COUNTS",$sformatf(
            "applied=%0d epochs=%0d source=%0d PA=%0d SLVERR=%0d DECERR=%0d",
            t5_sw_applied,env.scoreboard.reset_epochs,total_source,total_pa,
            t5_sw_resp_count[2],t5_sw_resp_count[3]))
        `uvm_info("SKU_PASS",$sformatf(
          "THERMO5_SW_DRIVER_LIFECYCLE_PASS source=%0d PA=%0d applied=%0d epochs=2 axil_writes=%0d axil_reads=%0d underflow_seen=%0d fw_calls=%0d example=%0d recoveries=%0d common_resets=%0d bus_lost=%0d bus_landed=%0d bus_gaps=%0d bus_gap_cycles=%0d midcall_resets=%0d reset_window=%0d reset_k=%0d reset_status=%0d reset_rc=%0d reset_next=%0d",
          total_source,total_pa,t5_sw_applied,t5_sw_axil_writes,t5_sw_axil_reads,
          t5_sw_obs_underflow,t5_sw_fw_cov==null ? 0 : t5_sw_fw_cov.calls,example_mode,
          t5_sw_example_recoveries,t5_sw_common_resets,t5_sw_bus_lost,t5_sw_bus_landed,
          t5_sw_bus_gaps,t5_sw_bus_gap_cycles,t5_sw_midcall_resets,t5_sw_reset_window,
          t5_sw_reset_k,t5_sw_reset_status,t5_sw_reset_rc,t5_sw_reset_next),UVM_NONE)
        if ($test$plusargs("SW_RANDOM_FW") && (t5_sw_fw_cov==null || t5_sw_fw_cov.calls==0))
          `uvm_fatal("SW_RANDOM_FW","Random firmware was enabled but issued no calls")
      end
      begin
        repeat(bus_fault_mode ? 160000 : 40000) @(posedge vif.core_clk);
        `uvm_fatal("SW_TIMEOUT","Software-driver lifecycle did not complete")
      end
    join_any
    disable fork;
    phase.drop_objection(this);
  endtask
endclass
