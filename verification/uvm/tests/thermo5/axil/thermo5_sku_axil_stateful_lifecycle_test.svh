// Two independently drained packets per reset epoch. Each packet applies a
// parked COMMIT before its first frame and a runtime COMMIT on its second frame.
class thermo5_sku_stateful_lifecycle_vseq extends uvm_sequence #(uvm_sequence_item);
  `uvm_object_utils(thermo5_sku_stateful_lifecycle_vseq)
  `uvm_declare_p_sequencer(thermo5_sku_virtual_sequencer)

  thermo5_sku_env env;
  thermo5_axil_regmodel image;
  virtual thermo5_sku_if vif;
  int packet_beats;
  int unsigned coefficient[4];
  int unsigned total_source, total_pa, total_applied;

  function new(string name="thermo5_sku_stateful_lifecycle_vseq");
    super.new(name);
  endfunction

  task csr(bit write, bit [7:0] address, bit [31:0] data, output bit [31:0] readback);
    thermo5_axil_access_sequence access;
    access=thermo5_axil_access_sequence::type_id::create("lifecycle_csr");
    access.is_write=write;
    access.addr=address;
    access.data=data;
    access.aw_delay=$urandom_range(0,2);
    access.w_delay=$urandom_range(0,2);
    access.response_delay=$urandom_range(1,3);
    access.start(p_sequencer.axil_sequencer);
    if (access.resp!=0)
      `uvm_fatal("LIFECYCLE_AXI",$sformatf("address=%h write=%b response=%b",address,write,access.resp))
    readback=access.rdata;
  endtask

  task write_coefficient(int unsigned value);
    uvm_status_e status;
    image.coefficient[0].write(status,value,UVM_FRONTDOOR);
    if (status!=UVM_IS_OK || image.coefficient[0].get_mirrored_value()!=value)
      `uvm_fatal("LIFECYCLE_RAL","C1 write did not reach the accepted-write RAL mirror")
    image.coefficient[0].mirror(status,UVM_CHECK,UVM_FRONTDOOR);
    if (status!=UVM_IS_OK)
      `uvm_fatal("LIFECYCLE_RAL","C1 readback failed")
  endtask

  task wait_commit(int expected_id, int unsigned expected_c1);
    bit [31:0] status;
    do csr(0,8'h04,0,status); while (status[0] || !status[1]);
    if (status[2] || env.event_bus.active_config_id!=expected_id ||
        vif.cfg_active_payload[383:320]!==64'(expected_c1))
      `uvm_fatal("LIFECYCLE_EPOCH",
        $sformatf("expected config=%0d C1=%0d observed config=%0d C1=%0d STATUS=%h",
          expected_id,expected_c1,env.event_bus.active_config_id,
          vif.cfg_active_payload[383:320],status))
    total_applied++;
  endtask

  task packet(int index);
    bit [31:0] readback;
    int beat_start;
    beat_start=index*packet_beats;
    write_coefficient(coefficient[2*index]);
    csr(1,8'h00,2,readback);
    wait(vif.cfg_pending_valid);
    if (index==0)
      wait(env.source.monitor.accepted_beats>=8);
    else if (env.source.monitor.accepted_beats!=beat_start ||
             !vif.gearbox_empty || !vif.fifo_generic_pointers_equal)
      `uvm_fatal("LIFECYCLE_RESTART","Source advanced or FIFO was occupied before drained restart")
    csr(1,8'h00,1,readback);
    wait_commit(2*index+1,coefficient[2*index]);
    // Start early in frame one, with the second boundary at half the packet.
    repeat($urandom_range(0,5)) @(posedge vif.core_clk);
    write_coefficient(coefficient[2*index+1]);
    csr(1,8'h00,3,readback);
    wait_commit(2*index+2,coefficient[2*index+1]);

    wait(env.source.monitor.accepted_beats>=beat_start+packet_beats-24);
    csr(1,8'h00,0,readback);
    do csr(0,8'h04,0,readback); while (readback[4:3]!=0);
    if (env.source.monitor.accepted_beats!=(index+1)*packet_beats ||
        env.scoreboard.checked!=(index+1)*packet_beats*7/4 ||
        !vif.gearbox_empty || !vif.fifo_generic_pointers_equal || vif.underflow ||
        vif.protocol_error)
      `uvm_fatal("LIFECYCLE_DRAIN","Drained STATUS disagrees with beat, word or FIFO observations")
  endtask

  task body();
    bit [31:0] status;
    uvm_status_e reg_status;
    thermo5_source_sequence source_sequence;
    for (int epoch=0;epoch<2;epoch++) begin
      wait(vif.src_rst_n && vif.core_rst_n && env.axil.monitor.vif.aresetn);
      image.reset();
      image.coefficient[0].mirror(reg_status,UVM_CHECK,UVM_FRONTDOOR);
      csr(0,8'h04,0,status);
      if (reg_status!=UVM_IS_OK || status[4:0]!=0 || env.event_bus.active_config_id!=0)
        `uvm_fatal("LIFECYCLE_RESET_IMAGE","Fresh epoch did not expose a clean reset image")
      source_sequence=thermo5_source_sequence::type_id::create("lifecycle_source");
      source_sequence.cfg=p_sequencer.cfg;
      source_sequence.beat_count=p_sequencer.cfg.source_beats;
      source_sequence.packet_beats=packet_beats;
      source_sequence.random_gap_max_cycles=2;
      source_sequence.random_gap_limit_beats=8;
      fork
        source_sequence.start(p_sequencer.source_sequencer);
        begin
          packet(0);
          packet(1);
        end
      join
      if (env.source.monitor.accepted_last_count!=2 ||
          env.scoreboard.source_checked!=2*packet_beats ||
          env.unified_scoreboard.ef2_data_mismatches!=0 ||
          !env.unified_scoreboard.check_expected_queues_drained("stateful drain") ||
          env.register_predictor.mismatches!=0)
        `uvm_fatal("LIFECYCLE_SCOREBOARD","Expected data or configuration queue did not drain cleanly")
      total_source+=env.scoreboard.source_checked;
      total_pa+=env.scoreboard.checked;

      if (epoch==0) begin
        // A parked COMMIT cannot apply without a new frame. Reset the common
        // epoch while the request is pending, then verify clean replay.
        write_coefficient(16384);
        csr(1,8'h00,2,status);
        wait(vif.cfg_pending_valid);
        repeat($urandom_range(0,5)) @(posedge vif.core_clk);
        if (env.event_bus.active_config_id!=4 || !vif.cfg_busy || vif.cfg_ack_core)
          `uvm_fatal("LIFECYCLE_RESET_PENDING","Reset target was not a parked, unapplied COMMIT")
        env.control.reset_both(0,1'($urandom_range(0,1)));
      end
    end
  endtask
endclass

class thermo5_sku_axil_stateful_lifecycle_test extends thermo5_sku_axil_register_access_test;
  `uvm_component_utils(thermo5_sku_axil_stateful_lifecycle_test)

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  virtual function void configure_case();
    super.configure_case();
    cfg.frame_starts=4;
    cfg.manual_pa_ready=0;
    cfg.random_pa_ready=1;
    cfg.random_partial_pa_ready=1;
    cfg.ef2_reference_enable=1;
    void'($value$plusargs("STATEFUL_PA_STALL=%d",cfg.pa_stall_percent));
  endfunction

  task run_phase(uvm_phase phase);
    thermo5_sku_stateful_lifecycle_vseq sequence_obj;
    phase.raise_objection(this);
    sequence_obj=thermo5_sku_stateful_lifecycle_vseq::type_id::create("lifecycle");
    sequence_obj.env=env;
    sequence_obj.image=register_image;
    sequence_obj.vif=vif;
    sequence_obj.packet_beats=cfg.source_beats/2;
    foreach(sequence_obj.coefficient[index]) begin
      string key;
      key=$sformatf("STATEFUL_C1_%0d=%%d",index);
      if (!$value$plusargs(key,sequence_obj.coefficient[index]))
        `uvm_fatal("LIFECYCLE_VECTOR","The four oracle C1 coefficients are required")
    end
    fork
      begin
        sequence_obj.start(env.virtual_sequencer);
        if (sequence_obj.total_applied!=8 || env.scoreboard.reset_epochs!=1 ||
            sequence_obj.total_source!=2*cfg.source_beats ||
            sequence_obj.total_pa!=2*cfg.core_words)
          `uvm_fatal("LIFECYCLE_COUNTS","Incomplete configuration or data epochs")
        `uvm_info("SKU_PASS",
          $sformatf("THERMO5_STATEFUL_LIFECYCLE_PASS source=%0d PA=%0d applied=%0d reset_aborted_commits=1 epochs=2",
            sequence_obj.total_source,sequence_obj.total_pa,sequence_obj.total_applied),UVM_NONE)
      end
      begin
        repeat(12000) @(posedge vif.core_clk);
        `uvm_fatal("LIFECYCLE_TIMEOUT","Stateful software campaign did not complete")
      end
    join_any
    disable fork;
    phase.drop_objection(this);
  endtask
endclass
