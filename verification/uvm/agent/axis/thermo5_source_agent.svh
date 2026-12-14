class thermo5_source_agent extends uvm_agent;
  `uvm_component_utils(thermo5_source_agent)

  thermo5_source_sequencer sequencer;
  thermo5_source_driver driver;
  thermo5_source_monitor monitor;
  thermo5_stimulus_checker stimulus_checker;

  function new(string name, uvm_component parent); super.new(name,parent); endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    monitor=thermo5_source_monitor::type_id::create("monitor",this);
    if (get_is_active() == UVM_ACTIVE) begin
      sequencer=thermo5_source_sequencer::type_id::create("sequencer",this);
      driver=thermo5_source_driver::type_id::create("driver",this);
      stimulus_checker=thermo5_stimulus_checker::type_id::create("stimulus_checker",this);
    end
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if (get_is_active() == UVM_ACTIVE) begin
      driver.seq_item_port.connect(sequencer.seq_item_export);
      sequencer.stimulus_plan_ap.connect(stimulus_checker.plan_imp);
      sequencer.stimulus_done_ap.connect(stimulus_checker.done_imp);
      monitor.stimulus_pins_ap.connect(stimulus_checker.pins_imp);
    end
  endfunction

endclass
