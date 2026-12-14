class thermo5_axil_sequencer extends uvm_sequencer #(thermo5_axil_item);
  `uvm_component_utils(thermo5_axil_sequencer)
  uvm_analysis_port#(thermo5_stimulus_plan_t) stimulus_plan_ap;
  uvm_analysis_port#(bit) stimulus_done_ap;

  function new(string name, uvm_component parent);
    super.new(name,parent);
    stimulus_plan_ap=new("stimulus_plan_ap",this);
    stimulus_done_ap=new("stimulus_done_ap",this);
  endfunction

  virtual function void send_request(uvm_sequence_base sequence_ptr,
                                     uvm_sequence_item t, bit rerandomize=0);
    thermo5_axil_item req;
    thermo5_stimulus_plan_t plan='0;
    if (!$cast(req,t))
      `uvm_fatal("STIM_TYPE","Unexpected item type at the sequencer boundary")
    if (rerandomize && !req.randomize())
      `uvm_warning("SQRSNDREQ","Failed to rerandomize sequence item in send_request")
    if (req.is_write) begin
      plan.channels[SI_AW]=1;
      plan.channels[SI_W]=1;
      plan.channels[SI_B]=1;
      plan.payload[SI_AW]=466'(req.addr);
      plan.payload[SI_W]=466'({req.data,req.strb});
    end else begin
      plan.channels[SI_AR]=1;
      plan.channels[SI_R]=1;
      plan.payload[SI_AR]=466'(req.addr);
    end
    plan.delay_cycles=req.aw_delay+req.w_delay+req.response_delay;
    stimulus_plan_ap.write(plan);
    super.send_request(sequence_ptr,t,0);
  endfunction

  virtual function void item_done(thermo5_axil_item item=null);
    stimulus_done_ap.write(1'b1);
    super.item_done(item);
  endfunction
endclass
