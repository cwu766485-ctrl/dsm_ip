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

    // FIFO back-pressure: fill the ingress FIFO before RUN, hold it full,
    // and require TREADY low with the source stalled for the whole hold.
    task backpressure();
      int stalls_start=source.monitor.stall_cycles;
      expect_underflow=0;
      fork
        send(cfg.source_beats,1);
        begin
          wait (bus.fifo_full===1'b1);
          // 33 low phases cover 32 rising edges after the filling edge; the
          // filling edge itself still samples TREADY high.
          repeat (33) begin
            @(negedge src_clk);
            if (bus.fifo_full!==1'b1 || bus.src_ready!==1'b0)
              `uvm_fatal("BACKPRESSURE","Full ingress FIFO must hold TREADY low before RUN")
          end
          if (source.monitor.stall_cycles-stalls_start < 32)
            `uvm_fatal("BACKPRESSURE",$sformatf("Source stalled %0d cycles while the FIFO was full",
              source.monitor.stall_cycles-stalls_start))
          write_reg(0,1);
          wait (bus.accepted_beats>=cfg.source_beats-12);
          write_reg(0,0);
        end
      join
      wait (scoreboard.checked==cfg.core_words);
      repeat (16) @(negedge core_clk);
      require_muted();
      if ({bus.underflow,rf_stream_fault} !== 2'b00 ||
          scoreboard.source_checked!=cfg.source_beats || source.monitor.accepted_last_count!=1)
        `uvm_fatal("BACKPRESSURE","Back-pressure stream outcome mismatch")
    endtask

    // Gated wake-up: the ingress FIFO entry-0 write clock gate stays closed
    // while idle and opens once per FIFO wrap during the stream; the stream
    // stays bit-true through the wake-up.
    task gated_wakeup();
      int edges_at_start;
      repeat (4) @(negedge core_clk);
      edges_at_start=fifo_gate_edges;
      repeat (256) @(negedge core_clk);
      if (fifo_gate_edges!=edges_at_start || fifo_gate_clk!==1'b0)
        `uvm_fatal("GATE_IDLE","Ingress FIFO write clock gate toggled while idle")
      stream(0);
      if (fifo_gate_edges-edges_at_start < cfg.source_beats/16)
        `uvm_fatal("GATE_WAKE",$sformatf("Ingress FIFO write clock gate opened %0d times for %0d beats",
          fifo_gate_edges-edges_at_start,cfg.source_beats))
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
        "backpressure": backpressure();
        "gated_wakeup": gated_wakeup();
        default: `uvm_fatal("SCENARIO",scenario)
      endcase
      `uvm_info("GLS_RESULT",$sformatf(
        "THERMO5_GLS_PASS scenario=%s beats=%0d words=%0d stalls=%0d gate_edges=%0d abort_beats=%0d abort_words=%0d underflow=%b",
        scenario,scoreboard.source_checked,scoreboard.checked,source.monitor.stall_cycles,
        gate_edges,aborted_beats,aborted_words,bus.underflow),UVM_NONE)
      `uvm_info("GLS_RESULT",$sformatf("THERMO5_GLS_GATES axil_wdata=%0d fifo_entry0=%0d",
        gate_edges,fifo_gate_edges),UVM_NONE)
      phase.drop_objection(this);
    endtask
  endclass
