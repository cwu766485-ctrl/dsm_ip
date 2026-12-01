`timescale 1ns/1ps
`default_nettype none

//------------------------------------------------------------------------------
// Frame-constant Q2.14 gain for a continuous complex vector stream.
//
// `in_frame_start` is asserted only with an accepted first word.  Its Q2.14
// gain is applied to that same word and retained for subsequent words until
// the next accepted frame start.  The module has three elastic stages, so it
// neither inserts nor removes samples under downstream backpressure.
//------------------------------------------------------------------------------
module dsm_frame_gain_vector #(
  parameter int W = 16,
  parameter int LANES = 8,
  parameter int GAIN_W = 16,
  parameter int GAIN_FRAC = 14,
  parameter bit HOLD_STATE_ON_DISABLE = 1'b0,
  parameter logic signed [GAIN_W-1:0] RESET_GAIN = (1 <<< GAIN_FRAC)
) (
  input  wire logic                       clk,
  input  wire logic                       rst_n,
  input  wire logic                       enable,
  input  wire logic                       in_valid,
  output wire logic                       in_ready,
  input  wire logic                       in_frame_start,
  input  wire logic                       in_frame_end,
  input  wire logic signed [GAIN_W-1:0]   in_frame_gain,
  input  wire logic signed [LANES*W-1:0]  in_i_vec,
  input  wire logic signed [LANES*W-1:0]  in_q_vec,
  output logic                            out_valid,
  output logic                            out_frame_start,
  output logic                            out_frame_end,
  input  wire logic                       out_ready,
  output logic signed [LANES*W-1:0]       out_i_vec,
  output logic signed [LANES*W-1:0]       out_q_vec
);
  localparam int PROD_W = W + GAIN_W;
  logic                                    s0_valid;
  logic                                    s0_frame_start;
  logic                                    s0_frame_end;
  logic signed [LANES*W-1:0]               s0_i_vec, s0_q_vec;
  logic signed [GAIN_W-1:0]                s0_gain, active_gain;
  logic                                    s1_valid;
  logic                                    s1_frame_start;
  logic                                    s1_frame_end;
  logic signed [LANES*PROD_W-1:0]          s1_prod_i, s1_prod_q;
  wire logic s2_ready = !out_valid || out_ready;
  wire logic s1_ready = !s1_valid || s2_ready;
  wire logic s0_ready = !s0_valid || s1_ready;

  assign in_ready = enable && s0_ready;

  function automatic logic signed [W-1:0] round_sat(
    input logic signed [PROD_W-1:0] value
  );
    logic signed [PROD_W-1:0] rounded, maxv, minv;
    begin
      if (value >= 0)
        rounded = (value + (signed'(1) <<< (GAIN_FRAC-1))) >>> GAIN_FRAC;
      else
        rounded = -(((-value) + (signed'(1) <<< (GAIN_FRAC-1))) >>> GAIN_FRAC);
      maxv = (signed'(1) <<< (W-1)) - 1;
      minv = -(signed'(1) <<< (W-1));
      if (rounded > maxv) round_sat = maxv[W-1:0];
      else if (rounded < minv) round_sat = minv[W-1:0];
      else round_sat = rounded[W-1:0];
    end
  endfunction

  // Control: valid and frame markers (plus the captured s0 vectors, which
  // are consumed only behind s0_valid). A stage's frame markers are only set
  // together with its valid bit, so later stages copy them directly.
  task automatic clear_ctrl();
    s0_valid <= 1'b0;
    s0_frame_start <= 1'b0;
    s0_frame_end <= 1'b0;
    s1_valid <= 1'b0;
    s1_frame_start <= 1'b0;
    s1_frame_end <= 1'b0;
    out_valid <= 1'b0;
    out_frame_start <= 1'b0;
    out_frame_end <= 1'b0;
  endtask

  always_ff @(posedge clk) begin : p_gain_ctrl
    if (!rst_n) begin
      clear_ctrl();
    end else if (!enable) begin
      clear_ctrl();
    end else begin
      if (s2_ready) begin
        out_valid <= s1_valid;
        out_frame_start <= s1_frame_start;
        out_frame_end <= s1_frame_end;
      end
      if (s1_ready) begin
        s1_valid <= s0_valid;
        s1_frame_start <= s0_frame_start;
        s1_frame_end <= s0_frame_end;
      end
      if (s0_ready) begin
        s0_valid <= in_valid;
        s0_frame_start <= in_valid && in_frame_start;
        s0_frame_end <= in_valid && in_frame_end;
        if (in_valid) begin
          s0_i_vec <= in_i_vec;
          s0_q_vec <= in_q_vec;
        end
      end
    end
  end

  // Product and round/saturate are deliberately in separate elastic stages.
  // At 218.75 MHz this prevents a DSP multiply, signed round, saturation
  // comparison, and vector output register from sharing one cycle. The
  // frame contract and arithmetic are otherwise unchanged.
  task automatic advance_data();
    if (s2_ready) begin
      if (s1_valid) begin
        for (int lane = 0; lane < LANES; lane = lane + 1) begin
          out_i_vec[lane*W +: W] <= round_sat(s1_prod_i[lane*PROD_W +: PROD_W]);
          out_q_vec[lane*W +: W] <= round_sat(s1_prod_q[lane*PROD_W +: PROD_W]);
        end
      end
    end
    if (s1_ready) begin
      if (s0_valid) begin
        for (int lane = 0; lane < LANES; lane = lane + 1) begin
          s1_prod_i[lane*PROD_W +: PROD_W] <=
            $signed(s0_i_vec[lane*W +: W]) * $signed(s0_gain);
          s1_prod_q[lane*PROD_W +: PROD_W] <=
            $signed(s0_q_vec[lane*W +: W]) * $signed(s0_gain);
        end
      end
    end
    if (s0_ready) begin
      if (in_valid) begin
        s0_gain <= in_frame_start ? in_frame_gain : active_gain;
        if (in_frame_start) active_gain <= in_frame_gain;
      end
    end
  endtask

  task automatic reset_data();
    active_gain <= RESET_GAIN;
    s0_gain <= RESET_GAIN;
    s1_prod_i <= '0;
    s1_prod_q <= '0;
    out_i_vec <= '0;
    out_q_vec <= '0;
  endtask

  // Data: only the selected disable policy is elaborated.
  if (HOLD_STATE_ON_DISABLE) begin : g_hold_on_disable
    always_ff @(posedge clk) begin : p_gain_data
      if (!rst_n) reset_data();
      else if (enable) advance_data();
    end
  end else begin : g_clear_on_disable
    always_ff @(posedge clk) begin : p_gain_data
      if (!rst_n) reset_data();
      else if (!enable) reset_data();
      else advance_data();
    end
  end
endmodule

`default_nettype wire
