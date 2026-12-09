// Software-misuse suite (+SW_MISUSE=<kind>). Each run has a misuse phase and
// a recovery phase:
//   hw_rejects      A: raw accesses the hardware must reject (exact checks).
//   driver_guards   C: forbidden driver calls inside a legal, bit-true epoch;
//                      none of them may reach the bus.
//   raw_run_toggle  B: raw RUN 1 then 0 before RUN_ACTIVE (no source data),
//                      then common reset and recovery.
//   raw_run_toggle_noreset
//                   B: same misuse, recovery without reset through the
//                      drained-restart flow. Run with +SW_SOURCE_GAP_MAX=0:
//                      a drained restart has only a 2-beat prefill, so source
//                      gaps alone cause core_underflow (see restart_gap). With
//                      a gapless source the recovery must be fully clean.
//   raw_restart_{empty,partial,full}
//                   B: raw RUN while DRAINING, driver bypassed, with the ingress
//                      FIFO empty, partial or full at the RUN write. PA is held
//                      after the RUN, so undefined output never reaches the PA
//                      scoreboard. The data effect of this misuse is shown by
//                      thermo5_sku_axil_early_restart_reproducer_test.
// Recovery: common reset unless the device returned to idle on its own, then
// a full legal epoch through the driver, checked bit-true by the scoreboards.
class thermo5_sku_axil_sw_misuse_test extends thermo5_sku_axil_sw_driver_test;
  `uvm_component_utils(thermo5_sku_axil_sw_misuse_test)

  localparam int RESTART_BEATS=8; // half of the 16-beat ingress FIFO

  // Feed the open packet beat by beat (no TLAST) until the ingress FIFO
  // settles at the target occupancy. PA is held, so the downstream pipeline
  // absorbs words first and the FIFO fills only after it backs up. A beat is
  // offered only while the FIFO is not full; because the FIFO write ready is
  // !full and only this feeder writes, every offered beat is accepted and no
  // source item is left mid-handshake across the later reset.
  task feed_to(int target);
    thermo5_source_sequence beat;
    bit settled;
    t5_sw_feeder_done=0;
    for (int unsigned k=0;k<cfg.source_beats && !settled;k++) begin
      if (target==T5_FIFO_EMPTY && k>=RESTART_BEATS) break;
      if (!vif.fifo_full) begin
        beat=make_source(1,0);
        beat.first_beat=k;
        beat.random_gap_max_cycles=0;
        beat.start(env.source.sequencer);
      end else k--;
      if (target!=T5_FIFO_EMPTY && k+1>=RESTART_BEATS) begin
        // Settled: the target state holds for 200 core cycles.
        settled=1;
        for (int n=0;n<200 && settled;n++) begin
          @(posedge vif.core_clk);
          settled=(t5_sw_fifo_state()==target);
        end
      end
    end
    t5_sw_feeder_done=1;
  endtask

  // Ingress FIFO occupancy at the raw RUN written while DRAINING (V1.9).
  int cov_restart_fifo;
  covergroup sw_restart_fifo_cg;
    option.per_instance=1;
    cp_fifo: coverpoint cov_restart_fifo { bins empty={0}; bins partial={1}; bins full={2}; }
  endgroup

  // Misuse kind x lifecycle state at the misuse x recovery path x outcome.
  int cov_kind, cov_state, cov_recovery, cov_self_idle, cov_underflow;
  covergroup sw_misuse_cg;
    option.per_instance=1;
    kind_cp: coverpoint cov_kind {
      bins hw_rejects={0}; bins driver_guards={1}; bins raw_run_toggle={2};
      bins raw_run_toggle_noreset={3}; bins raw_restart={4}; }
    state_cp: coverpoint cov_state {
      bins idle={0}; bins running={1}; bins draining={2}; }
    recovery_cp: coverpoint cov_recovery { bins common_reset={1}; bins drained_restart={0}; }
    self_idle_cp: coverpoint cov_self_idle { bins returned_idle={1}; bins stayed_active={0}; }
    underflow_cp: coverpoint cov_underflow { bins clear={0}; bins sticky={1}; }
    kind_x_recovery: cross kind_cp, recovery_cp {
      ignore_bins reset_only=binsof(kind_cp) intersect {0,1,2,4} &&
                             binsof(recovery_cp) intersect {0};
      ignore_bins noreset_only=binsof(kind_cp) intersect {3} &&
                               binsof(recovery_cp) intersect {1}; }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name,parent);
    sw_misuse_cg=new();
    sw_restart_fifo_cg=new();
  endfunction

  function void sample_misuse(string kind, bit need_reset);
    case (kind)
      "hw_rejects": begin cov_kind=0; cov_state=0; end
      "driver_guards": begin cov_kind=1; cov_state=2; end
      "raw_run_toggle": begin cov_kind=2; cov_state=1; end
      "raw_run_toggle_noreset": begin cov_kind=3; cov_state=1; end
      default: begin
        cov_kind=4;
        cov_state=2;
        cov_restart_fifo=t5_sw_restart_fifo_state;
        sw_restart_fifo_cg.sample();
      end
    endcase
    cov_recovery=need_reset;
    cov_self_idle=t5_sw_outcome_self_idle;
    cov_underflow=t5_sw_obs_underflow;
    sw_misuse_cg.sample();
  endfunction

  task run_phase(uvm_phase phase);
    string kind;
    bit need_reset;
    int unsigned packet_beats;
    phase.raise_objection(this);
    bind_bridge();
    packet_beats=cfg.source_beats/2;
    read_coefficients();
    if (!$value$plusargs("SW_MISUSE=%s",kind))
      `uvm_fatal("SW_MISUSE_ARG","Set +SW_MISUSE=hw_rejects|driver_guards|raw_run_toggle|raw_run_toggle_noreset|raw_restart_{empty,partial,full}")
    fork
      begin
        wait(vif.src_rst_n && vif.core_rst_n && env.axil.monitor.vif.aresetn);
        case (kind)
          "hw_rejects": begin
            t5_sw_call("init",T5_SC_INIT);
            t5_sw_call("hw_rejects",T5_SC_MISUSE,T5_MISUSE_HW_REJECTS);
            need_reset=1;
          end
          "driver_guards": begin
            t5_sw_call("init",T5_SC_INIT);
            fork
              make_source(cfg.source_beats,packet_beats).start(env.source.sequencer);
              begin
                t5_sw_call("guarded packet 0",T5_SC_MISUSE,T5_MISUSE_DRIVER_GUARDS,
                           coefficient[0],coefficient[1]);
                t5_sw_call("packet 1",T5_SC_PACKET,1,coefficient[2],coefficient[3]);
              end
            join
            check_epoch_clean(packet_beats);
            need_reset=1;
          end
          "raw_run_toggle", "raw_run_toggle_noreset": begin
            t5_sw_call("init",T5_SC_INIT);
            env.register_predictor.begin_out_of_contract_lifecycle();
            t5_sw_call("raw_run_toggle",T5_SC_MISUSE,T5_MISUSE_RAW_RUN_TOGGLE);
            // noreset is a characterization: recover with the drained-restart
            // flow only, which requires the device to have returned to idle.
            need_reset=(kind=="raw_run_toggle");
            if (!need_reset && !t5_sw_outcome_self_idle)
              `uvm_fatal("SW_MISUSE_IDLE","Device did not return to idle after the RUN toggle")
          end
          "raw_restart_empty", "raw_restart_partial", "raw_restart_full": begin
            int target;
            target=(kind=="raw_restart_empty") ? T5_FIFO_EMPTY :
                   (kind=="raw_restart_partial") ? T5_FIFO_PARTIAL : T5_FIFO_FULL;
            env.pa_sink.set_ready(4'h0);
            t5_sw_call("init",T5_SC_INIT);
            env.register_predictor.begin_out_of_contract_lifecycle();
            fork
              feed_to(target);
              t5_sw_call(kind,T5_SC_MISUSE,T5_MISUSE_RAW_RESTART,coefficient[0],target);
            join
            need_reset=1;
          end
          default: `uvm_fatal("SW_MISUSE_ARG",{"Unknown misuse kind ",kind})
        endcase
        if (t5_sw_outcome_kind<0)
          `uvm_fatal("SW_MISUSE_OUTCOME","The misuse scenario did not report an outcome")
        if (need_reset) env.control.reset_both(0,1'($urandom_range(0,1)));
        if (env.register_predictor.lifecycle_out_of_contract)
          env.register_predictor.end_out_of_contract_lifecycle();
        cfg.manual_pa_ready=1'b0;
        t5_sw_applied=0;
        // Without a reset the device is in the stopped state (ingress closed).
        legal_epoch("recovery",!need_reset);
        if (t5_sw_applied!=4 || env.scoreboard.checked!=cfg.core_words ||
            env.scoreboard.reset_epochs!=int'(need_reset))
          `uvm_fatal("SW_RECOVERY",$sformatf("applied=%0d checked=%0d/%0d reset_epochs=%0d",
            t5_sw_applied,env.scoreboard.checked,cfg.core_words,env.scoreboard.reset_epochs))
        sample_misuse(kind,need_reset);
        `uvm_info("SKU_PASS",$sformatf(
          "THERMO5_SW_MISUSE_PASS kind=%s self_idle=%0d polls=%0d status_seen=0x%0h restart_fifo=%0d reset=%0d underflow_seen=%0d protocol_error_seen=%0d ooc_status_reads=%0d recovery_words=%0d SLVERR=%0d DECERR=%0d",
          kind,t5_sw_outcome_self_idle,t5_sw_outcome_polls,t5_sw_outcome_status,
          t5_sw_restart_fifo_state,need_reset,
          t5_sw_obs_underflow,t5_sw_obs_protocol,
          env.register_predictor.status_lifecycle_out_of_contract,
          env.scoreboard.checked,t5_sw_resp_count[2],t5_sw_resp_count[3]),UVM_NONE)
      end
      begin
        repeat(60000) @(posedge vif.core_clk);
        `uvm_fatal("SW_TIMEOUT",{"Software misuse test did not complete: ",kind})
      end
    join_any
    disable fork;
    phase.drop_objection(this);
  endtask
endclass
