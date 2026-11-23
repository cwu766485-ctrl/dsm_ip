// Exercise the real compile-time EF1/MASH product through a stalled abort,
// reset flush, fresh 56-word oracle replay, and graceful restart drain.
class thermo5_compiletime_reset_epoch_test extends thermo5_compiletime_bittrue_test;
  `uvm_component_utils(thermo5_compiletime_reset_epoch_test)

  function new(string name,uvm_component parent);
    super.new(name,parent);
  endfunction

  task run_phase(uvm_phase phase);
    bit [1:0] response;
    bit found_stalled_abort;
    bit [15:0] saved_i[],saved_q[];
    int discarded_source_beats;
    int old_epoch_stall_cycles;
    int replay_stall_snapshot;
    int cycle;

    phase.raise_objection(this);
    fork
      begin
        cycle=0;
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

    // Use deliberately different source payload in the aborted epoch. The
    // independent Golden scoreboard is armed only for the post-reset replay.
    saved_i=new[source_i.size()];
    saved_q=new[source_q.size()];
    foreach (source_i[index]) begin
      saved_i[index]=source_i[index];
      saved_q[index]=source_q[index];
      source_i[index]=source_i[index] ^ 16'h5a5a;
      source_q[index]=source_q[index] ^ 16'ha5a5;
    end
    scoreboard.begin_stream(static_arch,0,0);
    force_block=1;
    if (vif.pa_valid !== 4'h0) `uvm_fatal("RESET_START_PA","PA was not empty at reset-test start")
    expect_write(8'h00,32'd1,2'b00);

    found_stalled_abort=0;
    fork
      begin
        send_stream();
      end
      begin
        for (int n=0;n<20000 && !found_stalled_abort;n++) begin
          @(negedge vif.core_clk);
          if (vif.src_valid && !vif.src_ready &&
              vif.pa_valid==vif.pa_mask && vif.tx_active) begin
            found_stalled_abort=1;
            break;
          end
        end
        if (!found_stalled_abort)
          `uvm_fatal("RESET_SETUP_TIMEOUT","Did not reach simultaneous source and PA stall with in-flight product work")
        if (sent==0 || monitor.stall_cycles==0)
          `uvm_fatal("RESET_SETUP_ACTIVITY","Reset was not preceded by accepted source traffic and a sampled PA stall")
        discarded_source_beats=sent;
        old_epoch_stall_cycles=monitor.stall_cycles;
        reset_all();
      end
    join_any
    disable fork;
    if (!found_stalled_abort)
      `uvm_fatal("RESET_ABORT_MISSING","Stalled in-flight reset epoch was not reached")

    force_block=0;
    repeat (12) begin
      @(posedge vif.core_clk);
      if (vif.pa_valid!=0)
        `uvm_fatal("OLD_EPOCH_LEAK","PA valid survived asynchronous reset release before replay")
    end
    if (vif.arch !== static_arch[1:0] ||
        vif.pa_mask !== (static_arch==2 ? 4'h3 : 4'hf) ||
        vif.weighted !== (static_arch==2) || vif.mode_busy !== 1'b0)
      `uvm_fatal("RESET_STATIC_CONFIG","Reset changed the compile-time architecture metadata")
    if (monitor.accepted!=0 || scoreboard.total_checked!=0)
      `uvm_fatal("OLD_EPOCH_ACCEPTED","An aborted epoch PA word was accepted before the clean replay")
    replay_stall_snapshot=monitor.stall_cycles;

    foreach (source_i[index]) begin
      source_i[index]=saved_i[index];
      source_q[index]=saved_q[index];
    end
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
        $sformatf("sent=%0d/%0d accepted=%0d checked=%0d total=%0d stall=%0d old_stall=%0d",
          sent,source_beats,monitor.accepted,scoreboard.checked,
          scoreboard.total_checked,monitor.stall_cycles,old_epoch_stall_cycles))
    if (vif.protocol_error || vif.underflow)
      `uvm_fatal("RESET_REPLAY_DIAGNOSTIC","Protocol error or underflow observed during reset/replay")

    `uvm_info("COMPILETIME_RESET_EPOCH_PASS",
      $sformatf("DSM_ARCH=%0d discarded_source_beats=%0d old_epoch_PA_stalls=%0d replay_words=%0d replay_stalls=%0d drain=PASS metadata/config=PASS",
        static_arch,discarded_source_beats,old_epoch_stall_cycles,scoreboard.checked,
        monitor.stall_cycles-replay_stall_snapshot),UVM_NONE)
    phase.drop_objection(this);
  endtask
endclass
