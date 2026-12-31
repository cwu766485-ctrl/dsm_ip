`timescale 1ns/1ps
`default_nettype none

//------------------------------------------------------------------------------
// Memory-polynomial DPD datapath for one complex sample stream.
//
// Each tap window is supplied externally through i_tap_vec/q_tap_vec (tap 0 is
// the current sample). dpd_memory_poly wraps this core with the scalar sample
// history and status counters; dpd_vector16_memory_poly supplies packed-word
// tap windows directly. Arithmetic, rounding, saturation, latency and sample
// ordering are those of the original dpd_memory_poly datapath.
//------------------------------------------------------------------------------
module dpd_memory_poly_core #(
  parameter integer W = 16,
  parameter integer COEFF_W = 16,
  parameter integer COEFF_FRAC = 14,
  parameter integer MAX_TAPS = 4,
  parameter integer IDLE_HOLD = 0
) (
  input wire clk,
  input wire rst_n,
  input wire [2:0] active_taps,
  input wire signed [(MAX_TAPS*COEFF_W)-1:0] c1_re,
  input wire signed [(MAX_TAPS*COEFF_W)-1:0] c1_im,
  input wire signed [(MAX_TAPS*COEFF_W)-1:0] c3_re,
  input wire signed [(MAX_TAPS*COEFF_W)-1:0] c3_im,
  input wire signed [(MAX_TAPS*COEFF_W)-1:0] c5_re,
  input wire signed [(MAX_TAPS*COEFF_W)-1:0] c5_im,
  input wire signed [(MAX_TAPS*W)-1:0] i_tap_vec,
  input wire signed [(MAX_TAPS*W)-1:0] q_tap_vec,
  input wire in_valid,
  output wire in_ready,
  output wire signed [W-1:0] i_out,
  output wire signed [W-1:0] q_out,
  output wire out_valid,
  input wire out_ready,
  // Registered-output saturation indication (either I or Q clamped).
  output wire sat_out
);

  localparam integer R_FRAC = W - 1;
  localparam integer MUL_W = 2 * W;
  localparam integer PWR_W = 32;
  localparam integer ACC_W = 64;
  // The gain polynomial is split across the existing s5/s6 boundaries so no
  // single cycle has to reduce all three coefficient terms.  The former s7
  // product-copy stage is reused for the complex products; total latency and
  // arithmetic, rounding, saturation and sample ordering are unchanged.
  localparam integer PIPE_STAGES = 11;
  // Taps [0, PAIR0_TAPS) form the first partial sum; the remainder, present
  // only when MAX_TAPS > 1, form the second.
  localparam integer PAIR0_TAPS = (MAX_TAPS + 1) / 2;

  reg [PIPE_STAGES-1:0] valid_pipe;

  reg signed [W-1:0] i_s0 [0:MAX_TAPS-1];
  reg signed [W-1:0] q_s0 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c1_re_s0 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c1_im_s0 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c3_re_s0 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c3_im_s0 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c5_re_s0 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c5_im_s0 [0:MAX_TAPS-1];
  reg tap_enable_s0 [0:MAX_TAPS-1];

  reg signed [W-1:0] i_s1 [0:MAX_TAPS-1];
  reg signed [W-1:0] q_s1 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c1_re_s1 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c1_im_s1 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c3_re_s1 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c3_im_s1 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c5_re_s1 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c5_im_s1 [0:MAX_TAPS-1];
  reg signed [MUL_W-1:0] i_sq_s1 [0:MAX_TAPS-1];
  reg signed [MUL_W-1:0] q_sq_s1 [0:MAX_TAPS-1];
  reg tap_enable_s1 [0:MAX_TAPS-1];

  reg signed [W-1:0] i_s2 [0:MAX_TAPS-1];
  reg signed [W-1:0] q_s2 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c1_re_s2 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c1_im_s2 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c3_re_s2 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c3_im_s2 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c5_re_s2 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c5_im_s2 [0:MAX_TAPS-1];
  reg signed [PWR_W-1:0] r2_s2 [0:MAX_TAPS-1];
  reg tap_enable_s2 [0:MAX_TAPS-1];

  reg signed [W-1:0] i_s3 [0:MAX_TAPS-1];
  reg signed [W-1:0] q_s3 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c1_re_s3 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c1_im_s3 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c5_re_s3 [0:MAX_TAPS-1];
  reg signed [COEFF_W-1:0] c5_im_s3 [0:MAX_TAPS-1];
  reg signed [ACC_W-1:0] c3r_r2_s3 [0:MAX_TAPS-1];
  reg signed [ACC_W-1:0] c3i_r2_s3 [0:MAX_TAPS-1];
  reg signed [PWR_W-1:0] r4_s3 [0:MAX_TAPS-1];
  reg tap_enable_s3 [0:MAX_TAPS-1];

  reg signed [W-1:0] i_s4 [0:MAX_TAPS-1];
  reg signed [W-1:0] q_s4 [0:MAX_TAPS-1];
  reg signed [ACC_W-1:0] c1_re_s4 [0:MAX_TAPS-1];
  reg signed [ACC_W-1:0] c1_im_s4 [0:MAX_TAPS-1];
  reg signed [ACC_W-1:0] c3r_r2_s4 [0:MAX_TAPS-1];
  reg signed [ACC_W-1:0] c3i_r2_s4 [0:MAX_TAPS-1];
  reg signed [ACC_W-1:0] c5r_r4_s4 [0:MAX_TAPS-1];
  reg signed [ACC_W-1:0] c5i_r4_s4 [0:MAX_TAPS-1];
  reg tap_enable_s4 [0:MAX_TAPS-1];

  reg signed [W-1:0] i_s5 [0:MAX_TAPS-1];
  reg signed [W-1:0] q_s5 [0:MAX_TAPS-1];
  reg signed [ACC_W-1:0] gain_re_s5 [0:MAX_TAPS-1];
  reg signed [ACC_W-1:0] gain_im_s5 [0:MAX_TAPS-1];
  reg signed [ACC_W-1:0] gain_c5_re_s5 [0:MAX_TAPS-1];
  reg signed [ACC_W-1:0] gain_c5_im_s5 [0:MAX_TAPS-1];
  reg tap_enable_s5 [0:MAX_TAPS-1];

  reg signed [W-1:0] i_s6 [0:MAX_TAPS-1];
  reg signed [W-1:0] q_s6 [0:MAX_TAPS-1];
  reg signed [ACC_W-1:0] gain_re_s6 [0:MAX_TAPS-1];
  reg signed [ACC_W-1:0] gain_im_s6 [0:MAX_TAPS-1];
  reg tap_enable_s6 [0:MAX_TAPS-1];

  reg signed [ACC_W-1:0] i_gr_s7 [0:MAX_TAPS-1];
  reg signed [ACC_W-1:0] q_gi_s7 [0:MAX_TAPS-1];
  reg signed [ACC_W-1:0] i_gi_s7 [0:MAX_TAPS-1];
  reg signed [ACC_W-1:0] q_gr_s7 [0:MAX_TAPS-1];
  reg tap_enable_s7 [0:MAX_TAPS-1];

  reg signed [ACC_W-1:0] term_i_s8 [0:MAX_TAPS-1];
  reg signed [ACC_W-1:0] term_q_s8 [0:MAX_TAPS-1];
  reg signed [ACC_W-1:0] sum_i_pair0_s8;
  reg signed [ACC_W-1:0] sum_q_pair0_s8;
  reg signed [ACC_W-1:0] sum_i_pair0_comb;
  reg signed [ACC_W-1:0] sum_q_pair0_comb;
  reg signed [ACC_W-1:0] sum_i_s9;
  reg signed [ACC_W-1:0] sum_q_s9;
  wire signed [(2*PWR_W)-1:0] r4_full_s2 [0:MAX_TAPS-1];

  wire pipe_ce = out_ready | !valid_pipe[PIPE_STAGES-1];
  // An arriving word wakes the data pipeline on its acceptance edge.
  // Drain all occupied stages before holding the wide S0-S7 registers.
  wire data_active = (IDLE_HOLD == 0) || in_valid || (|valid_pipe);
  wire sat_i;
  wire sat_q;
  wire signed [W-1:0] sat_i_val;
  wire signed [W-1:0] sat_q_val;

  assign in_ready = pipe_ce;
  assign out_valid = valid_pipe[PIPE_STAGES-1];
  assign i_out = sat_i_val;
  assign q_out = sat_q_val;
  assign sat_out = sat_i | sat_q;

  function signed [ACC_W-1:0] shift_acc_rfrac;
    input signed [ACC_W-1:0] value;
    begin
      shift_acc_rfrac = value >>> R_FRAC;
    end
  endfunction

  function signed [ACC_W-1:0] shift_acc_coeff;
    input signed [ACC_W-1:0] value;
    begin
      shift_acc_coeff = value >>> COEFF_FRAC;
    end
  endfunction

  genvar product_tap;
  generate
    for (product_tap = 0; product_tap < MAX_TAPS; product_tap = product_tap + 1) begin : g_r4_product
      assign r4_full_s2[product_tap] = r2_s2[product_tap] * r2_s2[product_tap];
    end
  endgenerate

  dpd_sat_signed #(.IN_W(ACC_W), .OUT_W(W)) u_sat_i (
    .din(sum_i_s9), .dout(sat_i_val), .sat(sat_i)
  );
  dpd_sat_signed #(.IN_W(ACC_W), .OUT_W(W)) u_sat_q (
    .din(sum_q_s9), .dout(sat_q_val), .sat(sat_q)
  );

  integer comb_tap;
  always @* begin
    sum_i_pair0_comb = {ACC_W{1'b0}};
    sum_q_pair0_comb = {ACC_W{1'b0}};
    for (comb_tap = 0; comb_tap < PAIR0_TAPS; comb_tap = comb_tap + 1) begin
      sum_i_pair0_comb = sum_i_pair0_comb + term_i_s8[comb_tap];
      sum_q_pair0_comb = sum_q_pair0_comb + term_q_s8[comb_tap];
    end
  end

  // Final two-term reduction. With one tap the second partial sum is
  // identically zero, so it is not built and s9 registers the first sum.
  generate
    if (MAX_TAPS > 1) begin : g_pair1
      reg signed [ACC_W-1:0] sum_i_pair1_s8;
      reg signed [ACC_W-1:0] sum_q_pair1_s8;
      reg signed [ACC_W-1:0] sum_i_pair1_comb;
      reg signed [ACC_W-1:0] sum_q_pair1_comb;
      integer pair1_tap;
      always @* begin
        sum_i_pair1_comb = {ACC_W{1'b0}};
        sum_q_pair1_comb = {ACC_W{1'b0}};
        for (pair1_tap = PAIR0_TAPS; pair1_tap < MAX_TAPS; pair1_tap = pair1_tap + 1) begin
          sum_i_pair1_comb = sum_i_pair1_comb + term_i_s8[pair1_tap];
          sum_q_pair1_comb = sum_q_pair1_comb + term_q_s8[pair1_tap];
        end
      end
      always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
          sum_i_pair1_s8 <= {ACC_W{1'b0}};
          sum_q_pair1_s8 <= {ACC_W{1'b0}};
          sum_i_s9 <= {ACC_W{1'b0}};
          sum_q_s9 <= {ACC_W{1'b0}};
        end else if (pipe_ce) begin
          sum_i_pair1_s8 <= sum_i_pair1_comb;
          sum_q_pair1_s8 <= sum_q_pair1_comb;
          sum_i_s9 <= sum_i_pair0_s8 + sum_i_pair1_s8;
          sum_q_s9 <= sum_q_pair0_s8 + sum_q_pair1_s8;
        end
      end
    end else begin : g_pair0_only
      always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
          sum_i_s9 <= {ACC_W{1'b0}};
          sum_q_s9 <= {ACC_W{1'b0}};
        end else if (pipe_ce) begin
          sum_i_s9 <= sum_i_pair0_s8;
          sum_q_s9 <= sum_q_pair0_s8;
        end
      end
    end
  endgenerate

  integer tap;
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      valid_pipe <= {PIPE_STAGES{1'b0}};
      sum_i_pair0_s8 <= {ACC_W{1'b0}};
      sum_q_pair0_s8 <= {ACC_W{1'b0}};
      for (tap = 0; tap < MAX_TAPS; tap = tap + 1) begin
        tap_enable_s0[tap] <= 1'b0;
        tap_enable_s1[tap] <= 1'b0;
        tap_enable_s2[tap] <= 1'b0;
        tap_enable_s3[tap] <= 1'b0;
        tap_enable_s4[tap] <= 1'b0;
        tap_enable_s5[tap] <= 1'b0;
        tap_enable_s6[tap] <= 1'b0;
        tap_enable_s7[tap] <= 1'b0;
        term_i_s8[tap] <= {ACC_W{1'b0}};
        term_q_s8[tap] <= {ACC_W{1'b0}};
      end
    end else if (pipe_ce) begin
      valid_pipe <= {valid_pipe[PIPE_STAGES-2:0], in_valid};
      sum_i_pair0_s8 <= sum_i_pair0_comb;
      sum_q_pair0_s8 <= sum_q_pair0_comb;

      for (tap = 0; tap < MAX_TAPS; tap = tap + 1) begin
        tap_enable_s0[tap] <= in_valid && (tap < active_taps);
        tap_enable_s1[tap] <= tap_enable_s0[tap];
        tap_enable_s2[tap] <= tap_enable_s1[tap];
        tap_enable_s3[tap] <= tap_enable_s2[tap];
        tap_enable_s4[tap] <= tap_enable_s3[tap];
        tap_enable_s5[tap] <= tap_enable_s4[tap];
        tap_enable_s6[tap] <= tap_enable_s5[tap];
        tap_enable_s7[tap] <= tap_enable_s6[tap];

        if (data_active) begin
          i_s0[tap] <= i_tap_vec[(tap*W) +: W];
          q_s0[tap] <= q_tap_vec[(tap*W) +: W];
          c1_re_s0[tap] <= c1_re[(tap*COEFF_W) +: COEFF_W];
          c1_im_s0[tap] <= c1_im[(tap*COEFF_W) +: COEFF_W];
          c3_re_s0[tap] <= c3_re[(tap*COEFF_W) +: COEFF_W];
          c3_im_s0[tap] <= c3_im[(tap*COEFF_W) +: COEFF_W];
          c5_re_s0[tap] <= c5_re[(tap*COEFF_W) +: COEFF_W];
          c5_im_s0[tap] <= c5_im[(tap*COEFF_W) +: COEFF_W];

          i_s1[tap] <= i_s0[tap];
          q_s1[tap] <= q_s0[tap];
          c1_re_s1[tap] <= c1_re_s0[tap];
          c1_im_s1[tap] <= c1_im_s0[tap];
          c3_re_s1[tap] <= c3_re_s0[tap];
          c3_im_s1[tap] <= c3_im_s0[tap];
          c5_re_s1[tap] <= c5_re_s0[tap];
          c5_im_s1[tap] <= c5_im_s0[tap];
          i_sq_s1[tap] <= i_s0[tap] * i_s0[tap];
          q_sq_s1[tap] <= q_s0[tap] * q_s0[tap];

          i_s2[tap] <= i_s1[tap];
          q_s2[tap] <= q_s1[tap];
          c1_re_s2[tap] <= c1_re_s1[tap];
          c1_im_s2[tap] <= c1_im_s1[tap];
          c3_re_s2[tap] <= c3_re_s1[tap];
          c3_im_s2[tap] <= c3_im_s1[tap];
          c5_re_s2[tap] <= c5_re_s1[tap];
          c5_im_s2[tap] <= c5_im_s1[tap];
          r2_s2[tap] <= $signed({{2{i_sq_s1[tap][MUL_W-1]}}, i_sq_s1[tap]} +
                                {{2{q_sq_s1[tap][MUL_W-1]}}, q_sq_s1[tap]}) >>> R_FRAC;

          i_s3[tap] <= i_s2[tap];
          q_s3[tap] <= q_s2[tap];
          c1_re_s3[tap] <= c1_re_s2[tap];
          c1_im_s3[tap] <= c1_im_s2[tap];
          c5_re_s3[tap] <= c5_re_s2[tap];
          c5_im_s3[tap] <= c5_im_s2[tap];
          c3r_r2_s3[tap] <= c3_re_s2[tap] * r2_s2[tap];
          c3i_r2_s3[tap] <= c3_im_s2[tap] * r2_s2[tap];
          r4_s3[tap] <= $signed(r4_full_s2[tap]) >>> R_FRAC;

          i_s4[tap] <= i_s3[tap];
          q_s4[tap] <= q_s3[tap];
          c1_re_s4[tap] <= {{(ACC_W-COEFF_W){c1_re_s3[tap][COEFF_W-1]}}, c1_re_s3[tap]};
          c1_im_s4[tap] <= {{(ACC_W-COEFF_W){c1_im_s3[tap][COEFF_W-1]}}, c1_im_s3[tap]};
          c3r_r2_s4[tap] <= c3r_r2_s3[tap];
          c3i_r2_s4[tap] <= c3i_r2_s3[tap];
          c5r_r4_s4[tap] <= c5_re_s3[tap] * r4_s3[tap];
          c5i_r4_s4[tap] <= c5_im_s3[tap] * r4_s3[tap];

          i_s5[tap] <= i_s4[tap];
          q_s5[tap] <= q_s4[tap];
          gain_re_s5[tap] <= c1_re_s4[tap] +
                             shift_acc_rfrac(c3r_r2_s4[tap]);
          gain_im_s5[tap] <= c1_im_s4[tap] +
                             shift_acc_rfrac(c3i_r2_s4[tap]);
          gain_c5_re_s5[tap] <= shift_acc_rfrac(c5r_r4_s4[tap]);
          gain_c5_im_s5[tap] <= shift_acc_rfrac(c5i_r4_s4[tap]);

          i_s6[tap] <= i_s5[tap];
          q_s6[tap] <= q_s5[tap];
          gain_re_s6[tap] <= gain_re_s5[tap] + gain_c5_re_s5[tap];
          gain_im_s6[tap] <= gain_im_s5[tap] + gain_c5_im_s5[tap];

          i_gr_s7[tap] <= i_s6[tap] * gain_re_s6[tap];
          q_gi_s7[tap] <= q_s6[tap] * gain_im_s6[tap];
          i_gi_s7[tap] <= i_s6[tap] * gain_im_s6[tap];
          q_gr_s7[tap] <= q_s6[tap] * gain_re_s6[tap];
        end

        term_i_s8[tap] <= tap_enable_s7[tap] ?
                          shift_acc_coeff(i_gr_s7[tap] - q_gi_s7[tap]) :
                          {ACC_W{1'b0}};
        term_q_s8[tap] <= tap_enable_s7[tap] ?
                          shift_acc_coeff(i_gi_s7[tap] + q_gr_s7[tap]) :
                          {ACC_W{1'b0}};
      end
    end
  end

endmodule

`default_nettype wire
