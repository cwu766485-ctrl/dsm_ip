`timescale 1ns/1ps
`default_nettype none
// Cycle-accurate random-stimulus miters: Round 15 refactored RTL vs the
// Round 13 audited RTL (modules renamed with an __orig suffix by the runner).
// Every output (and selected internal observers) is compared with !== on
// every clock edge, across several parameterizations, with random reset
// pulses, enable toggling, valid/ready, and illegal inputs.

package eq_pkg;
  int unsigned errors = 0;
  int unsigned checks = 0;
  function automatic void cmp(string what, logic [4095:0] a, logic [4095:0] b);
    checks++;
    if (a !== b) begin
      errors++;
      if (errors <= 20) $display("EQUIV_MISMATCH %s @%0t", what, $time);
    end
  endfunction
  function automatic logic [4095:0] rnd();
    logic [4095:0] v;
    for (int i = 0; i < 128; i++) v[i*32 +: 32] = $urandom;
    return v;
  endfunction
endpackage
import eq_pkg::*;

module miter_dpd #(parameter int MAX_TAPS = 4, parameter int EXT = 0) (input wire logic clk);
  logic rst_n = 0; logic [2:0] taps; logic signed [MAX_TAPS*16-1:0] c[6];
  logic signed [15:0] i_in, q_in; logic signed [MAX_TAPS*16-1:0] it, qt;
  logic in_valid, out_ready;
  wire a_rdy, b_rdy, a_v, b_v; wire signed [15:0] a_i, b_i, a_q, b_q;
  wire [31:0] a_sc, b_sc, a_sat, b_sat;
  dpd_memory_poly #(.MAX_TAPS(MAX_TAPS), .USE_EXTERNAL_TAPS(EXT)) n (
    .clk, .rst_n, .active_taps(taps), .c1_re(c[0]), .c1_im(c[1]), .c3_re(c[2]), .c3_im(c[3]),
    .c5_re(c[4]), .c5_im(c[5]), .i_in, .q_in, .i_tap_vec(it), .q_tap_vec(qt), .in_valid,
    .in_ready(a_rdy), .i_out(a_i), .q_out(a_q), .out_valid(a_v), .out_ready,
    .sample_count(a_sc), .saturation_count(a_sat));
  dpd_memory_poly__orig #(.MAX_TAPS(MAX_TAPS), .USE_EXTERNAL_TAPS(EXT)) o (
    .clk, .rst_n, .active_taps(taps), .c1_re(c[0]), .c1_im(c[1]), .c3_re(c[2]), .c3_im(c[3]),
    .c5_re(c[4]), .c5_im(c[5]), .i_in, .q_in, .i_tap_vec(it), .q_tap_vec(qt), .in_valid,
    .in_ready(b_rdy), .i_out(b_i), .q_out(b_q), .out_valid(b_v), .out_ready,
    .sample_count(b_sc), .saturation_count(b_sat));
  always @(negedge clk) begin
    logic [4095:0] r; r = rnd();
    rst_n <= ($urandom_range(0, 999) != 0) && ($time > 40);
    taps <= ($urandom_range(0, 9) == 0) ? r[2:0] : 3'(MAX_TAPS);
    for (int k = 0; k < 6; k++) c[k] <= ($urandom_range(0, 1) ? rnd() : '0);
    if ($urandom_range(0, 1)) c[0] <= {MAX_TAPS{16'sd16384}};
    {i_in, q_in} <= r[31:0]; it <= r[100 +: MAX_TAPS*16]; qt <= r[700 +: MAX_TAPS*16];
    in_valid <= r[1000]; out_ready <= r[1001] | r[1002];
  end
  always @(posedge clk) begin
    cmp($sformatf("dpd%0d/%0d.rdy", MAX_TAPS, EXT), a_rdy, b_rdy);
    cmp($sformatf("dpd%0d/%0d.v", MAX_TAPS, EXT), a_v, b_v);
    cmp($sformatf("dpd%0d/%0d.iq", MAX_TAPS, EXT), {a_i, a_q}, {b_i, b_q});
    cmp($sformatf("dpd%0d/%0d.cnt", MAX_TAPS, EXT), {a_sc, a_sat}, {b_sc, b_sat});
  end
  int act=0, sat=0; always @(posedge clk) begin if (a_v && out_ready) act++; if (n.u_core.sat_out && a_v) sat++; end
  final $display("ACT dpd%0d/%0d out=%0d sat=%0d", MAX_TAPS, EXT, act, sat);
endmodule

module miter_vec #(parameter int MAX_TAPS = 1) (input wire logic clk);
  logic rst_n = 0; logic [2:0] taps; logic signed [MAX_TAPS*16-1:0] c[6];
  logic in_valid, out_ready; logic [1:0] meta; logic signed [255:0] iv, qv;
  wire a_rdy, b_rdy, a_v, b_v; wire [1:0] a_m, b_m; wire signed [255:0] a_i, b_i, a_q, b_q;
  dpd_vector16_memory_poly #(.MAX_TAPS(MAX_TAPS)) n (.clk, .rst_n, .active_taps(taps),
    .c1_re(c[0]), .c1_im(c[1]), .c3_re(c[2]), .c3_im(c[3]), .c5_re(c[4]), .c5_im(c[5]),
    .in_valid, .in_ready(a_rdy), .in_meta(meta), .in_i_vec(iv), .in_q_vec(qv),
    .out_valid(a_v), .out_ready, .out_meta(a_m), .out_i_vec(a_i), .out_q_vec(a_q));
  dpd_vector16_memory_poly__orig #(.MAX_TAPS(MAX_TAPS)) o (.clk, .rst_n, .active_taps(taps),
    .c1_re(c[0]), .c1_im(c[1]), .c3_re(c[2]), .c3_im(c[3]), .c5_re(c[4]), .c5_im(c[5]),
    .in_valid, .in_ready(b_rdy), .in_meta(meta), .in_i_vec(iv), .in_q_vec(qv),
    .out_valid(b_v), .out_ready, .out_meta(b_m), .out_i_vec(b_i), .out_q_vec(b_q));
  always @(negedge clk) begin
    logic [4095:0] r; r = rnd();
    rst_n <= ($urandom_range(0, 999) != 0) && ($time > 40);
    taps <= ($urandom_range(0, 9) == 0) ? r[2:0] : 3'(MAX_TAPS);
    for (int k = 0; k < 6; k++) c[k] <= ($urandom_range(0, 1) ? rnd() : '0);
    if ($urandom_range(0, 1)) c[0] <= {MAX_TAPS{16'sd16384}};
    iv <= r[255:0]; qv <= r[511:256]; meta <= r[513:512];
    in_valid <= r[600]; out_ready <= r[601] | r[602];
  end
  always @(posedge clk) begin
    cmp($sformatf("vec%0d.ctl", MAX_TAPS), {a_rdy, a_v, a_m}, {b_rdy, b_v, b_m});
    cmp($sformatf("vec%0d.iq", MAX_TAPS), {a_i, a_q}, {b_i, b_q});
  end
  int act=0; always @(posedge clk) if (a_v && out_ready) act++;
  final $display("ACT vec%0d out=%0d", MAX_TAPS, act);
endmodule

module miter_tid #(parameter bit PAIR = 0) (input wire logic clk);
  logic rst_n = 0; logic in_valid, gt_ready; logic signed [511:0] iv, qv;
  wire a_rdy, b_rdy, a_v, b_v; wire [63:0] a_d, b_d;
  tid32_cartesian_ef2_fs4_gt_tx #(.PAIR_LOOKAHEAD(PAIR)) n (.clk, .rst_n, .in_valid,
    .in_ready(a_rdy), .in_i_poly_vec(iv), .in_q_poly_vec(qv), .gt_valid(a_v), .gt_ready, .gt_data(a_d));
  tid32_cartesian_ef2_fs4_gt_tx__orig #(.PAIR_LOOKAHEAD(PAIR)) o (.clk, .rst_n, .in_valid,
    .in_ready(b_rdy), .in_i_poly_vec(iv), .in_q_poly_vec(qv), .gt_valid(b_v), .gt_ready, .gt_data(b_d));
  always @(negedge clk) begin
    logic [4095:0] r; r = rnd();
    rst_n <= ($urandom_range(0, 999) != 0) && ($time > 40);
    iv <= r[511:0]; qv <= r[1023:512];
    // Occasionally drive full-scale words to reach state saturation.
    if (r[2000]) begin iv <= {32{r[2001] ? 16'sh7fff : 16'sh8000}}; qv <= {32{r[2002] ? 16'sh7fff : 16'sh8000}}; end
    in_valid <= r[1500]; gt_ready <= r[1501] | r[1502];
  end
  always @(posedge clk) begin
    cmp($sformatf("tid%0d.out", PAIR), {a_rdy, a_v, a_d}, {b_rdy, b_v, b_d});
    cmp($sformatf("tid%0d.state", PAIR), {n.err1_i_q, n.err2_i_q, n.err1_q_q, n.err2_q_q},
        {o.err1_i_q, o.err2_i_q, o.err1_q_q, o.err2_q_q});
    cmp($sformatf("tid%0d.obs", PAIR),
        {n.arithmetic_no_wrap_comb, n.arithmetic_bounds_comb, n.clamp_positive_comb, n.clamp_negative_comb, n.raw_word_comb},
        {o.arithmetic_no_wrap_comb, o.arithmetic_bounds_comb, o.clamp_positive_comb, o.clamp_negative_comb, o.raw_word_comb});
  end
  int act=0, clamp=0; always @(posedge clk) begin if (a_v && gt_ready) act++; if (n.clamp_positive_comb|n.clamp_negative_comb) clamp++; end
  final $display("ACT tid%0d out=%0d clamp=%0d", PAIR, act, clamp);
endmodule

module miter_gain #(parameter bit HOLD = 0) (input wire logic clk);
  logic rst_n = 0; logic en, in_valid, fs, fe, out_ready; logic signed [15:0] g; logic signed [127:0] iv, qv;
  wire a_rdy, b_rdy, a_v, b_v, a_fs, b_fs, a_fe, b_fe; wire signed [127:0] a_i, b_i, a_q, b_q;
  dsm_frame_gain_vector #(.HOLD_STATE_ON_DISABLE(HOLD)) n (.clk, .rst_n, .enable(en), .in_valid,
    .in_ready(a_rdy), .in_frame_start(fs), .in_frame_end(fe), .in_frame_gain(g), .in_i_vec(iv), .in_q_vec(qv),
    .out_valid(a_v), .out_frame_start(a_fs), .out_frame_end(a_fe), .out_ready, .out_i_vec(a_i), .out_q_vec(a_q));
  dsm_frame_gain_vector__orig #(.HOLD_STATE_ON_DISABLE(HOLD)) o (.clk, .rst_n, .enable(en), .in_valid,
    .in_ready(b_rdy), .in_frame_start(fs), .in_frame_end(fe), .in_frame_gain(g), .in_i_vec(iv), .in_q_vec(qv),
    .out_valid(b_v), .out_frame_start(b_fs), .out_frame_end(b_fe), .out_ready, .out_i_vec(b_i), .out_q_vec(b_q));
  always @(negedge clk) begin
    logic [4095:0] r; r = rnd();
    rst_n <= ($urandom_range(0, 499) != 0) && ($time > 40);
    en <= ($urandom_range(0, 49) != 0);
    in_valid <= r[0]; fs <= r[1] & r[2]; fe <= r[3] & r[4]; out_ready <= r[5] | r[6];
    g <= r[47:32]; iv <= r[300 +: 128]; qv <= r[500 +: 128];
  end
  always @(posedge clk) begin
    cmp($sformatf("gain%0d.ctl", HOLD), {a_rdy, a_v, a_fs, a_fe}, {b_rdy, b_v, b_fs, b_fe});
    cmp($sformatf("gain%0d.iq", HOLD), {a_i, a_q}, {b_i, b_q});
  end
  int act=0; always @(posedge clk) if (a_v && out_ready) act++;
  final $display("ACT gain%0d out=%0d", HOLD, act);
