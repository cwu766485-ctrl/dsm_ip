virtual class thermo5_axil_lifecycle_base_test extends thermo5_sku_axil_base_test;
  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  task wait_for_ingress_prefill(int beats);
    wait(vif.src_rst_n && vif.core_rst_n);
    wait_axil_reset_release();
    wait(env.source.monitor.accepted_beats>=beats);
  endtask

  task poll_idle_status(string read_error_id, string read_error,
                        string timeout_id, string timeout_message);
    bit [31:0] status;
    bit [1:0] resp;
    repeat (1000) begin
      axil_read(8'h04,status,resp);
      if (resp!=2'b00) `uvm_fatal(read_error_id,read_error)
      if (status[4:3]==2'b00) return;
    end
    `uvm_fatal(timeout_id,timeout_message)
  endtask
endclass

// RUN deassertion is exercised independently from DPD commit tests. The
// source fills the 16-beat ingress FIFO before RUN, then continues streaming
// while STOP is requested mid-packet. CORE_WORDS=112 exercises a 64-beat
// AXIS packet (two stop-safe quanta) against a MATLAB golden vector.
class thermo5_sku_axil_graceful_stop_test extends thermo5_axil_lifecycle_base_test;
  `uvm_component_utils(thermo5_sku_axil_graceful_stop_test)

  virtual function void configure_case();
    integer fd;
    integer scan_result;
    logic [15:0] marker;
    string path;
    super.configure_case();
    if (cfg.core_words%56!=0)
      `uvm_fatal("AXIL_STOP_WORDS","Graceful STOP test requires an integer number of 56-word frames")
    path=$sformatf("%s/tid32_thermo5_frontend_frame_start.mem",cfg.vector_dir);
    fd=$fopen(path,"r");
    if (fd==0) `uvm_fatal("AXIL_STOP_FRAME_FILE",$sformatf("Cannot open %s",path))
    scan_result=$fscanf(fd,"%h",marker);
    cfg.frame_starts=0;
    while (scan_result==1) begin
      if (marker[0]) cfg.frame_starts++;
      scan_result=$fscanf(fd,"%h",marker);
    end
    $fclose(fd);
    if (scan_result!=-1 || cfg.frame_starts==0)
      `uvm_fatal("AXIL_STOP_FRAME_FILE",
        $sformatf("Invalid frame-start vector %s",path))
  endfunction

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  virtual function string scenario_pass_message();
    return $sformatf("THERMO5_AXIL_GRACEFUL_STOP_UVM_PASS: mid-packet STOP completed %0d source beats, drained %0d four-plane words, and reported no underflow",
                     cfg.source_beats,cfg.core_words);
  endfunction

  task run_phase(uvm_phase phase);
    bit [1:0] resp;
    bit [31:0] rdata;
    bit partial_stall_seen;
    bit commit_during_stop;
    commit_during_stop=$test$plusargs("THERMO5_STOP_WITH_IDENTITY_COMMIT");
    if (commit_during_stop && cfg.frame_starts<2)
      `uvm_fatal("AXIL_STOP_COMMIT_VECTORS","STOP+COMMIT requires a later DPD frame boundary")
    phase.raise_objection(this);
    fork
      begin
        fork
          begin
            send_source(cfg.source_beats);
          end
          begin
            wait_for_ingress_prefill(16);
            axil_write(8'h00,32'h1,2,0,resp);
            if (resp!=2'b00) `uvm_fatal("AXIL_RUN","RUN request failed")

            // Request STOP with twelve beats left in the first 32-beat
            // quantum. The source must continue accepting through packet TLAST.
            wait(env.source.monitor.accepted_beats>=20);
            axil_write(8'h00,commit_during_stop ? 32'd2 : 32'd0,0,1,resp);
            if (resp!=2'b00) `uvm_fatal("AXIL_STOP","Graceful STOP request failed")

            axil_read(8'h04,rdata,resp);
            if (resp!=2'b00 || rdata[4:3]!=2'b11)
              `uvm_fatal("AXIL_DRAIN_STATUS",
                $sformatf("Expected RUN_ACTIVE+DRAINING after STOP, status=%08x",rdata))

            // First allow the legal 64-beat packet to close. Holding a PA
            // lane stalled while waiting for source TLAST can fill the finite
            // output path and feed backpressure to AXIS, creating a testbench
            // deadlock rather than exercising the graceful-drain contract.
            for (int cycles=0; cycles<1000 &&
                 env.source.monitor.accepted_last_count==0; cycles++)
              @(posedge vif.src_clk);
            if (env.source.monitor.accepted_last_count!=1)
              `uvm_fatal("AXIL_STOP_TLAST_TIMEOUT","Source did not reach TLAST after STOP")

            // The final centered-cubic words remain outstanding after the
            // accepted TLAST marker. Stall one PA plane briefly in this drain
            // window, then release it so all four planes can complete.
            @(negedge vif.core_clk);
            env.pa_sink.set_ready(4'hd);
            thermo5_wait_pa_stall(vif,2000,0,-1,partial_stall_seen);
            if (!partial_stall_seen)
              `uvm_fatal("AXIL_STOP_PA_STALL_TIMEOUT","No PA word appeared under partial-ready STOP drain")
            repeat (4) begin
              @(posedge vif.core_clk);
              if (vif.pa_valid!=4'hf || vif.pa_ready!=4'hd)
                `uvm_fatal("AXIL_STOP_PA_STALL","PA planes did not remain valid under partial ready")
            end
            @(negedge vif.core_clk);
            env.pa_sink.set_ready(4'hf);
            repeat (2) @(posedge vif.core_clk);
            if (env.coverage.stop_partial_pa_stall_cycles==0 ||
                env.coverage.tlast_pa_stall_cycles==0)
              `uvm_fatal("AXIL_STOP_CROSS_COVERAGE",
                $sformatf("STOP/TLAST partial-PA crosses missed: stop=%0d tlast=%0d",
                  env.coverage.stop_partial_pa_stall_cycles,
                  env.coverage.tlast_pa_stall_cycles))

            for (int cycles=0; cycles<10000 && !scenario_stream_complete(); cycles++)
              @(posedge vif.core_clk);
            if (!scenario_stream_complete())
              `uvm_fatal("AXIL_STREAM_TIMEOUT","Graceful-stop stream did not produce all expected words")
            check_scenario_stream();
            if (vif.underflow || vif.protocol_error)
              `uvm_fatal("AXIL_STOP_DIAGNOSTIC",
                $sformatf("Unexpected underflow/protocol error under graceful STOP: underflow=%b protocol=%b",
                  vif.underflow,vif.protocol_error))

            poll_idle_status("AXIL_DRAIN_POLL","STATUS read failed while polling drain",
              "AXIL_DRAIN_TIMEOUT","RUN_ACTIVE/DRAINING did not clear after final output handshake");
            if (commit_during_stop) begin
              wait_for_commit();
              `uvm_info("STOP_COMMIT","Identity COMMIT completed during legal STOP/drain",UVM_NONE)
            end

            axil_read(8'h00,rdata,resp);
            if (resp!=2'b00 || rdata[0])
              `uvm_fatal("AXIL_STOP_READBACK","RUN request did not remain cleared")
            `uvm_info("SKU_PASS",scenario_pass_message(),UVM_NONE)
          end
        join
      end
      begin
        repeat(12000) @(posedge vif.core_clk);
        `uvm_fatal("TIMEOUT","Thermo5 AXI-Lite graceful-stop test timeout")
      end
    join_any
    disable fork;
    phase.drop_objection(this);
  endtask

  task wait_for_commit();
    for (int cycles=0;cycles<100 && vif.cfg_busy;cycles++)
      @(negedge vif.core_clk);
    if (!vif.cfg_done || vif.cfg_error || vif.cfg_busy)
      `uvm_fatal("AXIL_STOP_COMMIT","Identity COMMIT did not complete after STOP")
  endtask
endclass

// Exercise two legal packets separated by a software STOP and complete drain.
// The second packet must remain backpressured until software reasserts RUN;
// the datapath is not reset between packets, so the full 112-word oracle also
// checks that the TID/DPD/interpolator state resumes in the correct epoch.
class thermo5_sku_axil_stop_restart_test extends thermo5_axil_lifecycle_base_test;
  `uvm_component_utils(thermo5_sku_axil_stop_restart_test)

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  virtual function void configure_case();
    super.configure_case();
    cfg.frame_starts=2;
    if (cfg.core_words!=112 || cfg.source_beats!=64)
      `uvm_fatal("STOP_RESTART_WORDS",
        "Use CORE_WORDS=112 for two independently terminated packets")
  endfunction

  task run_phase(uvm_phase phase);
    bit [1:0] resp;
    bit [31:0] rdata;
    bit pa_stall_seen;
    bit commit_on_first_run;
    int expected_dpd_words;
    int unsigned hold_idle_cycles, drain_events;
    bit watch_empty_storage;
    expected_dpd_words=cfg.core_words+cfg.frame_starts;
    commit_on_first_run=$test$plusargs("THERMO5_RESTART_AFTER_IDENTITY_COMMIT");
    void'($value$plusargs("THERMO5_RESTART_IDLE_HOLD_CYCLES=%d",hold_idle_cycles));
    if (hold_idle_cycles > 512)
      `uvm_fatal("AXIL_IDLE_HOLD_CONFIG", "Idle hold must be at most 512 core cycles")
    phase.raise_objection(this);
    fork
      begin
        fork
          send_source(cfg.source_beats);
          begin
            wait_for_ingress_prefill(16);
            axil_write(8'h00,commit_on_first_run ? 32'h3 : 32'h1,2,0,resp);
            if (resp!=2'b00) `uvm_fatal("AXIL_RUN1","First RUN request failed")

            // Stop during packet 1. The already-open packet is accepted
            // through its TLAST at beat 31 and its entire 56-word output drains.
            wait(env.source.monitor.accepted_beats>=20);
            axil_write(8'h00,32'd0,0,1,resp);
            if (resp!=2'b00) `uvm_fatal("AXIL_STOP1","First STOP request failed")
            if ($test$plusargs("THERMO5_RESTART_NONEMPTY_WITNESS")) begin
              if (!vif.fifo_generic_pointers_available ||
                  vif.fifo_generic_pointers_equal !== 1'b0)
                `uvm_fatal("RESTART_WITNESS_FIFO",
                  "Expected unequal real Generic FIFO pointers at the first STOP response")
              `uvm_info("RESTART_WITNESS_FIFO","Observed nonempty FIFO at STOP response",UVM_NONE)
            end
            axil_read(8'h04,rdata,resp);
            if (resp!=2'b00 || rdata[4:3]!=2'b11)
              `uvm_fatal("AXIL_DRAIN1_STATUS",
                $sformatf("Expected RUN_ACTIVE+DRAINING after first STOP, status=%08x",rdata))
            env.coverage.sample_stop_restart(3'd0);

            // Exercise a real four-plane PA stall while the same stopped
            // packet is still draining. Packet-scoped coverage pairs this
            // backpressure with the preceding STOP write and later TLAST.
            env.pa_sink.set_ready(4'hd);
            thermo5_wait_pa_stall(vif,2000,0,4'hd,pa_stall_seen);
            if (!pa_stall_seen)
              `uvm_fatal("STOP_PA_STALL_TIMEOUT",
                "No PA word was held under partial READY after STOP")
            repeat (4) begin
              @(posedge vif.core_clk);
              if (vif.pa_valid!=4'hf || vif.pa_ready!=4'hd)
                `uvm_fatal("STOP_PA_STALL_HOLD",
                  "The complete PA word did not remain held during STOP backpressure")
            end
            env.pa_sink.set_ready(4'hf);

            for (int cycles=0; cycles<10000 && env.scoreboard.checked<56; cycles++)
              @(posedge vif.core_clk);
            if (env.scoreboard.checked!=56 ||
                env.source.monitor.accepted_beats!=32)
              `uvm_fatal("AXIL_PACKET1_DRAIN",
                $sformatf("first packet boundary mismatch: checked=%0d accepted=%0d",
                  env.scoreboard.checked,env.source.monitor.accepted_beats))
            env.coverage.sample_stop_restart(3'd1);

            poll_idle_status("AXIL_STATUS1","STATUS read failed after packet 1",
              "AXIL_DRAIN1_TIMEOUT","First packet did not reach drained idle");
            if (hold_idle_cycles != 0) begin
              if (drain_events != 1)
                `uvm_fatal("AXIL_IDLE_DRAIN_EPOCH",
                  $sformatf("First idle STATUS matched %0d native drain events",drain_events))
              watch_empty_storage = 1;
              repeat (hold_idle_cycles) @(negedge vif.core_clk);
              axil_read(8'h04,rdata,resp);
              if (resp != 2'b00 || rdata[4:3] != 2'b00 || drain_events != 1)
                `uvm_fatal("AXIL_IDLE_HOLD_STATUS","STATUS or the drain count changed before RUN")
            end
            if (commit_on_first_run && (!vif.cfg_done || vif.cfg_error || vif.cfg_busy))
              `uvm_fatal("AXIL_RESTART_COMMIT","Identity COMMIT did not complete before restart")
            env.coverage.sample_stop_restart(3'd2);

            // Confirm packet 2 has not slipped into the core before RUN.
            repeat (3) @(posedge vif.src_clk);
            if (env.source.monitor.accepted_beats!=32 ||
                env.scoreboard.checked!=56)
              `uvm_fatal("AXIL_RESTART_EARLY_DATA",
                "Second packet advanced before the restart request")
            if (!vif.fifo_empty)
              `uvm_fatal("AXIL_RESTART_FIFO_NOT_EMPTY",
                "Legal RUN restart requires the completed STOP drain to leave the ingress FIFO empty")
            env.coverage.sample_stop_restart(3'd3);

            fork
              axil_write(8'h00,32'h1,2,0,resp);
              begin
                do @(posedge env.axil.monitor.vif.aclk); while (!vif.axil_run_write_fire);
                if (hold_idle_cycles != 0) begin
                  if (vif.axil_outstanding_words != 0 || drain_events != 1)
                    `uvm_fatal("AXIL_IDLE_HOLD_ACCEPT","Inventory or the drain count changed at RUN acceptance")
                  watch_empty_storage = 0;
                  `uvm_info("AXIL_IDLE_HOLD_ACCEPT",
                    $sformatf("Current drain held for at least %0d core cycles through accepted RUN",hold_idle_cycles),
                    UVM_NONE)
                end
                if (!vif.gearbox_empty ||
                    (vif.fifo_generic_pointers_available && !vif.fifo_generic_pointers_equal))
                  `uvm_fatal("AXIL_RESTART_ACCEPT_FIFO",
                    "Drained restart reached an occupied FIFO or gearbox at the accepted RUN write")
                `uvm_info("AXIL_RESTART_ACCEPT_FIFO",
                  $sformatf("Accepted RUN after drained STATUS: gearbox_empty=%b ptr_check=%b ptr_equal=%b",
                            vif.gearbox_empty,vif.fifo_generic_pointers_available,
                            vif.fifo_generic_pointers_equal),UVM_NONE)
              end
            join
            if (resp!=2'b00) `uvm_fatal("AXIL_RUN2","Second RUN request failed")
            env.coverage.sample_stop_restart(3'd4);

            // Ask for STOP while packet 2 is still open. The wrapper accepts
            // the rest of the current packet through TLAST, then drains it;
            // leaving RUN high after a finite packet has ended is deliberately
            // diagnosed by the DUT as source underflow.
            wait(env.source.monitor.accepted_beats>=36);
            axil_write(8'h00,32'd0,0,1,resp);
            if (resp!=2'b00) `uvm_fatal("AXIL_STOP2","Final STOP request failed")
            axil_read(8'h04,rdata,resp);
            if (resp!=2'b00 || rdata[4:3]!=2'b11)
              `uvm_fatal("AXIL_DRAIN2_STATUS",
                $sformatf("Expected RUN_ACTIVE+DRAINING for packet 2, status=%08x",rdata))
            for (int cycles=0; cycles<12000 && env.scoreboard.checked<cfg.core_words; cycles++)
              @(posedge vif.core_clk);
            if (env.scoreboard.checked!=cfg.core_words)
              `uvm_fatal("AXIL_RESTART_STREAM_TIMEOUT",
                $sformatf("second packet did not complete: checked=%0d expected=%0d",
                  env.scoreboard.checked,cfg.core_words))

            if (env.source.monitor.accepted_beats!=cfg.source_beats ||
                env.source.monitor.accepted_last_count!=2 ||
                env.scoreboard.source_checked!=cfg.source_beats ||
                env.coverage.pa_words!=cfg.core_words ||
                env.coverage.frame_starts!=cfg.frame_starts ||
                vif.protocol_error || vif.underflow ||
                env.coverage.underflow_before_last_source!=0)
              `uvm_fatal("AXIL_RESTART_STREAM_CHECK",
                $sformatf("source=%0d TLAST=%0d frames=%0d output=%0d protocol=%b underflow=%b early_underflow=%0d",
                  env.source.monitor.accepted_beats,
                  env.source.monitor.accepted_last_count,
                  env.coverage.frame_starts,env.scoreboard.checked,
                  vif.protocol_error,vif.underflow,
                  env.coverage.underflow_before_last_source))
            for (int lane=0;lane<16;lane++)
              if (vif.dpd_sample_count[lane]!==expected_dpd_words ||
                  vif.dpd_saturation_count[lane]!==0)
                `uvm_fatal("AXIL_RESTART_DPD_COUNT",
                  $sformatf("lane=%0d samples=%0d expected=%0d saturation=%0d",
                    lane,vif.dpd_sample_count[lane],expected_dpd_words,
                    vif.dpd_saturation_count[lane]))

            poll_idle_status("AXIL_STATUS2","Final STATUS read failed",
              "AXIL_DRAIN2_TIMEOUT","Second packet did not drain to idle");
            if (!env.unified_scoreboard.check_expected_queues_drained("stop-restart"))
              `uvm_fatal("AXIL_EXPECTED_QUEUE","Expected queue remained nonempty after final STOP/drain")
            env.coverage.sample_stop_restart(3'd5);
            if (env.coverage.stop_restart_cg.get_coverage()!=100.0)
              `uvm_fatal("AXIL_STOP_RESTART_COVERAGE",
                $sformatf("STOP/restart event coverage %.1f%%",
                  env.coverage.stop_restart_cg.get_coverage()))
            env.coverage.finalize_packet_crosses(1'b1);
            if (env.coverage.stop_tlast_drain_hits<2)
              `uvm_fatal("STOP_TLAST_DRAIN_CROSS",
                $sformatf("Expected two same-packet STOP<TLAST<DRAIN records, observed %0d",
                  env.coverage.stop_tlast_drain_hits))
            if (env.coverage.stop_pa_backpressure_hits==0)
              `uvm_fatal("STOP_PA_BACKPRESSURE_CROSS",
                "No same-packet STOP plus PA-backpressure record was covered")
            if (env.coverage.restart_fifo_state_coverage()==0.0)
              `uvm_fatal("RESTART_FIFO_STATE_CROSS",
                "The legal empty-FIFO restart sample was not recorded")
            if (env.coverage.legal_restart_fifo_empty_hits()!=1)
              `uvm_fatal("RESTART_FIFO_CONTRACT",
                $sformatf("Expected exactly one STATUS-idle and FIFO-empty RUN restart, observed %0d",
                  env.coverage.legal_restart_fifo_empty_hits()))
            `uvm_info("SKU_PASS",
              $sformatf("THERMO5_AXIL_STOP_RESTART_UVM_PASS: STOP drained packet 1; STATUS was idle and FIFO empty before RUN; legal_restart_hits=%0d; packet 2 stayed blocked until RUN restarted; 112 ordered four-plane words matched oracle",
                env.coverage.legal_restart_fifo_empty_hits()),
              UVM_NONE)
          end
        join
      end
      begin
        forever begin
          @(posedge vif.core_clk);
          if (vif.core_rst_n && vif.core_draining && vif.core_drain_complete)
            drain_events++;
          if (watch_empty_storage &&
              (!vif.fifo_empty || !vif.gearbox_empty || !vif.fifo_generic_pointers_available ||
               vif.fifo_generic_pointers_equal !== 1'b1 || vif.axil_outstanding_words != 0))
            `uvm_fatal("AXIL_IDLE_HOLD_STORAGE","FIFO, gearbox or outstanding words changed while stopped")
        end
      end
      begin
        repeat(24000) @(posedge vif.core_clk);
        `uvm_fatal("TIMEOUT","Thermo5 AXI-Lite stop/restart test timed out")
      end
    join_any
    disable fork;
    phase.drop_objection(this);
  endtask
endclass

// Three public-interface RUN/STOP episodes with complete per-packet drain.
// The Python oracle supplies a continuous four-plane reference across RUNs.
class thermo5_sku_axil_round22_restarts_test extends thermo5_axil_lifecycle_base_test;
  `uvm_component_utils(thermo5_sku_axil_round22_restarts_test)

  int packet_beats = 32;
  int packet_words;
  int prefill_beats = 4;
  int stall_cycles = 9;
  int stall_offset = 0;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void configure_case();
    super.configure_case();
    void'($value$plusargs("PACKET_BEATS=%d", packet_beats));
    void'($value$plusargs("ROUND22_PREFILL_BEATS=%d", prefill_beats));
    void'($value$plusargs("ROUND22_PA_STALL_CYCLES=%d", stall_cycles));
    void'($value$plusargs("ROUND22_PA_STALL_OFFSET=%d", stall_offset));
    packet_words = packet_beats * 7 / 4;
    if (!(packet_beats inside {32, 64, 96}) || cfg.core_words != 3 * packet_words ||
        prefill_beats < 2 || prefill_beats > 16 ||
        stall_cycles < 1 || stall_cycles > 128 || stall_offset < 0 || stall_offset > 15)
      `uvm_fatal("ROUND22_CONFIG", "Invalid packet, prefill, or stall configuration")
    cfg.expect_pa = 1;
    cfg.frame_starts = cfg.core_words / 7;
  endfunction

  task run_phase(uvm_phase phase);
    bit [1:0] response;
    bit [31:0] status;
    phase.raise_objection(this);
    fork
      begin
        fork
          send_source(cfg.source_beats);
          begin
            wait_for_ingress_prefill(prefill_beats);
            for (int packet = 0; packet < 3; packet++) begin
              if (packet != 0 && (!vif.fifo_empty ||
                  env.source.monitor.accepted_beats != packet * packet_beats))
                `uvm_fatal("ROUND22_RESTART", "Ingress advanced before legal RUN")
              axil_write(8'h00, 32'd1, 0, 0, response);
              if (response != 0)
                `uvm_fatal("ROUND22_RUN", "AXI-Lite RUN write failed")
              wait(env.source.monitor.accepted_beats >= packet * packet_beats + 16);
              axil_write(8'h00, 32'd0, 0, 0, response);
              if (response != 0)
                `uvm_fatal("ROUND22_STOP", "AXI-Lite STOP write failed")
              wait(vif.pa_valid == 4'hf);
              repeat(stall_offset) @(negedge vif.core_clk);
              env.pa_sink.set_ready(4'hd);
              repeat(stall_cycles) @(negedge vif.core_clk);
              env.pa_sink.set_ready(4'hf);
              do begin
                axil_read(8'h04, status, response);
                if (response != 0)
                  `uvm_fatal("ROUND22_STATUS", "AXI-Lite STATUS read failed")
              end while (status[4:3] != 0 || !vif.fifo_empty ||
                         env.scoreboard.checked < (packet + 1) * packet_words);
              if (env.scoreboard.checked != (packet + 1) * packet_words ||
                  env.source.monitor.accepted_last_count != packet + 1)
                `uvm_fatal("ROUND22_DRAIN", "STOP did not drain exactly one packet")
            end
            if (env.scoreboard.source_checked != cfg.source_beats ||
                env.coverage.pa_words != cfg.core_words || vif.underflow ||
                vif.protocol_error ||
                !env.unified_scoreboard.check_expected_queues_drained("round22-restarts"))
              `uvm_fatal("ROUND22_STREAM", "Independent scoreboard or protocol check failed")
            `uvm_info("SKU_PASS", "THERMO5_ROUND22_RESTARTS_UVM_PASS: three packets matched the four-plane oracle", UVM_NONE)
          end
        join
      end
      begin
        repeat (40000) @(posedge vif.core_clk);
        `uvm_fatal("ROUND22_TIMEOUT", "RUN/STOP campaign did not finish")
      end
    join_any
    disable fork;
    phase.drop_objection(this);
  endtask
endclass
