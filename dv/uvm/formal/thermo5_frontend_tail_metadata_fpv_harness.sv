`timescale 1ns/1ps
`default_nettype none

// Full-frontend metadata composition proof for tid32_thermo5_frontend_tx
// (u_cdc_to_frame_gain_fifo -> u_frame_gain -> u_interp_1 ->
//  u_interp_to_dpd_elastic -> u_memory_dpd -> u_dpd_to_interp_elastic -> u_interp_2).
//
// Uses compositional 1-bit stream-order lemmas (proven in-tool and promoted via
// fvassume) to prove at full frontend scope (zero black boxes, arbitrary input
// bubbles and arbitrary PA backpressure):
//  1. u_interp_1:277:1/1/1/1 unreachable (LEGAL_TAIL_ASSERTION_CONTEXT)
//  2. u_interp_2:277:1/1/1/1 unreachable (LEGAL_TAIL_ASSERTION_CONTEXT)
//  3. u_interp_2:74:0/1 unreachable      (STAGE2_TAIL_PROTOCOL)
module thermo5_frontend_tail_metadata_fpv_harness (
  input logic clk,
  input logic rst_n,
  input logic in_valid,
  input logic [3:0] pa_ready
);
  logic [2:0] frame_phase;
  logic [2:0] packet_frame;
  logic in_ready;
  logic [3:0] pa_valid;
  logic [63:0] pa_data [0:3];
  logic dpd_config_boundary;

  wire logic in_frame_start = (frame_phase == 3'd0);
  wire logic in_frame_end   = (frame_phase == 3'd6) && (packet_frame == 3'd7);
  wire logic in_fire        = in_valid && in_ready;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      frame_phase  <= 3'd0;
      packet_frame <= 3'd0;
    end else if (in_fire) begin
      if (frame_phase == 3'd6) begin
        frame_phase  <= 3'd0;
        packet_frame <= packet_frame + 3'd1;
      end else begin
        frame_phase <= frame_phase + 3'd1;
      end
    end
  end

  as_in_hold: assume property (@(posedge clk) disable iff (!rst_n)
    in_valid && !in_ready |=> in_valid);

  tid32_thermo5_frontend_tx #(
    .W(16), .IN_LANES(8), .DPD_LANES(16), .MAX_TAPS(1), .INTERP_TAPS(2),
    .INTERP_CENTERED_CUBIC(1'b1), .GAIN_W(16), .STEP(5120),
    .HOLD_STATE_ON_DISABLE(1'b0), .BYPASS_DPD(1'b0), .TIDSM_ORDER(2)
  ) u_frontend (
    .clk(clk), .rst_n(rst_n), .enable(1'b1),
    .in_valid(in_valid), .in_ready(in_ready),
    .in_frame_start(in_frame_start), .in_frame_end(in_frame_end),
    .in_frame_gain(16'sd16384), .in_i_vec('0), .in_q_vec('0),
    .dpd_active_taps(3'd1),
    .c1_re(16'sh4000), .c1_im(16'sd0),
    .c3_re(16'sd0), .c3_im(16'sd0),
    .c5_re(16'sd0), .c5_im(16'sd0),
    .pa_valid(pa_valid), .pa_data(pa_data),
    .dpd_config_boundary(dpd_config_boundary), .pa_ready(pa_ready)
  );

  // --- Ghost 1-bit observers at each stage boundary ---
  // Upstream of u_interp_1: after any frame_end, the next valid word has frame_start=1.
  // Track "last accepted word at each boundary had end=1" (initialized to 1 at reset
  // because the very first word has start=1).
  logic exp_s_in, exp_s_f0, exp_s_gain;
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      exp_s_in   <= 1'b1;
      exp_s_f0   <= 1'b1;
      exp_s_gain <= 1'b1;
    end else begin
      if (in_fire)
        exp_s_in <= in_frame_end;
      if (u_frontend.ingress_valid && u_frontend.gain_input_ready)
        exp_s_f0 <= u_frontend.ingress_frame_end;
      if (u_frontend.gain_valid && u_frontend.gain_ready)
        exp_s_gain <= u_frontend.gain_frame_end;
    end
  end

  // Helper: u_cdc_to_frame_gain_fifo preserves (end -> next is start)
  wire logic f0_c1 = (u_frontend.u_cdc_to_frame_gain_fifo.count_q == 2'd1);
  wire logic f0_c2 = (u_frontend.u_cdc_to_frame_gain_fifo.count_q == 2'd2);
  wire logic f0_r  = u_frontend.u_cdc_to_frame_gain_fifo.rd_ptr_q;
  wire logic [1:0] f0_m0 = u_frontend.u_cdc_to_frame_gain_fifo.meta_mem[f0_r][1:0];   // {end, start}
  wire logic [1:0] f0_m1 = u_frontend.u_cdc_to_frame_gain_fifo.meta_mem[~f0_r][1:0];

  a_l1_in_end_start: assert property (@(posedge clk) disable iff (!rst_n)
    ((in_valid && exp_s_in) -> in_frame_start) && !(in_valid && in_frame_start && in_frame_end));

  a_l2_f0_preserves: assert property (@(posedge clk) disable iff (!rst_n)
    (u_frontend.u_cdc_to_frame_gain_fifo.count_q <= 2'd2) &&
    ((u_frontend.u_cdc_to_frame_gain_fifo.count_q == 2'd0) -> (exp_s_f0 == exp_s_in)) &&
    (f0_c1 -> ((exp_s_f0 -> f0_m0[0]) && (f0_m0[1] == exp_s_in) && !(f0_m0[1] && f0_m0[0]))) &&
    (f0_c2 -> ((exp_s_f0 -> f0_m0[0]) && (f0_m0[1] -> f0_m1[0]) && (f0_m1[1] == exp_s_in) &&
               !(f0_m0[1] && f0_m0[0]) && !(f0_m1[1] && f0_m1[0]))));

  // Helper: u_frame_gain preserves (end -> next is start) across s0, s1, out
  wire logic fg_v0 = u_frontend.u_frame_gain.s0_valid;
  wire logic fg_v1 = u_frontend.u_frame_gain.s1_valid;
  wire logic fg_vo = u_frontend.u_frame_gain.out_valid;
  wire logic fg_s0 = u_frontend.u_frame_gain.s0_frame_start;
  wire logic fg_e0 = u_frontend.u_frame_gain.s0_frame_end;
  wire logic fg_s1 = u_frontend.u_frame_gain.s1_frame_start;
  wire logic fg_e1 = u_frontend.u_frame_gain.s1_frame_end;
  wire logic fg_so = u_frontend.u_frame_gain.out_frame_start;
  wire logic fg_eo = u_frontend.u_frame_gain.out_frame_end;

  // Chain invariant through u_frame_gain (3 stages: out -> s1 -> s0 -> f0)
  // Compute expected-start flag propagating from gain_out back to f0_out.
  wire logic fg_after_vo = fg_vo ? fg_eo : exp_s_gain;
  wire logic fg_after_v1 = fg_v1 ? fg_e1 : fg_after_vo;
  wire logic fg_after_v0 = fg_v0 ? fg_e0 : fg_after_v1;

  a_l3_gain_preserves: assert property (@(posedge clk) disable iff (!rst_n)
    (fg_vo -> ((exp_s_gain -> fg_so) && !(fg_eo && fg_so))) &&
    (fg_v1 -> ((fg_after_vo -> fg_s1) && !(fg_e1 && fg_s1))) &&
    (fg_v0 -> ((fg_after_v1 -> fg_s0) && !(fg_e0 && fg_s0))) &&
    (fg_after_v0 == exp_s_f0));

  // --- Downstream of u_interp_1: 1-bit regular language (01 (00)* 10)* on {tail, start} ---
  // exp_t_*: 1 means next transfer MUST be {tail=0, start=1};
  //          0 means next transfer MUST be {tail=0, start=0} or {tail=1, start=0} (never start=1).
  logic exp_t_i1, exp_t_b1, exp_t_dpd, exp_t_b2;
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      exp_t_i1  <= 1'b1;
      exp_t_b1  <= 1'b1;
      exp_t_dpd <= 1'b1;
      exp_t_b2  <= 1'b1;
    end else begin
      if (u_frontend.i1_valid && u_frontend.i1_ready)
        exp_t_i1 <= u_frontend.i1_tail;
      if (u_frontend.i1_buf_valid && u_frontend.i1_buf_ready)
        exp_t_b1 <= u_frontend.i1_buf_meta[1];
      if (u_frontend.dpd_valid && u_frontend.dpd_ready)
        exp_t_dpd <= u_frontend.dpd_meta[1];
      if (u_frontend.dpd_buf_valid && u_frontend.dpd_buf_ready)
        exp_t_b2 <= u_frontend.dpd_buf_meta[1];
    end
  end

  // Helper: u_interp_1 obeys target 1 and emits {tail, start} in (01 (00)* 10)*
  wire logic [1:0] i1_cnt = u_frontend.g_interp1_centered.u_interp_1.q_count;
  wire logic i1_q0s = u_frontend.g_interp1_centered.u_interp_1.q0_start;
  wire logic i1_q0e = u_frontend.g_interp1_centered.u_interp_1.q0_end;
  wire logic i1_q1s = u_frontend.g_interp1_centered.u_interp_1.q1_start;
  wire logic i1_q1e = u_frontend.g_interp1_centered.u_interp_1.q1_end;
  wire logic i1_tp  = u_frontend.g_interp1_centered.u_interp_1.tail_pending_q;

  a_l4_interp1_invariants: assert property (@(posedge clk) disable iff (!rst_n)
    (i1_cnt <= 2'd2) &&
    !u_frontend.g_interp1_centered.u_interp_1.q0_tail &&
    !u_frontend.g_interp1_centered.u_interp_1.q1_tail &&
    // Upstream end->start relation inside u_interp_1 queue
    ((i1_cnt == 2'd0) -> (exp_s_gain == (exp_t_i1 || i1_tp))) &&
    ((i1_cnt == 2'd1) -> (!(i1_q0e && i1_q0s) && (i1_q0e == exp_s_gain) &&
                          ((exp_t_i1 || i1_tp) -> i1_q0s) &&
                          (i1_q0s -> (exp_t_i1 || i1_tp)))) &&
    ((i1_cnt == 2'd2) -> (!(i1_q0e && i1_q0s) && !(i1_q1e && i1_q1s) &&
                          (i1_q0e -> i1_q1s) && (i1_q1e == exp_s_gain) &&
                          ((exp_t_i1 || i1_tp) -> i1_q0s) &&
                          (i1_q0s -> (exp_t_i1 || i1_tp)))) &&
    // Output {i1_tail, i1_frame_start} obeys (01 (00)* 10)*
    (u_frontend.i1_valid -> (
      (exp_t_i1  ? (!u_frontend.i1_tail &&  u_frontend.i1_frame_start)
                 : (!u_frontend.i1_frame_start)))));

  // Helper: u_interp_to_dpd_elastic preserves (01 (00)* 10)*
  wire logic [1:0] b1_cnt = u_frontend.u_interp_to_dpd_elastic.count_q;
  wire logic b1_r = u_frontend.u_interp_to_dpd_elastic.rd_ptr_q;
  wire logic [1:0] b1_m0 = u_frontend.u_interp_to_dpd_elastic.meta_mem[b1_r];
  wire logic [1:0] b1_m1 = u_frontend.u_interp_to_dpd_elastic.meta_mem[~b1_r];

  a_l5_b1_preserves: assert property (@(posedge clk) disable iff (!rst_n)
    (b1_cnt <= 2'd2) &&
    ((b1_cnt == 2'd0) -> (exp_t_b1 == exp_t_i1)) &&
    ((b1_cnt == 2'd1) -> ((exp_t_b1 ? (b1_m0 == 2'b01) : !b1_m0[0]) && (b1_m0[1] == exp_t_i1))) &&
    ((b1_cnt == 2'd2) -> ((exp_t_b1 ? (b1_m0 == 2'b01) : !b1_m0[0]) &&
                          (b1_m0[1] ? (b1_m1 == 2'b01) : !b1_m1[0]) &&
                          (b1_m1[1] == exp_t_i1))));

  // Helper: u_memory_dpd (11-stage pipe) preserves (01 (00)* 10)*
  logic dpd_ok;
  logic dpd_exp_chain;
  always_comb begin
    dpd_ok = 1'b1;
    dpd_exp_chain = exp_t_dpd;
    for (int k = 10; k >= 0; k--) begin
      if (u_frontend.g_memory_dpd.u_memory_dpd.g_lane[0].u_dpd.valid_pipe[k]) begin
        logic [1:0] mk;
        mk = u_frontend.g_memory_dpd.u_memory_dpd.meta_pipe[k];
        if (dpd_exp_chain) begin
          if (mk != 2'b01) dpd_ok = 1'b0;
        end else begin
          if (mk[0]) dpd_ok = 1'b0;
        end
        dpd_exp_chain = mk[1];
      end
    end
    if (dpd_exp_chain != exp_t_b1) dpd_ok = 1'b0;
  end

  a_l6_dpd_preserves: assert property (@(posedge clk) disable iff (!rst_n) dpd_ok);

  // Helper: u_dpd_to_interp_elastic preserves (01 (00)* 10)*
  wire logic [1:0] b2_cnt = u_frontend.u_dpd_to_interp_elastic.count_q;
  wire logic b2_r = u_frontend.u_dpd_to_interp_elastic.rd_ptr_q;
  wire logic [1:0] b2_m0 = u_frontend.u_dpd_to_interp_elastic.meta_mem[b2_r];
  wire logic [1:0] b2_m1 = u_frontend.u_dpd_to_interp_elastic.meta_mem[~b2_r];

  a_l7_b2_preserves: assert property (@(posedge clk) disable iff (!rst_n)
    (b2_cnt <= 2'd2) &&
    ((b2_cnt == 2'd0) -> (exp_t_b2 == exp_t_dpd)) &&
    ((b2_cnt == 2'd1) -> ((exp_t_b2 ? (b2_m0 == 2'b01) : !b2_m0[0]) && (b2_m0[1] == exp_t_dpd))) &&
    ((b2_cnt == 2'd2) -> ((exp_t_b2 ? (b2_m0 == 2'b01) : !b2_m0[0]) &&
                          (b2_m0[1] ? (b2_m1 == 2'b01) : !b2_m1[0]) &&
                          (b2_m1[1] == exp_t_dpd))));

  // Helper: u_interp_2 queue obeys (01 (00)* 10)*
  wire logic [1:0] i2_cnt = u_frontend.g_interp2_centered.u_interp_2.q_count;
  wire logic i2_q0s = u_frontend.g_interp2_centered.u_interp_2.q0_start;
  wire logic i2_q0e = u_frontend.g_interp2_centered.u_interp_2.q0_end;
  wire logic i2_q0t = u_frontend.g_interp2_centered.u_interp_2.q0_tail;
  wire logic i2_q1s = u_frontend.g_interp2_centered.u_interp_2.q1_start;
  wire logic i2_q1e = u_frontend.g_interp2_centered.u_interp_2.q1_end;
  wire logic i2_q1t = u_frontend.g_interp2_centered.u_interp_2.q1_tail;

  a_l8_interp2_queue: assert property (@(posedge clk) disable iff (!rst_n)
    (i2_cnt <= 2'd2) &&
    ((i2_cnt >= 2'd1) -> ((i2_q0e == i2_q0t) && !(i2_q0t && i2_q0s))) &&
    ((i2_cnt == 2'd1) -> (i2_q0t == exp_t_b2)) &&
    ((i2_cnt == 2'd2) -> ((i2_q1e == i2_q1t) && !(i2_q1t && i2_q1s) &&
                          (i2_q0t ? (i2_q1s && !i2_q1t) : !i2_q1s) &&
                          (i2_q1t == exp_t_b2))));

  // === FINAL TARGET ASSERTIONS & COVERS (3 FORMAL_OPEN BINS) ===
  a_interp1_277_unreachable:
    assert property (@(posedge clk) disable iff (!rst_n)
      !(i1_cnt == 2'd2 && i1_q0e && !i1_q1s));

  c_interp1_277:
    cover property (@(posedge clk) disable iff (!rst_n)
      i1_cnt == 2'd2 && i1_q0e && !i1_q1s);

  a_interp2_277_unreachable:
    assert property (@(posedge clk) disable iff (!rst_n)
      !(i2_cnt == 2'd2 && i2_q0e && !i2_q1s));

  c_interp2_277:
    cover property (@(posedge clk) disable iff (!rst_n)
      i2_cnt == 2'd2 && i2_q0e && !i2_q1s);

  a_interp2_74_0_1_unreachable:
    assert property (@(posedge clk) disable iff (!rst_n)
      !(!i2_q0e && u_frontend.g_interp2_centered.u_interp_2.next_is_boundary));

  c_interp2_74_0_1:
    cover property (@(posedge clk) disable iff (!rst_n)
      !i2_q0e && u_frontend.g_interp2_centered.u_interp_2.next_is_boundary);

  // Non-vacuity witness covers
  c_interp1_tail_fire:
    cover property (@(posedge clk) disable iff (!rst_n)
      u_frontend.g_interp1_centered.u_interp_1.tail_fire);
  c_interp2_tail_drop:
    cover property (@(posedge clk) disable iff (!rst_n)
      u_frontend.g_interp2_centered.u_interp_2.drop_head_tail);
  c_pa_valid:
    cover property (@(posedge clk) disable iff (!rst_n) |pa_valid);
endmodule

`default_nettype wire
