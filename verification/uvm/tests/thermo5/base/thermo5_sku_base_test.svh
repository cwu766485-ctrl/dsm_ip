// Shared setup, vector configuration, source sequencing, and pass checks for
// the full-IP thermo5 test classes. Instantiate a concrete scenario instead.
class thermo5_sku_base_test extends uvm_test;
  `uvm_component_utils(thermo5_sku_base_test)
  virtual thermo5_sku_if vif;
  thermo5_sku_env env;
  thermo5_sku_config cfg;
  bit require_signed_extremes;

  function new(string name, uvm_component parent); super.new(name,parent); endfunction

  virtual function void configure_case();
    cfg.dsm_arch = vif.dsm_arch;
    void'($value$plusargs("CORE_WORDS=%d",cfg.core_words));
    if (cfg.core_words<56 || cfg.core_words%7!=0)
      `uvm_fatal("WORDS","CORE_WORDS must be >=56 and a multiple of seven")
    cfg.source_beats=cfg.core_words*4/7;
`ifdef THERMO5_AXIL_CONTROL
    if (cfg.source_beats%32!=0)
      `uvm_fatal("AXIS_PACKET_LENGTH",
        "AXI-Lite wrapper packet length must be a positive multiple of 32 beats (56 output words per quantum)")
`endif
    cfg.random_pa_ready=$test$plusargs("STRESS_PA_READY");
    require_signed_extremes=$test$plusargs("EXPECT_SIGNED_EXTREMES");
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual thermo5_sku_if)::get(this,"","vif",vif))
      `uvm_fatal("NOVIF","thermo5 test interface is missing")
    cfg=thermo5_sku_config::type_id::create("cfg");
    if (!$value$plusargs("VEC_DIR=%s",cfg.vector_dir)) begin
`ifdef THERMO5_AXIL_CONTROL
      cfg.vector_dir="../uvm_thermo5_i2_d1/vectors";
`else
      `uvm_fatal("NOVEC","Pass +VEC_DIR=<MATLAB vector directory>")
`endif
    end
    configure_case();
    uvm_config_db#(thermo5_sku_config)::set(this,"env","cfg",cfg);
    env=thermo5_sku_env::type_id::create("env",this);
  endfunction

  virtual task send_source(int beats, bit illegal=0, int gap_before_beat=-1,
                           int unsigned gap_cycles=0, int force_early_tlast_beat=-1,
                           bit force_frame_end=0);
    thermo5_source_sequence seq;
    int packet_beats;
    int selected_gap_beat;
    int unsigned selected_gap_cycles;
    seq=thermo5_source_sequence::type_id::create("source_sequence");
    seq.cfg=cfg;
    seq.beat_count=beats;
    seq.illegal_frame=illegal;
    // Only complete configured source frames terminate with TLAST. Partial
    // reset/starvation prefixes remain open so they do not create a second,
    // unintended framing fault in AXI-Lite wrapper tests.
`ifdef THERMO5_CENTERED_CUBIC
    seq.mark_last=(beats==cfg.source_beats) || force_frame_end;
`else
    seq.mark_last=(cfg.axil_control && beats==cfg.source_beats);
