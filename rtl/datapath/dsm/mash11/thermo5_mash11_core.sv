//------------------------------------------------------------------------------
// Two-stage MASH 1-1 transmitter built from two pipelined first-order
// Firmansyah L=32 Cartesian TIDSM stages (recovered from FPGA timing-closed
// commit 005a4bb: rtl/tx_bandpass_if/thermo5_mash11_core.sv).
//
// Each stage is the L=32, 218.75 MHz Fs/4 TID architecture with a single
// (W+1)-bit feedback addition independent of channel count. Stage 2 consumes
// the exact unsigned-EFM Stage 1 accumulator residue (USE_ACCUMULATOR_RESIDUE=1).
//------------------------------------------------------------------------------
`timescale 1ns/1ps
`default_nettype none

module thermo5_mash11_core #(
  parameter int W = 16,
  parameter int CHANNELS = 32,
  parameter int STAGE_DELAY_WORDS = 35,
  parameter bit USE_ACCUMULATOR_RESIDUE = 1'b1
) (
  input  wire logic                         clk,
  input  wire logic                         rst_n,
  input  wire logic                         in_valid,
  output wire logic                         in_ready,
  input  wire logic signed [CHANNELS*W-1:0] in_i_poly_vec,
  input  wire logic signed [CHANNELS*W-1:0] in_q_poly_vec,
  output wire logic                         pa_valid,
  output wire logic [2*CHANNELS-1:0]        pa_stage1_data,
  output wire logic [2*CHANNELS-1:0]        pa_stage2_data
);
  localparam logic signed [W-1:0] Q_POS = {1'b0, {(W-1){1'b1}}};
  localparam logic signed [W-1:0] Q_NEG = -Q_POS;

  logic s1_in_ready, s1_valid;
  logic [2*CHANNELS-1:0] s1_data;
  logic s1_to_s2_valid;
  logic [2*CHANNELS-1:0] s1_to_s2_data;
  logic s2_in_ready, s2_valid;
  logic [2*CHANNELS-1:0] s2_data;
  logic [2*CHANNELS-1:0] s2_companion_q1;
  logic [2*CHANNELS-1:0] aligned_q1;
  logic signed [CHANNELS*W-1:0] residual_i_vec;
  logic signed [CHANNELS*W-1:0] residual_q_vec;
  logic signed [CHANNELS*W-1:0] s1_residue_i, s1_residue_q;
  logic signed [CHANNELS*W-1:0] s1_to_s2_residue_i, s1_to_s2_residue_q;
  // Fs/4 raw mapping at reset: {I0=0,~Q0=1,~I1=1,Q1=0,...}.
  localparam logic [2*CHANNELS-1:0] RESET_STAGE2_WORD = {CHANNELS/2{4'b0110}};
  logic [1:0] reset_phase_words;
  logic [1:0] output_fifo_count;
  logic [2*CHANNELS-1:0] output_fifo_s1 [0:1];
  logic [2*CHANNELS-1:0] output_fifo_s2 [0:1];
  logic pa_valid_reg;
  logic [2*CHANNELS-1:0] pa_stage1_data_reg, pa_stage2_data_reg;

`ifndef SYNTHESIS
  initial begin
    if (CHANNELS < 2 || (CHANNELS % 2) != 0)
      $error("CHANNELS must be even and at least two");
    if (STAGE_DELAY_WORDS < 1)
      $error("STAGE_DELAY_WORDS must be positive");
  end
`endif

  assign in_ready = s1_in_ready;

  thermo5_mash_cartesian_stage #(.W(W), .CHANNELS(CHANNELS)) u_stage1 (
    .clk(clk), .rst_n(rst_n), .in_valid(in_valid), .in_ready(s1_in_ready),
    .in_i_poly_vec(in_i_poly_vec), .in_q_poly_vec(in_q_poly_vec),
    .gt_valid(s1_valid), .gt_ready(1'b1), .gt_data(s1_data),
    .gt_residue_i_vec(s1_residue_i), .gt_residue_q_vec(s1_residue_q),
    .in_companion_data({2*CHANNELS{1'b0}}), .gt_companion_data()
  );

  thermo5_mash_cartesian_stage #(.W(W), .CHANNELS(CHANNELS)) u_stage2 (
    .clk(clk), .rst_n(rst_n), .in_valid(s1_to_s2_valid), .in_ready(s2_in_ready),
    .in_i_poly_vec(residual_i_vec), .in_q_poly_vec(residual_q_vec),
    .gt_valid(s2_valid), .gt_ready(1'b1), .gt_data(s2_data),
    .gt_residue_i_vec(), .gt_residue_q_vec(),
    .in_companion_data(s1_to_s2_data), .gt_companion_data(s2_companion_q1)
  );

  generate
    if (USE_ACCUMULATOR_RESIDUE) begin : g_acc_residue
      assign residual_i_vec = s1_to_s2_residue_i;
      assign residual_q_vec = s1_to_s2_residue_q;
      assign aligned_q1     = s2_companion_q1;

      always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
          s1_to_s2_valid     <= 1'b0;
          s1_to_s2_data      <= '0;
          s1_to_s2_residue_i <= '0;
          s1_to_s2_residue_q <= '0;
        end else begin
          if (s1_valid) begin
            s1_to_s2_valid     <= 1'b1;
            s1_to_s2_data      <= s1_data;
            s1_to_s2_residue_i <= s1_residue_i;
            s1_to_s2_residue_q <= s1_residue_q;
          end else begin
            s1_to_s2_valid <= 1'b0;
          end
        end
      end
    end else begin : g_legacy_x_minus_q
      logic signed [CHANNELS*W-1:0] i_delay [0:STAGE_DELAY_WORDS-1];
      logic signed [CHANNELS*W-1:0] q_delay [0:STAGE_DELAY_WORDS-1];
      logic [2*CHANNELS-1:0] s1_delay [0:STAGE_DELAY_WORDS-1];
      logic input_delay_valid;
      integer d;

      function automatic logic signed [W-1:0] sat_residual(
        input logic signed [W-1:0] x,
        input logic signed [W-1:0] q
      );
        logic signed [W:0] diff;
        begin
          diff = $signed({x[W-1], x}) - $signed({q[W-1], q});
          if (diff > $signed({1'b0, {W-1{1'b1}}})) sat_residual = {1'b0, {W-1{1'b1}}};
          else if (diff < $signed({1'b1, {W-1{1'b0}}})) sat_residual = {1'b1, {W-1{1'b0}}};
          else sat_residual = diff[W-1:0];
        end
      endfunction

      assign aligned_q1 = s1_delay[STAGE_DELAY_WORDS-1];

      always_comb begin
        residual_i_vec = '0;
        residual_q_vec = '0;
        if (input_delay_valid) begin
          for (integer lane = 0; lane < CHANNELS; lane = lane + 1) begin
            logic i_bit, q_bit;
            logic signed [W-1:0] i_qcode, q_qcode;
            if ((lane % 2) == 0) begin
              i_bit = s1_to_s2_data[2*lane];
              q_bit = ~s1_to_s2_data[2*lane + 1];
            end else begin
              i_bit = ~s1_to_s2_data[2*lane];
              q_bit = s1_to_s2_data[2*lane + 1];
            end
            i_qcode = i_bit ? Q_POS : Q_NEG;
            q_qcode = q_bit ? Q_POS : Q_NEG;
            residual_i_vec[lane*W +: W] = sat_residual(i_delay[STAGE_DELAY_WORDS-1][lane*W +: W], i_qcode);
            residual_q_vec[lane*W +: W] = sat_residual(q_delay[STAGE_DELAY_WORDS-1][lane*W +: W], q_qcode);
          end
        end
      end

      always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
          input_delay_valid  <= 1'b0;
          s1_to_s2_valid     <= 1'b0;
          s1_to_s2_data      <= '0;
          s1_to_s2_residue_i <= '0;
          s1_to_s2_residue_q <= '0;
          for (d = 0; d < STAGE_DELAY_WORDS; d = d + 1) begin
            i_delay[d]  <= '0;
            q_delay[d]  <= '0;
            s1_delay[d] <= '0;
          end
        end else begin
          if (in_valid && s1_in_ready) begin
            i_delay[0] <= in_i_poly_vec;
            q_delay[0] <= in_q_poly_vec;
            for (d = 1; d < STAGE_DELAY_WORDS; d = d + 1) begin
              i_delay[d] <= i_delay[d-1];
              q_delay[d] <= q_delay[d-1];
            end
          end
          if (s1_valid) begin
            input_delay_valid  <= 1'b1;
            s1_to_s2_valid     <= 1'b1;
            s1_to_s2_data      <= s1_data;
            s1_to_s2_residue_i <= s1_residue_i;
            s1_to_s2_residue_q <= s1_residue_q;
            s1_delay[0]        <= s1_data;
            for (d = 1; d < STAGE_DELAY_WORDS; d = d + 1)
              s1_delay[d] <= s1_delay[d-1];
          end else begin
            s1_to_s2_valid <= 1'b0;
          end
        end
      end
    end
  endgenerate

  // Preserve the deterministic two-word reset phase of the nested raw-GT
  // boundaries using a two-entry alignment FIFO.
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      reset_phase_words  <= '0;
      output_fifo_count  <= '0;
      output_fifo_s1[0]  <= '0; output_fifo_s1[1]  <= '0;
      output_fifo_s2[0]  <= '0; output_fifo_s2[1]  <= '0;
      pa_valid_reg       <= 1'b0;
      pa_stage1_data_reg <= '0;
      pa_stage2_data_reg <= '0;
    end else begin
      pa_valid_reg <= 1'b0;
      if (s2_valid) begin
        if (reset_phase_words < 2'd2) begin
          pa_valid_reg       <= 1'b1;
          pa_stage1_data_reg <= '0;
          pa_stage2_data_reg <= RESET_STAGE2_WORD;
          reset_phase_words  <= reset_phase_words + 2'd1;
          if (output_fifo_count == 2'd0) begin
            output_fifo_s1[0] <= aligned_q1;
            output_fifo_s2[0] <= s2_data;
            output_fifo_count <= 2'd1;
          end else begin
            output_fifo_s1[1] <= aligned_q1;
            output_fifo_s2[1] <= s2_data;
            output_fifo_count <= 2'd2;
          end
        end else begin
`ifndef SYNTHESIS
          if (output_fifo_count == 2'd0) $error("TID-MASH output FIFO underflow");
`endif
          pa_valid_reg       <= 1'b1;
          pa_stage1_data_reg <= output_fifo_s1[0];
          pa_stage2_data_reg <= output_fifo_s2[0];
          if (output_fifo_count == 2'd1) begin
            output_fifo_s1[0] <= aligned_q1;
            output_fifo_s2[0] <= s2_data;
          end else begin
            output_fifo_s1[0] <= output_fifo_s1[1];
            output_fifo_s2[0] <= output_fifo_s2[1];
            output_fifo_s1[1] <= aligned_q1;
            output_fifo_s2[1] <= s2_data;
          end
        end
      end
    end
  end

  assign pa_valid       = pa_valid_reg;
  assign pa_stage1_data = pa_stage1_data_reg;
  assign pa_stage2_data = pa_stage2_data_reg;
endmodule

`default_nettype wire
