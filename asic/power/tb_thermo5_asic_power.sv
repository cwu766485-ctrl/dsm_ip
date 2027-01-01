`timescale 1ps/1fs
`default_nettype none

module tb_thermo5_asic_power
`ifdef THERMO5_POWER_RTL
  #(parameter bit [2:0] DPD_ACTIVE_POWER = 3'b000)
`endif
;
  localparam int MAX_WORDS = 4096;
`ifdef THERMO5_ASIC_MASH11
  localparam bit MASH = 1;
`else
  localparam bit MASH = 0;
`endif
  logic s_axil_aclk=0, s_axis_aclk=0, core_clk=0;
  logic s_axil_aresetn=0, s_axis_aresetn=0, core_aresetn=0;
  always #5000 s_axil_aclk = ~s_axil_aclk;
  always #4000 s_axis_aclk = ~s_axis_aclk;
`ifdef THERMO5_POWER_EXACT_CLOCK
  initial forever begin
    for (int phase = 0; phase < 7; phase++)
      #(phase < 5 ? 2285.714 : 2285.715) core_clk = ~core_clk;
  end
`else
  always #2285.714 core_clk = ~core_clk;
`endif

  logic [7:0] s_axil_awaddr=0, s_axil_araddr=0;
  logic s_axil_awvalid=0, s_axil_wvalid=0, s_axil_arvalid=0;
  wire s_axil_awready, s_axil_wready, s_axil_arready;
  logic [31:0] s_axil_wdata=0;
  wire [31:0] s_axil_rdata;
  wire [1:0] s_axil_bresp, s_axil_rresp;
  wire s_axil_bvalid, s_axil_rvalid;
  wire [3:0] s_axil_wstrb = 4'hf;
  wire s_axil_bready = 1, s_axil_rready = 1;

  logic s_axis_tvalid=0, s_axis_tlast=0, s_axis_tuser_frame_start=0;
  logic signed [223:0] s_axis_i_vec=0, s_axis_q_vec=0;
  logic signed [15:0] s_axis_tuser_frame_gain=16'sd16384;
  wire s_axis_tready, s_axis_fifo_full;
  logic rf_link_ready=0;
  wire [255:0] rf_parallel_data;
  wire rf_payload, rf_mute_request, rf_stream_fault;
  wire core_underflow, core_protocol_error, cfg_busy, cfg_done, cfg_error;

`ifdef THERMO5_POWER_RTL
  thermo5_asic_tx_top #(
    .EF1_IMPL(1), .DPD_IDLE_HOLD(1), .DPD_ACTIVE_POWER(DPD_ACTIVE_POWER)
  ) dut (.*);
`elsif THERMO5_POWER_MAPPED_TOP
  `THERMO5_POWER_MAPPED_TOP dut (.*);
`else
  thermo5_asic_tx_top dut (.*);
`endif
  wire [3:0] serial_data;
  wire serial_payload, sample_toggle;
  int serial_index;
  thermo5_rf_serializer_model rf (
    .clk(core_clk), .rst_n(core_aresetn), .payload(rf_payload),
    .parallel_data(rf_parallel_data), .serial_data, .serial_payload,
    .sample_toggle, .bit_index(serial_index)
  );

  logic [15:0] i_mem[0:8*MAX_WORDS-1], q_mem[0:8*MAX_WORDS-1];
  logic [15:0] start_mem[0:MAX_WORDS-1], gain_mem[0:MAX_WORDS-1];
  logic [63:0] pa0_mem[0:MAX_WORDS-1], pa1_mem[0:MAX_WORDS-1];
  logic [63:0] pa2_mem[0:MAX_WORDS-1], pa3_mem[0:MAX_WORDS-1];
  int words=1232, packets=1, accepted, checked, serial_words, serial_bits;
  int packet_beats, packet_words;
  bit compare_payload=0;
  logic [15:0] coefficients [0:11];
  int second_commit_beat = -1;
  int capture_lead = 16;
  string coefficient_file;
  bit capture_active=0, capture_done=0;
  bit use_saif=0, use_vcd=0, use_fsdb=0;
  string vectors, activity_mode="active_256qam", saif_out="", vcd_out="", fsdb_out="";

  function automatic logic [63:0] oracle_plane(input int lane, input int word_index);
    case (lane)
      0: return pa0_mem[word_index];
      1: return pa1_mem[word_index];
      2: return pa2_mem[word_index];
      3: return pa3_mem[word_index];
      default: return 'x;
    endcase
  endfunction

  function automatic int ideal_level(input logic [3:0] lane_bits);
    if (MASH)
      return -3*int'(lane_bits[0]) - int'(lane_bits[1]) +
          int'(lane_bits[2]) + 3*int'(lane_bits[3]);
    return 2*$countones(lane_bits)-4;
  endfunction

  task automatic start_capture();
    if (!capture_active && !capture_done) begin
      capture_active = 1;
`ifndef THERMO5_POWER_PORTABLE
      if (use_saif) begin
        $set_toggle_region(dut);
        $toggle_start();
      end
