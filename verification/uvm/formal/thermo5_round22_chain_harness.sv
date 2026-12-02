`timescale 1ns/1ps
`default_nettype none

// Real EF2 chain starting at the post-gearbox stream interface. An aligned
// start can occur every seventh core word. An explicit end is packet-local.
module thermo5_round22_chain_harness (
  input logic clk, rst_n, offer, mark_boundary,
  input logic [3:0] pa_ready
);
  logic held, first_edge, frame_start, packet_end;
  logic [5:0] packet_word;
  logic [2:0] word_in_quantum;
  wire in_ready, config_boundary;
  wire in_valid = first_edge && (offer || held);
  wire [3:0] pa_valid;
  wire [63:0] pa_data [0:3];

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      held <= 0;
      first_edge <= 0;
      frame_start <= 1;
      packet_end <= 0;
      packet_word <= 0;
      word_in_quantum <= 0;
    end else begin
      first_edge <= 1;
      held <= in_valid && !in_ready;
      if (in_valid && in_ready) begin
        packet_word <= packet_end ? 0 : packet_word + 1'b1;
        packet_end <= packet_word == 54;
        word_in_quantum <= word_in_quantum == 6 ? 0 : word_in_quantum + 1'b1;
        frame_start <= packet_end || (word_in_quantum == 6 && mark_boundary);
      end
    end
  end

  tid32_thermo5_frontend_tx #(
    .W(16), .STEP(5120), .TIDSM_ORDER(2), .DSM_ARCH(2), .MAX_TAPS(1),
    .INTERP_TAPS(2), .INTERP_CENTERED_CUBIC(1'b1), .BYPASS_DPD(1'b0)
  ) dut (
    .clk, .rst_n, .enable(1'b1),
    .in_valid, .in_ready, .in_frame_start(frame_start), .in_frame_end(packet_end),
    .in_frame_gain(16'sd16384), .in_i_vec('0), .in_q_vec('0),
    .dpd_active_taps(3'd1), .c1_re(64'sd16384), .c1_im('0), .c3_re('0),
    .c3_im('0), .c5_re('0), .c5_im('0),
    .dpd_config_boundary(config_boundary), .pa_valid, .pa_ready, .pa_data
  );

  wire q1_start = dut.g_interp2_centered.u_interp_2.q1_start;
  wire [1:0] count = dut.g_interp2_centered.u_interp_2.q_count;
  wire target = count != 2 && q1_start;
  a_c3_chain: assert property (@(posedge clk) disable iff (!rst_n) !target);
  c_c3_chain: cover property (@(posedge clk) disable iff (!rst_n) target);
  c_c3_tail_drop: cover property (@(posedge clk) disable iff (!rst_n)
      dut.g_interp2_centered.u_interp_2.drop_head_tail);
  c_c3_pa_stall: cover property (@(posedge clk) disable iff (!rst_n)
      (&pa_valid) && !(&pa_ready));
  c_c3_pop_without_replacement: cover property (@(posedge clk) disable iff (!rst_n)
      count == 2 && q1_start && dut.g_interp2_centered.u_interp_2.pop_head &&
      !dut.g_interp2_centered.u_interp_2.push_input ##1 target);
endmodule

`default_nettype wire
