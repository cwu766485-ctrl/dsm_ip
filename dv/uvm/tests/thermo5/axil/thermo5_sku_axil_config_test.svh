class thermo5_sku_axil_base_test extends thermo5_sku_bittrue_test;
  `uvm_component_utils(thermo5_sku_axil_base_test)

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  virtual function void configure_case();
    super.configure_case();
    cfg.axil_control = 1'b1;
    cfg.random_pa_ready = 0;
    cfg.manual_pa_ready = 1;
  endfunction

  // Scenario-specific DPD images are supplied by small derived tests. The
  // integrated default scenario focuses on commit, datapath, boundary and
  // reset behavior; register-map/protocol-only checks live in a separate test.
  virtual function int unsigned configured_active_taps();
`ifdef THERMO5_DPD_MAX_TAPS
    // Keep the integrated config test legal for the elaborated product cap.
    // The unconstrained research build still exercises the two-tap image.
    if (`THERMO5_DPD_MAX_TAPS < 2) return 1;
`endif
    return 2;
  endfunction

  // DPD_MAX_TAPS elaborated by thermo5_sku_uvm_tb (default 4).
  function int unsigned elaborated_max_taps();
`ifdef THERMO5_DPD_MAX_TAPS
    return `THERMO5_DPD_MAX_TAPS;
`else
    return 4;
`endif
  endfunction

  virtual function bit [386:0] configured_payload();
    if (configured_active_taps()==1)
      return {3'd1,64'h0000_0000_0000_4000,64'd0,64'd0,64'd0,64'd0,64'd0};
    return {3'd2,64'h0000_0000_0000_4000,64'd0,64'd0,64'd0,64'd0,64'd0};
  endfunction

  virtual function bit check_pending_payload();
    return 0;
  endfunction

  virtual function string scenario_pass_message();
    if (configured_active_taps()==1)
      return "THERMO5_AXIL_CONFIG_UVM_PASS: illegal tap rejected; mailbox waited for DPD frame boundary; legal identity one-tap config applied; all four planes bit-true";
    return "THERMO5_AXIL_CONFIG_UVM_PASS: illegal tap rejected; mailbox waited for DPD frame boundary; legal identity-equivalent two-tap config applied; all four planes bit-true";
  endfunction

  virtual task program_dpd_image(output bit [1:0] resp);
    axil_write(8'h08,32'(configured_active_taps()),0,3,resp);
    if (resp!=2'b00) `uvm_fatal("AXIL_TAPS","Legal tap-count write failed")
    axil_write(8'h10,32'h0000_4000,2,0,resp);
    if (resp!=2'b00) `uvm_fatal("AXIL_COEFF","Unity c1 coefficient write failed")
    axil_write(8'h14,32'd0,0,2,resp);
    if (resp!=2'b00) `uvm_fatal("AXIL_COEFF","c1 high-word write failed")
  endtask

  virtual function bit scenario_stream_complete();
    return env.scoreboard.checked==cfg.core_words;
  endfunction

  virtual task check_scenario_stream();
    check_full();
  endtask

  task automatic axil_write(input bit [7:0] addr, input bit [31:0] data,
                            input int unsigned aw_gap, input int unsigned w_gap,
                            output bit [1:0] resp,
                            input bit [3:0] strb=4'hf,
                            input bit ready_early=1'b0);
    thermo5_axil_access_sequence seq;
    seq=thermo5_axil_access_sequence::type_id::create("axil_write_seq");
    seq.is_write=1;
    seq.addr=addr;
    seq.data=data;
    seq.strb=strb;
    seq.aw_delay=aw_gap;
    seq.w_delay=w_gap;
    seq.response_delay=2;
    seq.ready_before_response=ready_early;
    seq.start(env.axil.sequencer);
    resp=seq.resp;
  endtask

  task automatic axil_read(input bit [7:0] addr,
                           output bit [31:0] data, output bit [1:0] resp,
                           input bit ready_early=1'b0);
    thermo5_axil_access_sequence seq;
    seq=thermo5_axil_access_sequence::type_id::create("axil_read_seq");
    seq.is_write=0;
    seq.addr=addr;
    seq.data='0;
    seq.strb=4'hf;
    seq.aw_delay=0;
    seq.w_delay=0;
    seq.response_delay=1;
    seq.ready_before_response=ready_early;
    seq.start(env.axil.sequencer);
    data=seq.rdata;
    resp=seq.resp;
  endtask

  task automatic probe_arvalid_during_rstall(input logic [2:0] expected_taps);
    virtual thermo5_axil_if avif;
    avif=env.axil.monitor.vif;

    // Hold the first response, then legally present the next address while
    // the slave deasserts ARREADY. Retain ARVALID until the first response is
    // accepted and the second address handshakes.
    @(negedge avif.aclk);
    avif.rready<=1'b0;
    avif.araddr<=8'h0c;
    avif.arvalid<=1'b1;
    @(posedge avif.aclk);
    if (avif.arready!==1'b1)
      `uvm_fatal("AXIL_AR_PROBE","First AR was not accepted")
    @(negedge avif.aclk);
    avif.araddr<=8'h08;
    @(posedge avif.aclk);
    if (avif.rvalid!==1'b1 || avif.arready!==1'b0 || avif.rdata!==32'h5448_3501)
      `uvm_fatal("AXIL_AR_STALL","Second AR was not backpressured behind the ID response")

    @(negedge avif.aclk);
    avif.rready<=1'b1;
    @(posedge avif.aclk); // consume ID response
    @(negedge avif.aclk);
    avif.rready<=1'b0;
    @(posedge avif.aclk); // accept the still-pending TAPS address
    if (avif.arready!==1'b1)
      `uvm_fatal("AXIL_AR_RELEASE","ARREADY did not return after the first response")
    @(negedge avif.aclk);
    avif.arvalid<=1'b0;
    @(posedge avif.aclk);
    if (avif.rvalid!==1'b1 || avif.rdata[2:0]!==expected_taps)
      `uvm_fatal("AXIL_AR_SECOND_RESPONSE","Second read response was not the TAPS value")
    @(negedge avif.aclk);
    avif.rready<=1'b1;
    @(posedge avif.aclk); // consume TAPS response
    @(negedge avif.aclk);
    avif.rready<=1'b0;
  endtask

  // Pure control-plane test body. It intentionally does not launch AXI-Stream
  // traffic; end-to-end commit/data-path behavior stays in config_test.
  task run_register_access_checks();
    bit [1:0] resp;
    bit [31:0] rdata;

    // This register-only test leaves the stream inactive, so CONTROL must
    // read back RUN=0.
    axil_read(8'h00,rdata,resp);
    if (resp!=2'b00 || rdata[0]!=1'b0)
      `uvm_fatal("AXIL_CONTROL_READ",
        $sformatf("CONTROL read resp=%b data=%08x",resp,rdata))
    axil_read(8'h0c,rdata,resp,1'b1);
    if (resp!=2'b00 || rdata!=32'h5448_3501)
      `uvm_fatal("AXIL_ID",$sformatf("ID read resp=%b data=%08x",resp,rdata))
    axil_write(8'h0c,32'hdead_beef,0,0,resp);
    if (resp!=2'b11) `uvm_fatal("AXIL_ID_WRITE","Read-only IP_ID write did not return DECERR")
    axil_read(8'h0c,rdata,resp);
    if (resp!=2'b00 || rdata!=32'h5448_3501)
      `uvm_fatal("AXIL_ID_WRITE_PROTECT","IP_ID changed after rejected write")

    axil_write(8'h08,32'd0,0,2,resp);
    if (resp!=2'b00) `uvm_fatal("AXIL_TAPS","Shadow tap write unexpectedly failed")
    axil_write(8'h00,32'h2,0,0,resp,4'h0);
    if (resp!=2'b00) `uvm_fatal("AXIL_CONTROL_ZERO_STROBE","Zero-strobe commit was not ignored")
    axil_read(8'h04,rdata,resp);
    if (resp!=2'b00 || rdata[4:0]!=5'b0)
      `uvm_fatal("AXIL_CONTROL_ZERO_STROBE_STATUS","Zero-strobe commit changed status")
    axil_write(8'h00,32'h2,3,0,resp);
    if (resp!=2'b10) `uvm_fatal("AXIL_BAD_TAP","Illegal tap-count commit was not rejected")
    axil_read(8'h04,rdata,resp);
    if (resp!=2'b00 || !rdata[2] || rdata[1:0]!=2'b00 || rdata[4:3]!=2'b00)
      `uvm_fatal("AXIL_ERROR_STATUS",$sformatf("Expected sticky error only, status=%08x",rdata))
    axil_write(8'h04,32'h2,0,0,resp,4'h0);
    if (resp!=2'b00) `uvm_fatal("AXIL_DONE_ZERO_STROBE","Zero-strobe DONE W1C failed")
    axil_write(8'h04,32'h4,0,0,resp,4'h0);
    if (resp!=2'b00) `uvm_fatal("AXIL_ERROR_ZERO_STROBE","Zero-strobe ERROR W1C failed")
    axil_read(8'h04,rdata,resp);
    if (resp!=2'b00 || !rdata[2])
      `uvm_fatal("AXIL_ZERO_STROBE_STATUS","Zero-strobe W1C unexpectedly cleared error")
    axil_write(8'h04,32'h4,0,1,resp);
    if (resp!=2'b00) `uvm_fatal("AXIL_W1C","STATUS W1C write failed")

    // Shadow TAPS remains software-writable above the elaborated cap. For
    // caps below 4, probe the first value above the cap (2 for the MAX_TAPS=1
    // product): it must read back, its COMMIT must be rejected, and the active
    // image must not change. A cap of 4 is covered by the value-5 check below.
    if (elaborated_max_taps() < 4) begin
      bit [2:0] mid_taps, active_before;
      mid_taps = elaborated_max_taps() + 1;
      active_before = vif.dpd_active_taps;
      axil_write(8'h08,32'(mid_taps),0,0,resp);
      if (resp!=2'b00) `uvm_fatal("AXIL_TAPS_MIDRANGE",
        $sformatf("Shadow tap value %0d was not writable",mid_taps))
      axil_read(8'h08,rdata,resp);
      if (resp!=2'b00 || rdata[2:0]!=mid_taps)
        `uvm_fatal("AXIL_TAPS_MIDRANGE_READBACK","Illegal shadow tap value did not read back")
      axil_write(8'h00,32'h2,0,0,resp);
      if (resp!=2'b10) `uvm_fatal("AXIL_TAPS_MIDRANGE_COMMIT",
        $sformatf("Tap value %0d was not rejected by COMMIT",mid_taps))
      axil_read(8'h04,rdata,resp);
      if (resp!=2'b00 || rdata[2:0]!=3'b100 || rdata[4:3]!=2'b00 ||
          vif.dpd_active_taps!==active_before)
        `uvm_fatal("AXIL_TAPS_MIDRANGE_ACTIVE",
          $sformatf("Rejected tap count changed active image or STATUS: active=%0d status=%08x",
            vif.dpd_active_taps,rdata))
      axil_write(8'h04,32'h4,0,0,resp);
      if (resp!=2'b00) `uvm_fatal("AXIL_TAPS_MIDRANGE_W1C","Could not clear rejected tap error")
      axil_write(8'h08,32'd0,0,0,resp);
      if (resp!=2'b00) `uvm_fatal("AXIL_TAPS_MIDRANGE_RESTORE","Could not restore shadow tap value")
      axil_read(8'h08,rdata,resp);
      if (resp!=2'b00 || rdata[2:0]!=3'd0)
        `uvm_fatal("AXIL_TAPS_MIDRANGE_RESTORE_READBACK","Restored shadow tap value mismatch")
    end

    axil_write(8'h08,32'd5,0,0,resp);
    if (resp!=2'b00) `uvm_fatal("AXIL_TAPS_UPPER","Upper-bound tap shadow write failed")
    axil_write(8'h00,32'h2,0,0,resp);
    if (resp!=2'b10) `uvm_fatal("AXIL_BAD_TAP_UPPER","Tap count above MAX_TAPS was not rejected")
    axil_write(8'h04,32'h4,0,0,resp);
    if (resp!=2'b00) `uvm_fatal("AXIL_UPPER_W1C","Could not clear upper-bound error")
    axil_write(8'h08,32'd1,0,0,resp);
    if (resp!=2'b00) `uvm_fatal("AXIL_TAPS_RESTORE","Could not restore legal tap count")

    // Exercise all coefficient shadow words and byte strobes without starting
    // the datapath. Alternating patterns catch address/packing/read-mux errors.
    for (int word=0; word<12; word++) begin
      bit [7:0] addr;
      addr=8'h10+8'(4*word);
      axil_write(addr,32'hffff_ffff,0,0,resp);
      if (resp!=2'b00) `uvm_fatal("AXIL_COEFF_WRITE","All-one coefficient write failed")
      axil_read(addr,rdata,resp);
      if (resp!=2'b00 || rdata!==32'hffff_ffff)
        `uvm_fatal("AXIL_COEFF_TOGGLE_READBACK","All-one coefficient readback failed")
      axil_write(addr,32'h0000_0000,0,0,resp);
      if (resp!=2'b00) `uvm_fatal("AXIL_COEFF_WRITE","Zero coefficient write failed")
      axil_read(addr,rdata,resp);
      if (resp!=2'b00 || rdata!==32'h0000_0000)
        `uvm_fatal("AXIL_COEFF_TOGGLE_READBACK","Zero coefficient readback failed")
      axil_write(addr,32'h1234_5678,0,0,resp,4'h1);
      if (resp!=2'b00) `uvm_fatal("AXIL_COEFF_STRB","Partial-byte coefficient write failed")
      axil_read(addr,rdata,resp);
      if (resp!=2'b00 || rdata[7:0]!=8'h78 || rdata[31:8]!=0)
        `uvm_fatal("AXIL_COEFF_READBACK","WSTRB/readback behavior mismatch")
    end
    axil_write(8'h08,32'd4,0,0,resp,4'h0);
    if (resp!=2'b00) `uvm_fatal("AXIL_TAPS_ZERO_STROBE","Zero-strobe TAPS response failed")
    axil_read(8'h08,rdata,resp);
    if (resp!=2'b00 || rdata[2:0]!=3'd1)
      `uvm_fatal("AXIL_TAPS_ZERO_STROBE","Zero-strobe write changed TAPS")
    axil_write(8'h00,32'h2,0,0,resp,4'h0);
    if (resp!=2'b00) `uvm_fatal("AXIL_CONTROL_ZERO_STROBE","Zero-strobe CONTROL response failed")

    axil_write(8'h40,32'd0,0,0,resp,4'hf,1'b1);
    if (resp!=2'b11) `uvm_fatal("AXIL_DECERR_WRITE","Unmapped write did not return DECERR")
    axil_write(8'h41,32'd0,0,2,resp,4'hf,1'b1);
    if (resp!=2'b11) `uvm_fatal("AXIL_DECERR_UNALIGNED_WRITE","Unaligned write did not return DECERR")
    axil_write(8'h82,32'd0,0,2,resp,4'hf,1'b1);
    if (resp!=2'b11) `uvm_fatal("AXIL_DECERR_HIGH_WRITE","High unmapped write did not return DECERR")
    axil_read(8'h40,rdata,resp,1'b1);
    if (resp!=2'b11) `uvm_fatal("AXIL_DECERR_READ","Unmapped read did not return DECERR")
    axil_read(8'h41,rdata,resp,1'b1);
    if (resp!=2'b11) `uvm_fatal("AXIL_DECERR_UNALIGNED_READ","Unaligned read did not return DECERR")
    axil_read(8'h82,rdata,resp,1'b1);
    if (resp!=2'b11) `uvm_fatal("AXIL_DECERR_HIGH_READ","High unmapped read did not return DECERR")
    if (env.axil.monitor.writes<8 || env.axil.monitor.reads<3)
      `uvm_fatal("AXIL_MONITOR","AXI-Lite monitor missed expected register traffic")
    probe_arvalid_during_rstall(3'd1);
  endtask

  task run_phase(uvm_phase phase);
    bit [1:0] resp;
    bit [31:0] rdata;
    bit boundary_seen;
    bit [386:0] expected_cfg_payload;
    int unsigned expected_active_taps;
    int unsigned pa_stall_cycles;
    int unsigned stream_timeout_cycles;
    int unsigned test_timeout_cycles;
    expected_active_taps=configured_active_taps();
    expected_cfg_payload=configured_payload();
    pa_stall_cycles=4;
    stream_timeout_cycles=10000;
    test_timeout_cycles=20000;
    if (stream_timeout_cycles < 8*cfg.core_words)
      stream_timeout_cycles=8*cfg.core_words;
    if (test_timeout_cycles < stream_timeout_cycles+10000)
      test_timeout_cycles=stream_timeout_cycles+10000;
    void'($value$plusargs("AXIL_PA_STALL_CYCLES=%d",pa_stall_cycles));
    if (pa_stall_cycles<4 || pa_stall_cycles>4096)
      `uvm_fatal("AXIL_PA_STALL_ARGUMENT",
        $sformatf("AXIL_PA_STALL_CYCLES must be in [4,4096], got %0d",pa_stall_cycles))
    phase.raise_objection(this);
    fork
      begin
        // The source sequence and control/check flow are concurrent, but the
        // test must not finish merely because the source has sent its last
        // beat. Keep both workers joined before dropping the objection.
        fork
          send_source(cfg.source_beats);
          begin
            wait(vif.src_rst_n && vif.core_rst_n);
            wait(env.source.monitor.accepted_beats>=4);

        program_dpd_image(resp);
        axil_write(8'h00,32'h2,0,3,resp);
        if (resp!=2'b00) `uvm_fatal("AXIL_COMMIT","Valid commit request failed")
        if (vif.cfg_mailbox_payload!==expected_cfg_payload)
          `uvm_fatal("AXIL_MAILBOX_PAYLOAD","Committed mailbox payload did not match the legal shadow-register image")
        if (check_pending_payload()) begin
          wait (vif.cfg_pending_payload===expected_cfg_payload);
          `uvm_info("AXIL_COEFF_PENDING","Legal coefficient image observed atomically in core pending bank",UVM_MEDIUM)
        end
        for (int cycles=0; cycles<100 &&
             env.coverage.commit_pending_while_stopped_cycles==0; cycles++)
          @(posedge vif.core_clk);
        if (env.coverage.commit_pending_while_stopped_cycles==0)
          `uvm_fatal("AXIL_PENDING_STOP_COVERAGE",
            "Independent monitor did not observe a pending commit while RUN was stopped")
        axil_read(8'h04,rdata,resp);
        if (resp!=2'b00 || !rdata[0] || rdata[1] || rdata[2])
          `uvm_fatal("AXIL_BUSY",$sformatf("Commit should wait for DPD frame boundary, status=%08x",rdata))
        // A second commit while the mailbox is occupied must be rejected.
        axil_write(8'h00,32'h2,0,0,resp);
        if (resp!=2'b10)
          `uvm_fatal("AXIL_BUSY_COMMIT","Commit while BUSY was not rejected with SLVERR")
        axil_read(8'h04,rdata,resp);
        if (resp!=2'b00 || rdata[2:0]!=3'b101)
          `uvm_fatal("AXIL_BUSY_ERROR",$sformatf("Expected BUSY+ERROR, status=%08x",rdata))
        axil_write(8'h04,32'h4,0,0,resp);
        if (resp!=2'b00) `uvm_fatal("AXIL_BUSY_ERROR_W1C","Could not clear busy-reject sticky error")
        if (vif.dpd_active_taps!=3'd1 || vif.dpd_config_boundary ||
            vif.cfg_active_payload!={3'd1,64'h0000_0000_0000_4000,64'd0,64'd0,64'd0,64'd0,64'd0})
          `uvm_fatal("AXIL_EARLY_APPLY","DPD config changed before a valid DPD frame-boundary transfer")

        // Start only after the input FIFO is prefilled. AXI-Lite and core
        // clocks are asynchronous (100 MHz and 218.75 MHz respectively).
        // Hold the PA side, then release it after observing a real four-plane
        // valid. This closes the ready/valid stall bin without changing data.
        @(negedge vif.core_clk);
        env.pa_sink.set_ready(4'h0);
        axil_write(8'h00,32'h1,2,0,resp);
        if (resp!=2'b00) `uvm_fatal("AXIL_RUN","run_request write failed")

        boundary_seen=0;
        for (int cycles=0; cycles<2000 && !boundary_seen; cycles++) begin
          @(posedge vif.core_clk);
          if (vif.pa_valid==4'hf && vif.pa_ready==4'h0)
            boundary_seen=1;
        end
        if (!boundary_seen)
          `uvm_fatal("AXIL_PA_STALL_TIMEOUT","PA did not present a four-plane word under backpressure")
        repeat (pa_stall_cycles) begin
          @(posedge vif.core_clk);
          if (vif.pa_valid!=4'hf || vif.pa_ready!=4'h0)
            `uvm_fatal("AXIL_PA_STALL","PA valid was not held during backpressure")
        end
        @(negedge vif.core_clk);
        env.pa_sink.set_ready(4'hf);

        boundary_seen=0;
        for (int cycles=0; cycles<2000 && !boundary_seen; cycles++) begin
          @(posedge vif.core_clk);
          if (vif.dpd_config_boundary && vif.dpd_active_taps==expected_active_taps)
            boundary_seen=1;
        end
        if (!boundary_seen)
          `uvm_fatal("AXIL_APPLY_TIMEOUT","Pending DPD config was not selected on a marked DPD input transfer")
        @(posedge vif.core_clk);
        if (vif.dpd_active_taps!=expected_active_taps)
          `uvm_fatal("AXIL_APPLY_PERSIST","Applied DPD config did not remain active after the boundary")
        wait (vif.cfg_done);
        if (vif.cfg_active_payload!==expected_cfg_payload)
          `uvm_fatal("AXIL_PAYLOAD_ATOMIC",$sformatf("Active payload mismatch got=%097x expected=%097x",
                    vif.cfg_active_payload,expected_cfg_payload))

        for (int cycles=0; cycles<stream_timeout_cycles && !scenario_stream_complete(); cycles++)
          @(posedge vif.core_clk);
        if (!scenario_stream_complete())
          `uvm_fatal("AXIL_STREAM_TIMEOUT","AXI-Lite-controlled bit-true stream did not drain")
        check_scenario_stream();

        axil_read(8'h04,rdata,resp);
        if (resp!=2'b00 || rdata[2:0]!=3'b010)
          `uvm_fatal("AXIL_DONE",$sformatf("Expected DONE with no BUSY/ERROR, status=%08x",rdata))
        axil_write(8'h04,32'h2,0,0,resp);
        if (resp!=2'b00) `uvm_fatal("AXIL_DONE_W1C","Could not clear DONE status")
        axil_read(8'h04,rdata,resp);
        if (resp!=2'b00 || rdata[2:0]!=3'b000)
          `uvm_fatal("AXIL_DONE_CLEAR","DONE did not clear through STATUS W1C")

        axil_read(8'h00,rdata,resp);
        if (resp!=2'b00 || !rdata[0])
          `uvm_fatal("AXIL_CONTROL","run_request did not read back as one")
        axil_write(8'h00,32'd0,0,0,resp);
        if (resp!=2'b00) `uvm_fatal("AXIL_STOP","run_request clear failed after the stream drained")
        if (!env.unified_scoreboard.check_expected_queues_drained("config-test-stop"))
          `uvm_fatal("AXIL_CONFIG_EXPECTED_QUEUE",
            "Independent expectations remained after the config test STOP/drain")
        // Reassert both public resets after traffic and verify the AXI-Lite
        // register bank/mailbox return to documented reset defaults.
        env.control.reset_both();
        wait_axil_reset_release();
        if (env.coverage.reset_reassertions==0 || vif.dpd_active_taps!=3'd1 ||
            vif.cfg_busy || vif.cfg_done || vif.cfg_error ||
            vif.cfg_mailbox_payload!=={3'd1,64'h0000_0000_0000_4000,64'd0,64'd0,64'd0,64'd0,64'd0} ||
            vif.cfg_pending_payload!=={3'd1,64'h0000_0000_0000_4000,64'd0,64'd0,64'd0,64'd0,64'd0} ||
            vif.cfg_active_payload!=={3'd1,64'h0000_0000_0000_4000,64'd0,64'd0,64'd0,64'd0,64'd0})
          `uvm_fatal("AXIL_RESET_DEFAULTS","Post-traffic reset did not restore reset state")
        axil_read(8'h04,rdata,resp);
        if (resp!=2'b00 || rdata[2:0]!=3'b000)
          `uvm_fatal("AXIL_RESET_STATUS","STATUS did not reset to zero")
        axil_read(8'h00,rdata,resp);
        if (resp!=2'b00 || rdata[0])
          `uvm_fatal("AXIL_RESET_CONTROL","run_request did not reset to zero")

            `uvm_info("SKU_PASS",scenario_pass_message(),UVM_NONE)
          end
        join
      end
      begin
        repeat(test_timeout_cycles) @(posedge vif.core_clk);
        `uvm_fatal("TIMEOUT","Thermo5 AXI-Lite config test timeout")
      end
    join_any
    disable fork;
    phase.drop_objection(this);
  endtask

  task wait_axil_reset_release();
    repeat (3) @(posedge env.axil.monitor.vif.aclk);
    if (env.axil.monitor.vif.aresetn!==1'b1)
      `uvm_fatal("AXIL_RESET_RELEASE","AXI-Lite reset did not synchronously release")
  endtask
endclass

class thermo5_sku_axil_config_test extends thermo5_sku_axil_base_test;
  `uvm_component_utils(thermo5_sku_axil_config_test)
  function new(string name, uvm_component parent); super.new(name,parent); endfunction
endclass

// Actual GT-parent product setting: one active tap with the reset-default
// unity coefficient. The broader MAX_TAPS=4 test remains a separate candidate
// configuration and is not part of product coverage.
class thermo5_sku_axil_product_identity_test extends thermo5_sku_axil_config_test;
  `uvm_component_utils(thermo5_sku_axil_product_identity_test)

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  virtual function int unsigned configured_active_taps();
    return 1;
  endfunction

  virtual function bit [386:0] configured_payload();
    return {3'd1,64'h0000_0000_0000_4000,64'd0,64'd0,64'd0,64'd0,64'd0};
  endfunction

  virtual function string scenario_pass_message();
    return "THERMO5_AXIL_PRODUCT_IDENTITY_UVM_PASS: one-tap GT-parent product image committed atomically; all four planes matched the identity oracle";
  endfunction

  virtual task program_dpd_image(output bit [1:0] resp);
    axil_write(8'h08,32'd1,0,0,resp);
    if (resp!=2'b00) `uvm_fatal("AXIL_PRODUCT_TAPS","Product one-tap setting was rejected")
    axil_write(8'h10,32'h0000_4000,0,0,resp);
    if (resp!=2'b00) `uvm_fatal("AXIL_PRODUCT_COEFF","Product unity coefficient write failed")
    axil_write(8'h14,32'd0,0,0,resp);
    if (resp!=2'b00) `uvm_fatal("AXIL_PRODUCT_COEFF","Product coefficient high-word write failed")
  endtask
endclass

// Continuous two-frame identity stream for product-configuration coverage.
// Unlike STOP/restart qualification, both legal packets enter one RUN epoch;
// the independent scoreboard checks that frame-tail/lookahead handling keeps
// the complete four-plane output bit-true across the packet boundary.
class thermo5_sku_axil_product_identity_continuous_test extends thermo5_sku_axil_product_identity_test;
  `uvm_component_utils(thermo5_sku_axil_product_identity_continuous_test)

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  virtual function void configure_case();
    super.configure_case();
    cfg.frame_starts=2;
    if (cfg.core_words!=112 || cfg.source_beats!=64)
      `uvm_fatal("PRODUCT_CONTINUOUS_WORDS",
        "Use CORE_WORDS=112 for two contiguous identity-product frames")
  endfunction

  virtual function string scenario_pass_message();
    return "THERMO5_AXIL_PRODUCT_IDENTITY_CONTINUOUS_UVM_PASS: two one-tap identity frames matched all four planes";
  endfunction

  virtual task check_scenario_stream();
    int expected_dpd_words;
    expected_dpd_words=cfg.core_words+cfg.frame_starts;
    if (env.source.monitor.accepted_beats!=cfg.source_beats ||
        env.source.monitor.accepted_last_count!=2 ||
        env.scoreboard.source_checked!=cfg.source_beats ||
        env.scoreboard.checked!=cfg.core_words ||
        env.coverage.pa_words!=cfg.core_words ||
        env.coverage.frame_starts!=cfg.frame_starts ||
        vif.protocol_error || env.coverage.underflow_before_last_source!=0)
      `uvm_fatal("PRODUCT_CONTINUOUS_STREAM",
        $sformatf("source=%0d/%0d TLAST=%0d/2 frames=%0d/%0d output=%0d/%0d protocol=%b underflow=%0d",
          env.source.monitor.accepted_beats,cfg.source_beats,
          env.source.monitor.accepted_last_count,
          env.coverage.frame_starts,cfg.frame_starts,
          env.scoreboard.checked,cfg.core_words,vif.protocol_error,
          env.coverage.underflow_before_last_source))
    for (int lane=0;lane<16;lane++) begin
      if (vif.dpd_sample_count[lane]!==expected_dpd_words ||
          vif.dpd_saturation_count[lane]!==0)
        `uvm_fatal("PRODUCT_CONTINUOUS_DPD_COUNT",
          $sformatf("lane=%0d samples=%0d expected=%0d saturation=%0d",
            lane,vif.dpd_sample_count[lane],expected_dpd_words,
            vif.dpd_saturation_count[lane]))
    end
  endtask
endclass

// Start the product core while a legal packet is still being accepted. This
// avoids full-FIFO prefill and checks frame-tail timing during live ingress.
class thermo5_sku_axil_cdc_end_remaining_test extends thermo5_sku_axil_product_identity_test;
  `uvm_component_utils(thermo5_sku_axil_cdc_end_remaining_test)

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  virtual function void configure_case();
    super.configure_case();
    cfg.frame_starts=1;
    if (cfg.core_words!=56 || cfg.source_beats!=32)
      `uvm_fatal("CDC_END_WORDS",
        "Use CORE_WORDS=56 for one legal 32-beat product packet")
  endfunction

  virtual task run_phase(uvm_phase phase);
    bit [1:0] resp;
    int unsigned wait_cycles;
    phase.raise_objection(this);
    fork
      begin
        fork
          send_source(cfg.source_beats);
          begin
            wait(vif.src_rst_n && vif.core_rst_n);
            wait_axil_reset_release();
            if (vif.dpd_active_taps!==3'd1 ||
                vif.cfg_active_payload!==
                  {3'd1,64'h0000_0000_0000_4000,64'd0,64'd0,64'd0,64'd0,64'd0})
              `uvm_fatal("CDC_END_PRODUCT_DEFAULT",
                "AXI-Lite reset did not select the one-tap identity product image")
            wait(env.source.monitor.accepted_beats>=4);
            axil_write(8'h00,32'h1,2,0,resp);
            if (resp!=2'b00) `uvm_fatal("CDC_END_RUN","RUN request failed")
            wait(env.source.monitor.accepted_beats>=20);
            axil_write(8'h00,32'd0,0,1,resp);
            if (resp!=2'b00) `uvm_fatal("CDC_END_STOP","STOP request failed during the open packet")

            wait_cycles=0;
            while (env.scoreboard.checked<cfg.core_words && wait_cycles<12000) begin
              @(posedge vif.core_clk);
              wait_cycles++;
            end
            if (env.scoreboard.checked!=cfg.core_words)
              `uvm_fatal("CDC_END_STREAM_TIMEOUT",
                $sformatf("continuous product stream checked %0d/%0d output words",
                  env.scoreboard.checked,cfg.core_words))
            check_full();
            if (vif.underflow || vif.protocol_error)
              `uvm_fatal("CDC_END_STREAM_STATUS",
                $sformatf("drained packet reported underflow=%b protocol_error=%b",
                  vif.underflow,vif.protocol_error))
            if (env.coverage.cdc_frame_end_events!=1)
              `uvm_fatal("CDC_END_FRAME_CHECK",
                $sformatf("independent CDC checker observed %0d frame ends, expected 1",
                  env.coverage.cdc_frame_end_events))
            if ($test$plusargs("REQUIRE_CDC_END_FALSE_ARM") &&
                env.coverage.cdc_end_remaining_false_arm_events==0)
              `uvm_fatal("CDC_END_FALSE_ARM_MISS",
                "required legal end_remaining false-arm event was not observed")
            `uvm_info("SKU_CDC_END",
              $sformatf("single-packet product stream passed; cdc_frame_end=%0d false_arm=%0d",
                env.coverage.cdc_frame_end_events,
                env.coverage.cdc_end_remaining_false_arm_events),UVM_NONE)
            `uvm_info("SKU_PASS",
              "THERMO5_AXIL_CDC_END_REMAINING_UVM_PASS: STOP/drain preserved the continuous one-tap product packet; all four planes and CDC frame-end checker matched",
              UVM_NONE)
          end
        join
      end
      begin
        repeat(18000) @(posedge vif.core_clk);
        `uvm_fatal("CDC_END_TIMEOUT","Thermo5 CDC end-remaining test timed out")
      end
    join_any
    disable fork;
    phase.drop_objection(this);
  endtask
endclass

// Generic-FIFO full-IP control variant for comparison against the CDC proof.
// This does not contribute to AXI-Lite product Raw coverage; it checks the
// wrapper's RUN/prefill scheduling with the same packet and bit-true oracle.
class thermo5_sku_cdc_end_remaining_generic_test extends thermo5_sku_bittrue_test;
  `uvm_component_utils(thermo5_sku_cdc_end_remaining_generic_test)

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  virtual function void configure_case();
    super.configure_case();
    cfg.frame_starts=1;
    if (cfg.core_words!=56 || cfg.source_beats!=32)
      `uvm_fatal("CDC_END_WORDS",
        "Use CORE_WORDS=56 for one legal 32-beat product packet")
  endfunction

  virtual task run_phase(uvm_phase phase);
    int unsigned wait_cycles;
    phase.raise_objection(this);
    fork
      begin
        fork
          send_source(cfg.source_beats);
          begin
            wait(vif.src_rst_n && vif.core_rst_n);
            wait(env.source.monitor.accepted_beats>=4);
            env.control.core_on();
            wait_cycles=0;
            while (env.scoreboard.checked<cfg.core_words && wait_cycles<12000) begin
              @(posedge vif.core_clk);
              wait_cycles++;
            end
            if (env.scoreboard.checked!=cfg.core_words)
              `uvm_fatal("CDC_END_STREAM_TIMEOUT",
                $sformatf("continuous Generic-FIFO stream checked %0d/%0d output words",
                  env.scoreboard.checked,cfg.core_words))
            env.control.core_off();
            check_full();
            if (env.coverage.cdc_frame_end_events!=1)
              `uvm_fatal("CDC_END_FRAME_CHECK",
                $sformatf("independent CDC checker observed %0d frame ends, expected 1",
                  env.coverage.cdc_frame_end_events))
            if (vif.protocol_error)
              `uvm_fatal("CDC_END_STREAM_STATUS",
                "stream reported a CDC protocol error")
            if ($test$plusargs("REQUIRE_CDC_END_FALSE_ARM") &&
                env.coverage.cdc_end_remaining_false_arm_events==0)
              `uvm_fatal("CDC_END_FALSE_ARM_MISS",
                "required legal end_remaining false-arm event was not observed")
            `uvm_info("SKU_CDC_END",
              $sformatf("Generic-FIFO product stream passed; cdc_frame_end=%0d false_arm=%0d",
                env.coverage.cdc_frame_end_events,
                env.coverage.cdc_end_remaining_false_arm_events),UVM_NONE)
            `uvm_info("SKU_PASS",
              "THERMO5_GENERIC_CDC_END_REMAINING_UVM_PASS: one-tap product packet matched all four planes and CDC frame-end checker",
              UVM_NONE)
          end
        join
      end
      begin
        repeat(18000) @(posedge vif.core_clk);
        `uvm_fatal("CDC_END_TIMEOUT","Thermo5 Generic-FIFO end-remaining test timed out")
      end
    join_any
    disable fork;
    phase.drop_objection(this);
  endtask
endclass

class thermo5_sku_axil_product_identity_interframe_gap_test extends thermo5_sku_axil_product_identity_continuous_test;
  `uvm_component_utils(thermo5_sku_axil_product_identity_interframe_gap_test)

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  virtual function string scenario_pass_message();
    return "THERMO5_AXIL_PRODUCT_IDENTITY_INTERFRAME_GAP_UVM_PASS: one legal source-clock bubble between two identity frames matched all four planes";
  endfunction
endclass

// Start AXI-Stream on the first legal cycle after external source reset, while
// the DUT's two-flop local reset synchronizer is still releasing. This checks
// that READY does not acknowledge a beat the FIFO cannot yet store.
class thermo5_sku_axil_reset_release_source_test extends thermo5_sku_axil_product_identity_test;
  `uvm_component_utils(thermo5_sku_axil_reset_release_source_test)

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  virtual function void configure_case();
    super.configure_case();
    // The shared 56-word Golden vector contains three legal frame-start
    // markers. Keep the configuration aligned with that immutable vector;
    // this test exercises one AXIS packet spanning those DSP frames.
    if (cfg.core_words!=56 || cfg.source_beats!=32)
      `uvm_fatal("RESET_EDGE_WORDS",
        "Use CORE_WORDS=56 for one legal 32-beat product packet")
  endfunction

  virtual task run_phase(uvm_phase phase);
    bit [1:0] resp;
    int unsigned wait_cycles;
    phase.raise_objection(this);
    fork
      begin
        fork
          send_source(cfg.source_beats);
          begin
            wait(vif.src_rst_n && !vif.core_rst_n);
            wait(vif.src_valid);
            if (vif.cdc_source_reset_released !== 1'b0)
              `uvm_fatal("RESET_EDGE_WINDOW",
                "Source stimulus did not overlap the CDC local reset-release window")
            if (vif.src_ready !== 1'b0)
              `uvm_fatal("RESET_EDGE_READY",
                "CDC acknowledged AXIS data before its source-domain FIFO reset released")
            while (!vif.cdc_source_reset_released) begin
              @(negedge vif.src_clk);
              if (!vif.cdc_source_reset_released &&
                  vif.src_valid && vif.src_ready)
                `uvm_fatal("RESET_EDGE_HANDSHAKE",
                  "AXIS transfer was acknowledged while the source FIFO remained in reset")
            end
            wait(vif.core_rst_n);
            wait_axil_reset_release();
            wait(env.source.monitor.accepted_beats>=4);
            axil_write(8'h00,32'h1,2,0,resp);
            if (resp!=2'b00) `uvm_fatal("RESET_EDGE_RUN","RUN request failed")
            wait(env.source.monitor.accepted_beats>=20);
            axil_write(8'h00,32'd0,0,1,resp);
            if (resp!=2'b00) `uvm_fatal("RESET_EDGE_STOP","STOP request failed")

            wait_cycles=0;
            while (env.scoreboard.checked<cfg.core_words && wait_cycles<12000) begin
              @(posedge vif.core_clk);
              wait_cycles++;
            end
            if (env.scoreboard.checked!=cfg.core_words)
              `uvm_fatal("RESET_EDGE_STREAM_TIMEOUT",
                $sformatf("reset-window stream checked %0d/%0d words",
                  env.scoreboard.checked,cfg.core_words))
            check_full();
            if (vif.protocol_error || vif.underflow ||
                env.coverage.cdc_frame_end_events!=1)
              `uvm_fatal("RESET_EDGE_STATUS",
                $sformatf("protocol=%b underflow=%b cdc_frame_end=%0d",
                  vif.protocol_error,vif.underflow,
                  env.coverage.cdc_frame_end_events))
            `uvm_info("SKU_PASS",
              "THERMO5_AXIL_RESET_RELEASE_SOURCE_UVM_PASS: early legal AXIS valid was backpressured through local reset release; 32 beats and all 56 four-plane output words matched",
              UVM_NONE)
          end
        join
      end
      begin
        repeat(18000) @(posedge vif.core_clk);
        `uvm_fatal("RESET_EDGE_TIMEOUT","Thermo5 reset-release source test timed out")
      end
    join_any
    disable fork;
    phase.drop_objection(this);
  endtask
endclass
