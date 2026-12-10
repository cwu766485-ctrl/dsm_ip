// Exercise the real compile-time EF1/MASH product through consecutive
// in-flight aborts, reset flush, a fresh 56-word oracle replay, and drain.
class thermo5_compiletime_reset_epoch_test extends thermo5_compiletime_bittrue_test;
  `uvm_component_utils(thermo5_compiletime_reset_epoch_test)

  function new(string name,uvm_component parent);
    super.new(name,parent);
  endfunction

  task start_held_config_commit();
    fork
      begin
        @(negedge vif.axil_clk);
        vif.awaddr=8'h00;
        vif.awvalid=1;
        do @(posedge vif.axil_clk); while (!vif.awready);
        @(negedge vif.axil_clk);
        vif.awvalid=0;
      end
      begin
        @(negedge vif.axil_clk);
        vif.wdata=32'd3; // RUN plus commit the current DPD shadow bank.
        vif.wstrb=4'hf;
        vif.wvalid=1;
        do @(posedge vif.axil_clk); while (!vif.wready);
        @(negedge vif.axil_clk);
        vif.wvalid=0;
      end
    join
    wait (vif.bvalid);
    if (vif.bresp!==2'b00 || !vif.cfg_busy)
      `uvm_fatal("RESET_AXIL_SETUP",
        $sformatf("expected held OKAY response and pending DPD config: bvalid=%b bresp=%b cfg_busy=%b",
          vif.bvalid,vif.bresp,vif.cfg_busy))
  endtask

  task run_phase(uvm_phase phase);
    bit found_stalled_abort;
    bit fifo_full_seen,dpd_active_seen,gearbox_residual_seen;
    bit [15:0] saved_i[],saved_q[];
    int discarded_source_beats[2];
    int old_epoch_stall_cycles[2];
    int abort_source_phase[2];
    int abort_gearbox_residual[2];
    int abort_mash_pending[2],abort_mash_credit[2];
    int replay_stall_snapshot;

    phase.raise_objection(this);
    fork
      begin
        int cycle=0;
        forever begin
          @(negedge vif.core_clk);
          cycle++;
          if (force_block) vif.pa_ready=4'h0;
          else if (static_arch==2) begin
            case (cycle%5)
              0: vif.pa_ready=4'h1;
              1: vif.pa_ready=4'h2;
              default: vif.pa_ready=4'h3;
            endcase
          end else begin
            case (cycle%5)
              0: vif.pa_ready=4'he;
              1: vif.pa_ready=4'h0;
              default: vif.pa_ready=4'hf;
            endcase
          end
        end
      end
    join_none

    reset_all();
    if (vif.arch !== static_arch[1:0] ||
        vif.pa_mask !== (static_arch==2 ? 4'h3 : 4'hf) ||
        vif.weighted !== (static_arch==2) || vif.mode_busy !== 1'b0)
      `uvm_fatal("STATIC_PA_CONTRACT","Compile-time reset test elaborated the wrong architecture contract")

    // The aborted epoch is deliberately different from the oracle replay.
    // Extend only this disposable burst: a single 32-beat oracle frame fits
    // inside the product's pipeline/FIFO capacity while the PA is blocked.
    saved_i=new[source_i.size()];
    saved_q=new[source_q.size()];
    foreach (source_i[index]) begin
      saved_i[index]=source_i[index];
      saved_q[index]=source_q[index];
    end
    source_i=new[256*14];
    source_q=new[256*14];
    foreach (source_i[index]) begin
      source_i[index]=saved_i[index%saved_i.size()] ^ 16'h5a5a;
      source_q[index]=saved_q[index%saved_q.size()] ^ 16'ha5a5;
    end
    source_beats=256;
    scoreboard.begin_stream(static_arch,0,0);

    for (int abort_id=0;abort_id<2;abort_id++) begin
      force_block=1;
      if (vif.pa_valid !== 4'h0)
        `uvm_fatal("RESET_START_PA","PA was not empty at reset-test start")
      expect_write(8'h00,32'd1,2'b00);

      found_stalled_abort=0;
      fifo_full_seen=0;
      dpd_active_seen=0;
      gearbox_residual_seen=0;
      fork : old_epoch_source
        begin
          send_stream();
        end
      join_none
      for (int n=0;n<20000 && !found_stalled_abort;n++) begin
        @(negedge vif.core_clk);
        if (vif.src_valid && !vif.src_ready && vif.fifo_full)
          fifo_full_seen=1;
        if (vif.dpd_pipeline_valid) dpd_active_seen=1;
        if (vif.gearbox_residual!=0) gearbox_residual_seen=1;
        if (vif.src_valid && !vif.src_ready && vif.fifo_full &&
            vif.pa_valid==vif.pa_mask && vif.tx_active &&
            vif.dpd_pipeline_valid && vif.gearbox_residual!=0 &&
            (static_arch!=2 || vif.mash_pending!=0 || vif.mash_credit!=0))
          found_stalled_abort=1;
      end
      if (!found_stalled_abort)
        `uvm_fatal("RESET_SETUP_TIMEOUT",
          $sformatf("full-product abort witness not reached: arch=%0d sent=%0d accepted=%0d src=%b/%b fifo_full=%b pa=%h/%h active=%b dpd=%b residual=%0d mash_pending=%0d mash_credit=%0d stall_cycles=%0d",
            static_arch,sent,monitor.accepted,vif.src_valid,vif.src_ready,
            vif.fifo_full,vif.pa_valid,vif.pa_ready,vif.tx_active,
            vif.dpd_pipeline_valid,vif.gearbox_residual,vif.mash_pending,
            vif.mash_credit,monitor.stall_cycles))
      if (!fifo_full_seen || !dpd_active_seen || !gearbox_residual_seen ||
          monitor.stall_cycles==0 || sent==0 || vif.source_phase==0)
        `uvm_fatal("RESET_SETUP_ACTIVITY",
          $sformatf("missing full/DPD/gearbox/frame-partial evidence: fifo=%b dpd=%b residual=%b phase=%0d sent=%0d stalls=%0d",
            fifo_full_seen,dpd_active_seen,gearbox_residual_seen,
            vif.source_phase,sent,monitor.stall_cycles))

      // Leave an AXI-Lite DPD configuration commit and its B response
      // outstanding at reset assertion. Reset must flush both transactions.
      start_held_config_commit();
      if (!vif.fifo_full || !vif.src_valid || vif.src_ready ||
          vif.pa_valid!=vif.pa_mask || !vif.tx_active ||
          !vif.dpd_pipeline_valid || vif.gearbox_residual==0 ||
          vif.source_phase==0 ||
          (static_arch==2 && vif.mash_pending==0 && vif.mash_credit==0))
        `uvm_fatal("RESET_STATE_MOVED","Required in-flight witnesses changed before reset assertion")
      discarded_source_beats[abort_id]=sent;
      old_epoch_stall_cycles[abort_id]=monitor.stall_cycles;
      abort_source_phase[abort_id]=vif.source_phase;
      abort_gearbox_residual[abort_id]=vif.gearbox_residual;
      abort_mash_pending[abort_id]=vif.mash_pending;
      abort_mash_credit[abort_id]=vif.mash_credit;
      disable old_epoch_source;
      reset_all();
      if (vif.bvalid || vif.cfg_busy)
        `uvm_fatal("RESET_AXIL_LEAK","AXI response or DPD config busy escaped reset")

      force_block=0;
      repeat (12) begin
        @(posedge vif.core_clk);
        if (vif.pa_valid!=0)
          `uvm_fatal("OLD_EPOCH_LEAK","PA valid survived reset release before replay")
      end
      if (vif.arch !== static_arch[1:0] ||
          vif.pa_mask !== (static_arch==2 ? 4'h3 : 4'hf) ||
          vif.weighted !== (static_arch==2) || vif.mode_busy !== 1'b0)
        `uvm_fatal("RESET_STATIC_CONFIG","Reset changed compile-time architecture metadata")
      if (monitor.accepted!=0 || scoreboard.total_checked!=0)
        `uvm_fatal("OLD_EPOCH_ACCEPTED","An aborted-epoch PA word escaped before replay")
    end

    replay_stall_snapshot=monitor.stall_cycles;
    foreach (source_i[index]) begin
      if (index<saved_i.size()) begin
        source_i[index]=saved_i[index];
        source_q[index]=saved_q[index];
      end
    end
    source_beats=saved_i.size()/14;
    scoreboard.begin_stream(static_arch,0,1);
    fork
      send_stream();
      begin
        expect_write(8'h00,32'd1,2'b00);
        finish_stream(static_arch);
      end
    join

    if (sent!=source_beats || monitor.accepted!=words ||
        scoreboard.checked!=words || scoreboard.total_checked!=words ||
        monitor.stall_cycles<=replay_stall_snapshot)
      `uvm_fatal("RESET_REPLAY_COUNT",
        $sformatf("sent=%0d/%0d accepted=%0d checked=%0d total=%0d stalls=%0d old_stalls=%0d",
          sent,source_beats,monitor.accepted,scoreboard.checked,
          scoreboard.total_checked,monitor.stall_cycles,replay_stall_snapshot))
    if (vif.protocol_error || vif.underflow)
      `uvm_fatal("RESET_REPLAY_DIAGNOSTIC","Protocol error or underflow observed during reset/replay")

    `uvm_info("COMPILETIME_RESET_EPOCH_PASS",
      $sformatf("DSM_ARCH=%0d aborts=2 discarded_beats=%0d,%0d full_fifo=PASS PA_stall=PASS DPD_active=PASS frame_partial_phase=%0d,%0d gearbox_residual=%0d,%0d mash_pending=%0d,%0d mash_credit=%0d,%0d AXIL_config_abort=PASS replay_words=%0d replay_stalls=%0d drain=PASS metadata/config=PASS",
        static_arch,discarded_source_beats[0],discarded_source_beats[1],
        abort_source_phase[0],abort_source_phase[1],
        abort_gearbox_residual[0],abort_gearbox_residual[1],
        abort_mash_pending[0],abort_mash_pending[1],
        abort_mash_credit[0],abort_mash_credit[1],scoreboard.checked,
        monitor.stall_cycles-replay_stall_snapshot),UVM_NONE)
    phase.drop_objection(this);
  endtask
endclass
