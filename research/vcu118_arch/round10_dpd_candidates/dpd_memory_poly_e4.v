`timescale 1ns/1ps
`default_nettype none

module dpd_memory_poly #(
  parameter integer W = 16,
  parameter integer COEFF_W = 16,
  parameter integer COEFF_FRAC = 14,
  parameter integer MAX_TAPS = 4,
  // When set, each tap window is supplied by a vector wrapper.  This is
  // required for a packed stream: lane k must see samples k, k-1, ... rather
  // than the history of lane k from preceding words.
  parameter integer USE_EXTERNAL_TAPS = 0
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
  input wire signed [W-1:0] i_in,
  input wire signed [W-1:0] q_in,
  input wire signed [(MAX_TAPS*W)-1:0] i_tap_vec,
  input wire signed [(MAX_TAPS*W)-1:0] q_tap_vec,
  input wire in_valid,
  output wire in_ready,
  output wire signed [W-1:0] i_out,
  output wire signed [W-1:0] q_out,
  output wire out_valid,
  input wire out_ready,
  output reg [31:0] sample_count,
  output reg [31:0] saturation_count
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
  // Keep a legal declaration for the compile-time one-tap configuration.
  localparam integer HISTORY_TAPS = (MAX_TAPS > 1) ? (MAX_TAPS - 1) : 1;

  reg signed [W-1:0] i_history [0:HISTORY_TAPS-1];
  reg signed [W-1:0] q_history [0:HISTORY_TAPS-1];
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
  reg signed [ACC_W-1:0] sum_i_pair1_s8;
  reg signed [ACC_W-1:0] sum_q_pair1_s8;
  reg signed [ACC_W-1:0] sum_i_pair0_comb;
  reg signed [ACC_W-1:0] sum_q_pair0_comb;
  reg signed [ACC_W-1:0] sum_i_pair1_comb;
  reg signed [ACC_W-1:0] sum_q_pair1_comb;
  reg signed [ACC_W-1:0] sum_i_s9;
  reg signed [ACC_W-1:0] sum_q_s9;
  wire signed [(2*PWR_W)-1:0] r4_full_s2 [0:MAX_TAPS-1];

  // Convert any asynchronous reset pulse into a held request. Only the
  // request synchronizer is an explicit, separately auditable cell.
  wire functional_reset_active;
  wire reset_isolated;
  dpd_reset_request_sync u_reset_request_sync (
    .clk(clk), .rst_n(rst_n),
    .functional_reset_active(functional_reset_active),
    .reset_isolated(reset_isolated)
  );
  wire functional_reset_n = !reset_isolated;
  wire pipe_ce = out_ready | !valid_pipe[PIPE_STAGES-1];
  wire sat_i;
  wire sat_q;
  wire signed [W-1:0] sat_i_val;
  wire signed [W-1:0] sat_q_val;

  assign in_ready = pipe_ce && functional_reset_n;
  assign out_valid = valid_pipe[PIPE_STAGES-1] && functional_reset_n;
  assign i_out = functional_reset_n ? sat_i_val : {W{1'b0}};
  assign q_out = functional_reset_n ? sat_q_val : {W{1'b0}};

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
    sum_i_pair1_comb = {ACC_W{1'b0}};
    sum_q_pair1_comb = {ACC_W{1'b0}};
    for (comb_tap = 0; comb_tap < MAX_TAPS; comb_tap = comb_tap + 1) begin
      if (comb_tap < ((MAX_TAPS + 1) / 2)) begin
        sum_i_pair0_comb = sum_i_pair0_comb + term_i_s8[comb_tap];
        sum_q_pair0_comb = sum_q_pair0_comb + term_q_s8[comb_tap];
      end else begin
        sum_i_pair1_comb = sum_i_pair1_comb + term_i_s8[comb_tap];
        sum_q_pair1_comb = sum_q_pair1_comb + term_q_s8[comb_tap];
      end
    end
  end

  integer tap_ctrl;
  integer tap_data;

  // Synchronous control state owns validity, tap qualification, and sample history.
  // The asynchronous reset only reaches the two-stage reset request synchronizer above.
  always @(posedge clk) begin
    if (functional_reset_active) begin
      valid_pipe <= {PIPE_STAGES{1'b0}};
      for (tap_ctrl = 0; tap_ctrl < MAX_TAPS-1; tap_ctrl = tap_ctrl + 1) begin
        i_history[tap_ctrl] <= '0;
        q_history[tap_ctrl] <= '0;
      end
      for (tap_ctrl = 0; tap_ctrl < MAX_TAPS; tap_ctrl = tap_ctrl + 1) begin
        tap_enable_s0[tap_ctrl] <= 1'b0;
        tap_enable_s1[tap_ctrl] <= 1'b0;
        tap_enable_s2[tap_ctrl] <= 1'b0;
        tap_enable_s3[tap_ctrl] <= 1'b0;
        tap_enable_s4[tap_ctrl] <= 1'b0;
        tap_enable_s5[tap_ctrl] <= 1'b0;
        tap_enable_s6[tap_ctrl] <= 1'b0;
        tap_enable_s7[tap_ctrl] <= 1'b0;
      end
    end else if (pipe_ce) begin
      valid_pipe <= {valid_pipe[PIPE_STAGES-2:0], in_valid};
      for (tap_ctrl = 0; tap_ctrl < MAX_TAPS; tap_ctrl = tap_ctrl + 1) begin
        tap_enable_s0[tap_ctrl] <= in_valid && (tap_ctrl < active_taps);
        tap_enable_s1[tap_ctrl] <= tap_enable_s0[tap_ctrl];
        tap_enable_s2[tap_ctrl] <= tap_enable_s1[tap_ctrl];
        tap_enable_s3[tap_ctrl] <= tap_enable_s2[tap_ctrl];
        tap_enable_s4[tap_ctrl] <= tap_enable_s3[tap_ctrl];
        tap_enable_s5[tap_ctrl] <= tap_enable_s4[tap_ctrl];
        tap_enable_s6[tap_ctrl] <= tap_enable_s5[tap_ctrl];
        tap_enable_s7[tap_ctrl] <= tap_enable_s6[tap_ctrl];
      end
      if (in_valid) begin
        i_history[0] <= i_in;
        q_history[0] <= q_in;
        for (tap_ctrl = 1; tap_ctrl < MAX_TAPS-1; tap_ctrl = tap_ctrl + 1) begin
          i_history[tap_ctrl] <= i_history[tap_ctrl-1];
          q_history[tap_ctrl] <= q_history[tap_ctrl-1];
        end
      end
    end
  end

  // Unreset payload registers are separated from resettable control and are
  // driven only by the synchronous ready/valid pipeline enable. Their data is
  // externally hidden until the new validity epoch reaches the output.
  always @(posedge clk) begin
    if (pipe_ce) begin
      sum_i_pair0_s8 <= sum_i_pair0_comb;
      sum_q_pair0_s8 <= sum_q_pair0_comb;
      sum_i_pair1_s8 <= sum_i_pair1_comb;
      sum_q_pair1_s8 <= sum_q_pair1_comb;
      sum_i_s9 <= sum_i_pair0_s8 + sum_i_pair1_s8;
      sum_q_s9 <= sum_q_pair0_s8 + sum_q_pair1_s8;
      for (tap_data = 0; tap_data < MAX_TAPS; tap_data = tap_data + 1) begin
        if (USE_EXTERNAL_TAPS != 0) begin
          i_s0[tap_data] <= i_tap_vec[(tap_data*W) +: W];
          q_s0[tap_data] <= q_tap_vec[(tap_data*W) +: W];
        end else if (tap_data == 0) begin
          i_s0[tap_data] <= i_in;
          q_s0[tap_data] <= q_in;
        end else begin
          i_s0[tap_data] <= i_history[tap_data-1];
          q_s0[tap_data] <= q_history[tap_data-1];
        end
        c1_re_s0[tap_data] <= c1_re[(tap_data*COEFF_W) +: COEFF_W];
        c1_im_s0[tap_data] <= c1_im[(tap_data*COEFF_W) +: COEFF_W];
        c3_re_s0[tap_data] <= c3_re[(tap_data*COEFF_W) +: COEFF_W];
        c3_im_s0[tap_data] <= c3_im[(tap_data*COEFF_W) +: COEFF_W];
        c5_re_s0[tap_data] <= c5_re[(tap_data*COEFF_W) +: COEFF_W];
        c5_im_s0[tap_data] <= c5_im[(tap_data*COEFF_W) +: COEFF_W];

        i_s1[tap_data] <= i_s0[tap_data];
        q_s1[tap_data] <= q_s0[tap_data];
        c1_re_s1[tap_data] <= c1_re_s0[tap_data];
        c1_im_s1[tap_data] <= c1_im_s0[tap_data];
        c3_re_s1[tap_data] <= c3_re_s0[tap_data];
        c3_im_s1[tap_data] <= c3_im_s0[tap_data];
        c5_re_s1[tap_data] <= c5_re_s0[tap_data];
        c5_im_s1[tap_data] <= c5_im_s0[tap_data];
        i_sq_s1[tap_data] <= i_s0[tap_data] * i_s0[tap_data];
        q_sq_s1[tap_data] <= q_s0[tap_data] * q_s0[tap_data];

        i_s2[tap_data] <= i_s1[tap_data];
        q_s2[tap_data] <= q_s1[tap_data];
        c1_re_s2[tap_data] <= c1_re_s1[tap_data];
        c1_im_s2[tap_data] <= c1_im_s1[tap_data];
        c3_re_s2[tap_data] <= c3_re_s1[tap_data];
        c3_im_s2[tap_data] <= c3_im_s1[tap_data];
        c5_re_s2[tap_data] <= c5_re_s1[tap_data];
        c5_im_s2[tap_data] <= c5_im_s1[tap_data];
        r2_s2[tap_data] <= $signed({{2{i_sq_s1[tap_data][MUL_W-1]}}, i_sq_s1[tap_data]} +
                              {{2{q_sq_s1[tap_data][MUL_W-1]}}, q_sq_s1[tap_data]}) >>> R_FRAC;

        i_s3[tap_data] <= i_s2[tap_data];
        q_s3[tap_data] <= q_s2[tap_data];
        c1_re_s3[tap_data] <= c1_re_s2[tap_data];
        c1_im_s3[tap_data] <= c1_im_s2[tap_data];
        c5_re_s3[tap_data] <= c5_re_s2[tap_data];
        c5_im_s3[tap_data] <= c5_im_s2[tap_data];
        c3r_r2_s3[tap_data] <= c3_re_s2[tap_data] * r2_s2[tap_data];
        c3i_r2_s3[tap_data] <= c3_im_s2[tap_data] * r2_s2[tap_data];
        r4_s3[tap_data] <= $signed(r4_full_s2[tap_data]) >>> R_FRAC;

        i_s4[tap_data] <= i_s3[tap_data];
        q_s4[tap_data] <= q_s3[tap_data];
        c1_re_s4[tap_data] <= {{(ACC_W-COEFF_W){c1_re_s3[tap_data][COEFF_W-1]}}, c1_re_s3[tap_data]};
        c1_im_s4[tap_data] <= {{(ACC_W-COEFF_W){c1_im_s3[tap_data][COEFF_W-1]}}, c1_im_s3[tap_data]};
        c3r_r2_s4[tap_data] <= c3r_r2_s3[tap_data];
        c3i_r2_s4[tap_data] <= c3i_r2_s3[tap_data];
        c5r_r4_s4[tap_data] <= c5_re_s3[tap_data] * r4_s3[tap_data];
        c5i_r4_s4[tap_data] <= c5_im_s3[tap_data] * r4_s3[tap_data];

        i_s5[tap_data] <= i_s4[tap_data];
        q_s5[tap_data] <= q_s4[tap_data];
        gain_re_s5[tap_data] <= c1_re_s4[tap_data] +
                           shift_acc_rfrac(c3r_r2_s4[tap_data]);
        gain_im_s5[tap_data] <= c1_im_s4[tap_data] +
                           shift_acc_rfrac(c3i_r2_s4[tap_data]);
        gain_c5_re_s5[tap_data] <= shift_acc_rfrac(c5r_r4_s4[tap_data]);
        gain_c5_im_s5[tap_data] <= shift_acc_rfrac(c5i_r4_s4[tap_data]);

        i_s6[tap_data] <= i_s5[tap_data];
        q_s6[tap_data] <= q_s5[tap_data];
        gain_re_s6[tap_data] <= gain_re_s5[tap_data] + gain_c5_re_s5[tap_data];
        gain_im_s6[tap_data] <= gain_im_s5[tap_data] + gain_c5_im_s5[tap_data];

        i_gr_s7[tap_data] <= i_s6[tap_data] * gain_re_s6[tap_data];
        q_gi_s7[tap_data] <= q_s6[tap_data] * gain_im_s6[tap_data];
        i_gi_s7[tap_data] <= i_s6[tap_data] * gain_im_s6[tap_data];
        q_gr_s7[tap_data] <= q_s6[tap_data] * gain_re_s6[tap_data];

        term_i_s8[tap_data] <= tap_enable_s7[tap_data] ?
                          shift_acc_coeff(i_gr_s7[tap_data] - q_gi_s7[tap_data]) :
                          {ACC_W{1'b0}};
        term_q_s8[tap_data] <= tap_enable_s7[tap_data] ?
                          shift_acc_coeff(i_gi_s7[tap_data] + q_gr_s7[tap_data]) :
                          {ACC_W{1'b0}};
      end
    end
  end

  // Diagnostic counters retain asynchronous assertion as external state; they do not
  // qualify or enable any payload register. Counting resumes only after the local
  // reset synchronizer has released the DPD functional epoch.
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      sample_count <= 32'd0;
      saturation_count <= 32'd0;
    end else if (functional_reset_n && pipe_ce) begin
      if (in_valid) sample_count <= sample_count + 32'd1;
      if (valid_pipe[PIPE_STAGES-1] && (sat_i || sat_q))
        saturation_count <= saturation_count + 32'd1;
    end
  end


endmodule

// Asynchronous-assert request capture followed by two unreset synchronizer
// stages. Functional control consumes only the final synchronous stage. The
// separate reset_isolated output is combinational and only gates the external
// ready/valid/data boundary while the request is in flight.
module dpd_reset_request_sync (
  input wire clk,
  input wire rst_n,
  output wire functional_reset_active,
  output wire reset_isolated
);
  (* ASYNC_REG = "TRUE" *) reg reset_request_capture;
  (* ASYNC_REG = "TRUE" *) reg [1:0] reset_request_sync;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) reset_request_capture <= 1'b1;
    else reset_request_capture <= 1'b0;
  end

  always @(posedge clk) begin
    reset_request_sync <= {reset_request_sync[0], reset_request_capture};
  end

  assign functional_reset_active = reset_request_sync[1];
  assign reset_isolated = !rst_n || reset_request_capture ||
                          reset_request_sync[0] || reset_request_sync[1];
endmodule

`default_nettype wire
