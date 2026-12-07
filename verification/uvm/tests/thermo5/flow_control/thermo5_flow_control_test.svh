// Parallel flow-control tests retain independent positive and underflow checks.
class thermo5_sku_fifo_boundary_test extends thermo5_sku_base_test;
  `uvm_component_utils(thermo5_sku_fifo_boundary_test)
  function new(string name, uvm_component parent); super.new(name,parent); endfunction
  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    fork
      begin
        fork
          send_source(cfg.source_beats);
          begin
            wait(vif.fifo_full && !vif.src_ready);
            repeat(3) @(posedge vif.src_clk);
            env.control.core_on();
            wait(env.scoreboard.checked==cfg.core_words);
            env.control.core_off();
            check_full();
            if (env.coverage.fifo_full_cycles==0 ||
                env.source.monitor.stall_cycles==0)
              `uvm_fatal("COVERAGE","FIFO full/backpressure was not observed")
            `uvm_info("SKU_PASS","THERMO5_FIFO_BOUNDARY_UVM_PASS full backpressure and 56 bittrue words",UVM_NONE)
          end
        join
      end
      begin
        repeat(10000) @(posedge vif.core_clk);
        `uvm_fatal("TIMEOUT","FIFO boundary test did not drain")
      end
    join_any
    disable fork;
    phase.drop_objection(this);
  endtask
endclass
// Full-chain AXI valid gap: creates legal pipeline bubbles without forcing
// DUT internals. The original four-plane MATLAB oracle remains active.
class thermo5_sku_bubble_backpressure_test extends thermo5_sku_base_test;
  `uvm_component_utils(thermo5_sku_bubble_backpressure_test)
  int interp1_hits, interp2_hits, dpd_hits, interp1_hold_hits, interp1_stage0_hits;
  int interp2_hold_hits, interp1_output_hold_hits, interp2_output_hold_hits;
  int interp1_output_empty_hits, interp1_stage1_empty_hits, interp2_stage1_empty_hits;
  int partial_ready_hits;
  int gap_beat=4, gap_length=80;
  bit require_interp1_stage1_empty=0;
  // A zero-length initial hold lets the source bubble meet partial PA
  // backpressure. A long 100% hold masks two legal empty/blocked states.
  int hold_pa_cycles=0;
  function new(string name, uvm_component parent); super.new(name,parent); endfunction
  virtual function void configure_case();
    super.configure_case();
    cfg.random_pa_ready=1;
    cfg.manual_pa_ready=1;
    cfg.pa_stall_percent=100;
    void'($value$plusargs("BUBBLE_GAP_BEAT=%d",gap_beat));
    void'($value$plusargs("BUBBLE_GAP_CYCLES=%d",gap_length));
    void'($value$plusargs("BUBBLE_STALL_PERCENT=%d",cfg.pa_stall_percent));
    void'($value$plusargs("BUBBLE_HOLD_PA_CYCLES=%d",hold_pa_cycles));
    require_interp1_stage1_empty=$test$plusargs("CHECK_I1_STAGE1_EMPTY");
  endfunction
  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    fork
      begin
        fork
          send_source(cfg.source_beats,0,gap_beat,gap_length);
          begin
            wait(env.source.monitor.accepted_beats>=4);
            env.control.core_on();
            repeat (hold_pa_cycles) @(posedge vif.core_clk);
            cfg.pa_stall_percent=90;
            wait(env.scoreboard.checked==cfg.core_words);
            env.control.core_off();
            if (env.source.monitor.accepted_beats!=cfg.source_beats ||
                env.scoreboard.source_checked!=cfg.source_beats || vif.protocol_error)
              `uvm_fatal("BUBBLE_COUNT","Source count or protocol error after valid gap")
            if (partial_ready_hits==0 || env.coverage.pa_partial_ready_stall_cycles==0 ||
                env.coverage.plane_atomic_cg.get_coverage()<100.0)
              `uvm_fatal("PLANE_ATOMICITY_COVERAGE",
                $sformatf("partial_ready=%0d partial_stalls=%0d atomic_cross=%.1f",
                  partial_ready_hits,env.coverage.pa_partial_ready_stall_cycles,
                  env.coverage.plane_atomic_cg.get_coverage()))
`ifdef THERMO5_CENTERED_CUBIC
            // The centered-cubic implementation is a two-entry look-ahead
            // queue, not the causal FIR's s0/s1/s2/s3 pipeline. Its meaningful
            // stall bins are the externally visible held output words; internal
            // causal-stage empty/hold bins are intentionally not fabricated.
            if (interp2_hits==0 || interp1_output_hold_hits==0 ||
                interp2_output_hold_hits==0 || env.coverage.pa_stall_cycles==0)
