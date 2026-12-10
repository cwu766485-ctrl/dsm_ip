`timescale 1ns/1ps
`default_nettype none

// Round 12 proof for the Ac_conv01 convergence on drain_complete. The core
// may only treat the FIFO as drained when the four-phase drain acknowledge
// for its current request has arrived; that acknowledge must never reach the
// core before the final source write pointer, so the core cannot observe
// "acknowledged and FIFO empty" while an accepted beat is still unread.
// (The previous ingress_closed design violated this: a closure pulse from an
// earlier stop could be applied to a later stop. Counterexample recorded in
// the Round 12 report.)
//
// DUT: product-configured AXI-Lite wrapper (compile-time EF1, Generic FIFO,
// DPD_MAX_TAPS=1). RESET_SEQUENCER=0 with all three resets tied to boot_n:
// after power-on reset this is cycle-identical to the sequenced product.
// fifo_rd_ready is snipped (any read behaviour), which over-approximates the
// core datapath. Clock and metastability model as in the other Round 12
// harnesses. No clock-ratio relation is assumed: drain completion compares the
// core pop count with the source accepted-beat snapshot carried by the
// four-phase acknowledge.
module thermo5_r12_drain_order_harness (
  input  wire logic          gclk,
  input  wire logic          boot_n,
  input  wire logic          atick, stick, ctick,
  input  wire logic [5:0]    msel,
  input  wire logic [7:0]    awaddr,
  input  wire logic          awvalid,
  input  wire logic [31:0]   wdata,
  input  wire logic [3:0]    wstrb,
  input  wire logic          wvalid,
  input  wire logic          bready,
  input  wire logic [7:0]    araddr,
  input  wire logic          arvalid,
  input  wire logic          rready,
  input  wire logic          tvalid,
  input  wire logic          tlast,
  input  wire logic          tuser_frame_start,
  input  wire logic [15:0]   tuser_frame_gain,
  input  wire logic [3:0]    pa_ready
);
  // ---------------------------------------------------------------- clocks
  logic ac, sc, cc, ac_q, sc_q, cc_q;
  logic [1:0] a_age, s_age, c_age;
  logic core_edge_seen;   // a core rising edge since the last source rising edge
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
  wire logic a_rose = ac && !ac_q, s_rose = sc && !sc_q, c_rose = cc && !cc_q;

  // ------------------------------------------------------------------- DUT
  logic awready, wready_o, bvalid, arready, rvalid, tready, fifo_full;
  logic [1:0] bresp, rresp;
  logic [31:0] rdata;
  logic core_underflow, core_protocol_error, core_run_request, core_tx_active;
  logic [3:0] pa_valid, pa_channel_mask;
  logic [63:0] pa_data [0:3];
  logic cfg_busy, cfg_done, cfg_error, pa_contract_weighted, dsm_switch_busy;
  logic [1:0] active_dsm_arch;
  logic pa_frame_start, pa_frame_end, pa_tail;
  logic [15:0] pa_config_id;
  tid32_thermo5_axi_lite_axis_frontend_tx #(
    .W(16), .GAIN_W(16), .STEP(7168), .DPD_MAX_TAPS(1), .INTERP_TAPS(2),
    .INTERP_CENTERED_CUBIC(1'b1), .BYPASS_DPD(1'b0), .FPGA_USE_XPM_FIFO(1'b0),
    .COMMON_RESET_EPOCH(1'b1), .TIDSM_ORDER(2), .ENABLE_RUNTIME_DSM(1'b0),
    .STATIC_DSM_ARCH(0), .RESET_SEQUENCER(1'b0)
  ) dut (
    .s_axil_aclk(ac), .s_axil_aresetn(boot_n),
    .s_axil_awaddr(awaddr), .s_axil_awvalid(awvalid), .s_axil_awready(awready),
    .s_axil_wdata(wdata), .s_axil_wstrb(wstrb), .s_axil_wvalid(wvalid), .s_axil_wready(wready_o),
    .s_axil_bresp(bresp), .s_axil_bvalid(bvalid), .s_axil_bready(bready),
    .s_axil_araddr(araddr), .s_axil_arvalid(arvalid), .s_axil_arready(arready),
    .s_axil_rdata(rdata), .s_axil_rresp(rresp), .s_axil_rvalid(rvalid), .s_axil_rready(rready),
    .s_axis_aclk(sc), .s_axis_aresetn(boot_n), .s_axis_tvalid(tvalid), .s_axis_tready(tready),
    .s_axis_tlast(tlast), .s_axis_i_vec('0), .s_axis_q_vec('0),
    .s_axis_tuser_frame_start(tuser_frame_start), .s_axis_tuser_frame_gain(tuser_frame_gain),
    .s_axis_fifo_full(fifo_full), .core_clk(cc), .core_aresetn(boot_n),
    .core_underflow(core_underflow), .core_protocol_error(core_protocol_error),
    .core_run_request(core_run_request), .core_tx_active(core_tx_active),
    .pa_valid(pa_valid), .pa_data(pa_data), .pa_ready(pa_ready),
    .cfg_busy(cfg_busy), .cfg_done(cfg_done), .cfg_error(cfg_error),
    .active_dsm_arch(active_dsm_arch), .pa_contract_weighted(pa_contract_weighted),
    .pa_channel_mask(pa_channel_mask), .dsm_switch_busy(dsm_switch_busy),
    .pa_frame_start(pa_frame_start), .pa_frame_end(pa_frame_end), .pa_tail(pa_tail),
    .pa_config_id(pa_config_id)
  );

  // ------------------------------------------- metastability (snipped nets)
  // Snipped: afifo.wr_gray_rd_sync1_q, afifo.rd_gray_wr_sync1_q,
  // drain_ack_c1, drain_req_s1, run_s1, u_cfg.run_sync1.
  logic [4:0] wg_d1, rg_d1; logic ack_d1, req_d1, runq_d1;
  always_ff @(posedge gclk) begin
    wg_d1 <= dut.u_cdc.g_generic_fifo.u_async_fifo.wr_gray_q;
    rg_d1 <= dut.u_cdc.g_generic_fifo.u_async_fifo.rd_gray_q;
    ack_d1 <= dut.drain_ack_s;
    req_d1 <= dut.drain_req_c;
    runq_d1 <= dut.u_cfg.run_request_q;
  end
  logic [4:0] wsync_c_m, rsync_s_m; logic ack_c1_m, req_s1_m, run_s1_m, run_c1_m;
  always_ff @(posedge cc or negedge boot_n)
    if (!boot_n) begin wsync_c_m <= '0; ack_c1_m <= 1'b0; run_c1_m <= 1'b0; end
    else begin
      for (int b = 0; b < 5; b++)
        wsync_c_m[b] <= msel[0] ? wg_d1[b] : dut.u_cdc.g_generic_fifo.u_async_fifo.wr_gray_q[b];
      ack_c1_m <= msel[1] ? ack_d1 : dut.drain_ack_s;
      run_c1_m <= msel[2] ? runq_d1 : dut.u_cfg.run_request_q;
    end
  always_ff @(posedge sc or negedge boot_n)
    if (!boot_n) begin rsync_s_m <= '0; run_s1_m <= 1'b0; req_s1_m <= 1'b0; end
    else begin
      for (int b = 0; b < 5; b++)
        rsync_s_m[b] <= msel[3] ? rg_d1[b] : dut.u_cdc.g_generic_fifo.u_async_fifo.rd_gray_q[b];
      run_s1_m <= msel[4] ? runq_d1 : dut.u_cfg.run_request_q;
      req_s1_m <= msel[5] ? req_d1 : dut.drain_req_c;
    end
  asm_m0: assume property (@(posedge gclk) dut.u_cdc.g_generic_fifo.u_async_fifo.wr_gray_rd_sync1_q == wsync_c_m);
  asm_m1: assume property (@(posedge gclk) dut.u_cdc.g_generic_fifo.u_async_fifo.rd_gray_wr_sync1_q == rsync_s_m);
  asm_m2: assume property (@(posedge gclk) dut.drain_ack_c1 == ack_c1_m);
  asm_m5: assume property (@(posedge gclk) dut.drain_req_s1 == req_s1_m);
  asm_m3: assume property (@(posedge gclk) dut.run_s1 == run_s1_m);
  asm_m4: assume property (@(posedge gclk) dut.u_cfg.run_sync1 == run_c1_m);

  // ------------------------------------------------------------ property
  wire logic [4:0] wb = dut.u_cdc.g_generic_fifo.u_async_fifo.wr_bin_q;
  wire logic [4:0] rb = dut.u_cdc.g_generic_fifo.u_async_fifo.rd_bin_q;
  // Reference counts kept by the harness: beats written into the FIFO,
  // counted on the FIFO write clock with the FIFO write-side reset.
  logic [7:0] pushes_ref, pushes_at_ack_q;
  logic ack_s_prev;
  always_ff @(posedge sc or negedge dut.u_cdc.s_rst_n)
    if (!dut.u_cdc.s_rst_n) pushes_ref <= '0;
    else if (dut.u_cdc.g_generic_fifo.u_async_fifo.wr_push) pushes_ref <= pushes_ref + 8'd1;
  wire logic ack_rose_now = dut.drain_ack_s && !ack_s_prev;
  wire logic [7:0] pushes_at_ack = ack_rose_now ? pushes_ref : pushes_at_ack_q;
  always_ff @(posedge gclk or negedge boot_n)
    if (!boot_n) begin ack_s_prev <= 1'b0; pushes_at_ack_q <= '0; end
    else begin ack_s_prev <= dut.drain_ack_s; pushes_at_ack_q <= pushes_at_ack; end
  // No beat is accepted on the source edge where the acknowledge rises.
  a_ack_rise_closed: assert property (@(posedge gclk) disable iff (!boot_n)
    ack_rose_now |-> pushes_ref == $past(pushes_ref));

  // Lemmas: the design's counters track the FIFO pointers.
  l_accept_count: assert property (@(posedge gclk) disable iff (!boot_n)
    dut.src_accept_count_q == pushes_ref);
  l_pop_count: assert property (@(posedge gclk) disable iff (!boot_n)
    dut.core_pop_count[4:0] == rb);
  l_push_ptr: assert property (@(posedge gclk) disable iff (!boot_n)
    pushes_ref[4:0] == wb);

  // The snapshot equals the true number of accepted beats when the
  // acknowledge rose, and ingress was closed on that edge.
  a_snapshot_is_true_count: assert property (@(posedge gclk) disable iff (!boot_n)
    dut.drain_ack_s |-> dut.drain_snap_s == pushes_at_ack);
  // The core's copy used for the decision equals the source snapshot.
  a_snap_c_matches: assert property (@(posedge gclk) disable iff (!boot_n)
    (dut.drain_state_q == dut.DRAIN_ACKED) && dut.drain_ack_c3 |-> dut.drain_snap_c == dut.drain_snap_s);
  // Drain decision: every beat accepted up to the acknowledged closure has
  // been popped from the FIFO.
  a_drain_complete_safe: assert property (@(posedge gclk) disable iff (!boot_n)
    (dut.drain_state_q == dut.DRAIN_ACKED) && dut.drain_ack_c3 && !dut.drain_pop_ahead[7] |->
    !(8'(dut.core_pop_count - pushes_at_ack) >= 8'd128));

  // Witnesses.
  c_drain_after_traffic: cover property (@(posedge gclk) disable iff (!boot_n)
    (dut.drain_state_q == dut.DRAIN_ACKED) && dut.drain_ack_c3 && !dut.drain_pop_ahead[7] &&
    pushes_at_ack != 8'd0);
  c_stop_restart_stop: cover property (@(posedge gclk) disable iff (!boot_n)
    dut.drain_state_q == dut.DRAIN_ACKED ##[1:$] dut.drain_state_q == dut.DRAIN_IDLE
    ##[1:$] dut.drain_state_q == dut.DRAIN_ACKED);
  c_drain_completes: cover property (@(posedge gclk) disable iff (!boot_n)
    dut.core_tx_active_q ##1 !dut.core_tx_active_q && pushes_ref != 8'd0);
endmodule

`default_nettype wire
