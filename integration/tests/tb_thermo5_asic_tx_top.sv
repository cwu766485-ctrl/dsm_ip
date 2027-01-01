`timescale 1ps/1fs
`default_nettype none

module tb_thermo5_asic_tx_top #(
  parameter int EF1_IMPL = 0,
  parameter bit DPD_IDLE_HOLD = 1'b0,
  parameter bit [2:0] DPD_ACTIVE_POWER = 3'b000
);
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
  initial forever begin
    for (int k=0; k<7; k++) begin
      #(k<5 ? 2285.714 : 2285.715) core_clk = ~core_clk;
    end
  end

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

`ifdef THERMO5_SOC_RESET_REF
  // V18-SYS-07: the reference parent drives the three IP resets from one
  // por_n (the TB's common reset) with per-domain synchronized release.
  wire ip_axil_rst_n, ip_src_rst_n, ip_core_rst_n;
  thermo5_soc_reset_ref parent (
    .por_n(s_axil_aresetn),
    .s_axil_aclk, .s_axil_awaddr, .s_axil_awvalid, .s_axil_awready,
    .s_axil_wdata, .s_axil_wstrb, .s_axil_wvalid, .s_axil_wready,
    .s_axil_bresp, .s_axil_bvalid, .s_axil_bready,
    .s_axil_araddr, .s_axil_arvalid, .s_axil_arready,
    .s_axil_rdata, .s_axil_rresp, .s_axil_rvalid, .s_axil_rready,
    .s_axis_aclk, .s_axis_tvalid, .s_axis_tready, .s_axis_tlast,
    .s_axis_i_vec, .s_axis_q_vec, .s_axis_tuser_frame_start,
    .s_axis_tuser_frame_gain, .s_axis_fifo_full,
    .core_clk, .core_underflow, .core_protocol_error, .rf_link_ready,
    .rf_parallel_data, .rf_payload, .rf_mute_request, .rf_stream_fault,
    .cfg_busy, .cfg_done, .cfg_error,
    .axil_rst_n(ip_axil_rst_n), .src_rst_n(ip_src_rst_n), .core_rst_n(ip_core_rst_n)
  );
  int release_orders[string];
  // Record which domain leaves reset first in each epoch.
  always @(posedge s_axil_aresetn) fork begin
    automatic string order = "";
    fork
      begin wait (ip_axil_rst_n); order = {order, "A"}; end
      begin wait (ip_src_rst_n);  order = {order, "S"}; end
      begin wait (ip_core_rst_n); order = {order, "C"}; end
    join
    release_orders[order]++;
  end join_none
`else
  wire ip_core_rst_n = core_aresetn;
  thermo5_asic_tx_top #(.EF1_IMPL(EF1_IMPL), .DPD_IDLE_HOLD(DPD_IDLE_HOLD), .DPD_ACTIVE_POWER(DPD_ACTIVE_POWER)) dut (.*);
`endif
  wire [3:0] serial_data;
  wire serial_payload, sample_toggle;
  int serial_index;
  thermo5_rf_serializer_model rf (
    .clk(core_clk), .rst_n(ip_core_rst_n), .payload(rf_payload),
    .parallel_data(rf_parallel_data), .serial_data, .serial_payload,
    .sample_toggle, .bit_index(serial_index)
  );

  logic [15:0] i_mem[0:8*MAX_WORDS-1], q_mem[0:8*MAX_WORDS-1];
  logic [15:0] start_mem[0:MAX_WORDS-1], gain_mem[0:MAX_WORDS-1];
  logic [63:0] pa_mem[4][0:MAX_WORDS-1];
  int words=112, packets=2, accepted, checked, serial_words, serial_bits;
  int packet_beats, packet_words;
  bit compare_payload=0, fault_test=0;
  realtime first_axis_ps, first_payload_ps, last_payload_ps;
  int core_cycles, last_payload_cycle, max_payload_gap;
  string vectors;

  function automatic int ideal_level(input logic [3:0] lane_bits);
    if (MASH)
      return -3*int'(lane_bits[0]) - int'(lane_bits[1]) +
          int'(lane_bits[2]) + 3*int'(lane_bits[3]);
    return 2*$countones(lane_bits)-4;
  endfunction

  always @(posedge s_axis_aclk)
    if (compare_payload && first_axis_ps == 0 && s_axis_tvalid && s_axis_tready)
      first_axis_ps = $realtime;

  always @(posedge core_clk) if (ip_core_rst_n) begin
    core_cycles++;
    if (rf_mute_request !== !rf_payload)
      $fatal(1, "parallel mute does not agree with payload");
    if (rf_payload && compare_payload) begin
      if (checked == 0)
        first_payload_ps = $realtime;
      else if (core_cycles - last_payload_cycle > max_payload_gap)
        max_payload_gap = core_cycles - last_payload_cycle;
      last_payload_cycle = core_cycles;
      last_payload_ps = $realtime;
      if (checked >= words)
        $fatal(1, "extra payload word");
      for (int lane = 0; lane < 4; lane++)
        if (rf_parallel_data[64*lane+:64] !== pa_mem[lane][checked])
          $fatal(1, "parallel oracle mismatch word=%0d plane=%0d", checked, lane);
      checked++;
    end
    if (rf_stream_fault && !fault_test)
      $fatal(1, "unexpected RF stream fault");
  end

  always @(sample_toggle) begin : p_serial_oracle
    logic [3:0] expected;
    #0.001;
    if (ip_core_rst_n && compare_payload && serial_payload) begin
      if (serial_words >= words || serial_index != serial_bits % 64)
        $fatal(1, "unexpected serial word or within-word phase");
      for (int lane = 0; lane < 4; lane++)
        expected[lane] = pa_mem[lane][serial_words][serial_index];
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

  task automatic send_packet(input int first_beat, input int count);
    int sample_offset;
    for (int beat = first_beat; beat < first_beat + count; beat++) begin
      @(negedge s_axis_aclk);
      sample_offset = beat*14;
      s_axis_tvalid = 1;
      s_axis_tlast = beat == first_beat + count - 1 && count == packet_beats;
      s_axis_tuser_frame_start = sample_offset % 8 == 0 && start_mem[sample_offset/8][0];
      s_axis_tuser_frame_gain = gain_mem[sample_offset/8];
      for (int lane = 0; lane < 14; lane++) begin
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
`ifdef THERMO5_SOC_RESET_REF
    // Release por_n at a random phase of all three clocks.
    #($urandom_range(0, 9999));
