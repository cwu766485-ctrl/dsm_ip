// Full-chain oracle test for a non-identity polynomial DPD image. Run with
// centered-cubic RTL and Python vectors generated using --dpd-profile
// nonlinear_test. CORE_WORDS=56 covers one short packet; 112 covers two
// consecutive one-quantum packets with independent centered-FIR frame tails.
class thermo5_sku_axil_nonlinear_bittrue_test extends thermo5_sku_axil_nonlinear_dpd_test;
  `uvm_component_utils(thermo5_sku_axil_nonlinear_bittrue_test)

  int expected_tlast_count;

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  virtual function void configure_case();
    int packet_beats;
    int max_complex_words;
    super.configure_case();
    cfg.expect_pa=1;
    cfg.frame_starts=cfg.core_words/56;
    if ($test$plusargs("THERMO5_COMPLEX_DPD_COVERAGE")) begin
      max_complex_words=$test$plusargs("THERMO5_COUNTER_PILOT") ? 8960 : 2240;
      if (cfg.core_words<56 || cfg.core_words>max_complex_words || (cfg.core_words%56)!=0)
        `uvm_fatal("NONLINEAR_WORDS",
          $sformatf("Complex coverage needs 1 to %0d complete packets",max_complex_words/56))
    end else if ((cfg.core_words!=56) && (cfg.core_words!=112))
      `uvm_fatal("NONLINEAR_WORDS","Use CORE_WORDS=56 or CORE_WORDS=112")
    packet_beats=0;
    void'($value$plusargs("PACKET_BEATS=%d",packet_beats));
    if (packet_beats==0) packet_beats=cfg.source_beats;
    if (packet_beats<1 || (cfg.source_beats%packet_beats)!=0)
      `uvm_fatal("NONLINEAR_PACKET","PACKET_BEATS must divide the source beat count")
    expected_tlast_count=cfg.source_beats/packet_beats;
  endfunction

  virtual function int unsigned configured_active_taps();
    return 2;
  endfunction

  virtual function bit [386:0] configured_payload();
    return {3'd2,64'h0000_0000_0400_4000,64'd0,
            64'h0000_0000_0200_0800,64'd0,64'd0,64'd0};
  endfunction

  virtual function string scenario_pass_message();
    return $sformatf("THERMO5_AXIL_NONLINEAR_BITTRUE_UVM_PASS: polynomial DPD image matched all four planes across %0d packet(s), %0d frame(s)",
                     expected_tlast_count,cfg.frame_starts);
  endfunction

  virtual task program_dpd_image(output bit [1:0] resp);
    bit [386:0] image;
    image=configured_payload();
    axil_write(8'h08,32'(configured_active_taps()),0,0,resp);
    if (resp!=2'b00)
      `uvm_fatal("AXIL_TAPS","Could not program the scenario's active tap count")
    // The mailbox packs C1 real first, followed by C1 imaginary, C3
    // and C5. Each CSR bank stores its low word before its high word.
    for (int word=0; word<12; word++) begin
      bit [7:0] addr;
      int image_offset;
      addr=8'h10+8'(4*word);
      image_offset=64*(5-word/2)+32*(word%2);
      axil_write(addr,image[image_offset+:32],0,0,resp);
      if (resp!=2'b00)
        `uvm_fatal("AXIL_DPD_COEFF_WRITE",
          $sformatf("Coefficient write failed at %02x",addr))
    end
  endtask

  virtual task check_scenario_stream();
    int expected_dpd_words;
    expected_dpd_words=cfg.core_words+cfg.frame_starts;
    if (env.source.monitor.accepted_beats!=cfg.source_beats ||
        env.source.monitor.accepted_last_count!=expected_tlast_count ||
        env.scoreboard.source_checked!=cfg.source_beats ||
        env.scoreboard.checked!=cfg.core_words ||
        env.coverage.pa_words!=cfg.core_words ||
        env.coverage.frame_starts!=cfg.frame_starts ||
        vif.protocol_error || env.coverage.underflow_before_last_source!=0)
      `uvm_fatal("AXIL_NONLINEAR_BITTRUE_STREAM",
        $sformatf("source=%0d/%0d TLAST=%0d/%0d starts=%0d/%0d output=%0d/%0d protocol=%b",
          env.source.monitor.accepted_beats,cfg.source_beats,
          env.source.monitor.accepted_last_count,expected_tlast_count,
          env.coverage.frame_starts,cfg.frame_starts,
          env.scoreboard.checked,cfg.core_words,vif.protocol_error))
    for (int lane=0;lane<16;lane++)
      if (vif.dpd_sample_count[lane]!==expected_dpd_words)
        `uvm_fatal("AXIL_NONLINEAR_DPD_COUNT",
          $sformatf("lane=%0d samples=%0d expected=%0d",lane,
            vif.dpd_sample_count[lane],expected_dpd_words))
  endtask

  task run_phase(uvm_phase phase);
    bit [1:0] resp;
    bit [31:0] rdata;
    bit [386:0] expected_cfg_payload;
    bit drain_complete;
    expected_cfg_payload=configured_payload();
    phase.raise_objection(this);
    fork
      begin
        fork
          send_source(cfg.source_beats);
          begin
            wait(vif.src_rst_n && vif.core_rst_n);
            wait_axil_reset_release();
            program_dpd_image(resp);
            if (resp!=2'b00) `uvm_fatal("AXIL_NONLINEAR_PROGRAM","DPD image programming failed")
            axil_write(8'h00,32'h2,0,0,resp);
            if (resp!=2'b00) `uvm_fatal("AXIL_NONLINEAR_COMMIT","DPD image commit failed")
            for (int cycles=0; cycles<100 &&
                 vif.cfg_pending_payload!==expected_cfg_payload; cycles++)
              @(posedge vif.core_clk);
            if (vif.cfg_pending_payload!==expected_cfg_payload)
              `uvm_fatal("AXIL_NONLINEAR_PENDING_IMAGE",
                $sformatf("pending=%097x expected=%097x mailbox=%097x",
                  vif.cfg_pending_payload,expected_cfg_payload,vif.cfg_mailbox_payload))
            `uvm_info("AXIL_NONLINEAR_PROGRESS","coefficient image is pending",UVM_LOW)

            // Let the source fill the ingress FIFO before RUN. The pending
            // coefficient image is therefore guaranteed to precede the first
            // centered-frame DPD boundary.
            wait(env.source.monitor.accepted_beats>=16);
            `uvm_info("AXIL_NONLINEAR_PROGRESS","ingress prefill reached 16 accepted beats",UVM_LOW)
            axil_write(8'h00,32'h1,0,0,resp);
            if (resp!=2'b00) `uvm_fatal("AXIL_RUN","RUN request failed")
            `uvm_info("AXIL_NONLINEAR_PROGRESS","RUN asserted",UVM_LOW)
            for (int cycles=0; cycles<12000 && !scenario_stream_complete(); cycles++)
              @(posedge vif.core_clk);
            if (!scenario_stream_complete())
              `uvm_fatal("AXIL_NONLINEAR_TIMEOUT","Nonlinear bit-true stream did not complete")
            `uvm_info("AXIL_NONLINEAR_PROGRESS","all expected PA words were checked",UVM_LOW)
            check_scenario_stream();
            wait(vif.cfg_done);
            `uvm_info("AXIL_NONLINEAR_PROGRESS","DPD configuration acknowledgement completed",UVM_LOW)
            if (vif.cfg_active_payload!==expected_cfg_payload)
              `uvm_fatal("AXIL_NONLINEAR_ACTIVE","Active nonlinear DPD image did not match the programmed image")

            axil_write(8'h00,32'd0,0,0,resp);
            if (resp!=2'b00) `uvm_fatal("AXIL_STOP","RUN clear failed after packet completion")
            drain_complete=0;
            for (int polls=0; polls<1000 && !drain_complete; polls++) begin
              axil_read(8'h04,rdata,resp);
              if (resp!=2'b00) `uvm_fatal("AXIL_STATUS","Could not read drain status")
              drain_complete=(rdata[4:3]==2'b00);
            end
            if (!drain_complete)
              `uvm_fatal("AXIL_DRAIN_TIMEOUT","Frontend did not finish nonlinear packet drain")
            if (!env.unified_scoreboard.check_expected_queues_drained("nonlinear-bittrue"))
              `uvm_fatal("AXIL_NONLINEAR_EXPECTED_QUEUE",
                "Independent expectations remained after nonlinear STOP/drain")
            `uvm_info("SKU_PASS",scenario_pass_message(),UVM_NONE)
          end
        join
      end
      begin
        repeat(20000) @(posedge vif.core_clk);
        `uvm_fatal("TIMEOUT","Thermo5 nonlinear bit-true test timeout")
      end
    join_any
    disable fork;
    phase.drop_objection(this);
  endtask
endclass

// Legal one-tap AXI-Lite coefficient stress for both DPD saturation rails.
// The Python oracle uses the same signed Q2.14 coefficient image and checks
// all four downstream output planes bit-for-bit.
class thermo5_sku_axil_dpd_saturation_bittrue_test extends thermo5_sku_axil_nonlinear_bittrue_test;
  `uvm_component_utils(thermo5_sku_axil_dpd_saturation_bittrue_test)

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  virtual function int unsigned configured_active_taps();
    return 1;
  endfunction

  virtual function bit [386:0] configured_payload();
    return {3'd1,64'h0000_0000_0000_7fff,64'd0,
            64'd0,64'd0,64'd0,64'd0};
  endfunction

  virtual function string scenario_pass_message();
    return $sformatf("THERMO5_AXIL_DPD_SATURATION_BITTRUE_UVM_PASS: one-tap Q2.14 stress image matched all four planes; %0d output words; every DPD lane saturated",cfg.core_words);
  endfunction

  virtual task check_scenario_stream();
    super.check_scenario_stream();
    if (env.scoreboard.checked!=cfg.core_words ||
        env.coverage.frame_starts!=cfg.frame_starts ||
        env.source.monitor.accepted_last_count!=expected_tlast_count)
      `uvm_fatal("AXIL_DPD_SATURATION_COUNTS",
        $sformatf("checked=%0d/%0d frame_starts=%0d/%0d TLAST=%0d/%0d",
          env.scoreboard.checked,cfg.core_words,env.coverage.frame_starts,
          cfg.frame_starts,env.source.monitor.accepted_last_count,
          expected_tlast_count))
    for (int lane=0; lane<16; lane++) begin
      if (vif.dpd_sample_count[lane]!==cfg.core_words+cfg.frame_starts)
        `uvm_fatal("AXIL_DPD_SATURATION_SAMPLE_COUNT",
          $sformatf("lane=%0d samples=%0d expected=%0d",lane,
            vif.dpd_sample_count[lane],cfg.core_words+cfg.frame_starts))
      if (vif.dpd_saturation_count[lane]===0)
        `uvm_fatal("AXIL_DPD_SATURATION_NOT_REACHED",
          $sformatf("lane=%0d had no DPD saturation events",lane))
    end
  endtask
endclass

// Full-chain oracle test for a four-tap non-identity polynomial DPD image.
// Run with centered-cubic RTL and vectors generated using
// --dpd-profile nonlinear_test_4tap. CORE_WORDS=56 covers one short packet;
// 112 covers two consecutive one-quantum packets and their frame tails.
class thermo5_sku_axil_nonlinear_tap4_bittrue_test extends thermo5_sku_axil_nonlinear_bittrue_test;
  `uvm_component_utils(thermo5_sku_axil_nonlinear_tap4_bittrue_test)

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  virtual function int unsigned configured_active_taps();
    return 4;
  endfunction

  virtual function bit [386:0] configured_payload();
    return {3'd4,64'h0100_0200_0400_4000,64'd0,
            64'h0080_ff00_0200_0800,64'd0,64'd0,64'd0};
  endfunction

  virtual function string scenario_pass_message();
    return $sformatf("THERMO5_AXIL_NONLINEAR_TAP4_BITTRUE_UVM_PASS: four-tap polynomial DPD image matched all four planes across %0d packet(s), %0d frame(s)",
                     expected_tlast_count,cfg.frame_starts);
  endfunction

endclass