`endif
    seq.force_early_tlast_beat=force_early_tlast_beat;
    packet_beats=0;
    void'($value$plusargs("PACKET_BEATS=%d",packet_beats));
    seq.packet_beats=packet_beats;
    selected_gap_beat=gap_before_beat;
    selected_gap_cycles=gap_cycles;
    if (selected_gap_beat<0) begin
      void'($value$plusargs("THERMO5_SOURCE_GAP_BEAT=%d",selected_gap_beat));
      void'($value$plusargs("THERMO5_SOURCE_GAP_CYCLES=%d",selected_gap_cycles));
    end
    seq.gap_before_beat=selected_gap_beat;
    seq.gap_cycles=selected_gap_cycles;
    seq.start(env.source.sequencer);
  endtask

  task reset_mash11_output_fifo_single();
    bit observed;
    for (int cycles=0; cycles<2000 && !observed; cycles++) begin
      @(negedge vif.core_clk);
      observed = vif.mash11_output_fifo_count === 2'd1;
    end
    if (!observed)
      `uvm_fatal("MASH11_FIFO_RESET_SETUP", "Did not observe MASH11 output FIFO occupancy one")
    env.control.reset_both();
    if (vif.mash11_output_fifo_count !== 2'd0)
      `uvm_fatal("MASH11_FIFO_RESET_CLEAR", "Common reset did not clear the MASH11 output FIFO")
    `uvm_info("MASH11_FIFO_RESET", "Observed real MASH11 output FIFO transition 1 to 0 on common reset", UVM_NONE)
  endtask

  task check_full(bit check_event_totals=1);
    int expected_dpd_words;
`ifdef THERMO5_CENTERED_CUBIC
    expected_dpd_words=cfg.core_words+cfg.frame_starts;
`else
    expected_dpd_words=cfg.core_words;
`endif
    if (env.source.monitor.accepted_beats!=cfg.source_beats ||
        env.scoreboard.source_checked!=cfg.source_beats ||
        env.scoreboard.checked!=cfg.core_words)
      `uvm_fatal("COUNT",$sformatf("source=%0d checked_source=%0d PA=%0d",
        env.source.monitor.accepted_beats,env.scoreboard.source_checked,
        env.scoreboard.checked))
    if (vif.protocol_error || env.coverage.underflow_before_last_source!=0)
      `uvm_fatal("CDC","Protocol error or early FIFO starvation")
    if (check_event_totals &&
        (env.coverage.frame_starts!=cfg.frame_starts ||
         env.coverage.pa_words!=cfg.core_words))
      `uvm_fatal("COVERAGE","Frame/PA event counts did not reach the SKU contract")
`ifdef THERMO5_CENTERED_CUBIC
    if (env.source.monitor.accepted_last_count!=1)
`else
    if (cfg.axil_control && env.source.monitor.accepted_last_count!=1)
`endif
      `uvm_fatal("AXIS_TLAST",
        $sformatf("Expected exactly one accepted AXIS TLAST, observed %0d",
                  env.source.monitor.accepted_last_count))
    for(int lane=0;lane<16;lane++)
      if(vif.dpd_sample_count[lane] !== expected_dpd_words ||
         vif.dpd_saturation_count[lane] !== 0)
        `uvm_fatal("DPD_COUNT",$sformatf("lane=%0d samples=%0d expected=%0d saturation=%0d",
          lane,vif.dpd_sample_count[lane],expected_dpd_words,vif.dpd_saturation_count[lane]))
    if (!env.unified_scoreboard.check_expected_queues_drained("full-stream"))
      `uvm_fatal("UNIFIED_EXPECTED_QUEUE",
        "A normally completed stream left independent source or configuration expectations pending")
    if (cfg.dsm_arch==3 && check_event_totals) begin
      if (env.coverage.mash_pa_words!=cfg.core_words ||
          env.coverage.mash_pa_symbols!=(64*cfg.core_words) ||
          env.coverage.mash_invalid_code_symbols!=0)
        `uvm_fatal("MASH_PRODUCT_COVERAGE",
          $sformatf("PA words=%0d/%0d symbols=%0d/%0d invalid=%0d",
            env.coverage.mash_pa_words,cfg.core_words,
            env.coverage.mash_pa_symbols,64*cfg.core_words,
            env.coverage.mash_invalid_code_symbols))
      if (cfg.core_words > 66 &&
          (env.coverage.mash_code_hits[1]==0 ||
           env.coverage.mash_code_hits[2]==0 ||
           env.coverage.mash_code_hits[4]==0 ||
           env.coverage.mash_code_hits[8]==0))
        `uvm_fatal("MASH_PRODUCT_CODEBOOK",
          "Directed MASH Product stream missed one or more documented weighted PA codes")
    end
    if (require_signed_extremes &&
        (env.coverage.signed_min_beats==0 || env.coverage.signed_max_beats==0))
      `uvm_fatal("SIGNED_EXTREMES",
        $sformatf("Signed input corners missing: min=%0d max=%0d",
          env.coverage.signed_min_beats,env.coverage.signed_max_beats))
  endtask

  // Fill through the source driver and qualify the observed hardware state
  // before selecting the common-reset phase.
  task reset_full_ingress(bit core_edge, string check_id);
    send_source(16);
    wait(env.source.monitor.accepted_beats==16);
    for (int cycles=0; cycles<16 && !vif.fifo_full; cycles++) begin
      @(posedge vif.src_clk);
      #1ps;
    end
    if (!vif.fifo_full || vif.src_ready || vif.tidsm_state_zero!==4'hf)
      `uvm_fatal(check_id,
        $sformatf("Expected full FIFO and zero DSM: full=%b ready=%b tidsm_zero=%h accepted=%0d",
          vif.fifo_full,vif.src_ready,vif.tidsm_state_zero,env.source.monitor.accepted_beats))

    if (core_edge) @(posedge vif.core_clk);
    else @(posedge vif.src_clk);
    #1ps;
    env.control.reset_both();
    if (!vif.fifo_empty || vif.tidsm_state_zero!==4'hf)
      `uvm_fatal(check_id,
        $sformatf("Reset did not flush FIFO/DSM: empty=%b tidsm_zero=%h",
          vif.fifo_empty,vif.tidsm_state_zero))
  endtask
endclass
