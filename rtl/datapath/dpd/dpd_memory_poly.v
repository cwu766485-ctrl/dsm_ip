`timescale 1ns/1ps
`default_nettype none

//------------------------------------------------------------------------------
// Scalar memory-polynomial DPD with status counters.
//
// The datapath is dpd_memory_poly_core. This wrapper supplies the tap window
// (either the scalar sample history or an external window) and keeps the
// accepted-sample and output-saturation counters. Ports, latency, arithmetic
// and counter behavior are unchanged from the original single-module form.
// The packed vector wrapper instantiates the core directly because it supplies
// its own tap windows and leaves these status counters unconnected.
//------------------------------------------------------------------------------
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

  wire pipe_ce;
  wire sat_out;
  wire signed [(MAX_TAPS*W)-1:0] core_i_taps;
  wire signed [(MAX_TAPS*W)-1:0] core_q_taps;

  generate
    if (USE_EXTERNAL_TAPS != 0) begin : g_external_taps
      assign core_i_taps = i_tap_vec;
      assign core_q_taps = q_tap_vec;
    end else if (MAX_TAPS > 1) begin : g_history_taps
      // Tap 0 is the current sample; tap k is the k-th previously accepted
      // sample. The history advances on every accepted sample.
      reg signed [W-1:0] i_history [0:MAX_TAPS-2];
      reg signed [W-1:0] q_history [0:MAX_TAPS-2];
      genvar h;
      assign core_i_taps[0 +: W] = i_in;
      assign core_q_taps[0 +: W] = q_in;
      for (h = 1; h < MAX_TAPS; h = h + 1) begin : g_tap
        assign core_i_taps[(h*W) +: W] = i_history[h-1];
        assign core_q_taps[(h*W) +: W] = q_history[h-1];
      end
      integer tap;
      always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
          for (tap = 0; tap < MAX_TAPS-1; tap = tap + 1) begin
            i_history[tap] <= {W{1'b0}};
            q_history[tap] <= {W{1'b0}};
          end
        end else if (pipe_ce && in_valid) begin
          i_history[0] <= i_in;
          q_history[0] <= q_in;
          for (tap = 1; tap < MAX_TAPS-1; tap = tap + 1) begin
            i_history[tap] <= i_history[tap-1];
            q_history[tap] <= q_history[tap-1];
          end
        end
      end
    end else begin : g_current_tap
      assign core_i_taps = i_in;
      assign core_q_taps = q_in;
    end
  endgenerate

  dpd_memory_poly_core #(
    .W(W), .COEFF_W(COEFF_W), .COEFF_FRAC(COEFF_FRAC), .MAX_TAPS(MAX_TAPS)
  ) u_core (
    .clk(clk), .rst_n(rst_n), .active_taps(active_taps),
    .c1_re(c1_re), .c1_im(c1_im), .c3_re(c3_re), .c3_im(c3_im),
    .c5_re(c5_re), .c5_im(c5_im),
    .i_tap_vec(core_i_taps), .q_tap_vec(core_q_taps),
    .in_valid(in_valid), .in_ready(pipe_ce),
    .i_out(i_out), .q_out(q_out), .out_valid(out_valid), .out_ready(out_ready),
    .sat_out(sat_out)
  );

  assign in_ready = pipe_ce;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      sample_count <= 32'd0;
      saturation_count <= 32'd0;
    end else if (pipe_ce) begin
      if (in_valid)
        sample_count <= sample_count + 32'd1;
      if (out_valid && sat_out)
        saturation_count <= saturation_count + 32'd1;
    end
  end

endmodule

`default_nettype wire
