`timescale 1ns/1ps
`default_nettype none

//------------------------------------------------------------------------------
// 16-consecutive-sample memory-polynomial DPD.
//
// Each lane receives its actual temporal input window.  The shared three
// sample history is updated only when a whole word is accepted.  Therefore
// lane 0 consumes the preceding word history, while lane k consumes lanes
// k-1, k-2, ... from the current word.  This is the exact packed equivalent
// of one scalar memory-polynomial stream, not 16 independent DPDs.
//------------------------------------------------------------------------------
module dpd_vector16_memory_poly #(
  parameter int W = 16,
  parameter int LANES = 16,
  parameter int COEFF_W = 16,
  parameter int COEFF_FRAC = 14,
  parameter int MAX_TAPS = 4,
  parameter bit IDLE_HOLD = 1'b0,
  parameter bit [2:0] ACTIVE_POWER = 3'b000
) (
  input  wire logic                                      clk,
  input  wire logic                                      rst_n,
  input  wire logic [2:0]                                active_taps,
  input  wire logic signed [MAX_TAPS*COEFF_W-1:0]        c1_re, c1_im,
  input  wire logic signed [MAX_TAPS*COEFF_W-1:0]        c3_re, c3_im,
  input  wire logic signed [MAX_TAPS*COEFF_W-1:0]        c5_re, c5_im,
  input  wire logic                                      in_valid,
  output wire logic                                      in_ready,
  input  wire logic [1:0]                                in_meta,
  input  wire logic signed [LANES*W-1:0]                 in_i_vec,
  input  wire logic signed [LANES*W-1:0]                 in_q_vec,
  output wire logic                                      out_valid,
  input  wire logic                                      out_ready,
  output wire logic [1:0]                                out_meta,
  output wire logic signed [LANES*W-1:0]                 out_i_vec,
  output wire logic signed [LANES*W-1:0]                 out_q_vec
);
  localparam int PIPE_STAGES = 11;
  logic [LANES-1:0] lane_in_ready, lane_out_valid;
  logic signed [LANES*MAX_TAPS*W-1:0] lane_i_taps, lane_q_taps;
  logic [1:0] meta_pipe [0:PIPE_STAGES-1];

  // The lanes are one atomic temporal word, not independently backpressured
  // streams.  Every dpd_memory_poly_core instance has the same control
  // pipeline; use lane 0 as the registered word transaction control.  This
  // avoids a wide reduction tree on the timing-critical DPD -> interpolator
  // boundary. Simulation assertions below make the lockstep contract
  // executable.
  assign in_ready = lane_in_ready[0];
  assign out_valid = lane_out_valid[0];
  assign out_meta = meta_pipe[PIPE_STAGES-1];

  // Elaboration-time guard: the shared history holds at most one word.
  if (MAX_TAPS > LANES + 1) begin : g_param_guard
    initial $error("dpd_vector16_memory_poly requires MAX_TAPS <= LANES + 1");
  end

  if (MAX_TAPS > 1) begin : g_history
    // Shared MAX_TAPS-1 sample history from the previously accepted word.
    localparam int HISTORY = MAX_TAPS - 1;
    logic signed [W-1:0] history_i [0:HISTORY-1];
    logic signed [W-1:0] history_q [0:HISTORY-1];

    always_comb begin
      for (int lane = 0; lane < LANES; lane = lane + 1) begin
        for (int tap = 0; tap < MAX_TAPS; tap = tap + 1) begin
          if (tap <= lane) begin
            lane_i_taps[(lane*MAX_TAPS+tap)*W +: W] = in_i_vec[(lane-tap)*W +: W];
            lane_q_taps[(lane*MAX_TAPS+tap)*W +: W] = in_q_vec[(lane-tap)*W +: W];
          end else begin
            lane_i_taps[(lane*MAX_TAPS+tap)*W +: W] = history_i[tap-lane-1];
            lane_q_taps[(lane*MAX_TAPS+tap)*W +: W] = history_q[tap-lane-1];
          end
        end
      end
    end

    always_ff @(posedge clk or negedge rst_n) begin
      if (!rst_n) begin
        for (int h = 0; h < HISTORY; h = h + 1) begin
          history_i[h] <= '0;
          history_q[h] <= '0;
        end
      end else if (in_valid && in_ready) begin
        for (int h = 0; h < HISTORY; h = h + 1) begin
          history_i[h] <= in_i_vec[(LANES-1-h)*W +: W];
          history_q[h] <= in_q_vec[(LANES-1-h)*W +: W];
        end
      end
    end
  end else begin : g_current_sample
    // One tap: each lane's window is its own current sample.
    assign lane_i_taps = in_i_vec;
    assign lane_q_taps = in_q_vec;
  end

  // Carry frame-start and lookahead-tail tags through the same enabled
  // eleven-stage transaction pipeline as the DPD sample vectors.
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      for (int stage = 0; stage < PIPE_STAGES; stage = stage + 1)
        meta_pipe[stage] <= '0;
    end else if (in_ready) begin  // in_ready = out_ready || !out_valid
      meta_pipe[0] <= in_valid ? in_meta : '0;
      for (int stage = 1; stage < PIPE_STAGES; stage = stage + 1)
        meta_pipe[stage] <= meta_pipe[stage-1];
    end
  end

  for (genvar lane = 0; lane < LANES; lane = lane + 1) begin : g_lane
    dpd_memory_poly_core #(
      .W(W), .COEFF_W(COEFF_W), .COEFF_FRAC(COEFF_FRAC), .MAX_TAPS(MAX_TAPS),
      .IDLE_HOLD(IDLE_HOLD), .ACTIVE_POWER(ACTIVE_POWER)
    ) u_dpd (
      .clk(clk), .rst_n(rst_n), .active_taps(active_taps),
      .c1_re(c1_re), .c1_im(c1_im), .c3_re(c3_re), .c3_im(c3_im),
      .c5_re(c5_re), .c5_im(c5_im),
      .i_tap_vec(lane_i_taps[(lane*MAX_TAPS)*W +: MAX_TAPS*W]),
      .q_tap_vec(lane_q_taps[(lane*MAX_TAPS)*W +: MAX_TAPS*W]),
      .in_valid(in_valid && in_ready), .in_ready(lane_in_ready[lane]),
      .i_out(out_i_vec[lane*W +: W]), .q_out(out_q_vec[lane*W +: W]),
      .out_valid(lane_out_valid[lane]), .out_ready(out_ready),
      .sat_out()
    );
  end

`ifndef SYNTHESIS
  always @(posedge clk) begin
    if (rst_n) begin
      assert (lane_in_ready == {LANES{lane_in_ready[0]}})
        else $error("DPD lane ready lost word atomicity: %b", lane_in_ready);
      assert (lane_out_valid == {LANES{lane_out_valid[0]}})
        else $error("DPD lane valid lost word atomicity: %b", lane_out_valid);
    end
  end
`endif
endmodule

`default_nettype wire