`endif
    s_axil_aresetn=1; s_axis_aresetn=1; core_aresetn=1;
`ifdef THERMO5_SOC_RESET_REF
    wait (ip_axil_rst_n && ip_src_rst_n && ip_core_rst_n);
`endif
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
    if (!$value$plusargs("VECTORS=%s", vectors)) $fatal(1, "VECTORS is required");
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
    for (int lane = 0; lane < 4; lane++)
      $readmemh($sformatf("%s/tid32_thermo5_frontend_pa%0d.mem", vectors, lane),
                pa_mem[lane], 0, words-1);

    reset_epoch();
    require_idle();
    axil_write(8'h10, 32'h4000);
    axil_read(8'h10, status);
    if (status != 'h4000) $fatal(1, "C1 readback mismatch");
    axil_write(8'h00, 2); // Stage identity commit before RUN.
    repeat (10) @(negedge core_clk);
    if (!cfg_busy || cfg_done) $fatal(1, "commit did not wait for a frame boundary");
    compare_payload = 1;
    for (int packet = 0; packet < packets; packet++) begin
      fork
        send_packet(packet*packet_beats, packet_beats);
        begin
          if (packet == 0) wait (accepted >= 12);
          axil_write(8'h00, 1);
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
    $display("THERMO5_ASIC_PAYLOAD_PASS mash=%0d words=%0d serial_bits_per_lane=%0d packets=%0d",
             MASH, checked, serial_bits, packets);
    if (packets == 1) begin
      if (first_axis_ps == 0 || first_payload_ps <= first_axis_ps || max_payload_gap != 1)
        $fatal(1, "single-packet benchmark timestamps or payload cadence are invalid");
      $display("THERMO5_ASIC_PAYLOAD_TIMING first_axis_ps=%.3f first_payload_ps=%.3f last_payload_ps=%.3f max_gap_core_cycles=%0d",
               first_axis_ps, first_payload_ps, last_payload_ps, max_payload_gap);
    end
    compare_payload=0;

    if (packets > 1) begin
      // Reset an accepted AXI-Lite AW with W still pending.
      @(negedge s_axil_aclk); s_axil_awaddr=8'h10; s_axil_awvalid=1;
      do @(posedge s_axil_aclk); while (!s_axil_awready);
      reset_epoch();
      if (s_axil_bvalid) $fatal(1, "stale AXIL response after common reset");
      axil_read(8'h04, status);
      if (status[4:0] != 0) $fatal(1, "stale status after common reset");

      accepted=0;
      fault_test=1;
      fork
        send_packet(0, 16);
        begin
          wait (accepted >= 12);
          axil_write(8'h00, 1);
        end
      join
      wait (core_underflow && rf_stream_fault);
      require_idle();
      reset_epoch();
      if (rf_stream_fault) $fatal(1, "sticky fault not cleared by common reset");
      $display("THERMO5_ASIC_RESET_UNDERFLOW_PASS");

      // Losing synchronized RF qualification during payload must blank the
      // next word, and requalification alone cannot reopen this epoch.
      accepted=0;
      fork
        send_packet(0, 32);
        begin
          wait (accepted >= 12);
          axil_write(8'h00, 1);
          wait (rf_payload);
          @(negedge core_clk); rf_link_ready=0;
          wait (rf_stream_fault);
          require_idle();
          @(negedge core_clk); rf_link_ready=1;
          require_idle();
          if (!rf_stream_fault) $fatal(1, "link recovery bypassed epoch reset");
        end
      join
      reset_epoch();
      if (rf_stream_fault) $fatal(1, "link fault did not clear on reset");
      $display("THERMO5_ASIC_LINK_LOSS_PASS");
    end
`ifdef THERMO5_SOC_RESET_REF
    foreach (release_orders[order])
      $display("THERMO5_SOC_RESET_RELEASE order=%s epochs=%0d", order, release_orders[order]);
    $display("THERMO5_SOC_RESET_REF_PASS epochs=%0d", release_orders.sum());
`endif
    $finish;
  end

  initial begin
    #100000000;
    $fatal(1, "ASIC integration watchdog accepted=%0d received=%0d", accepted, checked);
  end
endmodule

`default_nettype wire
