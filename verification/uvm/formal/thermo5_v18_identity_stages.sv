`timescale 1ns/1ps

// Same MAX_TAPS=1 datapath as the two Parallel builds, with fixed Q2.14
// identity coefficients. Unconstrained payload, validity and output ready.
module thermo5_v18_identity_stages (
  input wire clk, rst_n, in_valid, out_ready,
  input wire signed [15:0] sample_i, sample_q
);
  wire in_ready, out_valid, saturated;
  dpd_memory_poly_core #(.MAX_TAPS(1)) dut (
    .clk(clk), .rst_n(rst_n), .active_taps(3'd1),
    .c1_re(16'sd16384), .c1_im(16'sd0), .c3_re(16'sd0), .c3_im(16'sd0),
    .c5_re(16'sd0), .c5_im(16'sd0), .i_tap_vec(sample_i), .q_tap_vec(sample_q),
    .in_valid(in_valid), .in_ready(in_ready), .i_out(), .q_out(),
    .out_valid(out_valid), .out_ready(out_ready), .sat_out(saturated)
  );

  function automatic bit in_s16(input logic signed [63:0] value);
    return value == $signed(value[15:0]);
  endfunction

  default clocking cb @(posedge clk); endclocking
  a_stage2_coefficients: assert property (disable iff (!rst_n)
    dut.tap_enable_s2[0] |-> dut.c1_re_s2[0] == 16'sd16384 && dut.c1_im_s2[0] == 0 &&
    dut.c3_re_s2[0] == 0 && dut.c3_im_s2[0] == 0 &&
    dut.c5_re_s2[0] == 0 && dut.c5_im_s2[0] == 0);
  a_stage3_coefficients: assert property (disable iff (!rst_n)
    dut.tap_enable_s3[0] |-> dut.c1_re_s3[0] == 16'sd16384 && dut.c1_im_s3[0] == 0 &&
    dut.c3r_r2_s3[0] == 0 && dut.c3i_r2_s3[0] == 0 &&
    dut.c5_re_s3[0] == 0 && dut.c5_im_s3[0] == 0);
  a_stage4_coefficients: assert property (disable iff (!rst_n)
    dut.tap_enable_s4[0] |-> dut.c1_re_s4[0] == 64'sd16384 && dut.c1_im_s4[0] == 0 &&
    dut.c3r_r2_s4[0] == 0 && dut.c3i_r2_s4[0] == 0 &&
    dut.c5r_r4_s4[0] == 0 && dut.c5i_r4_s4[0] == 0);
  a_stage5_gains: assert property (disable iff (!rst_n)
    dut.tap_enable_s5[0] |-> dut.gain_re_s5[0] == 64'sd16384 && dut.gain_im_s5[0] == 0 &&
    dut.gain_c5_re_s5[0] == 0 && dut.gain_c5_im_s5[0] == 0);
  a_stage6_identity: assert property (disable iff (!rst_n)
    dut.tap_enable_s6[0] |-> dut.gain_re_s6[0] == 64'sd16384 && dut.gain_im_s6[0] == 0);
  a_stage7_products: assert property (disable iff (!rst_n)
    dut.tap_enable_s7[0] |-> dut.i_gi_s7[0] == 0 && dut.q_gi_s7[0] == 0 &&
    in_s16(dut.i_gr_s7[0] >>> 14) && in_s16(dut.q_gr_s7[0] >>> 14));
  a_stage8_terms: assert property (disable iff (!rst_n)
    in_s16(dut.term_i_s8[0]) && in_s16(dut.term_q_s8[0]));
  a_stage9_sums: assert property (disable iff (!rst_n)
    in_s16(dut.sum_i_pair0_s8) && in_s16(dut.sum_q_pair0_s8));
  a_i_clamp_unreachable: assert property (disable iff (!rst_n) !dut.sat_i);
  a_q_clamp_unreachable: assert property (disable iff (!rst_n) !dut.sat_q);
  c_accepted: cover property (disable iff (!rst_n) in_valid && in_ready);
  c_stall: cover property (disable iff (!rst_n) out_valid && !out_ready);
endmodule