`else
            if (interp1_hits==0 || interp2_hits==0 || dpd_hits==0 ||
                interp1_hold_hits==0 || interp1_stage0_hits==0 || interp2_hold_hits==0 ||
                interp1_output_hold_hits==0 || interp2_output_hold_hits==0 ||
                interp1_output_empty_hits==0 ||
                (require_interp1_stage1_empty && interp1_stage1_empty_hits==0) ||
                interp2_stage1_empty_hits==0)
`endif
              `uvm_fatal("BUBBLE_COVERAGE",$sformatf("missing state i1=%0d i2=%0d dpd=%0d i1_s1=%0d i1_s0=%0d i2_s1=%0d i1_out=%0d i2_out=%0d i1_out_empty=%0d i1_s1_empty=%0d i2_s1_empty=%0d",
                interp1_hits,interp2_hits,dpd_hits,interp1_hold_hits,interp1_stage0_hits,interp2_hold_hits,interp1_output_hold_hits,interp2_output_hold_hits,interp1_output_empty_hits,interp1_stage1_empty_hits,interp2_stage1_empty_hits))
            `uvm_info("SKU_PASS",$sformatf("THERMO5_BUBBLE_BACKPRESSURE_UVM_PASS i1=%0d i2=%0d dpd=%0d i1_s1=%0d i1_s0=%0d i2_s1=%0d i1_out=%0d i2_out=%0d i1_out_empty=%0d i1_s1_empty=%0d i2_s1_empty=%0d words=%0d",
              interp1_hits,interp2_hits,dpd_hits,interp1_hold_hits,interp1_stage0_hits,interp2_hold_hits,interp1_output_hold_hits,interp2_output_hold_hits,interp1_output_empty_hits,interp1_stage1_empty_hits,interp2_stage1_empty_hits,env.scoreboard.checked),UVM_NONE)
          end
        join
      end
      begin
        int ready_phase;
        ready_phase=0;
        wait(vif.core_rst_n);
        forever begin
          @(negedge vif.core_clk);
          case (ready_phase % 4)
            0: env.pa_sink.set_ready(4'hf);
            1: env.pa_sink.set_ready(4'b1110);
            2: env.pa_sink.set_ready(4'h0);
            default: env.pa_sink.set_ready(4'b1011);
          endcase
          ready_phase++;
        end
      end
      begin
        forever begin
          @(posedge vif.core_clk);
          if (vif.core_rst_n) begin
            if (vif.interp1_empty_blocked) interp1_hits++;
            if (vif.interp2_empty_blocked) interp2_hits++;
            if (vif.dpd_empty_blocked) dpd_hits++;
            if (vif.interp1_stage1_held) interp1_hold_hits++;
            if (vif.interp1_stage0_held) interp1_stage0_hits++;
            if (vif.interp2_stage1_held) interp2_hold_hits++;
            if (vif.interp1_output_held) interp1_output_hold_hits++;
            if (vif.interp2_output_held) interp2_output_hold_hits++;
            if (vif.interp1_output_empty_blocked) interp1_output_empty_hits++;
            if (vif.interp1_stage1_empty_blocked) interp1_stage1_empty_hits++;
            if (vif.interp2_stage1_empty_blocked) interp2_stage1_empty_hits++;
            if (vif.pa_valid==4'hf && vif.pa_ready!=4'hf && vif.pa_ready!=4'h0)
              partial_ready_hits++;
          end
        end
      end
      begin
        repeat(10000) @(posedge vif.core_clk);
        `uvm_fatal("TIMEOUT","Full-chain valid-gap test did not complete")
      end
    join_any
    disable fork;
    phase.drop_objection(this);
  endtask
endclass
class thermo5_sku_prestart_empty_test extends thermo5_sku_bittrue_test;
  `uvm_component_utils(thermo5_sku_prestart_empty_test)
  function new(string name,uvm_component parent); super.new(name,parent); endfunction
  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    wait(vif.src_rst_n && vif.core_rst_n);
    env.control.core_on();
    repeat(80) @(negedge vif.core_clk);
    if(vif.underflow || vif.protocol_error || vif.pa_valid!=0)
      `uvm_fatal("PRESTART_EMPTY","Empty pre-frame core must stay quiet without underflow")
    env.control.core_off();
    super.run_phase(phase);
    `uvm_info("SKU_PASS","THERMO5_PRESTART_EMPTY_PASS quiet empty core then complete independent stream",UVM_NONE)
    phase.drop_objection(this);
  endtask
endclass
class thermo5_sku_fifo_empty_test extends thermo5_sku_base_test;
  `uvm_component_utils(thermo5_sku_fifo_empty_test)
  function new(string name, uvm_component parent); super.new(name,parent); endfunction
  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    fork
      begin
        fork
`ifdef THERMO5_CENTERED_CUBIC
          // Flush the short Generic-FIFO test frame before checking the empty
          // input condition. This non-AXI-Lite block test is not a 32-beat SKU
          // packet test; the monitor checks its exact frame-tail output word.
          send_source(4,0,-1,0,-1,1);
`else
          send_source(4);
`endif
          begin
            wait(env.source.monitor.accepted_beats==4);
            env.control.core_on();
            wait(env.scoreboard.checked==7);
            wait(vif.underflow===1'b1);
            if (vif.protocol_error) `uvm_fatal("FIFO_EMPTY","Starvation corrupted frame protocol")
            if (env.scoreboard.checked!=7)
              `uvm_fatal("FIFO_EMPTY","Short test frame did not match its seven-word bit-true oracle")
            if (env.coverage.underflow_cycles==0) @(posedge vif.core_clk);
            if (env.coverage.underflow_cycles==0)
              `uvm_fatal("COVERAGE","FIFO empty/underflow was not observed")
            `uvm_info("SKU_PASS","THERMO5_FIFO_EMPTY_UVM_PASS 7 bittrue words then sticky underflow",UVM_NONE)
          end
        join
      end
      begin
        repeat(1000) @(posedge vif.core_clk);
        `uvm_fatal("TIMEOUT","FIFO starvation did not assert underflow")
      end
    join_any
    disable fork;
    phase.drop_objection(this);
  endtask
endclass
