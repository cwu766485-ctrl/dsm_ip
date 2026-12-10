`timescale 1ns/1ps

// Independent 466-bit, depth-16 Generic AFIFO reset/ordering scoreboard.
module tb_thermo5_generic_fifo_466_round10;
  localparam integer DATA_W = 466;
  reg wr_clk = 1'b0;
  reg rd_clk = 1'b0;
  reg arst_n = 1'b1;
  reg wr_valid = 1'b0;
  reg rd_ready = 1'b0;
  reg [DATA_W-1:0] wr_data = '0;
  wire wr_sync_n, rd_sync_n;
  wire wr_ready, wr_full, rd_valid, rd_empty;
  wire [DATA_W-1:0] rd_data;
  wire [4:0] rd_count;
  integer received = 0;
  integer expected = 0;
  integer accepted = 0;
  integer old_epoch = 0;
  integer full_stalls = 0;
  integer output_stalls = 0;
  reg stall_previous = 1'b0;
  reg [DATA_W-1:0] stalled_payload = '0;

  always #4.000 wr_clk = ~wr_clk;
  always #2.286 rd_clk = ~rd_clk;

  dsm_reset_sync u_wr_reset_sync (
    .clk(wr_clk), .arst_n(arst_n), .srst_n(wr_sync_n)
  );
  dsm_reset_sync u_rd_reset_sync (
    .clk(rd_clk), .arst_n(arst_n), .srst_n(rd_sync_n)
  );

  dsm_async_fifo #(.DATA_W(DATA_W), .ADDR_W(4)) dut (
    .wr_clk(wr_clk), .wr_freeze_n(1'b1), .wr_rst_n(wr_sync_n), .wr_data(wr_data),
    .wr_valid(wr_valid && wr_sync_n), .wr_ready(wr_ready), .wr_full(wr_full),
    .rd_clk(rd_clk), .rd_rst_n(rd_sync_n), .rd_data(rd_data),
    .rd_valid(rd_valid), .rd_ready(rd_ready && rd_sync_n),
    .rd_empty(rd_empty), .rd_count(rd_count)
  );

  function automatic [DATA_W-1:0] word_for(input integer epoch_id,
                                            input integer word_index);
    integer bit_index;
    begin
      for (bit_index = 0; bit_index < DATA_W; bit_index = bit_index + 1)
        word_for[bit_index] =
          (((bit_index * 17 + word_index * 31 + epoch_id * 97) % 13) < 6);
    end
  endfunction

  always @(posedge rd_clk) begin
    if (!arst_n) begin
      stall_previous = 1'b0;
    end else begin
      if (stall_previous && (!rd_valid || rd_data !== stalled_payload))
        $fatal(1, "read payload/valid changed while stalled");
      stall_previous = rd_valid && !rd_ready;
      stalled_payload = rd_data;
      if (rd_valid && !rd_ready)
        output_stalls = output_stalls + 1;
      if (rd_sync_n && rd_valid && rd_ready) begin
        if (rd_data !== word_for(1, expected)) begin
          $display("expected_low=%h got_low=%h", word_for(1, expected)[63:0], rd_data[63:0]);
          $fatal(1, "466-bit epoch/order mismatch idx=%0d", expected);
        end
        expected = expected + 1;
        received = received + 1;
      end
    end
  end

  task automatic push_word(input [DATA_W-1:0] payload);
    reg completed;
    begin
      @(negedge wr_clk);
      wr_valid = 1'b1;
      wr_data = payload;
      completed = 1'b0;
      while (!completed) begin
        @(posedge wr_clk);
        if (wr_ready && wr_sync_n) begin
          accepted = accepted + 1;
          completed = 1'b1;
        end else if (!wr_ready) begin
          full_stalls = full_stalls + 1;
        end
      end
      @(negedge wr_clk);
      wr_valid = 1'b0;
    end
  endtask

  initial begin
    #1; arst_n = 1'b0;
    #40; arst_n = 1'b1;
    wait (wr_sync_n && rd_sync_n);
    wait (!dut.wr_reset_isolated && !dut.rd_reset_isolated);

    // Fill all 16 entries and hold an unaccepted write behind full.
    for (integer i = 0; i < 16; i = i + 1)
      push_word(word_for(0, i));
    @(negedge wr_clk);
    if (!wr_full || wr_ready)
      $fatal(1, "expected full FIFO/backpressure before reset");
    wr_valid = 1'b1;
    wr_data = word_for(0, 16);
    repeat (3) begin
      @(posedge wr_clk);
      if (wr_ready)
        $fatal(1, "full FIFO accepted pending write");
    end

    // Abort the full/stalled old epoch with a short asynchronous pulse.
    #1.137; arst_n = 1'b0; wr_valid = 1'b0; old_epoch = old_epoch + 1;
    #1ps;
    if (wr_sync_n || rd_sync_n)
      $fatal(1, "asynchronous reset assertion was not captured");
    #40; arst_n = 1'b1;
    wait (wr_sync_n && rd_sync_n);
    wait (!dut.wr_reset_isolated && !dut.rd_reset_isolated);
    if (!rd_empty || rd_valid || rd_count != 0)
      $fatal(1, "old epoch remained visible after reset flush");

    // Replay two pointer-address wraps; hold the first head under backpressure.
    expected = 0;
    received = 0;
    accepted = 0;
    for (integer j = 0; j < 16; j = j + 1)
      push_word(word_for(1, j));
    wait (rd_valid);
    repeat (4) @(posedge rd_clk);
    @(negedge rd_clk);
    rd_ready = 1'b1;
    for (integer k = 16; k < 64; k = k + 1)
      push_word(word_for(1, k));
    wait (received == 64);
    repeat (8) @(posedge rd_clk);
    if (accepted != 64 || expected != 64 || !rd_empty || rd_valid)
      $fatal(1, "final replay/drain counts or empty status incorrect");
    if (full_stalls == 0 || output_stalls < 4)
      $fatal(1, "required full/output backpressure was not exercised");
    $display("GENERIC_FIFO_466_ROUND10_PASS width=466 depth=16 accepted=%0d received=%0d full_stalls=%0d output_stalls=%0d reset_during_full=1 old_epoch_dropped=1", accepted, received, full_stalls, output_stalls);
    $finish;
  end

  initial begin
    #20000;
    $fatal(1, "466-bit Generic AFIFO watchdog");
  end
endmodule