`endif
      if (use_vcd) begin
        $dumpfile(vcd_out);
        $dumpvars(0, dut);
        $dumpon;
      end
`ifndef THERMO5_POWER_PORTABLE
      if (use_fsdb) begin
        $fsdbDumpfile(fsdb_out);
        $fsdbDumpvars(0, dut, "+mda");
        $fsdbDumpon;
      end
`endif
      $display("THERMO5_ASIC_ACTIVITY_START mode=%s time=%0t checked=%0d",
               activity_mode, $realtime, checked);
    end
  endtask

  task automatic stop_capture();
    if (capture_active && !capture_done) begin
      capture_active = 0;
      capture_done = 1;
`ifndef THERMO5_POWER_PORTABLE
      if (use_saif) begin
        $toggle_stop();
        $toggle_report(saif_out, 1.0e-12, dut);
      end
`endif
      if (use_vcd) begin
        $dumpoff;
      end
`ifndef THERMO5_POWER_PORTABLE
      if (use_fsdb) begin
        $fsdbDumpoff;
      end
`endif
      $display("THERMO5_ASIC_ACTIVITY_STOP mode=%s time=%0t checked=%0d",
               activity_mode, $realtime, checked);
    end
  endtask

  always @(posedge core_clk) if (core_aresetn) begin
    if (rf_mute_request !== !rf_payload)
      $fatal(1, "parallel mute does not agree with payload");
    if (rf_payload && compare_payload) begin
      if (checked >= words)
        $fatal(1, "extra payload word");
      for (int lane = 0; lane < 4; lane++)
        if (rf_parallel_data[64*lane+:64] !== oracle_plane(lane, checked))
          $fatal(1, "parallel oracle mismatch word=%0d plane=%0d", checked, lane);
      if (activity_mode == "active_256qam") begin
        if (checked == capture_lead) start_capture();
        if (checked == words - 16) stop_capture();
      end else if (activity_mode == "duty_50" || activity_mode == "duty_10") begin
        if (checked == capture_lead) start_capture();
      end
      checked++;
    end
    if (rf_stream_fault)
      $fatal(1, "unexpected RF stream fault");
  end

  always @(sample_toggle) begin : p_serial_oracle
    logic [3:0] expected;
    logic [63:0] expected_word;
    #0.001;
    if (core_aresetn && compare_payload && serial_payload) begin
      if (serial_words >= words || serial_index != serial_bits % 64)
        $fatal(1, "unexpected serial word or within-word phase");
      for (int lane = 0; lane < 4; lane++) begin
        expected_word = oracle_plane(lane, serial_words);
        expected[lane] = expected_word[serial_index];
      end
      if (serial_data !== expected || ideal_level(serial_data) != ideal_level(expected))
        $fatal(1, "serial or ideal RF mismatch word=%0d bit=%0d", serial_words, serial_index);
      serial_bits++;
      if (serial_index == 63) serial_words++;
    end
  end

  task automatic axil_write(input logic [7:0] address, input logic [31:0] data);
    @(negedge s_axil_aclk);
    s_axil_awaddr = address; s_axil_awvalid = 1;
    s_axil_wdata = data; s_axil_wvalid = 1;
    fork
      begin
        do @(posedge s_axil_aclk); while (!s_axil_awready);
        @(negedge s_axil_aclk); s_axil_awvalid = 0;
      end
      begin
        do @(posedge s_axil_aclk); while (!s_axil_wready);
        @(negedge s_axil_aclk); s_axil_wvalid = 0;
      end
    join
    do @(posedge s_axil_aclk); while (!s_axil_bvalid);
    if (s_axil_bresp != 0) $fatal(1, "AXIL write response %0d", s_axil_bresp);
  endtask

  task automatic axil_read(input logic [7:0] address, output logic [31:0] data);
    @(negedge s_axil_aclk);
    s_axil_araddr = address; s_axil_arvalid = 1;
    do @(posedge s_axil_aclk); while (!s_axil_arready);
    @(negedge s_axil_aclk); s_axil_arvalid = 0;
    do @(posedge s_axil_aclk); while (!s_axil_rvalid);
    if (s_axil_rresp != 0) $fatal(1, "AXIL read response %0d", s_axil_rresp);
    data = s_axil_rdata;
  endtask

  task automatic program_coefficients(input int epoch, input bit keep_run);
    logic [7:0] address;
    logic [31:0] expected, readback;
    for (int part = 0; part < 6; part++) begin
      address = 8'h10 + 8'(8*part);
      expected = {16'b0, coefficients[6*epoch+part]};
      axil_write(address, expected);
      axil_read(address, readback);
      if (readback !== expected)
        $fatal(1, "coefficient readback mismatch epoch=%0d address=%h", epoch, address);
    end
    axil_write(8'h00, keep_run ? 3 : 2);
    $display("V24_CFG_PROGRAMMED epoch=%0d accepted=%0d", epoch, accepted);
  endtask

  task automatic send_packet(input int first_beat, input int count);
    int sample_offset;
    for (int beat = first_beat; beat < first_beat + count; beat++) begin
      @(negedge s_axis_aclk);
      sample_offset = beat*14;
      s_axis_tvalid = 1;
      s_axis_tlast = (beat == first_beat + count - 1);
      s_axis_tuser_frame_start = 1'b0;
      for (int lane = 0; lane < 14; lane++) begin
        if (((sample_offset + lane) % 56) == 0 && start_mem[(sample_offset+lane)/8][0])
          s_axis_tuser_frame_start = 1'b1;
        if (((sample_offset + lane) % 56) == 0)
          s_axis_tuser_frame_gain = gain_mem[(sample_offset+lane)/8];
        s_axis_i_vec[16*lane+:16] = i_mem[sample_offset+lane];
        s_axis_q_vec[16*lane+:16] = q_mem[sample_offset+lane];
      end
      do @(posedge s_axis_aclk); while (!s_axis_tready);
      accepted++;
    end
    @(negedge s_axis_aclk); s_axis_tvalid = 0;
  endtask

  task automatic reset_epoch;
    @(negedge s_axil_aclk);
    s_axil_aresetn=0; s_axis_aresetn=0; core_aresetn=0; rf_link_ready=0;
    s_axil_awvalid=0; s_axis_tvalid=0;
    #1000;
    if (rf_mute_request !== 1 || rf_parallel_data !== {4{64'haaaa_aaaa_aaaa_aaaa}})
      $fatal(1, "common reset is not muted/idle");
    repeat (5) @(negedge s_axil_aclk);
    s_axil_aresetn=1; s_axis_aresetn=1; core_aresetn=1;
    repeat (4) @(negedge core_clk);
    rf_link_ready=1;
  endtask

  task automatic require_idle;
    repeat (3) @(negedge core_clk);
    if (!rf_mute_request || rf_payload ||
        rf_parallel_data !== {4{64'haaaa_aaaa_aaaa_aaaa}})
      $fatal(1, "serializer did not receive muted idle transport");
  endtask

  initial begin : p_test
    logic [31:0] status;
    void'($value$plusargs("ACTIVITY_MODE=%s", activity_mode));
    void'($value$plusargs("CAPTURE_LEAD=%d", capture_lead));
    void'($value$plusargs("SECOND_COMMIT_BEAT=%d", second_commit_beat));
    if ($value$plusargs("COEFFICIENTS=%s", coefficient_file))
      $readmemh(coefficient_file, coefficients);
    else if (second_commit_beat >= 0)
      $fatal(1, "Second commit requires a coefficient file");
    if ($value$plusargs("SAIF_OUT=%s", saif_out) && saif_out != "") use_saif = 1;
    if ($value$plusargs("VCD_OUT=%s", vcd_out) && vcd_out != "") use_vcd = 1;
    if ($value$plusargs("FSDB_OUT=%s", fsdb_out) && fsdb_out != "") use_fsdb = 1;

    if (activity_mode == "idle_muted") begin
      reset_epoch();
      require_idle();
      repeat (16) @(posedge core_clk);
      start_capture();
      repeat (512) @(posedge core_clk);
      require_idle();
      stop_capture();
      if (!capture_done) $fatal(1, "idle_muted capture did not complete");
      $display("THERMO5_ASIC_IDLE_ACTIVITY_PASS mash=%0d cycles=512", MASH);
      $finish;
    end

    if (activity_mode != "active_256qam" && activity_mode != "duty_50" && activity_mode != "duty_10")
      $fatal(1, "Unsupported ACTIVITY_MODE=%s", activity_mode);

    if (!$value$plusargs("VECTORS=%s", vectors)) $fatal(1, "VECTORS is required for active_256qam");
    void'($value$plusargs("WORDS=%d", words));
    void'($value$plusargs("PACKETS=%d", packets));
    packet_words = words / packets;
    packet_beats = packet_words * 4 / 7;
    if (words > MAX_WORDS || words % packets || packet_words % 56 != 0)
      $fatal(1, "vectors must contain aligned complete packets");
    $readmemh({vectors, "/tid32_thermo5_frontend_i.mem"}, i_mem, 0, 8*words-1);
    $readmemh({vectors, "/tid32_thermo5_frontend_q.mem"}, q_mem, 0, 8*words-1);
    $readmemh({vectors, "/tid32_thermo5_frontend_frame_start.mem"}, start_mem, 0, words-1);
    $readmemh({vectors, "/tid32_thermo5_frontend_frame_gain.mem"}, gain_mem, 0, words-1);
    $readmemh({vectors, "/tid32_thermo5_frontend_pa0.mem"}, pa0_mem, 0, words-1);
    $readmemh({vectors, "/tid32_thermo5_frontend_pa1.mem"}, pa1_mem, 0, words-1);
    $readmemh({vectors, "/tid32_thermo5_frontend_pa2.mem"}, pa2_mem, 0, words-1);
    $readmemh({vectors, "/tid32_thermo5_frontend_pa3.mem"}, pa3_mem, 0, words-1);

    reset_epoch();
    require_idle();
    if (coefficient_file != "")
      program_coefficients(0, 0);
    else begin
      axil_write(8'h10, 32'h4000);
      axil_read(8'h10, status);
      if (status != 'h4000) $fatal(1, "C1 readback mismatch");
      axil_write(8'h00, 2); // Stage identity commit before RUN.
    end
    repeat (10) @(negedge core_clk);
    if (!cfg_busy || cfg_done) $fatal(1, "commit did not wait for a frame boundary");
    compare_payload = 1;
    for (int packet = 0; packet < packets; packet++) begin
      fork
        send_packet(packet*packet_beats, packet_beats);
        begin
          if (packet == 0) wait (accepted >= 12);
          axil_write(8'h00, 1);
          if (packet == 0 && second_commit_beat >= 0) begin
            wait (accepted >= second_commit_beat && cfg_done);
            program_coefficients(1, 1);
            wait (cfg_done);
            $display("V24_CFG_APPLIED epoch=1 accepted=%0d", accepted);
          end
          wait (accepted >= (packet+1)*packet_beats-12);
          axil_write(8'h00, 0);
        end
      join
      do axil_read(8'h04, status); while (status[4:3] != 0 || serial_words < (packet+1)*packet_words);
      require_idle();
    end
    if (checked != words || serial_words != words || serial_bits != words*64 ||
        accepted != packets*packet_beats || !cfg_done || cfg_error)
      $fatal(1, "stream or configuration totals mismatch");
    if (activity_mode == "duty_50") begin
      repeat (words - capture_lead) @(posedge core_clk);
      require_idle();
      stop_capture();
    end else if (activity_mode == "duty_10") begin
      repeat (9 * (words - capture_lead)) @(posedge core_clk);
      require_idle();
      stop_capture();
    end
    if (!capture_done)
      $fatal(1, "%s capture window did not complete", activity_mode);
    $display("THERMO5_ASIC_PAYLOAD_PASS mash=%0d words=%0d serial_bits_per_lane=%0d packets=%0d",
             MASH, checked, serial_bits, packets);
    $finish;
  end

  initial begin
    #100000000;
    $fatal(1, "ASIC activity watchdog accepted=%0d received=%0d", accepted, checked);
  end
endmodule

`default_nettype wire
