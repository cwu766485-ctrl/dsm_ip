`timescale 1ns/1ps
`default_nettype none

// Round 13 F4: formal reset sequencing and ratio-free AXI-Lite -> core reset
// ordering.
//
// Real RTL: dsm_reset_seq for AXI-Lite (four-phase peer acknowledge, timeout
// escape), source and core, plus dsm_freeze_handshake. common_aresetn (arst_n)
// is a free input, so power-on and arbitrary runtime reset pulses are
// explored. Each design clock toggles on a free tick (half period >= 2 gclk)
// and may stop. The two handshake synchronizer first stages are snipped and
// pinned to metastability models (new or one-gclk-old value). No clock-ratio
// relation is assumed.
module thermo5_r13_reset_order_harness #(
  parameter int TIMEOUT = 32
) (
  input  wire logic gclk,
  input  wire logic boot_n,
  input  wire logic arst_n,
  input  wire logic atick, stick, ctick,
  input  wire logic [1:0] msel
);
  // ---------------------------------------------------------------- clocks
  logic ac, sc, cc, ac_q, sc_q, cc_q;
  logic [1:0] a_age, s_age, c_age;
  always_ff @(posedge gclk or negedge boot_n) begin
    if (!boot_n) begin
      {ac, sc, cc} <= '0; {a_age, s_age, c_age} <= '0;
    end else begin
      if (atick) begin ac <= ~ac; a_age <= '0; end else if (a_age != 2'd3) a_age <= a_age + 2'd1;
      if (stick) begin sc <= ~sc; s_age <= '0; end else if (s_age != 2'd3) s_age <= s_age + 2'd1;
      if (ctick) begin cc <= ~cc; c_age <= '0; end else if (c_age != 2'd3) c_age <= c_age + 2'd1;
    end
  end
  asm_a_half: assume property (@(posedge gclk) atick |-> a_age >= 2'd1);
  asm_s_half: assume property (@(posedge gclk) stick |-> s_age >= 2'd1);
  asm_c_half: assume property (@(posedge gclk) ctick |-> c_age >= 2'd1);
  always_ff @(posedge gclk or negedge boot_n)
    if (!boot_n) {ac_q, sc_q, cc_q} <= '0; else {ac_q, sc_q, cc_q} <= {ac, sc, cc};
  wire logic c_rose = cc && !cc_q;

  // ------------------------------------------------------------------- DUT
  logic axil_freeze_n, axil_rst_n, axil_timed_out;
  logic axis_freeze_n, axis_rst_n, core_freeze_n, core_rst_n;
  logic axil_hold_c, axil_ack;
  dsm_reset_seq #(.HOLD(2), .ACK_TIMEOUT(TIMEOUT)) u_axil (
    .clk(ac), .arst_n(arst_n), .peer_ack(axil_ack),
    .freeze_n(axil_freeze_n), .rst_n(axil_rst_n), .timed_out(axil_timed_out));
  dsm_freeze_handshake u_hs (
    .req_clk(ac), .req_freeze_n(axil_freeze_n),
    .peer_clk(cc), .peer_hold(axil_hold_c), .ack(axil_ack));
  dsm_reset_seq u_axis (
    .clk(sc), .arst_n(arst_n), .peer_ack(1'b1),
    .freeze_n(axis_freeze_n), .rst_n(axis_rst_n), .timed_out());
  dsm_reset_seq u_core (
    .clk(cc), .arst_n(arst_n), .peer_ack(1'b1),
    .freeze_n(core_freeze_n), .rst_n(core_rst_n), .timed_out());

  // ------------------------------------------- metastability (snipped nets)
  // First synchronizer stages u_hs.c1_q (core) and u_hs.a1_q (AXI-Lite) are
  // snipped; each bit resolves to its source now or one gclk earlier.
  logic [1:0] r_d1, c_d1;
  always_ff @(posedge gclk) begin
    r_d1 <= u_hs.r_q;
    c_d1 <= u_hs.p_q;
  end
  logic [1:0] c1_m, a1_m;
  always_ff @(posedge cc)
    for (int b = 0; b < 2; b++) c1_m[b] <= msel[b] ? r_d1[b] : u_hs.r_q[b];
  always_ff @(posedge ac)
    for (int b = 0; b < 2; b++) a1_m[b] <= msel[b] ? c_d1[b] : u_hs.p_q[b];
  asm_c1_model: assume property (@(posedge gclk) u_hs.c1_q == c1_m);
  asm_a1_model: assume property (@(posedge gclk) u_hs.a1_q == a1_m);

  // ------------------------------------------------------- initialization
  // Sequencer state at power-up is arbitrary (no reset pin, like silicon).
  // Ordering is required from the first complete release onwards: each
  // sequencer has been fully released once and the core has observed the
  // released AXI-Lite request.
  logic axil_init, axis_init, core_init, hs_init;
  always_ff @(posedge gclk or negedge boot_n)
    if (!boot_n) {axil_init, axis_init, core_init, hs_init} <= '0;
    else begin
      // Released state as written by the release branch of dsm_reset_seq.
      if (axil_freeze_n && axil_rst_n && u_axil.hold_q == '0 && u_axil.tmo_q == '0 &&
          !u_axil.timed_out_q) axil_init <= 1'b1;
      if (axis_freeze_n && axis_rst_n && u_axis.hold_q == '0) axis_init <= 1'b1;
      if (core_freeze_n && core_rst_n && u_core.hold_q == '0) core_init <= 1'b1;
      // Handshake pipeline flushed in the released state (both stages low).
      // Handshake converged: every stage and one-gclk-old source equals the
  // requester's idle state.
      if (axil_timed_out) hs_init <= 1'b0;       // re-converge after a timeout
      else if (axil_init && axil_freeze_n && u_hs.c1_q == u_hs.r_q && u_hs.c_q == u_hs.r_q &&
          u_hs.p_q == u_hs.r_q &&
          u_hs.a1_q == u_hs.r_q && u_hs.a_q == u_hs.r_q && r_d1 == u_hs.r_q && c_d1 == u_hs.r_q &&
          !(u_hs.r_q[0] ^ u_hs.r_q[1]))
        hs_init <= 1'b1;
    end

  // ------------------------------------------------------- reset sequencing
  // Applied to every sequencer: reset asserts only after freeze; freeze is
  // never released while reset is asserted; freeze releases only after reset.
  `define R13_SEQ_PROPS(tag, fz, rs) \
    a_``tag``_rst_after_freeze: assert property (@(posedge gclk) disable iff (!boot_n) \
      tag``_init && $past(tag``_init) && ($past(rs) && !(rs)) |-> !$past(fz)); \
    a_``tag``_no_unfreeze_in_reset: assert property (@(posedge gclk) disable iff (!boot_n) \
      tag``_init && (fz) |-> (rs)); \
    a_``tag``_unfreeze_after_release: assert property (@(posedge gclk) disable iff (!boot_n) \
      tag``_init && $past(tag``_init) && (!$past(fz) && (fz)) |-> $past(rs));
  `R13_SEQ_PROPS(axil, axil_freeze_n, axil_rst_n)
  `R13_SEQ_PROPS(axis, axis_freeze_n, axis_rst_n)
  `R13_SEQ_PROPS(core, core_freeze_n, core_rst_n)

  // ------------------------------------------------ cross-domain ordering
  // While the AXI-Lite reset is asserted (unless it was forced by the
  // acknowledge timeout), the core blocks mailbox capture.
  a_axil_reset_core_blocked: assert property (@(posedge gclk) disable iff (!boot_n)
    hs_init && !axil_rst_n && !axil_timed_out |-> axil_hold_c);

  // The timeout escape fires only when the core clock was (nearly) stopped:
  // counting core rising edges after the request state was raised, in the
  // part of the timeout window that still
  // leaves room for the acknowledge to return (up to AXI-Lite cycle
  // TIMEOUT-6 of the sequence), fewer than 7 occurred. (Request step, 2-flop
  // sync, one Gray step and metastability need at most 6 core edges; the
  // echo needs at most 4 AXI-Lite edges plus the sequencer decision.)
  logic [3:0] core_edges_in_window;
  always_ff @(posedge gclk or negedge boot_n)
    if (!boot_n) core_edges_in_window <= '0;
    else if (axil_freeze_n || !(u_hs.r_q[0] ^ u_hs.r_q[1])) core_edges_in_window <= '0;
    else if (c_rose && !u_axil.tmo_q[TIMEOUT-6] && core_edges_in_window != 4'hf)
      core_edges_in_window <= core_edges_in_window + 4'd1;
  a_timeout_needs_stopped_core: assert property (@(posedge gclk) disable iff (!boot_n)
    hs_init && (axil_timed_out && !$past(axil_timed_out)) |-> core_edges_in_window < 4'd7);

  // Witnesses.
  c_ack_path_reset: cover property (@(posedge gclk) disable iff (!boot_n)
    $fell(axil_rst_n) && !axil_timed_out);
  c_timeout_path_reset: cover property (@(posedge gclk) disable iff (!boot_n)
    $fell(axil_rst_n) && axil_timed_out);
  c_back_to_back_reset: cover property (@(posedge gclk) disable iff (!boot_n)
    $rose(axil_freeze_n) ##[1:20] $fell(axil_freeze_n) ##[1:$] ($fell(axil_rst_n) && !axil_timed_out));
  c_all_released: cover property (@(posedge gclk) disable iff (!boot_n)
    axil_freeze_n && axis_freeze_n && core_freeze_n);
endmodule

`default_nettype wire
