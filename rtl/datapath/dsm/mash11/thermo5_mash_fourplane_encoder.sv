//------------------------------------------------------------------------------
// Lossless four-plane [-3, -1, +1, +3] MASH 1-1 output encoder.
//
// Consumes aligned Stage-1 (q1) and Stage-2 (q2) 64-bit Fs/4 words from
// thermo5_mash11_core and computes the exact MASH 1-1 noise-cancelled level:
//   y[n] = q1[n] + q2[n] - q2[n-1]  in {-3, -1, +1, +3}
// completely in parallel across all 32 complex lanes (zero cross-lane carry).
//
// Four-plane Digital/RF contract weights: w = [-3, -1, +1, +3].
// Because sum(w) = 0, complementing all four bits on Fs/4-negated lanes
// (I-odd and Q-even) produces exact sign negation: sum(w * ~p) = -y.
//------------------------------------------------------------------------------
`timescale 1ns/1ps
`default_nettype none

module thermo5_mash_fourplane_encoder #(
  parameter int CHANNELS = 32
) (
  input  wire logic                  clk,
  input  wire logic                  rst_n,
  input  wire logic                  in_valid,
  output wire logic                  in_ready,
  input  wire logic [2*CHANNELS-1:0] in_stage1_data,
  input  wire logic [2*CHANNELS-1:0] in_stage2_data,
  output wire logic                  out_valid,
  input  wire logic                  out_ready,
  output wire logic [2*CHANNELS-1:0] out_pa_data [0:3]
);
  logic prev_i_q2_pos_q, prev_q_q2_pos_q;
  logic [2*CHANNELS-1:0] pa_q [0:3];
  logic valid_q;

  logic [2*CHANNELS-1:0] next_pa [0:3];
  logic next_prev_i_q2_pos, next_prev_q_q2_pos;

  // Decode Fs/4-encoded raw bit to logical +1 (1'b1) or -1 (1'b0).
  function automatic logic decode_pos(
    input logic [2*CHANNELS-1:0] word,
    input int lane,
    input int component
  );
    logic raw_bit;
    begin
      raw_bit = word[2*lane + component];
      if (component == 0)
        decode_pos = ((lane % 2) == 0) ? raw_bit : ~raw_bit;
      else
        decode_pos = ((lane % 2) == 0) ? ~raw_bit : raw_bit;
    end
  endfunction

  // Map 3-bit tuple {q1_pos, q2_pos, q2_prev_pos} to 4-plane logical one-hot:
  //   y = (2*q1-1) + (2*q2-1) - (2*q2_prev-1) in {-3, -1, +1, +3}
  //   y == -3 -> 4'b0001 (plane 0)
  //   y == -1 -> 4'b0010 (plane 1)
  //   y == +1 -> 4'b0100 (plane 2)
  //   y == +3 -> 4'b1000 (plane 3)
  function automatic logic [3:0] encode_fourplane(
    input logic q1_pos,
    input logic q2_pos,
    input logic q2_prev_pos,
    input int lane,
    input int component
  );
    logic [3:0] logical_planes;
    logic negate_fs4;
    begin
      case ({q1_pos, q2_pos, q2_prev_pos})
        3'b001:  logical_planes = 4'b0001; // -1 + (-1) - (+1) = -3
        3'b000,
        3'b011,
        3'b101:  logical_planes = 4'b0010; // -1
        3'b010,
        3'b100,
        3'b111:  logical_planes = 4'b0100; // +1
        3'b110:  logical_planes = 4'b1000; // +1 + (+1) - (-1) = +3
        default: logical_planes = 4'b0010;
      endcase
      negate_fs4 = (component == 0) ? ((lane % 2) == 1) : ((lane % 2) == 0);
      encode_fourplane = negate_fs4 ? ~logical_planes : logical_planes;
    end
  endfunction

  always_comb begin : p_encode
    logic q1_i, q1_q, q2_i, q2_q;
    logic q2_prev_i, q2_prev_q;
    logic [3:0] p_i, p_q;

    for (int p = 0; p < 4; p++) next_pa[p] = '0;

    for (int lane = 0; lane < CHANNELS; lane++) begin
      q1_i = decode_pos(in_stage1_data, lane, 0);
      q1_q = decode_pos(in_stage1_data, lane, 1);
      q2_i = decode_pos(in_stage2_data, lane, 0);
      q2_q = decode_pos(in_stage2_data, lane, 1);

      q2_prev_i = (lane == 0) ? prev_i_q2_pos_q : decode_pos(in_stage2_data, lane - 1, 0);
      q2_prev_q = (lane == 0) ? prev_q_q2_pos_q : decode_pos(in_stage2_data, lane - 1, 1);

      p_i = encode_fourplane(q1_i, q2_i, q2_prev_i, lane, 0);
      p_q = encode_fourplane(q1_q, q2_q, q2_prev_q, lane, 1);

      for (int p = 0; p < 4; p++) begin
        next_pa[p][2*lane]     = p_i[p];
        next_pa[p][2*lane + 1] = p_q[p];
      end
    end

    next_prev_i_q2_pos = decode_pos(in_stage2_data, CHANNELS - 1, 0);
    next_prev_q_q2_pos = decode_pos(in_stage2_data, CHANNELS - 1, 1);
  end

  assign in_ready  = !valid_q || out_ready;
  assign out_valid = valid_q;
  genvar gp;
  generate
    for (gp = 0; gp < 4; gp++) begin : g_out
      assign out_pa_data[gp] = pa_q[gp];
    end
  endgenerate

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      // Matches historical thermo5_mash_weighted_encoder reset (prev_q2 = -1).
      prev_i_q2_pos_q <= 1'b0;
      prev_q_q2_pos_q <= 1'b0;
      valid_q         <= 1'b0;
      for (int p = 0; p < 4; p++) pa_q[p] <= '0;
    end else begin
      if (in_ready) valid_q <= in_valid;
      if (in_valid && in_ready) begin
        for (int p = 0; p < 4; p++) pa_q[p] <= next_pa[p];
        prev_i_q2_pos_q <= next_prev_i_q2_pos;
        prev_q_q2_pos_q <= next_prev_q_q2_pos;
      end
    end
  end
endmodule

`default_nettype wire
