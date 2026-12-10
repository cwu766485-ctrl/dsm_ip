`timescale 1ns/1ps

// 466-bit reset-release skew test for the independent two-domain startup gate.
module tb_thermo5_generic_fifo_466_startup_round10;
  localparam integer DATA_W = 466;
  reg wr_clk = 1'b0;
  reg rd_clk = 1'b0;
  reg wr_arst_n = 1'b0;
  reg rd_arst_n = 1'b0;
  reg wr_valid = 1'b0;
  reg rd_ready = 1'b1;
  reg [DATA_W-1:0] wr_data = '0;
  wire wr_sync_n, rd_sync_n;
  wire wr_ready, wr_full, rd_valid, rd_empty;
  wire [DATA_W-1:0] rd_data;
  wire [4:0] rd_count;
  integer received = 0;
  integer expected = 0;
  integer accepted = 0;

  always #4.000 wr_clk = ~wr_clk;
  always #2.286 rd_clk = ~rd_clk;

  dsm_reset_sync u_wr_reset_sync (
    .clk(wr_clk), .arst_n(wr_arst_n), .srst_n(wr_sync_n)
  );
  dsm_reset_sync u_rd_reset_sync (
    .clk(rd_clk), .arst_n(rd_arst_n), .srst_n(rd_sync_n)
  );
  dsm_async_fifo #(.DATA_W(DATA_W), .ADDR_W(4)) dut (
    .wr_clk(wr_clk), .wr_freeze_n(1'b1), .wr_rst_n(wr_sync_n), .wr_data(wr_data),
    .wr_valid(wr_valid), .wr_ready(wr_ready), .wr_full(wr_full),
    .rd_clk(rd_clk), .rd_rst_n(rd_sync_n), .rd_data(rd_data),
    .rd_valid(rd_valid), .rd_ready(rd_ready), .rd_empty(rd_empty),
    .rd_count(rd_count)
  );

  function automatic [DATA_W-1:0] word_for(input integer index);
    integer bit_index;
    begin
      for (bit_index = 0; bit_index < DATA_W; bit_index = bit_index + 1)
        word_for[bit_index] =
          (((bit_index * 19 + index * 43 + 211) % 17) < 8);
    end
  endfunction

  always @(posedge rd_clk) begin
    if (rd_sync_n && rd_valid && rd_ready) begin
      if (rd_data !== word_for(expected))
        $fatal(1, "startup-skew data/order mismatch index=%0d", expected);
      expected = expected + 1;
      received = received + 1;
    end
  end

  task automatic push_word(input [DATA_W-1:0] payload);
    reg done;
    begin
      @(negedge wr_clk);
      wr_valid = 1'b1;
      wr_data = payload;
      done = 1'b0;
      while (!done) begin
        @(posedge wr_clk);
        if (wr_ready && wr_sync_n) begin
          accepted = accepted + 1;
          done = 1'b1;
        end
      end
      @(negedge wr_clk);
      wr_valid = 1'b0;
    end
  endtask

  initial begin
    #30; wr_arst_n = 1'b1;
    wait (wr_sync_n);
    repeat (12) @(posedge wr_clk);
    if (wr_ready)
      $fatal(1, "write domain opened before read-domain startup");
    wr_valid = 1'b1;
    wr_data = word_for(99);
    repeat (5) begin
      @(posedge wr_clk);
      if (wr_ready)
        $fatal(1, "write handshake escaped while peer reset was held");
    end
    @(negedge wr_clk);
    wr_valid = 1'b0;

    #7; rd_arst_n = 1'b1;
    wait (rd_sync_n && wr_ready);
    if (!rd_empty || rd_valid || rd_count != 0)
      $fatal(1, "FIFO did not start empty after skewed local reset release");
    for (integer i = 0; i < 32; i = i + 1)
      push_word(word_for(i));
    wait (received == 32);
    repeat (8) @(posedge rd_clk);
    if (accepted != 32 || expected != 32 || !rd_empty || rd_valid)
      $fatal(1, "skewed startup replay did not drain cleanly");
    $display("GENERIC_FIFO_466_STARTUP_ROUND10_PASS accepted=%0d received=%0d write_waited_for_read_domain=1", accepted, received);
    $finish;
  end

  initial begin
    #20000;
    $fatal(1, "466-bit Generic AFIFO startup watchdog");
  end
endmodule
