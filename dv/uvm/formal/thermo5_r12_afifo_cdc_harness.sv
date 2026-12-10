`timescale 1ns/1ps
`default_nettype none

// Round 12 block-level CDC proof for the Generic AFIFO (product 466x16).
//
// Clock model: one formal clock gclk. wc/rc toggle on free ticks, so every
// relative ordering of write and read clock edges, including coincident
// edges, is explored. Each half period lasts at least two gclk cycles, so the
// metastability window modeled below is shorter than half a clock period.
//
// Metastability model: run_thermo5_r12_cdc_formal.tcl snips the first stage
// of both Gray pointer synchronizers and pins them to explicit models. At each
// destination edge every bit independently resolves to the source value seen
// at that edge or one gclk earlier, so a bit changing near the edge may
// resolve either way. With half periods of at least two gclk, at most one
// source change falls in that window.
//
// Only power-on reset is applied (both domain resets are released after boot);
// runtime reset ordering is handled by dsm_reset_seq and the RDC qualifiers.
module thermo5_r12_afifo_cdc_harness #(
  parameter int DATA_W = 466,
  parameter int ADDR_W = 4
) (
  input  wire logic              gclk,
  input  wire logic              boot_n,
  input  wire logic              wtick,
  input  wire logic              rtick,
  input  wire logic              wvalid,
  input  wire logic              rready,
  input  wire logic              wfreeze_n,
  input  wire logic [ADDR_W:0]   rsel,
  input  wire logic [ADDR_W:0]   wsel,
  input  wire logic [DATA_W-1:0] wdata
);
  localparam int PTR_W = ADDR_W + 1;
  localparam int DEPTH = 1 << ADDR_W;

  // ---------------------------------------------------------------- clocks
  logic wc, rc;
  logic [1:0] w_age, r_age;   // gclk cycles since the last toggle (saturating)
  always_ff @(posedge gclk or negedge boot_n) begin
    if (!boot_n) begin
      wc <= 1'b0; rc <= 1'b0; w_age <= '0; r_age <= '0;
    end else begin
      if (wtick) begin wc <= ~wc; w_age <= '0; end
      else if (w_age != 2'd3) w_age <= w_age + 2'd1;
      if (rtick) begin rc <= ~rc; r_age <= '0; end
      else if (r_age != 2'd3) r_age <= r_age + 2'd1;
    end
  end
  // Half period >= 2 gclk cycles.
  asm_w_halfperiod: assume property (@(posedge gclk) wtick |-> w_age >= 2'd1);
  asm_r_halfperiod: assume property (@(posedge gclk) rtick |-> r_age >= 2'd1);

  // Rising edges, observed in the gclk cycle after the clock flop toggled.
  logic wc_q, rc_q;
  always_ff @(posedge gclk or negedge boot_n)
    if (!boot_n) begin wc_q <= 1'b0; rc_q <= 1'b0; end
    else begin wc_q <= wc; rc_q <= rc; end
  wire logic w_rose = wc && !wc_q;
  wire logic r_rose = rc && !rc_q;

  // Product contract: the write domain never offers data while frozen.
  asm_freeze_no_valid: assume property (@(posedge gclk) !wfreeze_n |-> !wvalid);

  // ------------------------------------------------------------------- DUT
  wire logic wr_ready, wr_full, rd_valid, rd_empty;
  wire logic [DATA_W-1:0] rd_data;
  wire logic [ADDR_W:0] rd_count;
  dsm_async_fifo #(.DATA_W(DATA_W), .ADDR_W(ADDR_W)) dut (
    .wr_clk(wc), .wr_rst_n(boot_n), .wr_freeze_n(wfreeze_n), .wr_data(wdata),
    .wr_valid(wvalid), .wr_ready(wr_ready), .wr_full(wr_full),
    .rd_clk(rc), .rd_rst_n(boot_n), .rd_data(rd_data), .rd_valid(rd_valid),
    .rd_ready(rready), .rd_empty(rd_empty), .rd_count(rd_count)
  );

  // ------------------------------------------- metastability (snipped nets)
  // Explicit first-stage synchronizer models. dut.wr_gray_rd_sync1_q and
  // dut.rd_gray_wr_sync1_q are snipped for formal (not for reset simulation)
  // and pinned to these registers. At a destination edge each bit
  // independently takes the source value seen at that edge or the value one
  // gclk earlier, so a bit changing near the edge may resolve either way.
  logic [PTR_W-1:0] wr_gray_d1, rd_gray_d1;   // source one gclk earlier
  always_ff @(posedge gclk) begin
    wr_gray_d1 <= dut.wr_gray_q;
    rd_gray_d1 <= dut.rd_gray_q;
  end
  logic [PTR_W-1:0] rsync1_m, wsync1_m;
  always_ff @(posedge rc or negedge boot_n) begin
    if (!boot_n) rsync1_m <= '0;
    else for (int b = 0; b < PTR_W; b++)
      rsync1_m[b] <= rsel[b] ? wr_gray_d1[b] : dut.wr_gray_q[b];
  end
  always_ff @(posedge wc or negedge boot_n) begin
    if (!boot_n) wsync1_m <= '0;
    else for (int b = 0; b < PTR_W; b++)
      wsync1_m[b] <= wsel[b] ? rd_gray_d1[b] : dut.rd_gray_q[b];
  end
  asm_rsync_model: assume property (@(posedge gclk) dut.wr_gray_rd_sync1_q == rsync1_m);
  asm_wsync_model: assume property (@(posedge gclk) dut.rd_gray_wr_sync1_q == wsync1_m);

  // ------------------------------------------------------------- helpers
  function automatic logic [PTR_W-1:0] gray2bin(input logic [PTR_W-1:0] g);
    logic [PTR_W-1:0] r;
    r[PTR_W-1] = g[PTR_W-1];
    for (int i = PTR_W-2; i >= 0; i--) r[i] = r[i+1] ^ g[i];
    return r;
  endfunction
  wire logic [ADDR_W-1:0] head = dut.rd_bin_q[ADDR_W-1:0];
  wire logic head_visible = !dut.rd_empty_q;
  wire logic write_now = w_rose && dut.mem_write;  // write at this wr edge

  // ------------------------------------------------------------ properties
  // Ac_datahold01a: the entry the reader can observe (and the gearbox can
  // capture) is never written, neither in the state where it is visible nor
  // in the state that results from a write. Stated before and after the write
  // instant, so coincident read/write edges are covered.
  a_head_not_written: assert property (@(posedge gclk) disable iff (!boot_n)
    $past(dut.mem_write) && w_rose |-> !(head_visible && $past(dut.mem_waddr) == head));
  a_head_not_written_pre: assert property (@(posedge gclk) disable iff (!boot_n)
    dut.mem_write && head_visible |-> dut.mem_waddr != head);

  // Ac_fifo01 overflow / underflow on the true (unsynchronized) pointers.
  a_capacity: assert property (@(posedge gclk) disable iff (!boot_n)
    PTR_W'(dut.wr_bin_q - dut.rd_bin_q) <= DEPTH);
  a_no_underflow: assert property (@(posedge gclk) disable iff (!boot_n)
    dut.rd_pop |-> dut.wr_bin_q != dut.rd_bin_q);
  a_no_overflow: assert property (@(posedge gclk) disable iff (!boot_n)
    dut.wr_push |-> PTR_W'(dut.wr_bin_q - dut.rd_bin_q) < DEPTH);

  // Ac_conv02 basis: each source pointer changes at most one Gray bit per
  // source edge, and the read-domain view converged into rd_count is a
  // legal occupancy between the true read and write pointers.
  a_wgray_onehot: assert property (@(posedge gclk) disable iff (!boot_n)
    w_rose |-> $onehot0(dut.wr_gray_q ^ $past(dut.wr_gray_q)));
  a_rgray_onehot: assert property (@(posedge gclk) disable iff (!boot_n)
    r_rose |-> $onehot0(dut.rd_gray_q ^ $past(dut.rd_gray_q)));
  a_rd_view_bounded: assert property (@(posedge gclk) disable iff (!boot_n)
    PTR_W'(gray2bin(dut.wr_gray_rd_sync2_q) - dut.rd_bin_q) <=
    PTR_W'(dut.wr_bin_q - dut.rd_bin_q));
  a_rd_count_legal: assert property (@(posedge gclk) disable iff (!boot_n)
    rd_count <= DEPTH);
  a_wr_view_bounded: assert property (@(posedge gclk) disable iff (!boot_n)
    PTR_W'(dut.wr_bin_q - gray2bin(dut.rd_gray_wr_sync2_q)) <= DEPTH);

  // Ac_conv02: per-bit metastable resolution of the Gray-coded pointer always
  // yields a coherent code (the new or the old pointer), never a mixture.
  a_rsync_coherent: assert property (@(posedge gclk) disable iff (!boot_n)
    r_rose |-> (dut.wr_gray_rd_sync1_q == $past(dut.wr_gray_q)) ||
               (dut.wr_gray_rd_sync1_q == $past(wr_gray_d1)));
  a_wsync_coherent: assert property (@(posedge gclk) disable iff (!boot_n)
    w_rose |-> (dut.rd_gray_wr_sync1_q == $past(dut.rd_gray_q)) ||
               (dut.rd_gray_wr_sync1_q == $past(rd_gray_d1)));

  // Inductive lemmas (circular distances on PTR_W-bit pointers).
  function automatic logic [PTR_W-1:0] cdist(input logic [PTR_W-1:0] a, input logic [PTR_W-1:0] b);
    return PTR_W'(b - a);
  endfunction
  function automatic logic [PTR_W-1:0] bin2gray(input logic [PTR_W-1:0] v);
    return (v >> 1) ^ v;
  endfunction
  wire logic [PTR_W-1:0] wb = dut.wr_bin_q, rb = dut.rd_bin_q;
  wire logic [PTR_W-1:0] r1 = gray2bin(dut.wr_gray_rd_sync1_q), r2 = gray2bin(dut.wr_gray_rd_sync2_q);
  wire logic [PTR_W-1:0] w1 = gray2bin(dut.rd_gray_wr_sync1_q), w2 = gray2bin(dut.rd_gray_wr_sync2_q);
  wire logic [PTR_W-1:0] wd = gray2bin(wr_gray_d1), rd1 = gray2bin(rd_gray_d1);
  l_gray_w: assert property (@(posedge gclk) disable iff (!boot_n) dut.wr_gray_q == bin2gray(wb));
  l_gray_r: assert property (@(posedge gclk) disable iff (!boot_n) dut.rd_gray_q == bin2gray(rb));
  l_rd_chain: assert property (@(posedge gclk) disable iff (!boot_n)
    cdist(rb, r2) <= cdist(rb, r1) && cdist(rb, r1) <= cdist(rb, wb) && cdist(rb, wb) <= DEPTH);
  l_wr_chain: assert property (@(posedge gclk) disable iff (!boot_n)
    cdist(w2, w1) <= cdist(w2, rb) && cdist(w2, rb) <= cdist(w2, wb) && cdist(w2, wb) <= DEPTH);
  l_wd: assert property (@(posedge gclk) disable iff (!boot_n)
    cdist(wd, wb) <= 1 && cdist(rb, wd) <= cdist(rb, wb) && cdist(r1, wd) <= cdist(r1, wb));
  l_rd1: assert property (@(posedge gclk) disable iff (!boot_n)
    cdist(rd1, rb) <= 1 && cdist(w1, rd1) <= cdist(w1, rb));
  // The one-gclk-delayed source copies differ from the source only in the
  // gclk cycle that immediately follows a source clock edge.
  l_wd_eq: assert property (@(posedge gclk) disable iff (!boot_n)
    !w_rose |-> wr_gray_d1 == dut.wr_gray_q);
  l_rd1_eq: assert property (@(posedge gclk) disable iff (!boot_n)
    !r_rose |-> rd_gray_d1 == dut.rd_gray_q);
  // The synchronizer models equal the DUT first stages (pinned by assume).
  l_rsync_m: assert property (@(posedge gclk) disable iff (!boot_n)
    gray2bin(rsync1_m) == r1);
  l_empty_safe: assert property (@(posedge gclk) disable iff (!boot_n)
    !dut.rd_empty_q |-> r2 != rb);
  l_full_safe: assert property (@(posedge gclk) disable iff (!boot_n)
    !dut.wr_full_q |-> cdist(w2, wb) < DEPTH);

  // Witnesses: the proof is not vacuous.
  c_full: cover property (@(posedge gclk) disable iff (!boot_n) wr_full);
  c_transfer_coincident: cover property (@(posedge gclk) disable iff (!boot_n)
    w_rose && r_rose && dut.wr_push && dut.rd_pop);
  c_read_after_wrap: cover property (@(posedge gclk) disable iff (!boot_n)
    dut.rd_pop && dut.rd_bin_q[PTR_W-1]);
  c_meta_resolves_old: cover property (@(posedge gclk) disable iff (!boot_n)
    r_rose && dut.wr_gray_rd_sync1_q != $past(dut.wr_gray_q) && dut.wr_gray_rd_sync1_q == $past(wr_gray_d1));
endmodule

`default_nettype wire