endmodule

module miter_interp #(parameter bit APPEND = 0, parameter bit HOLD = 0) (input wire logic clk);
  logic rst_n = 0; logic en, in_valid, fs, fe, tl, out_ready; logic signed [127:0] iv, qv;
  wire a_rdy, b_rdy, a_v, b_v, a_fs, b_fs, a_fe, b_fe, a_t, b_t; wire signed [255:0] a_i, b_i, a_q, b_q;
  dsm_interp_x2_centered_cubic_vector #(.APPEND_TAIL_VECTOR(APPEND), .HOLD_STATE_ON_DISABLE(HOLD)) n (
    .clk, .rst_n, .enable(en), .in_valid, .in_ready(a_rdy), .in_frame_start(fs), .in_frame_end(fe),
    .in_tail(tl), .in_i_vec(iv), .in_q_vec(qv), .out_valid(a_v), .out_frame_start(a_fs),
    .out_frame_end(a_fe), .out_tail(a_t), .out_ready, .out_i_vec(a_i), .out_q_vec(a_q));
  dsm_interp_x2_centered_cubic_vector__orig #(.APPEND_TAIL_VECTOR(APPEND), .HOLD_STATE_ON_DISABLE(HOLD)) o (
    .clk, .rst_n, .enable(en), .in_valid, .in_ready(b_rdy), .in_frame_start(fs), .in_frame_end(fe),
    .in_tail(tl), .in_i_vec(iv), .in_q_vec(qv), .out_valid(b_v), .out_frame_start(b_fs),
    .out_frame_end(b_fe), .out_tail(b_t), .out_ready, .out_i_vec(b_i), .out_q_vec(b_q));
  always @(negedge clk) begin
    logic [4095:0] r; r = rnd();
    rst_n <= ($urandom_range(0, 499) != 0) && ($time > 40);
    en <= ($urandom_range(0, 49) != 0);
    in_valid <= r[0]; fs <= r[1] & r[2] & r[3]; fe <= r[4] & r[5] & r[6];
    tl <= r[7] & r[8] & r[9]; out_ready <= r[10] | r[11];
    iv <= r[300 +: 128]; qv <= r[500 +: 128];
  end
  always @(posedge clk) begin
    cmp($sformatf("interp%0d%0d.ctl", APPEND, HOLD), {a_rdy, a_v, a_fs, a_fe, a_t}, {b_rdy, b_v, b_fs, b_fe, b_t});
    cmp($sformatf("interp%0d%0d.iq", APPEND, HOLD), {a_i, a_q}, {b_i, b_q});
  end
  int act=0, tails=0; always @(posedge clk) begin if (a_v && out_ready) act++; if (a_t && out_ready) tails++; end
  final $display("ACT interp%0d%0d out=%0d tails=%0d", APPEND, HOLD, act, tails);
