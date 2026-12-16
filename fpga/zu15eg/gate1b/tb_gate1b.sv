`timescale 1ns/1ps
module tb_gate1b #(
  parameter int ARCH = 1, ORDER = 1, STEP = 7168, RATE_DIV = 1,
  parameter bit USE_XPM = 1'b0
);
  bit src_clk, core_clk, locked, release_reset;
  wire axil_clk = core_clk;
  wire reset_n;
  thermo5_gate1b_reset epoch (core_clk, locked, release_reset, reset_n);
  always #(4 * RATE_DIV) src_clk = !src_clk;
  always #(16.0 / 7 * RATE_DIV) core_clk = !core_clk;

  logic [7:0] axil_awaddr, axil_araddr;
  logic axil_awvalid, axil_wvalid, axil_arvalid;
  wire axil_awready, axil_wready, axil_bvalid, axil_arready, axil_rvalid;
  logic [31:0] axil_wdata;
  wire [31:0] axil_rdata;
  wire [1:0] axil_bresp, axil_rresp;
  wire [3:0] axil_wstrb = 4'hf;
  wire axil_bready = 1, axil_rready = 1;
  logic use_rom, rom_enable, ext_valid, ext_last, ext_start, stall;
  wire rom_repeat = 0;
  logic [223:0] ext_i, ext_q;
  wire [15:0] ext_gain = 16384;
  wire ext_ready;
  logic [6:0] capture_addr;
  wire [255:0] capture_data, pa_word;
  wire [7:0] capture_count, accepted;
  wire capture_overflow, src_valid, src_ready, src_last;
  wire [3:0] pa_valid;
  wire pa_fire, underflow, protocol_error, tx_active, cfg_busy, cfg_done, cfg_error;
  logic [447:0] stimulus [0:63];
  integer capture_file;
  int source_base, source_length, source_index;
  bit source_enabled;

  thermo5_gate1b_harness #(.ARCH(ARCH), .ORDER(ORDER), .STEP(STEP), .USE_XPM(USE_XPM)) fixture (.*);

  task automatic write_reg(input logic [7:0] addr, input logic [31:0] value);
    bit pending_aw, pending_w;
    @(negedge axil_clk);
    axil_awaddr = addr;
    axil_awvalid = 1;
    axil_wdata = value;
    axil_wvalid = 1;
    while (axil_awvalid || axil_wvalid) begin
      @(posedge axil_clk);
      pending_aw = axil_awvalid && !axil_awready;
      pending_w = axil_wvalid && !axil_wready;
      @(negedge axil_clk);
      axil_awvalid = pending_aw;
      axil_wvalid = pending_w;
    end
    do @(posedge axil_clk); while (!axil_bvalid);
    if (axil_bresp !== 0) $fatal(1, "AXI write failed at %02h", addr);
  endtask

  task automatic read_reg(input logic [7:0] addr, output logic [31:0] value);
    @(negedge axil_clk);
    axil_araddr = addr;
    axil_arvalid = 1;
    do @(posedge axil_clk); while (!axil_arready);
    @(negedge axil_clk);
    axil_arvalid = 0;
    do @(posedge axil_clk); while (!axil_rvalid);
    if (axil_rresp !== 0) $fatal(1, "AXI read failed at %02h", addr);
    value = axil_rdata;
  endtask

  task automatic reset_fixture(input bit select_rom);
    @(negedge src_clk);
    release_reset = 0;
    use_rom = select_rom;
    rom_enable = 0;
    source_enabled = 0;
    source_base = 0;
    source_length = 0;
    stall = 0;
    capture_addr = 0;
    axil_awvalid = 0;
    axil_wvalid = 0;
    axil_arvalid = 0;
    repeat (16) @(negedge src_clk);
    release_reset = 1;
    repeat (24) @(negedge src_clk);
    if (underflow !== 0 || capture_count !== 0 || protocol_error !== 0 || tx_active !== 0)
      $fatal(1, "Reset did not clear the datapath status");
  endtask

  assign ext_valid = source_enabled && source_index < source_length;
  assign {ext_q, ext_i} = stimulus[(source_base + source_index) % 64];
  assign ext_start = source_index == 0;
  assign ext_last = source_index == 31;

  always @(posedge src_clk)
    if (!source_enabled) source_index <= 0;
    else if (ext_valid && ext_ready) source_index <= source_index + 1;

  task automatic start_external(input int base, input int count);
    @(negedge src_clk);
    source_base = base;
    source_length = count;
    source_enabled = 1;
  endtask

  task automatic stall_and_check;
    logic [255:0] held;
    while (pa_valid !== 4'hf) @(negedge core_clk);
    stall = 1;
    held = pa_word;
    repeat (8) begin
      @(posedge core_clk);
      if (pa_fire || pa_valid !== 4'hf || pa_word !== held)
        $fatal(1, "PA valid or data changed under backpressure");
    end
    @(negedge core_clk);
    stall = 0;
  endtask

  task automatic play_frame(input string name, input bit rom, input int base,
                            input int output_offset, input bit pause_sink, input bit commit);
    int input_offset;
    logic [31:0] status;
    $display("GATE1A_CASE %s", name);
    input_offset = int'(accepted);
    write_reg(8'h00, 1);
    if (rom) begin
      @(negedge src_clk);
      rom_enable = 1;
    end else start_external(base, 32);
    repeat (11) @(negedge src_clk);
    if (int'(accepted) <= input_offset || int'(accepted) >= input_offset + 32)
      $fatal(1, "STOP must occur while the input frame is open: %0d", accepted);
    write_reg(8'h00, 0);
    $display("GATE1A_STOP %s at input %0d", name, accepted);
    for (int poll = 0; poll < 6; poll++) begin
      read_reg(8'h04, status);
      if (status[4:3] == 2'b11) break;
    end
    if (status[4:3] !== 2'b11) $fatal(1, "Expected active drain in %s, got %h", name, status);
    if (pause_sink) stall_and_check();
    repeat (130) @(negedge core_clk);
    read_reg(8'h04, status);
    if (status[4:2] !== 0 || (commit && status[1:0] !== 2'b10) || protocol_error || underflow ||
        capture_overflow || int'(accepted) != input_offset + 32 || int'(capture_count) != output_offset + 56)
      $fatal(1, "%s count/status error: accepted=%0d captured=%0d status=%h underflow=%b",
             name, accepted, capture_count, status, underflow);
    @(negedge src_clk);
    source_enabled = 0;
    for (int i = 0; i < 56; i++) begin
      @(negedge core_clk);
      capture_addr = 7'(output_offset + i);
      @(negedge core_clk);
      $fdisplay(capture_file, "%s,%0d,%064h", name, i, capture_data);
    end
  endtask

  task automatic lose_lock;
    @(negedge core_clk);
    #1 locked = 0;
    #0.1;
    if (reset_n !== 0) $fatal(1, "Lock loss did not assert reset asynchronously");
    release_reset = 0;
    repeat (8) @(negedge core_clk);
    if (tx_active || capture_count != 0)
      $fatal(1, "Partial stream survived reset");
    locked = 1;
  endtask

  initial begin
    logic [31:0] id, status, shadow;
    $readmemh("stimulus.mem", stimulus);
    capture_file = $fopen("capture.csv", "w");
    if (!capture_file) $fatal(1, "Could not open capture.csv");
    locked = 1;
    reset_fixture(1);
    read_reg(8'h0c, id);
    if (id !== 32'h54483501) $fatal(1, "Unexpected product ID %h", id);
    play_frame("normal", 1, 0, 0, 0, 0);
    reset_fixture(0);
    play_frame("random", 0, 32, 0, 0, 0);
    play_frame("restart", 0, 0, 56, 0, 0);
    reset_fixture(0);
    play_frame("backpressure", 0, 32, 0, 1, 0);
    reset_fixture(0);
    write_reg(8'h10, 14336);
    write_reg(8'h00, 2);
    read_reg(8'h04, status);
    if (status[4:0] !== 5'b00001)
      $fatal(1, "COMMIT did not remain busy before the frame boundary: %h", status);
    write_reg(8'h10, 12288);
    read_reg(8'h10, shadow);
    if (shadow !== 12288)
      $fatal(1, "DPD shadow write/readback failed: %h", shadow);
    play_frame("commit", 0, 32, 0, 0, 1);
    reset_fixture(0);
    $display("GATE1B_CASE reset_during_streaming");
    write_reg(8'h00, 1);
    start_external(0, 32);
    repeat (14) @(negedge src_clk);
    if (!tx_active || accepted < 8 || accepted >= 32 || protocol_error || underflow)
      $fatal(1, "Reset witness must have an active partial AXIS frame");
    lose_lock();
    reset_fixture(0);
    $display("GATE1A_CASE underflow");
    write_reg(8'h00, 1);
    start_external(0, 8);
    repeat (100) @(negedge core_clk);
    if (!underflow || !tx_active || protocol_error) $fatal(1, "Unexpected status after starvation");
    lose_lock();
    reset_fixture(0);
    play_frame("reset", 0, 32, 0, 0, 0);
    $fclose(capture_file);
    $display("GATE1A_PROTOCOL_PASS");
    $finish;
  end

  always @(posedge core_clk) begin
    if (fixture.dut.u_cdc.stream_started_q && !fixture.dut.u_cdc.out_valid_q &&
        !fixture.dut.u_cdc.fifo_rd_valid && !fixture.dut.core_draining &&
        fixture.dut.u_cdc.advance && !underflow) begin
      $display("GATE1B_STARVATION time=%0t accepted=%0d capture=%0d prefill=%b rem=%0d",
        $time, accepted, capture_count, fixture.dut.startup_prefill_done,
        fixture.dut.u_cdc.rem_count_q);
    end
  end

  initial begin
    #200000;
    $fatal(1, "Timeout: accepted=%0d captured=%0d active=%b underflow=%b run=%b closed=%b outstanding=%0d empty=%b",
           accepted, capture_count, tx_active, underflow, fixture.dut.run_request_async,
           fixture.dut.ingress_closed_c3, fixture.dut.outstanding_words_q, fixture.dut.core_data_empty);
  end
endmodule
