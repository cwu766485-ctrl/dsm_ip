`timescale 1ns/1ps

module dpd_idle_hold_case #(parameter int TAPS = 1) (output bit done);
  localparam int LANES = 16;
  localparam int WIDTH = 16;
  bit clk;
  bit rst_n;
  always #5 clk = ~clk;

  logic [2:0] active_taps;
  logic signed [TAPS*WIDTH-1:0] c1_re, c1_im, c3_re, c3_im, c5_re, c5_im;
  logic signed [LANES*WIDTH-1:0] in_i, in_q;
  logic [1:0] in_meta;
  logic in_valid, out_ready;
  wire [1:0] in_ready, out_valid;
  wire [1:0] out_meta [2];
  wire signed [LANES*WIDTH-1:0] out_i [2], out_q [2];

`define DPD_PORTS(idx) \
    .clk(clk), .rst_n(rst_n), .active_taps(active_taps), \
    .c1_re(c1_re), .c1_im(c1_im), .c3_re(c3_re), .c3_im(c3_im), \
    .c5_re(c5_re), .c5_im(c5_im), .in_valid(in_valid), .in_ready(in_ready[idx]), \
    .in_meta(in_meta), .in_i_vec(in_i), .in_q_vec(in_q), .out_valid(out_valid[idx]), \
    .out_ready(out_ready), .out_meta(out_meta[idx]), .out_i_vec(out_i[idx]), .out_q_vec(out_q[idx])

  dpd_vector16_memory_poly #(.LANES(LANES), .MAX_TAPS(TAPS), .IDLE_HOLD(0))
    baseline (`DPD_PORTS(0));
  dpd_vector16_memory_poly #(.LANES(LANES), .MAX_TAPS(TAPS), .IDLE_HOLD(1))
    candidate (`DPD_PORTS(1));
`undef DPD_PORTS

  int accepted = 0, emitted = 0, flushed = 0, stalls = 0;
  int baseline_updates = 0, candidate_updates = 0;
  bit waiting;
  logic [31:0] rng = 32'h930cad1f ^ 32'(TAPS);
  function automatic logic [31:0] draw();
    rng ^= rng << 13;
    rng ^= rng >> 17;
    rng ^= rng << 5;
    return rng;
  endfunction

  always @(posedge clk) begin
    if (rst_n) begin
      if ($isunknown({in_ready, out_valid, out_meta[0], out_i[0], out_q[0]}) ||
          {in_ready[1], out_valid[1], out_meta[1], out_i[1], out_q[1]} !==
          {in_ready[0], out_valid[0], out_meta[0], out_i[0], out_q[0]})
        $fatal(1, "DPD mismatch taps=%0d time=%0t", TAPS, $time);
      waiting = in_valid && !in_ready[0];
      if (in_valid && in_ready[0]) accepted++;
      if (out_valid[0] && out_ready) emitted++;
      if (out_valid[0] && !out_ready) stalls++;
      if (baseline.g_lane[0].u_dpd.pipe_ce) baseline_updates++;
      if (candidate.g_lane[0].u_dpd.pipe_ce && candidate.g_lane[0].u_dpd.data_active)
        candidate_updates++;
    end else begin
      waiting = 0;
    end
  end

  task automatic drive(input bit valid, input bit ready, input int cycle);
    @(negedge clk);
    out_ready = ready;
    if (!waiting) begin
      in_valid = valid;
      in_meta = 2'(cycle);
      for (int lane = 0; lane < LANES; lane++) begin
        in_i[lane*WIDTH +: WIDTH] = (cycle % 13 == 0) ? 16'h8000 : 16'(draw());
        in_q[lane*WIDTH +: WIDTH] = (cycle % 17 == 0) ? 16'h7fff : 16'(draw());
      end
      active_taps = 3'(1 + cycle % TAPS);
      for (int tap = 0; tap < TAPS; tap++) begin
        c1_re[tap*WIDTH +: WIDTH] = (cycle % 2 == 0 && tap == 0) ? 16'h4000 : 16'(draw());
        c1_im[tap*WIDTH +: WIDTH] = 16'(draw() & 32'h3fff);
        c3_re[tap*WIDTH +: WIDTH] = 16'(draw());
        c3_im[tap*WIDTH +: WIDTH] = 16'(draw());
        c5_re[tap*WIDTH +: WIDTH] = 16'(draw());
        c5_im[tap*WIDTH +: WIDTH] = 16'(draw());
      end
    end
  endtask

  initial begin
    in_valid = 0;
    out_ready = 0;
    repeat (3) @(negedge clk);
    rst_n = 1;
    for (int i = 0; i < 64; i++) drive(0, i[0], i);
    for (int i = 0; i < 64; i++) drive(1, 1, i);
    for (int i = 0; i < 32; i++) drive(1, 0, i);
    for (int i = 0; i < 32; i++) drive(0, 1, i);
    for (int i = 0; i < 3000; i++) begin
      if (i == 1200) begin
        for (int fill = 0; fill < 4; fill++) drive(1, 1, fill);
        @(negedge clk);
        flushed += accepted - emitted;
        accepted = 0;
        emitted = 0;
        rst_n = 0;
        in_valid = 0;
        repeat (3) @(negedge clk);
        rst_n = 1;
      end
      drive((i % 81 < 30) && (draw() % 10 < 8), draw() % 10 < 7, i);
    end
    for (int i = 0; i < 64; i++) drive(0, 1, i);
    @(negedge clk);
    if (accepted != emitted || emitted < 100 || stalls < 10 || flushed == 0 ||
        candidate_updates >= baseline_updates)
      $fatal(1, "Incomplete coverage taps=%0d accepted=%0d emitted=%0d stalls=%0d flushed=%0d enables=%0d/%0d",
             TAPS, accepted, emitted, stalls, flushed, baseline_updates, candidate_updates);
    $display("V22_DPD_CASE_PASS taps=%0d emitted_after_reset=%0d flushed=%0d stalls=%0d baseline_updates=%0d candidate_updates=%0d",
             TAPS, emitted, flushed, stalls, baseline_updates, candidate_updates);
    done = 1;
  end
endmodule

module tb_dpd_idle_hold;
  wire single_done, multi_done;
  dpd_idle_hold_case #(.TAPS(1)) single_tap(single_done);
  dpd_idle_hold_case #(.TAPS(4)) multi_tap(multi_done);
  initial begin
    wait (single_done && multi_done);
    $display("V22_DPD_IDLE_HOLD_PASS");
    $finish;
  end
  initial begin
    #100000;
    $fatal(1, "V22 test timeout");
  end
endmodule