endmodule

module miter_cdc (input wire logic sclk, input wire logic cclk);
  logic s_rst = 0, c_rst = 0; logic tv, fs, tl, en, drain, cready; logic signed [223:0] iv, qv; logic signed [15:0] g;
  wire a_tr, b_tr, a_ff, b_ff, a_cv, b_cv, a_e, b_e, a_fs, b_fs, a_fe, b_fe, a_u, b_u, a_p, b_p;
  wire signed [127:0] a_i, b_i, a_q, b_q; wire signed [15:0] a_g, b_g;
  dsm_axis14_to_core8_cdc n (.s_axis_aclk(sclk), .s_axis_aresetn(s_rst), .s_axis_tvalid(tv), .s_axis_tready(a_tr),
    .s_axis_i_vec(iv), .s_axis_q_vec(qv), .s_axis_tuser_frame_start(fs), .s_axis_tlast(tl),
    .s_axis_tuser_frame_gain(g), .s_axis_fifo_full(a_ff), .core_clk(cclk), .core_aresetn(c_rst),
    .core_enable(en), .core_drain(drain), .core_valid(a_cv), .core_data_empty(a_e), .core_ready(cready),
    .core_i_vec(a_i), .core_q_vec(a_q), .core_frame_start(a_fs), .core_frame_end(a_fe),
    .core_frame_gain(a_g), .core_underflow(a_u), .core_protocol_error(a_p));
  dsm_axis14_to_core8_cdc__orig o (.s_axis_aclk(sclk), .s_axis_aresetn(s_rst), .s_axis_tvalid(tv), .s_axis_tready(b_tr),
    .s_axis_i_vec(iv), .s_axis_q_vec(qv), .s_axis_tuser_frame_start(fs), .s_axis_tlast(tl),
    .s_axis_tuser_frame_gain(g), .s_axis_fifo_full(b_ff), .core_clk(cclk), .core_aresetn(c_rst),
    .core_enable(en), .core_drain(drain), .core_valid(b_cv), .core_data_empty(b_e), .core_ready(cready),
    .core_i_vec(b_i), .core_q_vec(b_q), .core_frame_start(b_fs), .core_frame_end(b_fe),
    .core_frame_gain(b_g), .core_underflow(b_u), .core_protocol_error(b_p));
  int beat = 0;
  logic rst_req = 0;
  // Reset episode counter: 40..29 source idle before reset, 28..25 reset
  // asserted (both domains), 24..1 source idle after reset, 0 running.
  // Entering and leaving the shared reset with the source idle keeps the
  // source beat phase aligned with the gearbox residual. TLAST obeys the
  // frame-end contract (fourth beat of a 56-sample group); frame starts are
  // mostly aligned with rare misaligned (protocol-error) starts.
  int episode = 28;
  int accepted = 0;  // beats accepted since the last reset (sampled at the handshake edge)
  always @(posedge sclk) begin
    if (!s_rst || (episode != 0 && episode <= 28)) accepted <= 0;
    else if (tv && a_tr) accepted <= accepted + 1;
  end
  always @(negedge sclk) begin
    logic [4095:0] r;
    int next;  // index of the beat presented now
    r = rnd();
    if (episode == 0 && $urandom_range(0, 1999) == 0) episode = 40;
    else if (episode > 0) episode--;
    rst_req <= !(episode <= 28 && episode >= 25);
    s_rst <= rst_req;
    // The presented beat's index is the number of beats already accepted.
    next = (!s_rst || (episode != 0 && episode <= 28)) ? 0 : accepted;
    beat <= next;
    tv <= (episode == 0) && (r[0] | r[1]);
    fs <= ((next % 4) == 0 && r[2] && r[3]) || (r[4] & r[5] & r[6] & r[7] & r[8]);
    tl <= ((next % 32) == 31) || (((next % 4) == 3) && r[9] && r[10] && r[11]);
    iv <= r[300 +: 224]; qv <= r[600 +: 224]; g <= r[900 +: 16];
  end
  always @(negedge cclk) begin
    logic [4095:0] r; r = rnd();
    c_rst <= rst_req;
    en <= ($urandom_range(0, 99) != 0); drain <= r[0] & r[1]; cready <= r[2] | r[3];
  end
  always @(posedge sclk) cmp("cdc.src", {a_tr, a_ff}, {b_tr, b_ff});
  always @(posedge cclk) begin
    cmp("cdc.ctl", {a_cv, a_e, a_fs, a_fe, a_u, a_p, a_g}, {b_cv, b_e, b_fs, b_fe, b_u, b_p, b_g});
    cmp("cdc.iq", {a_i, a_q}, {b_i, b_q});
  end
  int act=0, ends=0, perr=0; always @(posedge cclk) begin if (a_cv && cready) act++; if (a_cv && cready && a_fe) ends++; if (a_p) perr++; end
  final $display("ACT cdc out=%0d frame_ends=%0d protocol_error_cycles=%0d", act, ends, perr);
