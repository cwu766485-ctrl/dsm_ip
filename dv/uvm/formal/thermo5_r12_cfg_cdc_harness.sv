`timescale 1ns/1ps
`default_nettype none

// Round 12 block-level CDC proof for the AXI-Lite DPD configuration
// handshake (product MAX_TAPS=1, ENABLE_RUNTIME_DSM=0).
//
// Same clock and metastability model as thermo5_r12_afifo_cdc_harness:
// free ticks toggle the AXI-Lite clock (ac) and core clock (cc) from one
// formal clock, half periods >= 2 gclk, and the first stage of each
// handshake synchronizer is snipped and pinned to a model that may resolve to
// the source value at the edge or one gclk earlier. All AXI-Lite inputs,
// dpd_config_boundary and core_freeze_n are unconstrained.
module thermo5_r12_cfg_cdc_harness (
  input  wire logic        gclk,
  input  wire logic        boot_n,
  input  wire logic        atick,
  input  wire logic        ctick,
  input  wire logic [2:0]  msel,
  input  wire logic [7:0]  awaddr,
  input  wire logic        awvalid,
  input  wire logic [31:0] wdata,
  input  wire logic [3:0]  wstrb,
  input  wire logic        wvalid,
  input  wire logic        bready,
  input  wire logic [7:0]  araddr,
  input  wire logic        arvalid,
  input  wire logic        rready,
  input  wire logic        dpd_config_boundary,
  input  wire logic        core_tx_active,
  input  wire logic        core_draining,
  input  wire logic        core_freeze_n,
  input  wire logic        dsm_source_locked
);
  // ---------------------------------------------------------------- clocks
  logic ac, cc, ac_q, cc_q;
  logic [1:0] a_age, c_age;
  always_ff @(posedge gclk or negedge boot_n) begin
    if (!boot_n) begin
      ac <= 1'b0; cc <= 1'b0; a_age <= '0; c_age <= '0;
    end else begin
      if (atick) begin ac <= ~ac; a_age <= '0; end
      else if (a_age != 2'd3) a_age <= a_age + 2'd1;
      if (ctick) begin cc <= ~cc; c_age <= '0; end
      else if (c_age != 2'd3) c_age <= c_age + 2'd1;
    end
  end
  asm_a_halfperiod: assume property (@(posedge gclk) atick |-> a_age >= 2'd1);
  asm_c_halfperiod: assume property (@(posedge gclk) ctick |-> c_age >= 2'd1);
  always_ff @(posedge gclk or negedge boot_n)
    if (!boot_n) begin ac_q <= 1'b0; cc_q <= 1'b0; end
    else begin ac_q <= ac; cc_q <= cc; end
  wire logic a_rose = ac && !ac_q;
  wire logic c_rose = cc && !cc_q;

  // ------------------------------------------------------------------- DUT
  logic awready, wready, bvalid, arready, rvalid;
  logic [1:0] bresp, rresp;
  logic [31:0] rdata;
  logic core_enable, run_request, cfg_busy, cfg_done, cfg_error;
  logic [2:0] dpd_active_taps;
  logic signed [63:0] c1_re, c1_im, c3_re, c3_im, c5_re, c5_im;
  logic dsm_switch_pending, dsm_switch_busy, dsm_reset_pulse;
  logic [1:0] dsm_arch;
  logic [15:0] dsm_config_id;
  thermo5_dpd_axi_lite_cfg #(.MAX_TAPS(1), .ENABLE_RUNTIME_DSM(1'b0)) dut (
    .s_axil_aclk(ac), .s_axil_aresetn(boot_n),
    .s_axil_awaddr(awaddr), .s_axil_awvalid(awvalid), .s_axil_awready(awready),
    .s_axil_wdata(wdata), .s_axil_wstrb(wstrb), .s_axil_wvalid(wvalid), .s_axil_wready(wready),
    .s_axil_bresp(bresp), .s_axil_bvalid(bvalid), .s_axil_bready(bready),
    .s_axil_araddr(araddr), .s_axil_arvalid(arvalid), .s_axil_arready(arready),
    .s_axil_rdata(rdata), .s_axil_rresp(rresp), .s_axil_rvalid(rvalid), .s_axil_rready(rready),
    .core_clk(cc), .core_freeze_n(core_freeze_n), .core_aresetn(boot_n),
    .dpd_config_boundary(dpd_config_boundary), .core_tx_active(core_tx_active),
    .core_draining(core_draining), .core_enable(core_enable), .run_request(run_request),
    .dpd_active_taps(dpd_active_taps), .c1_re(c1_re), .c1_im(c1_im),
    .c3_re(c3_re), .c3_im(c3_im), .c5_re(c5_re), .c5_im(c5_im),
    .cfg_busy(cfg_busy), .cfg_done(cfg_done), .cfg_error(cfg_error),
    .dsm_switch_idle(1'b1), .dsm_source_locked(dsm_source_locked),
    .dsm_switch_pending(dsm_switch_pending), .dsm_switch_busy(dsm_switch_busy),
    .dsm_arch(dsm_arch), .dsm_reset_pulse(dsm_reset_pulse), .dsm_config_id(dsm_config_id)
  );

  // ------------------------------------------- metastability (snipped nets)
  logic ack_d1, req_d1, run_d1;
  always_ff @(posedge gclk) begin
    ack_d1 <= dut.cfg_ack_core;
    req_d1 <= dut.cfg_req_q;
    run_d1 <= dut.run_request_q;
  end
  logic ack_s1_m, req_s1_m, run_s1_m;
  always_ff @(posedge ac or negedge boot_n)
    if (!boot_n) ack_s1_m <= 1'b0;
    else ack_s1_m <= msel[0] ? ack_d1 : dut.cfg_ack_core;
  always_ff @(posedge cc or negedge boot_n)
    if (!boot_n) begin req_s1_m <= 1'b0; run_s1_m <= 1'b0; end
    else begin
      req_s1_m <= msel[1] ? req_d1 : dut.cfg_req_q;
      run_s1_m <= msel[2] ? run_d1 : dut.run_request_q;
    end
  asm_ack_sync_model: assume property (@(posedge gclk) dut.cfg_ack_sync1 == ack_s1_m);
  asm_req_sync_model: assume property (@(posedge gclk) dut.cfg_req_sync1 == req_s1_m);
  asm_run_sync_model: assume property (@(posedge gclk) dut.run_sync1 == run_s1_m);

  // ------------------------------------------------------------ properties
  // Ac_cdc01a (fast core -> slow AXI-Lite): cfg_ack_core changes only after
  // its previous value has reached the second AXI-Lite synchronizer stage, so
  // every level is held for at least two AXI-Lite clock edges after it was
  // first sampled, independent of the clock ratio.
  a_ack_hold: assert property (@(posedge gclk) disable iff (!boot_n)
    c_rose && (dut.cfg_ack_core != $past(dut.cfg_ack_core)) |->
    $past(dut.cfg_ack_sync2) == $past(dut.cfg_ack_core));

  // Ac_datahold01a (mailbox -> cfg_pending_core): the mailbox can change only
  // while the request and both core-side request synchronizer stages are low,
  // so it is stable whenever the core can capture it (capture needs
  // cfg_req_sync2 high).
  a_mailbox_hold: assert property (@(posedge gclk) disable iff (!boot_n)
    (dut.cfg_mailbox_q != $past(dut.cfg_mailbox_q)) |->
    !$past(dut.cfg_req_q) && !$past(dut.cfg_req_sync1) && !$past(dut.cfg_req_sync2));
  a_capture_needs_sync: assert property (@(posedge gclk) disable iff (!boot_n)
    c_rose && (dut.cfg_pending_core != $past(dut.cfg_pending_core)) |->
    $past(dut.cfg_req_sync2) && (dut.cfg_pending_core == $past(dut.cfg_mailbox_q)));
  // The request is likewise held until acknowledged (slow -> fast direction).
  a_req_hold: assert property (@(posedge gclk) disable iff (!boot_n)
    a_rose && (dut.cfg_req_q != $past(dut.cfg_req_q)) |->
    $past(dut.cfg_req_q) ? $past(dut.cfg_ack_sync2) : !$past(dut.cfg_ack_sync2));

  // Witnesses: full four-phase handshake and a mailbox capture both happen.
  c_capture: cover property (@(posedge gclk) disable iff (!boot_n)
    c_rose && dut.cfg_pending_valid && !$past(dut.cfg_pending_valid));
  c_ack_cycle: cover property (@(posedge gclk) disable iff (!boot_n)
    dut.cfg_ack_sync2 ##[1:$] !dut.cfg_ack_core ##[1:$] dut.cfg_done);
  c_meta_ack_late: cover property (@(posedge gclk) disable iff (!boot_n)
    a_rose && dut.cfg_ack_sync1 != $past(dut.cfg_ack_core));
endmodule

`default_nettype wire
