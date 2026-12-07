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