endmodule

module tb_thermo5_round15_refactor_equiv;
  logic clk = 0, sclk = 0, cclk = 0;
  always #5 clk = ~clk;
  always #4 sclk = ~sclk;      // 125 MHz source
  always #2.2857 cclk = ~cclk; // 218.75 MHz core
  miter_dpd #(1, 0) d10 (clk); miter_dpd #(1, 1) d11 (clk);
  miter_dpd #(2, 0) d20 (clk); miter_dpd #(2, 1) d21 (clk);
  miter_dpd #(3, 0) d30 (clk); miter_dpd #(4, 0) d40 (clk); miter_dpd #(4, 1) d41 (clk);
  miter_vec #(1) v1 (clk); miter_vec #(2) v2 (clk); miter_vec #(4) v4 (clk);
  miter_tid #(0) t0 (clk); miter_tid #(1) t1 (clk);
  miter_gain #(0) g0 (clk); miter_gain #(1) g1 (clk);
  miter_interp #(0, 0) i00 (clk); miter_interp #(0, 1) i01 (clk);
  miter_interp #(1, 0) i10 (clk); miter_interp #(1, 1) i11 (clk);
  miter_cdc c0 (sclk, cclk);
  initial begin
    int cycles = 200000;
    void'($value$plusargs("CYCLES=%d", cycles));
    repeat (cycles) @(posedge clk);
    $display("EQUIV_SUMMARY checks=%0d mismatches=%0d", checks, errors);
    if (errors == 0) $display("THERMO5_RTL_REFACTOR_EQUIV_PASS");
    else $display("THERMO5_RTL_REFACTOR_EQUIV_FAIL");
    $finish;
  end
endmodule
`default_nettype wire
