class thermo5_stimulus_fault_catcher extends uvm_report_catcher;
  int expected[string];
  function new(); super.new("stimulus_fault_catcher"); endfunction
  function action_e catch();
    string id=get_id();
    if (get_severity()==UVM_ERROR && expected.exists(id) && expected[id]>0) begin
      expected[id]--;
      `uvm_info("STIM_QUAL_CAUGHT",id,UVM_NONE)
      return CAUGHT;
    end
    return THROW;
  endfunction
endclass

class thermo5_stimulus_source_seq extends uvm_sequence#(thermo5_source_item);
  `uvm_object_utils(thermo5_stimulus_source_seq)
  function new(string name="stimulus_source_seq"); super.new(name); endfunction
  task body();
    thermo5_source_item item=new("planned_beat");
    string mode;
    start_item(item);
    item.i_vec=224'h1234;
    item.q_vec=224'h5678;
    item.frame_start=1;
    item.tlast=1;
    item.frame_gain=16'sd14336;
    void'($value$plusargs("STIM_QUAL=%s",mode));
    item.valid_gap_cycles=(mode=="source_early" || mode=="clean") ? 3 : 0;
    finish_item(item);
  endtask
endclass

// Mutate downstream of the intent tap and let the normal monitor see pins.
class thermo5_stimulus_source_mutant extends thermo5_source_driver;
  `uvm_component_utils(thermo5_stimulus_source_mutant)
  string mode;
  function new(string name,uvm_component parent); super.new(name,parent); endfunction
  virtual task drive_beat(thermo5_source_item tr);
    void'($value$plusargs("STIM_QUAL=%s",mode));
    case (mode)
      "source_payload": begin
        tr.i_vec[0]=~tr.i_vec[0];
        super.drive_beat(tr);
      end
      "source_sideband": begin
        tr.tlast=~tr.tlast;
        super.drive_beat(tr);
      end
      "source_drop": return;
      "source_early": begin
        tr.valid_gap_cycles=0;
        super.drive_beat(tr);
      end
      "source_never_launch": repeat(1030) @(posedge vif.src_clk);
      "source_duplicate": begin
        super.drive_beat(tr);
        @(negedge vif.src_clk);
        super.drive_beat(tr);
      end
      "source_withdraw": begin
        vif.src_valid=1;
        vif.src_i=tr.i_vec;
        vif.src_q=tr.q_vec;
        vif.frame_start=tr.frame_start;
        vif.src_last=tr.tlast;
        vif.frame_gain=tr.frame_gain;
        @(negedge vif.src_clk);
        vif.src_valid=0;
        @(negedge vif.src_clk);
        super.drive_beat(tr);
      end
      default: super.drive_beat(tr);
    endcase
  endtask
endclass

class thermo5_stimulus_axil_mutant extends thermo5_axil_driver;
  `uvm_component_utils(thermo5_stimulus_axil_mutant)
  string mode;
  function new(string name,uvm_component parent); super.new(name,parent); endfunction
  virtual task automatic drive_write(input thermo5_axil_item req, ref bit response_seen);
    void'($value$plusargs("STIM_QUAL=%s",mode));
    case (mode)
      "axil_payload": begin
        req.addr[2]=~req.addr[2];
        req.strb[0]=~req.strb[0];
        super.drive_write(req,response_seen);
      end
      "axil_wdata": begin
        req.data[21]=~req.data[21];
        super.drive_write(req,response_seen);
      end
      "axil_drop_w": begin
        @(negedge vif.aclk);
        vif.awaddr<=req.addr;
        vif.awvalid<=1'b1;
        do @(posedge vif.aclk); while (vif.awready!==1'b1);
        @(negedge vif.aclk);
        vif.awvalid<=1'b0;
      end
      "axil_duplicate": begin
        super.drive_write(req,response_seen);
        super.drive_write(req,response_seen);
      end
      default: super.drive_write(req,response_seen);
    endcase
  endtask
endclass

class thermo5_stimulus_pa_sink_mutant extends thermo5_pa_sink_driver;
  `uvm_component_utils(thermo5_stimulus_pa_sink_mutant)
  string mode;
  bit fault_injected;
  function new(string name, uvm_component parent); super.new(name,parent); endfunction
  virtual task drive_ready(input logic [3:0] ready);
    void'($value$plusargs("STIM_QUAL=%s",mode));
    if (!fault_injected && ready === 4'b0101) begin
      case (mode)
        "pa_ready_mask": begin
          fault_injected=1'b1;
          super.drive_ready(4'b0100);
          return;
        end
        "pa_ready_unknown": begin
          fault_injected=1'b1;
          super.drive_ready(4'b10x1);
          return;
        end
        "pa_ready_stale": begin
          fault_injected=1'b1;
          return;
        end
        default: ;
      endcase
    end
    super.drive_ready(ready);
  endtask
endclass

class thermo5_stimulus_integrity_test extends uvm_test;
  `uvm_component_utils(thermo5_stimulus_integrity_test)
  virtual thermo5_sku_if bus;
  virtual thermo5_axil_if axil_vif;
  thermo5_source_agent source;
  thermo5_axil_agent axil;
  thermo5_pa_sink_agent pa_sink;
  thermo5_sku_config pa_cfg;
  thermo5_stimulus_fault_catcher catcher;
  string mode;

  function new(string name,uvm_component parent); super.new(name,parent); endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual thermo5_sku_if)::get(this,"","vif",bus) ||
        !uvm_config_db#(virtual thermo5_axil_if)::get(this,"","axil_vif",axil_vif) ||
        !$value$plusargs("STIM_QUAL=%s",mode))
      `uvm_fatal("STIM_QUAL_CONFIG","Qualification requires both pin interfaces and a case name")
    pa_cfg=thermo5_sku_config::type_id::create("pa_cfg");
    pa_cfg.pa_sink_active=1'b1;
    pa_cfg.manual_pa_ready=1'b1;
    pa_cfg.random_pa_ready=1'b0;
    pa_cfg.core_words=0;
    uvm_config_db#(thermo5_sku_config)::set(this,"pa_sink*","cfg",pa_cfg);
    uvm_config_db#(virtual thermo5_axil_if)::set(this,"axil.*","vif",axil_vif);
    thermo5_source_driver::type_id::set_type_override(thermo5_stimulus_source_mutant::get_type());
    thermo5_axil_driver::type_id::set_type_override(thermo5_stimulus_axil_mutant::get_type());
    thermo5_pa_sink_driver::type_id::set_type_override(thermo5_stimulus_pa_sink_mutant::get_type());
    source=thermo5_source_agent::type_id::create("source",this);
    axil=thermo5_axil_agent::type_id::create("axil",this);
    pa_sink=thermo5_pa_sink_agent::type_id::create("pa_sink",this);
  endfunction

  task send_axis();
    thermo5_stimulus_source_seq seq=new();
    seq.start(source.sequencer);
  endtask

  function thermo5_axil_access_sequence make_write(int aw_gap=0,int w_gap=0);
    thermo5_axil_access_sequence seq=new();
    seq.is_write=1;
    seq.addr=8'h10;
    seq.data=32'h7654_3210;
    seq.strb=4'h5;
    seq.aw_delay=aw_gap;
    seq.w_delay=w_gap;
    seq.response_delay=3;
    return seq;
  endfunction

  task run_phase(uvm_phase phase);
    thermo5_axil_access_sequence seq;
    phase.raise_objection(this);
    catcher=new();
    case (mode)
      "source_payload", "source_sideband", "axil_wdata": catcher.expected["STIM_PAYLOAD"]=1;
      "source_drop", "axil_drop_w": catcher.expected["STIM_MISSING"]=1;
      "source_never_launch": begin
        catcher.expected["STIM_TIMEOUT"]=1;
        catcher.expected["STIM_MISSING"]=1;
      end
      "source_duplicate": catcher.expected["STIM_EXTRA"]=1;
      "source_withdraw": begin
        catcher.expected["STIM_STABILITY"]=1;
        catcher.expected["AXIS_STABLE"]=1;
      end
      "source_pending": catcher.expected["STIM_PENDING"]=1;
      "source_early": catcher.expected["STIM_TIMING"]=1;
      "axil_payload": catcher.expected["STIM_PAYLOAD"]=2;
      "axil_duplicate": catcher.expected["STIM_EXTRA"]=3;
      "pa_ready_mask", "pa_ready_stale": catcher.expected["PA_STIM_MASK"]=1;
      "pa_ready_unknown": catcher.expected["PA_STIM_UNKNOWN"]=1;
      "clean", "axis_reset", "axil_reset", "axil_reset_response", "pa_ready_random_clean": begin end
      default: `uvm_fatal("STIM_QUAL_CONFIG",{"Unknown case ",mode})
    endcase
    uvm_report_cb::add(source.stimulus_checker,catcher);
    uvm_report_cb::add(source.monitor,catcher);
    uvm_report_cb::add(axil.stimulus_checker,catcher);
    uvm_report_cb::add(pa_sink.ready_stimulus_checker,catcher);
    repeat(4) @(negedge bus.src_clk);
    bus.src_rst_n=1;
    bus.core_rst_n=1;
    bus.core_enable=1;
    case (mode)
      "clean": fork
        begin send_axis(); send_axis(); end
        begin
          seq=make_write(3,0); seq.start(axil.sequencer);
          seq=make_write(0,3); seq.start(axil.sequencer);
          seq=new();
          seq.addr=8'h10;
          seq.response_delay=4;
          seq.start(axil.sequencer);
          if (seq.rdata!==32'h7654_3210 || seq.resp!=0)
            `uvm_fatal("STIM_QUAL_READ","Readback failed in the pin fixture")
        end
      join
      "axis_reset", "source_withdraw": begin
        bus.core_enable=0;
        fork
          send_axis();
          begin
            wait(bus.src_valid);
            repeat(2) @(negedge bus.src_clk);
            if (mode=="axis_reset") bus.src_rst_n=0;
            repeat(3) @(negedge bus.src_clk);
            bus.src_rst_n=1;
            bus.core_enable=1;
          end
        join
      end
      "axil_reset", "axil_reset_response": begin
        seq=make_write(0,mode=="axil_reset" ? 8 : 0);
        seq.response_delay=8;
        fork
          seq.start(axil.sequencer);
          begin
            if (mode=="axil_reset")
              do @(posedge axil_vif.aclk); while (!(axil_vif.awvalid && axil_vif.awready));
            else
              do @(posedge axil_vif.aclk); while (!(axil_vif.bvalid && !axil_vif.bready));
            @(negedge axil_vif.aclk);
            bus.core_rst_n=0;
            repeat(4) @(negedge axil_vif.aclk);
            bus.core_rst_n=1;
          end
        join
        if (!seq.reset_aborted || seq.resp!==2'b10)
          `uvm_fatal("STIM_QUAL_RESET","Reset did not cancel the partially accepted AXI-Lite write")
        seq=make_write();
        seq.start(axil.sequencer);
      end
      "source_pending": begin
        bus.core_enable=0;
        fork send_axis(); join_none
        wait(bus.src_valid);
      end
      "axil_payload", "axil_wdata", "axil_drop_w", "axil_duplicate": begin
        seq=make_write();
        seq.start(axil.sequencer);
      end
      "pa_ready_random_clean": begin
        pa_sink.set_ready(4'b1010);
        pa_sink.set_ready(4'b0000);
        pa_sink.set_ready(4'b1111);
        pa_cfg.manual_pa_ready=1'b0;
        pa_cfg.random_pa_ready=1'b1;
        pa_cfg.random_partial_pa_ready=1'b1;
        pa_cfg.pa_stall_percent=50;
        repeat(20) @(posedge bus.core_clk);
        pa_sink.set_ready(4'hf);
      end
      "pa_ready_mask", "pa_ready_unknown", "pa_ready_stale": begin
        pa_sink.set_ready(4'b0101);
        pa_sink.set_ready(4'hf);
      end
      default: send_axis();
    endcase
    repeat(3) @(negedge axil_vif.aclk);
    if (mode=="clean" && (source.stimulus_checker.matched!=2 || axil.stimulus_checker.matched!=3 ||
                          pa_sink.ready_stimulus_checker.matched==0))
      `uvm_fatal("STIM_QUAL_CLEAN","All independent agents must account for every clean request")
    if (mode=="pa_ready_random_clean" &&
        (pa_sink.ready_stimulus_checker.manual_matched==0 ||
         pa_sink.ready_stimulus_checker.random_matched==0))
      `uvm_fatal("STIM_QUAL_CLEAN","PA ready checker must match both manual and random masks")
    if (mode=="axis_reset" &&
        (source.stimulus_checker.carried!=1 || source.stimulus_checker.matched!=1))
      `uvm_fatal("STIM_QUAL_RESET","AXIS reset must preserve exactly one held beat")
    if ((mode=="axil_reset" || mode=="axil_reset_response") &&
        (axil.stimulus_checker.aborted!=1 || axil.stimulus_checker.matched!=1))
      `uvm_fatal("STIM_QUAL_RESET","AXI-Lite reset and replay did not reconcile")
    phase.drop_objection(this);
  endtask

  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    foreach (catcher.expected[id])
      if (catcher.expected[id]!=0)
        `uvm_fatal("STIM_QUAL_UNDETECTED",$sformatf("%s missed %0d reports of %s",
                                                  mode,catcher.expected[id],id))
    `uvm_info("STIM_QUAL_PASS",$sformatf("mode=%s",mode),UVM_NONE)
  endfunction
endclass
