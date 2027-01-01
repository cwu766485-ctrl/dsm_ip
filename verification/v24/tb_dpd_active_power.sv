`timescale 1ns/1ps

module dpd_active_power_case #(parameter int TAPS = 1) (output bit done);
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
  wire [7:0] in_ready, out_valid;
  wire [1:0] out_meta [8];
  wire signed [LANES*WIDTH-1:0] out_i [8], out_q [8];

`define DPD_PORTS(idx) \
    .clk(clk), .rst_n(rst_n), .active_taps(active_taps), \
    .c1_re(c1_re), .c1_im(c1_im), .c3_re(c3_re), .c3_im(c3_im), \
    .c5_re(c5_re), .c5_im(c5_im), .in_valid(in_valid), .in_ready(in_ready[idx]), \
    .in_meta(in_meta), .in_i_vec(in_i), .in_q_vec(in_q), .out_valid(out_valid[idx]), \
    .out_ready(out_ready), .out_meta(out_meta[idx]), .out_i_vec(out_i[idx]), .out_q_vec(out_q[idx])

  wire [LANES-1:0] saturated [8];
  for (genvar mode = 0; mode < 8; mode++) begin : g_mode
    dpd_vector16_memory_poly #(
      .LANES(LANES), .MAX_TAPS(TAPS), .IDLE_HOLD(1), .ACTIVE_POWER(3'(mode))
    ) dut (`DPD_PORTS(mode));
    for (genvar lane = 0; lane < LANES; lane++) begin : g_sat
      assign saturated[mode][lane] = dut.g_lane[lane].u_dpd.sat_out;
    end
  end
`undef DPD_PORTS

  int accepted = 0, emitted = 0, flushed = 0, stalls = 0;
  int profiles [8];
  int tap_counts [TAPS+1];
  int history_reactivations = 0;
  int prev_taps = 0;
  int profile;
  int near_identity_counts [10];
  int near_identity;
  int tap_s7_opportunities [TAPS], tap_s7_holds [TAPS];
  // Report possible register-update suppression by history tap. Sampling
  // enable and occupied stages here matches the S7 clock-enable condition.
  for (genvar tap = 1; tap < TAPS; tap++) begin : g_hold_count
    always @(posedge clk) begin
      if (rst_n && g_mode[0].dut.g_lane[0].u_dpd.pipe_ce &&
          g_mode[0].dut.g_lane[0].u_dpd.data_active) begin
        tap_s7_opportunities[tap]++;
        if (!g_mode[0].dut.g_lane[0].u_dpd.tap_enable_s6[tap])
          tap_s7_holds[tap]++;
      end
    end
  end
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
      if ($isunknown({in_ready[0], out_valid[0], out_meta[0], out_i[0], out_q[0], saturated[0]}))
        $fatal(1, "Unknown baseline output taps=%0d time=%0t", TAPS, $time);
      for (int mode = 1; mode < 8; mode++) begin
        if ({in_ready[mode], out_valid[mode], out_meta[mode], out_i[mode], out_q[mode], saturated[mode]} !==
            {in_ready[0], out_valid[0], out_meta[0], out_i[0], out_q[0], saturated[0]})
          $fatal(1, "DPD mismatch taps=%0d mode=%0d time=%0t", TAPS, mode, $time);
      end
      waiting = in_valid && !in_ready[0];
      if (in_valid && in_ready[0]) begin
        accepted++;
        profiles[profile]++;
        if (profile == 6) near_identity_counts[near_identity]++;
        tap_counts[int'(active_taps)]++;
        if (active_taps > 1 && prev_taps < active_taps)
          history_reactivations++;
        prev_taps = int'(active_taps);
      end
      if (out_valid[0] && out_ready) emitted++;
      if (out_valid[0] && !out_ready) stalls++;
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
      profile = (cycle / 5) % 8;
      active_taps = 3'(1 + cycle % TAPS);
      for (int tap = 0; tap < TAPS; tap++) begin
        c1_re[tap*WIDTH +: WIDTH] = 16'(draw());
        c1_im[tap*WIDTH +: WIDTH] = 16'(draw());
        c3_re[tap*WIDTH +: WIDTH] = 16'(draw());
        c3_im[tap*WIDTH +: WIDTH] = 16'(draw());
        c5_re[tap*WIDTH +: WIDTH] = 16'(draw());
        c5_im[tap*WIDTH +: WIDTH] = 16'(draw());
      end
      case (profile)
        0: begin  // Single active identity tap; inactive coefficients may be nonzero.
          active_taps = 1;
          c1_re[0 +: WIDTH] = 16'h4000;
          c1_im[0 +: WIDTH] = 0;
          c3_re[0 +: WIDTH] = 0;
          c3_im[0 +: WIDTH] = 0;
          c5_re[0 +: WIDTH] = 0;
          c5_im[0 +: WIDTH] = 0;
        end
        1: begin  // Identity even when extra all-zero taps are active.
          c1_re = (TAPS*WIDTH)'(16'h4000);
          c1_im = 0;
          c3_re = 0;
          c3_im = 0;
          c5_re = 0;
          c5_im = 0;
        end
        2: begin  // Sparse, complex, nonlinear and asymmetric by component.
          c3_im = 0;
          c5_re = 0;
        end
        3: begin  // No nonlinear terms, nonidentity complex gain.
          c3_re = 0;
          c3_im = 0;
          c5_re = 0;
          c5_im = 0;
        end
        4: begin  // Entire coefficient vector is zero.
          c1_re = 0;
          c1_im = 0;
          c3_re = 0;
          c3_im = 0;
          c5_re = 0;
          c5_im = 0;
        end
        5: active_taps = 0;  // No tap contributes, even with arbitrary coefficients.
        6: begin  // Near-identities must never suppress a nonzero contribution.
          c1_re = (TAPS*WIDTH)'(16'h4000);
          c1_im = 0;
          c3_re = 0;
          c3_im = 0;
          c5_re = 0;
          c5_im = 0;
          near_identity = (cycle/40 + cycle) % 10;
          case (near_identity)
            0: c1_im[0 +: WIDTH] = 16'h2000;
            1: c3_re[0 +: WIDTH] = 16'h2000;
            2: c3_im[0 +: WIDTH] = 16'h2000;
            3: c5_re[0 +: WIDTH] = 16'h2000;
            4: c5_im[0 +: WIDTH] = 16'h2000;
            5: begin
              active_taps = 3'(TAPS);
              c1_re[(TAPS-1)*WIDTH +: WIDTH] = 16'h2000;
            end
            6: begin
              active_taps = 1;
              if (TAPS > 1) c1_re[(TAPS-1)*WIDTH +: WIDTH] = 16'h2000;
            end
            7: c1_re[0 +: WIDTH] = 16'h3fff;
            8: c1_re[0 +: WIDTH] = 16'h4001;
            9: active_taps = 0;
          endcase
        end
        default: ;  // Dense randomized nonlinear coefficients.
      endcase
    end
  endtask

  initial begin
    bit drive_valid, drive_ready;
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
      drive_valid = (i % 81 < 30) && (draw() % 10 < 8);
      drive_ready = draw() % 10 < 7;
      drive(drive_valid, drive_ready, i);
    end
    for (int i = 0; i < 64; i++) drive(0, 1, i);
    @(negedge clk);
    if (accepted != emitted || emitted < 100 || stalls < 10 || flushed == 0 ||
        (TAPS > 1 && history_reactivations == 0))
      $fatal(1, "Incomplete coverage taps=%0d accepted=%0d emitted=%0d stalls=%0d flushed=%0d reactivations=%0d",
             TAPS, accepted, emitted, stalls, flushed, history_reactivations);
    foreach (profiles[p]) begin
      if (profiles[p] == 0) $fatal(1, "Missing coefficient profile %0d", p);
      $display("V24_DPD_PROFILE taps=%0d profile=%0d accepted=%0d", TAPS, p, profiles[p]);
    end
    foreach (near_identity_counts[n])
      if (near_identity_counts[n] == 0) $fatal(1, "Missing near-identity case %0d", n);
    foreach (tap_counts[t]) begin
      if (tap_counts[t] == 0) $fatal(1, "Missing active tap count %0d", t);
      $display("V24_DPD_ACTIVE_TAPS taps=%0d active=%0d accepted=%0d", TAPS, t, tap_counts[t]);
    end
    for (int tap = 1; tap < TAPS; tap++) begin
      if (tap_s7_holds[tap] <= 0 || tap_s7_holds[tap] >= tap_s7_opportunities[tap])
        $fatal(1, "Missing active or inactive S7 tap cycles: tap=%0d", tap);
      $display("V24_DPD_TAP_HOLD tap=%0d holds=%0d eligible=%0d",
               tap, tap_s7_holds[tap], tap_s7_opportunities[tap]);
    end
    $display("V24_DPD_CASE_PASS taps=%0d configurations=8 emitted_after_reset=%0d flushed=%0d stalls=%0d reactivations=%0d",
             TAPS, emitted, flushed, stalls, history_reactivations);
    done = 1;
  end
endmodule

module tb_dpd_active_power;
  wire single_done, multi_done;
  dpd_active_power_case #(.TAPS(1)) single_tap(single_done);
  dpd_active_power_case #(.TAPS(4)) multi_tap(multi_done);
  initial begin
    wait (single_done && multi_done);
    $display("V24_DPD_ACTIVE_POWER_PASS");
    $finish;
  end
  initial begin
    #100000;
    $fatal(1, "V24 test timeout");
  end
endmodule
