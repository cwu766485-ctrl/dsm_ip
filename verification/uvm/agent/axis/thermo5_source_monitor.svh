class thermo5_source_monitor extends uvm_component;
  `uvm_component_utils(thermo5_source_monitor)
  virtual thermo5_sku_if vif;
  uvm_analysis_port#(thermo5_stimulus_pins_t) stimulus_pins_ap;
  uvm_analysis_port#(thermo5_source_item) ap;
  int accepted_beats, accepted_last_count, stall_cycles;
  int unsigned reset_epoch;
  int unsigned accepted_packet_id;
  bit reset_active;
  int unsigned valid_gap_cycles;
  bit valid_gap_tracking;
  bit stalled;
  integer trace_fd = 0;
  string trace_path;
  logic [223:0] held_i, held_q;
  logic held_start, held_last;
  logic signed [15:0] held_gain;
  function new(string name, uvm_component parent);
    super.new(name,parent); ap=new("ap",this);
    stimulus_pins_ap=new("stimulus_pins_ap",this);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual thermo5_sku_if)::get(this,"","vif",vif))
      `uvm_fatal("NOVIF","thermo5 source interface is missing")
    if ($value$plusargs("SOURCE_TRACE_FILE=%s",trace_path)) begin
      trace_fd=$fopen(trace_path,"w");
      if (trace_fd==0)
        `uvm_fatal("SOURCE_TRACE",$sformatf("Cannot open source trace %s",trace_path))
      $fdisplay(trace_fd,"time_ps,epoch,beat_index,frame_start,frame_gain,tlast");
    end
  endfunction
  task run_phase(uvm_phase phase);
    thermo5_source_item tr;
    thermo5_stimulus_pins_t pins;
    forever begin
      @(posedge vif.src_clk);
      pins='0;
      pins.reset_n=(vif.src_rst_n === 1'b1);
      pins.valid[SI_AXIS]=vif.src_valid;
      pins.ready[SI_AXIS]=vif.src_ready;
      pins.payload[SI_AXIS]={vif.src_i,vif.src_q,vif.frame_start,vif.src_last,vif.frame_gain};
      stimulus_pins_ap.write(pins);
      if (!vif.src_rst_n) begin
        if (!reset_active) reset_epoch++;
        reset_active=1;
        accepted_beats=0;
        accepted_last_count=0;
        accepted_packet_id=0;
        vif.accepted_beats=0;
        stalled=0;
        valid_gap_cycles=0;
        valid_gap_tracking=0;
      end else begin
        reset_active=0;
        if (!vif.src_valid && valid_gap_tracking)
          valid_gap_cycles++;
        if (stalled && (vif.src_valid !== 1'b1 || vif.src_i !== held_i ||
                        vif.src_q !== held_q || vif.frame_start !== held_start ||
                        vif.frame_gain !== held_gain || vif.src_last !== held_last))
          `uvm_error("AXIS_STABLE","Source changed a backpressured beat")
        stalled=(vif.src_valid && !vif.src_ready);
        if (stalled) begin
          stall_cycles++;
          held_i=vif.src_i; held_q=vif.src_q;
          held_start=vif.frame_start; held_last=vif.src_last;
          held_gain=vif.frame_gain;
        end
        if (vif.src_valid && vif.src_ready) begin
          tr=thermo5_source_item::type_id::create("observed_beat");
          tr.i_vec=vif.src_i; tr.q_vec=vif.src_q;
          tr.frame_start=vif.frame_start; tr.frame_gain=vif.frame_gain;
          tr.tlast=vif.src_last;
          tr.epoch=reset_epoch;
          tr.packet_id=accepted_packet_id;
          tr.beat_index=accepted_beats;
          tr.valid_gap_cycles=valid_gap_cycles;
          if (trace_fd!=0)
            $fdisplay(trace_fd,"%0d,%0d,%0d,%0d,%0d,%0d",
              longint'($realtime*1000.0),reset_epoch,accepted_beats,
              vif.frame_start,$signed(vif.frame_gain),vif.src_last);
          accepted_beats++;
          if (vif.src_last) accepted_last_count++;
          vif.accepted_beats=accepted_beats;
          ap.write(tr);
          if (vif.src_last) accepted_packet_id++;
          valid_gap_cycles=0;
          valid_gap_tracking=1;
        end
      end
    end
  endtask
  function void final_phase(uvm_phase phase);
    super.final_phase(phase);
    if (trace_fd!=0) $fclose(trace_fd);
  endfunction
endclass
