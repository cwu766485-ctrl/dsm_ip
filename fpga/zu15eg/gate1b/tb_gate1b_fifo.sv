`timescale 1ns/1ps
module tb_gate1b_fifo #(parameter bit USE_XPM = 1'b0);
  bit wr_clk, rd_clk, reset_n;
  always #8 wr_clk = !wr_clk;
  always #4.571 rd_clk = !rd_clk;
  wire wr_rst_n, rd_rst_n;
  dsm_reset_sync write_reset (wr_clk, reset_n, wr_rst_n);
  dsm_reset_sync read_reset (rd_clk, reset_n, rd_rst_n);

  wire wr_ready, wr_full, rd_valid, rd_empty;
  wire [31:0] rd_data;
  bit sending, reading;
  integer sent, received, base, limit, read_ticks;
  wire wr_valid = sending && sent < limit;
  wire [31:0] wr_data = 32'(base + sent);
  wire rd_ready = reading && ((read_ticks % 7) != 3);
  bit saw_full, saw_write_busy, saw_read_busy;
  bit held_valid;
  logic [31:0] held;

  if (USE_XPM) begin : g_xpm
    dsm_xpm_async_fifo #(.DATA_W(32), .ADDR_W(4)) fifo (
      .wr_data_vec(wr_data), .*
    );
    always @(posedge wr_clk) begin
      if (fifo.wr_rst_busy) begin
        saw_write_busy <= 1;
        if (wr_ready) $fatal(1, "Write ready asserted during XPM reset busy");
      end
    end
    always @(posedge rd_clk) begin
      if (fifo.rd_rst_busy) begin
        saw_read_busy <= 1;
        if (rd_valid) $fatal(1, "Read valid asserted during XPM reset busy");
      end
    end
  end else begin : g_generic
    dsm_async_fifo #(.DATA_W(32), .ADDR_W(4)) fifo (.*);
  end

  always @(posedge wr_clk) begin
    if (!wr_rst_n) begin
      sent <= 0;
      saw_full <= 0;
    end else begin
      if (wr_valid && wr_ready) sent <= sent + 1;
      if (wr_full) saw_full <= 1;
    end
  end

  always @(posedge rd_clk) begin
    if (!rd_rst_n) begin
      received <= 0;
      read_ticks <= 0;
      held_valid <= 0;
    end else begin
      read_ticks <= read_ticks + 1;
      if (held_valid && (!rd_valid || rd_data !== held))
        $fatal(1, "FWFT payload changed while the read port was stalled");
      held_valid <= rd_valid && !rd_ready;
      held <= rd_data;
      if (rd_valid && rd_ready) begin
        if (rd_data !== 32'(base + received))
          $fatal(1, "FIFO reordered or leaked data: got %h at read %0d", rd_data, received);
        if (received >= limit) $fatal(1, "Unexpected extra FIFO word");
        received <= received + 1;
      end
    end
  end

  task automatic new_epoch(input int next_base, input int count);
    @(negedge wr_clk);
    sending = 0;
    reading = 0;
    reset_n = 0;
    base = next_base;
    limit = count;
    repeat (16) @(negedge wr_clk);
    reset_n = 1;
    repeat (16) @(negedge wr_clk);
    for (int cycle = 0; cycle < 64 && {rd_empty, rd_valid, wr_ready} !== 3'b101; cycle++)
      @(negedge wr_clk);
    if ({rd_empty, rd_valid, wr_ready} !== 3'b101)
      $fatal(1, "FIFO did not restart empty: empty=%b valid=%b ready=%b reset=%b/%b",
             rd_empty, rd_valid, wr_ready, wr_rst_n, rd_rst_n);
    sending = 1;
  endtask

  initial begin
    new_epoch(100, 80);
    repeat (32) @(negedge wr_clk);
    if (!saw_full || sent == 0 || sent >= limit)
      $fatal(1, "Backpressure did not fill the FIFO");
    @(negedge rd_clk);
    reading = 1;
    wait (received == limit);
    repeat (8) @(negedge rd_clk);
    if (!rd_empty || rd_valid) $fatal(1, "FIFO did not drain");

    new_epoch(300, 8);
    repeat (16) @(negedge wr_clk);
    if (sent != 8 || rd_empty) $fatal(1, "Expected pending words before reset");
    new_epoch(700, 48);
    @(negedge rd_clk);
    reading = 1;
    wait (received == limit);
    repeat (8) @(negedge rd_clk);
    if (!rd_empty || rd_valid) $fatal(1, "Post-reset FIFO did not drain");
    if (USE_XPM && (!saw_write_busy || !saw_read_busy))
      $fatal(1, "Missing XPM reset busy observation");
    $display("GATE1B_FIFO_PASS xpm=%d continuous=80 replay=48", USE_XPM);
    $finish;
  end

  initial begin
    #30000;
    $fatal(1, "FIFO test timeout: sent=%0d received=%0d", sent, received);
  end
endmodule
