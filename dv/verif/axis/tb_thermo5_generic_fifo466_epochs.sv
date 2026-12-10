`timescale 1ns/1ps

// Transaction-level qualification of the production 466-bit x 16 AFIFO.
// The scoreboard tracks accepted writes independently of the FIFO pointers.
module tb_thermo5_generic_fifo466_epochs;
  logic wc = 1'b0;
  logic rc = 1'b0;
  logic arst_n = 1'b0;
  logic wvalid = 1'b0;
  logic rready = 1'b0;
  logic reader_run = 1'b0;
  logic [465:0] wdata = '0;
  wire wr_n, rd_n, wready, full, rvalid, empty;
  wire [465:0] rdata;
  wire [4:0] rd_count;

  logic [465:0] expected[$];
  integer accepted = 0;
  integer received = 0;
  integer epoch = 0;
  integer rc_cycle = 0;
  integer full_seen = 0;
  integer write_wrap_seen = 0;
  integer read_wrap_seen = 0;

  always #4.000 wc = ~wc;
  always #2.286 rc = ~rc;

  dsm_reset_sync u_wr_reset (.clk(wc), .arst_n(arst_n), .srst_n(wr_n));
  dsm_reset_sync u_rd_reset (.clk(rc), .arst_n(arst_n), .srst_n(rd_n));

  dsm_async_fifo #(.DATA_W(466), .ADDR_W(4)) dut (
    .wr_clk(wc), .wr_rst_n(wr_n), .wr_data(wdata), .wr_valid(wvalid),
    .wr_ready(wready), .wr_full(full), .rd_clk(rc), .rd_rst_n(rd_n),
    .rd_data(rdata), .rd_valid(rvalid), .rd_ready(rready),
    .rd_empty(empty), .rd_count(rd_count)
  );

  function automatic logic [465:0] make_word(input integer e, input integer n);
    logic [465:0] value;
    logic [31:0] salt;
    begin
      value = '0;
      for (int k = 0; k < 14; k++) begin
        salt = 32'h6d2b79f5 ^ (e * 32'h01020409) ^ (n * 32'h9e3779b9) ^ k;
        value[k*32 +: 32] = {salt[14:0], salt[31:15]} ^ (32'h10203041 * (k + 1));
      end
      value[465:448] = (18'h2a35d ^ (e << 7) ^ n);
      return value;
    end
  endfunction

  // Delay scoreboard updates across coincident asynchronous clock edges so a
  // same-time accepted write is enqueued before a same-time read is checked.
  always @(posedge wc) begin : score_write
    logic take;
    logic [465:0] sample;
    take = wr_n && wvalid && wready;
    sample = wdata;
    if (wr_n && full) full_seen <= full_seen + 1;
    if (wr_n && wvalid && wready && dut.wr_bin_q[3:0] == 4'hf)
      write_wrap_seen <= write_wrap_seen + 1;
    if (take) begin
      #1ps;
      expected.push_back(sample);
      accepted <= accepted + 1;
    end
  end

  always @(posedge rc) begin : score_read
    logic take;
    logic [465:0] sample;
    take = rd_n && rvalid && rready;
    sample = rdata;
    rc_cycle <= rc_cycle + 1;
    if (take && dut.rd_bin_q[3:0] == 4'hf)
      read_wrap_seen <= read_wrap_seen + 1;
    if (take) begin
      #2ps;
      if (expected.size() == 0)
        $fatal(1, "read with no current-epoch accepted write epoch=%0d", epoch);
      if (sample !== expected[0])
        $fatal(1, "466-bit data/order/provenance mismatch epoch=%0d index=%0d", epoch, received);
      void'(expected.pop_front());
      received <= received + 1;
    end
  end

  always @(negedge rc) begin
    if (!reader_run || !rd_n) rready <= 1'b0;
    else rready <= ((rc_cycle % 7) != 1) && ((rc_cycle % 13) != 5);
  end

  task automatic push(input logic [465:0] value);
    begin
      @(negedge wc);
      wdata = value;
      wvalid = 1'b1;
      do @(posedge wc); while (!(wr_n && wready));
      @(negedge wc);
      wvalid = 1'b0;
    end
  endtask

  task automatic restart_reset;
    begin
      #1.137 arst_n = 1'b0;
      wvalid = 1'b0;
      reader_run = 1'b0;
      rready = 1'b0;
      epoch = epoch + 1;
      expected.delete();
      #35.000 arst_n = 1'b1;
      wait (wr_n && rd_n);
      repeat (2) @(posedge rc);
      if (!empty || rvalid || rd_count != 0)
        $fatal(1, "FIFO did not flush on epoch reset epoch=%0d", epoch);
    end
  endtask

  initial begin : stimulus
    #20.000 arst_n = 1'b1;
    wait (wr_n && rd_n);

    // Fill to capacity, prove blocked-write behavior, then abort while full.
    for (int i = 0; i < 16; i++) push(make_word(epoch, i));
    @(negedge wc);
    if (!full || wready) $fatal(1, "466-bit FIFO did not assert full at depth 16");
    wvalid = 1'b1;
    wdata = make_word(epoch, 16);
    repeat (3) begin
      @(posedge wc);
      if (wready) $fatal(1, "write accepted while FIFO full");
    end
    restart_reset();

    // More than four complete wraps with independent read stalls.
    reader_run = 1'b1;
    for (int i = 0; i < 64; i++) push(make_word(epoch, i));
    wait (received == 64);
    repeat (8) @(posedge rc);
    if (expected.size() != 0 || !empty || rvalid)
      $fatal(1, "post-wrap FIFO did not drain completely");

    // Abort queued partial traffic; replay a new epoch under backpressure.
    reader_run = 1'b0;
    for (int i = 0; i < 7; i++) push(make_word(epoch, i + 100));
    restart_reset();
    reader_run = 1'b1;
    for (int i = 0; i < 48; i++) push(make_word(epoch, i + 200));
    wait (received == 112);
    repeat (8) @(posedge rc);
    if (expected.size() != 0 || !empty || rvalid)
      $fatal(1, "restart replay did not drain completely");
    if (write_wrap_seen < 4 || read_wrap_seen < 4)
      $fatal(1, "wrap coverage missing writes=%0d reads=%0d", write_wrap_seen, read_wrap_seen);
    $display("GENERIC_AFIFO466_EPOCH_PASS width=466 depth=16 full_reset=PASS blocked_write=PASS write_wraps=%0d read_wraps=%0d ordered_current_epoch_words=%0d restart_flush=PASS stalled_read=PASS", write_wrap_seen, read_wrap_seen, received);
    $finish;
  end

  initial begin
    #20000;
    $fatal(1, "466-bit AFIFO watchdog expired");
  end
endmodule
