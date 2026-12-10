`timescale 1ns/1ps
`default_nettype none

// Runtime short-reset, full-pipeline stall, abort, and restart regression.
// Unit C1 gain provides an independent transaction-level bit-true oracle.
module tb_dpd_memory_poly_round10_reset;
  localparam int N_REPLAY = 56;
  logic clk = 1'b0;
  logic rst_n = 1'b0;
  logic [2:0] active_taps = 3'd1;
  logic signed [15:0] c1_re = 16'sd16384;
  logic signed [15:0] c1_im = '0;
  logic signed [15:0] c3_re = '0;
  logic signed [15:0] c3_im = '0;
  logic signed [15:0] c5_re = '0;
  logic signed [15:0] c5_im = '0;
  logic signed [15:0] i_in = '0;
  logic signed [15:0] q_in = '0;
  logic in_valid = 1'b0;
  logic out_ready = 1'b0;
  logic random_sink = 1'b0;
  wire in_ready;
  wire signed [15:0] i_out, q_out;
  wire out_valid;
  wire [31:0] sample_count, saturation_count;

  logic signed [15:0] expected_i [0:N_REPLAY-1];
  logic signed [15:0] expected_q [0:N_REPLAY-1];
  integer accepted = 0;
  integer received = 0;
  integer full_stall_cycles = 0;
  integer output_stall_cycles = 0;
  logic hold_active = 1'b0;
  logic signed [15:0] hold_i, hold_q;
  integer lfsr = 32'h5638a9c1;

  always #5 clk = ~clk;

  dpd_memory_poly #(.MAX_TAPS(1), .USE_EXTERNAL_TAPS(1)) dut (
    .clk(clk), .rst_n(rst_n), .active_taps(active_taps),
    .c1_re(c1_re), .c1_im(c1_im), .c3_re(c3_re), .c3_im(c3_im),
    .c5_re(c5_re), .c5_im(c5_im), .i_in(i_in), .q_in(q_in),
    .i_tap_vec(i_in), .q_tap_vec(q_in),
    .in_valid(in_valid), .in_ready(in_ready), .i_out(i_out), .q_out(q_out),
    .out_valid(out_valid), .out_ready(out_ready),
    .sample_count(sample_count), .saturation_count(saturation_count)
  );

  always @(negedge clk) begin
    if (random_sink) begin
      lfsr = (lfsr << 1) ^ (((lfsr >> 31) ^ (lfsr >> 21) ^
                            (lfsr >> 1) ^ lfsr) & 1);
      out_ready = lfsr[1] | lfsr[5];
    end
  end

  // Scoreboard state is aborted by every asynchronous reset edge, including
  // a pulse that occurs wholly between two clk edges.
  always @(negedge rst_n) begin
    accepted = 0;
    received = 0;
    hold_active = 1'b0;
  end

  always @(posedge clk) begin
    if (rst_n) begin
      if (in_valid && in_ready) begin
        if (accepted >= N_REPLAY)
          $fatal(1, "unexpected accepted input after replay end");
        expected_i[accepted] = i_in;
        expected_q[accepted] = q_in;
        accepted = accepted + 1;
      end else if (in_valid && !in_ready) begin
        full_stall_cycles = full_stall_cycles + 1;
      end

      if (out_valid && !out_ready) begin
        output_stall_cycles = output_stall_cycles + 1;
        if (hold_active && (i_out !== hold_i || q_out !== hold_q))
          $fatal(1, "DPD payload changed during output stall");
        hold_active = 1'b1;
        hold_i = i_out;
        hold_q = q_out;
      end else if (out_valid && out_ready) begin
        if (received >= accepted)
          $fatal(1, "DPD produced an output without a current-epoch input");
        if (i_out !== expected_i[received] || q_out !== expected_q[received])
          $fatal(1, "current-epoch replay mismatch n=%0d got=(%0d,%0d) exp=(%0d,%0d)",
                 received, i_out, q_out, expected_i[received], expected_q[received]);
        received = received + 1;
        hold_active = 1'b0;
      end else begin
        hold_active = 1'b0;
      end
    end
  end

  task automatic send_word(input integer n);
    logic signed [15:0] next_i, next_q;
    begin
      next_i = (n * 16'sd1223) - 16'sd733;
      next_q = (n * -16'sd911) + 16'sd271;
      @(negedge clk);
      i_in = next_i;
      q_in = next_q;
      in_valid = 1'b1;
      do @(posedge clk); while (!in_ready);
    end
  endtask

  initial begin : run
    // Startup reset, followed by enough clocks for the local reset protocol.
    repeat (4) @(negedge clk);
    rst_n = 1'b1;
    wait (in_ready === 1'b1);

    // Fill the eleven-entry elastic pipeline and hold a twelfth beat while full.
    for (int n = 0; n < 11; n++) send_word(n);
    @(negedge clk);
    i_in = 16'sh1234;
    q_in = -16'sh2345;
    in_valid = 1'b1;
    repeat (2) begin
      @(posedge clk);
      #1;
      if (in_ready !== 1'b0 || out_valid !== 1'b1)
        $fatal(1, "pipeline did not hold full/backpressured state");
    end

    // Abort between clock edges. Outputs must isolate immediately, and the
    // captured request must keep them isolated until functional state is flushed.
    @(negedge clk);
    #2 rst_n = 1'b0;
    in_valid = 1'b0;
    #1;
    if (out_valid !== 1'b0 ||
        i_out !== 16'sd0 || q_out !== 16'sd0 ||
        sample_count !== 32'd0 || saturation_count !== 32'd0)
      $fatal(1, "asynchronous abort did not isolate outputs immediately");
    #1 rst_n = 1'b1;
    #1;
    if (out_valid !== 1'b0 || i_out !== 16'sd0 || q_out !== 16'sd0)
      $fatal(1, "short reset request was not held through synchronization");
`ifdef ROUND10_E4
    if (in_ready !== 1'b0)
      $fatal(1, "E4 accepted ingress before synchronized reset flush completed");
`endif
    repeat (4) @(posedge clk);
    #1;
    if (out_valid !== 1'b0)
      $fatal(1, "aborted epoch payload escaped before replay");

    // Current epoch: continuous source with randomized sink stalls, then drain.
    random_sink = 1'b1;
    for (int n = 0; n < N_REPLAY; n++) send_word(n + 101);
    @(negedge clk);
    in_valid = 1'b0;
    random_sink = 1'b0;
    out_ready = 1'b1;
    wait (received == N_REPLAY);
    #1;
    if (accepted != N_REPLAY || output_stall_cycles == 0 || full_stall_cycles == 0)
      $fatal(1, "coverage mismatch accepted=%0d received=%0d full=%0d out_stall=%0d",
             accepted, received, full_stall_cycles, output_stall_cycles);
    $display("DPD_ROUND10_RESET_REPLAY_PASS accepted=%0d received=%0d full_stalls=%0d output_stalls=%0d",
             accepted, received, full_stall_cycles, output_stall_cycles);
    $finish;
  end

  initial begin
    #200000;
    $fatal(1, "DPD Round 10 reset/replay timeout");
  end
endmodule

`default_nettype wire
