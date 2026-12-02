`timescale 1ns/1ps
`default_nettype none

// Product-lifecycle Formal harness for tid32_thermo5_axi_lite_axis_frontend_tx
// (Centered-Cubic x2+x2, EF2 ORDER=2 / STEP=5120, DPD_MAX_TAPS=1, Generic FIFO).
//
// Proves with exact per-stage real-word occupancy conservation:
//  1. outstanding_words_q == real_words_in_flight <= 28 (< 32)
//     -> closes all 9 OUTSTANDING_COUNTER_BOUND bins (6 toggle, 2 branch, 1 cond)
//  2. (|pa_valid) -> outstanding_words_q >= 1
//     -> closes dut:98:1/1/1/1/0 (OPEN)
//  3. !core_datapath_enable -> (u_interp_1.q_count==0 && !u_interp_1.tail_pending_q && u_interp_2.q_count==0)
//     -> closes all 8 ENABLE_LIFECYCLE_INVARIANT bins
//  4. !run_seen_s -> !ingress_closed_s
//     -> closes dut:130:0/1/1 (OPEN)
//  5. Checks reachability (Assert + Cover) of remaining OPEN / FORMAL_OPEN lifecycle bins:
//     - dut:218:0/1 (!core_tx_active_q && (startup_prefill_done || core_draining))
//     - dut:98:1/0/1/1/1 (ingress_closed_c3 && !core_data_empty && outstanding==0 && !core_valid && !|pa_valid)
//     - u_cdc:231:0/1/1 (!stream_started_q && !out_valid_q && !core_drain inside advance & !fifo_rd_valid)
//     - u_interp_2:66:0/1 ((q_count != 2) && q1_start)
module thermo5_product_lifecycle_fpv_harness (
  input logic axil_clk,
  input logic source_clk,
  input logic core_clk,
  input logic rst_n,
  input logic [3:0] pa_ready,
  input logic source_valid,
  input logic run_req_drive,
  input logic start_axil_write
);
  logic [7:0] awaddr;
  logic awvalid, awready;
  logic [31:0] wdata;
  logic [3:0] wstrb;
  logic wvalid, wready;
  logic [1:0] bresp;
  logic bvalid;
  logic [7:0] araddr;
  logic arvalid, arready;
  logic [31:0] rdata;
  logic [1:0] rresp;
  logic rvalid;
  logic [223:0] source_i, source_q;
  logic source_ready, source_last, source_frame_start;
  logic signed [15:0] source_gain;
  logic source_fifo_full;
  logic core_underflow, core_protocol_error;
  logic core_run_request, core_tx_active;
  logic [3:0] pa_valid;
  logic [63:0] pa_data [0:3];
  logic cfg_busy, cfg_done, cfg_error;

  // Legal AXI-Lite RUN/STOP sequencer obeying the documented software contract
  // (thermo5-axil-control.md): IDLE -> write RUN=1 -> wait RUN_ACTIVE ->
  // optionally write RUN=0 -> wait !RUN_ACTIVE && !DRAINING -> IDLE.
  logic wr_busy, aw_done, w_done, run_bit_q;
  typedef enum logic [1:0] {SW_IDLE=2'd0, SW_WAIT_ACTIVE=2'd1, SW_RUNNING=2'd2, SW_WAIT_DRAIN=2'd3} sw_state_t;
  sw_state_t sw_state;
  assign awaddr  = 8'h00;
  assign wdata   = {31'd0, run_bit_q};
  assign wstrb   = 4'b0001;
  assign awvalid = wr_busy && !aw_done;
  assign wvalid  = wr_busy && !w_done;
  assign araddr  = 8'h00;
  assign arvalid = 1'b0;

  always_ff @(posedge axil_clk or negedge rst_n) begin
    if (!rst_n) begin
      wr_busy   <= 1'b0;
      aw_done   <= 1'b0;
      w_done    <= 1'b0;
      run_bit_q <= 1'b0;
      sw_state  <= SW_IDLE;
    end else if (wr_busy) begin
      if (awvalid && awready) aw_done <= 1'b1;
      if (wvalid && wready)   w_done  <= 1'b1;
      if (bvalid)             wr_busy <= 1'b0;
    end else begin
      case (sw_state)
        SW_IDLE: if (start_axil_write && run_req_drive) begin
          wr_busy   <= 1'b1;
          aw_done   <= 1'b0;
          w_done    <= 1'b0;
          run_bit_q <= 1'b1;
          sw_state  <= SW_WAIT_ACTIVE;
        end
        SW_WAIT_ACTIVE: if (dut.u_cfg.tx_active_sync2) begin
          sw_state  <= SW_RUNNING;
        end
        SW_RUNNING: if (start_axil_write && !run_req_drive) begin
          wr_busy   <= 1'b1;
          aw_done   <= 1'b0;
          w_done    <= 1'b0;
          run_bit_q <= 1'b0;
          sw_state  <= SW_WAIT_DRAIN;
        end
        SW_WAIT_DRAIN: if (!dut.u_cfg.tx_active_sync2 && !dut.u_cfg.draining_sync2) begin
          sw_state  <= SW_IDLE;
        end
      endcase
    end
  end

  // Legal 32-beat AXIS packet source with arbitrary bubbles.
  logic [4:0] source_phase;
  assign source_last        = (source_phase == 5'd31);
  assign source_frame_start = (source_phase == 5'd0);
  assign source_i           = '0;
  assign source_q           = '0;
  assign source_gain        = 16'sd16384;

  always_ff @(posedge source_clk or negedge rst_n) begin
    if (!rst_n) source_phase <= 5'd0;
    else if (source_valid && source_ready) source_phase <= source_phase + 5'd1;
  end

  as_source_hold_when_stalled:
    assume property (@(posedge source_clk) disable iff (!rst_n)
      source_valid && !source_ready |=> source_valid);

  tid32_thermo5_axi_lite_axis_frontend_tx #(
    .W(16), .GAIN_W(16), .STEP(5120), .DPD_MAX_TAPS(1),
    .INTERP_TAPS(2), .INTERP_CENTERED_CUBIC(1'b1),
    .BYPASS_DPD(1'b0), .FPGA_USE_XPM_FIFO(1'b0), .TIDSM_ORDER(2)
  ) dut (
    .s_axil_aclk(axil_clk), .s_axil_aresetn(rst_n),
    .s_axil_awaddr(awaddr), .s_axil_awvalid(awvalid), .s_axil_awready(awready),
    .s_axil_wdata(wdata), .s_axil_wstrb(wstrb), .s_axil_wvalid(wvalid), .s_axil_wready(wready),
    .s_axil_bresp(bresp), .s_axil_bvalid(bvalid), .s_axil_bready(1'b1),
    .s_axil_araddr(araddr), .s_axil_arvalid(arvalid), .s_axil_arready(arready),
    .s_axil_rdata(rdata), .s_axil_rresp(rresp), .s_axil_rvalid(rvalid), .s_axil_rready(1'b1),
    .s_axis_aclk(source_clk), .s_axis_aresetn(rst_n),
    .s_axis_tvalid(source_valid), .s_axis_tready(source_ready),
    .s_axis_tlast(source_last), .s_axis_i_vec(source_i), .s_axis_q_vec(source_q),
    .s_axis_tuser_frame_start(source_frame_start),
    .s_axis_tuser_frame_gain(source_gain), .s_axis_fifo_full(source_fifo_full),
    .core_clk(core_clk), .core_aresetn(rst_n),
    .core_underflow(core_underflow), .core_protocol_error(core_protocol_error),
    .core_run_request(core_run_request), .core_tx_active(core_tx_active),
    .pa_valid(pa_valid), .pa_data(pa_data), .pa_ready(pa_ready),
    .cfg_busy(cfg_busy), .cfg_done(cfg_done), .cfg_error(cfg_error)
  );

  // Exact per-stage real-word occupancy (excludes synthetic tail vectors).
  logic [1:0] occ_i1_buf, occ_dpd_buf, occ_i2;
  logic [3:0] occ_dpd;
  logic [7:0] real_words_in_flight;

  always_comb begin
    occ_i1_buf = 2'd0;
    if (dut.u_frontend.u_interp_to_dpd_elastic.count_q == 2'd1)
      occ_i1_buf = {1'b0, !dut.u_frontend.u_interp_to_dpd_elastic.meta_mem[dut.u_frontend.u_interp_to_dpd_elastic.rd_ptr_q][1]};
    else if (dut.u_frontend.u_interp_to_dpd_elastic.count_q == 2'd2)
      occ_i1_buf = {1'b0, !dut.u_frontend.u_interp_to_dpd_elastic.meta_mem[0][1]} +
                   {1'b0, !dut.u_frontend.u_interp_to_dpd_elastic.meta_mem[1][1]};

    occ_dpd = 4'd0;
    for (int k = 0; k < 11; k++)
      occ_dpd = occ_dpd +
        {3'd0, (dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[0].u_dpd.valid_pipe[k] &&
               !dut.u_frontend.g_memory_dpd.u_memory_dpd.meta_pipe[k][1])};

    occ_dpd_buf = 2'd0;
    if (dut.u_frontend.u_dpd_to_interp_elastic.count_q == 2'd1)
      occ_dpd_buf = {1'b0, !dut.u_frontend.u_dpd_to_interp_elastic.meta_mem[dut.u_frontend.u_dpd_to_interp_elastic.rd_ptr_q][1]};
    else if (dut.u_frontend.u_dpd_to_interp_elastic.count_q == 2'd2)
      occ_dpd_buf = {1'b0, !dut.u_frontend.u_dpd_to_interp_elastic.meta_mem[0][1]} +
                    {1'b0, !dut.u_frontend.u_dpd_to_interp_elastic.meta_mem[1][1]};

    occ_i2 = 2'd0;
    if (dut.u_frontend.g_interp2_centered.u_interp_2.q_count >= 2'd1 &&
        !dut.u_frontend.g_interp2_centered.u_interp_2.q0_tail)
      occ_i2 = occ_i2 + 2'd1;
    if (dut.u_frontend.g_interp2_centered.u_interp_2.q_count == 2'd2 &&
        !dut.u_frontend.g_interp2_centered.u_interp_2.q1_tail)
      occ_i2 = occ_i2 + 2'd1;

    real_words_in_flight =
      {6'd0, dut.u_frontend.u_cdc_to_frame_gain_fifo.count_q} +
      {7'd0, dut.u_frontend.u_frame_gain.s0_valid} +
      {7'd0, dut.u_frontend.u_frame_gain.s1_valid} +
      {7'd0, dut.u_frontend.u_frame_gain.out_valid} +
      {6'd0, dut.u_frontend.g_interp1_centered.u_interp_1.q_count} +
      {6'd0, occ_i1_buf} +
      {4'd0, occ_dpd} +
      {6'd0, occ_dpd_buf} +
      {6'd0, occ_i2} +
      {6'd0, dut.u_frontend.u_interp2_to_tid_fifo.count_q} +
      {7'd0, dut.u_frontend.g_tidsm_product.u_tid.g_branch[0].g_order2.u_tid.tid_valid_q} +
      {7'd0, pa_valid[0]};
  end

  // Helper invariants for 1-cycle induction
  a_h_interp1_no_tail:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      !dut.u_frontend.g_interp1_centered.u_interp_1.q0_tail &&
      !dut.u_frontend.g_interp1_centered.u_interp_1.q1_tail);

  a_h_interp_q_count_le2:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      (dut.u_frontend.g_interp1_centered.u_interp_1.q_count <= 2'd2) &&
      (dut.u_frontend.g_interp2_centered.u_interp_2.q_count <= 2'd2) &&
      (dut.u_frontend.u_cdc_to_frame_gain_fifo.count_q <= 2'd2) &&
      (dut.u_frontend.u_interp_to_dpd_elastic.count_q <= 2'd2) &&
      (dut.u_frontend.u_dpd_to_interp_elastic.count_q <= 2'd2) &&
      (dut.u_frontend.u_interp2_to_tid_fifo.count_q <= 2'd2) &&
      ((dut.u_frontend.u_cdc_to_frame_gain_fifo.wr_ptr_q ^
        dut.u_frontend.u_cdc_to_frame_gain_fifo.rd_ptr_q) ==
        dut.u_frontend.u_cdc_to_frame_gain_fifo.count_q[0]) &&
      ((dut.u_frontend.u_interp_to_dpd_elastic.wr_ptr_q ^
        dut.u_frontend.u_interp_to_dpd_elastic.rd_ptr_q) ==
        dut.u_frontend.u_interp_to_dpd_elastic.count_q[0]) &&
      ((dut.u_frontend.u_dpd_to_interp_elastic.wr_ptr_q ^
        dut.u_frontend.u_dpd_to_interp_elastic.rd_ptr_q) ==
        dut.u_frontend.u_dpd_to_interp_elastic.count_q[0]) &&
      ((dut.u_frontend.u_interp2_to_tid_fifo.wr_ptr_q ^
        dut.u_frontend.u_interp2_to_tid_fifo.rd_ptr_q) ==
        dut.u_frontend.u_interp2_to_tid_fifo.count_q[0]));

  a_h_tid_branches_lockstep:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      (pa_valid == {4{pa_valid[0]}}) &&
      (dut.u_frontend.g_tidsm_product.u_tid.g_branch[1].g_order2.u_tid.tid_valid_q ==
       dut.u_frontend.g_tidsm_product.u_tid.g_branch[0].g_order2.u_tid.tid_valid_q) &&
      (dut.u_frontend.g_tidsm_product.u_tid.g_branch[2].g_order2.u_tid.tid_valid_q ==
       dut.u_frontend.g_tidsm_product.u_tid.g_branch[0].g_order2.u_tid.tid_valid_q) &&
      (dut.u_frontend.g_tidsm_product.u_tid.g_branch[3].g_order2.u_tid.tid_valid_q ==
       dut.u_frontend.g_tidsm_product.u_tid.g_branch[0].g_order2.u_tid.tid_valid_q));

  // Base Lemma 4a: 1-cycle inductive control-plane FSM invariant
  a_h_ctrl_fsm_inv:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      ((sw_state == SW_IDLE) -> (!dut.u_cfg.run_request_q && !dut.u_cfg.run_sync1 &&
                                 !dut.u_cfg.run_sync2 && !dut.core_tx_active_q &&
                                 !dut.core_tx_active_cdc_q &&
                                 !dut.u_cfg.tx_active_sync1 && !dut.u_cfg.tx_active_sync2 &&
                                 !wr_busy)) &&
      ((sw_state == SW_WAIT_ACTIVE) -> (dut.u_cfg.run_request_q || (wr_busy && run_bit_q))) &&
      ((sw_state == SW_RUNNING) -> (dut.u_cfg.run_request_q && dut.u_cfg.run_sync1 &&
                                    dut.u_cfg.run_sync2 && dut.core_tx_active_q &&
                                    dut.core_tx_active_cdc_q &&
                                    dut.u_cfg.tx_active_sync1 && dut.u_cfg.tx_active_sync2 &&
                                    !wr_busy)) &&
      ((sw_state == SW_WAIT_DRAIN) -> (!dut.u_cfg.run_request_q || (wr_busy && !run_bit_q))) &&
      ((sw_state == SW_WAIT_DRAIN && dut.core_tx_active_q) ->
         (dut.core_tx_active_cdc_q && dut.u_cfg.tx_active_sync1 && dut.u_cfg.tx_active_sync2)) &&
      ((dut.core_tx_active_q && !dut.core_enable) ->
         (sw_state == SW_WAIT_DRAIN && !dut.u_cfg.run_request_q && !dut.u_cfg.run_sync1)) &&
      ((dut.core_enable && dut.u_cfg.run_sync1 && dut.u_cfg.run_request_q && dut.run_s2_c2) ->
         (dut.run_s2_c1 && dut.run_s2 && dut.run_s1)) &&
      ((dut.core_enable && dut.u_cfg.run_sync1 && dut.u_cfg.run_request_q &&
        (dut.prefill_gray_c2 == 2'b11)) ->
         ((dut.prefill_gray_c1 == 2'b11) && (dut.prefill_gray_s_q == 2'b11) &&
          (dut.prefill_count_s == 2'd2))));

  // Base Lemma 4b: core_datapath_enable never falls until !core_enable && drain_complete
  a_h_enable_sticky_until_drain:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      (dut.core_datapath_enable && !(!dut.core_enable && dut.drain_complete)) |=>
        dut.core_datapath_enable);

  // Stage 2: 1-cycle inductive conjunction (conservation + enable-low-empty)
  a_inductive_conservation:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      (dut.outstanding_words_q == real_words_in_flight) &&
      (dut.core_datapath_enable || (real_words_in_flight == 8'd0)));

  // Target 1: Outstanding counter bound & guards (9 FORMAL_OPEN bins)
  a_outstanding_lt_32:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      dut.outstanding_words_q <= 8'd28);

  a_no_counter_saturation:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      (dut.core_accept && !dut.output_accept) |-> (dut.outstanding_words_q != 8'hff));

  a_no_counter_underflow:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      (!dut.core_accept && dut.output_accept) |-> (dut.outstanding_words_q != 8'd0));

  // Target 2: dut:98:1/1/1/1/0 (OPEN)
  a_pa_valid_implies_outstanding_nonzero:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      (|pa_valid) |-> (dut.outstanding_words_q != 8'd0));

  // Target 3: Enable-low implies empty interpolators (8 FORMAL_OPEN bins)
  a_enable_low_implies_interp_empty:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      !dut.core_datapath_enable |->
        ((dut.u_frontend.g_interp1_centered.u_interp_1.q_count == 2'd0) &&
         !dut.u_frontend.g_interp1_centered.u_interp_1.tail_pending_q &&
         (dut.u_frontend.g_interp2_centered.u_interp_2.q_count == 2'd0)));

  // Target 4: dut:130:0/1/1 (OPEN)
  a_ingress_closed_implies_run_seen:
    assert property (@(posedge source_clk) disable iff (!rst_n)
      dut.ingress_closed_s |-> dut.run_seen_s);

  // Exploratory Covers for remaining OPEN bins (check reachability!)
  c_dut_218_0_1:
    cover property (@(posedge core_clk) disable iff (!rst_n)
      !dut.core_tx_active_q && (dut.startup_prefill_done || dut.core_draining));

  c_dut_98_1_0_1_1_1:
    cover property (@(posedge core_clk) disable iff (!rst_n)
      dut.ingress_closed_c3 && !dut.core_data_empty &&
      (dut.outstanding_words_q == 8'd0) && !dut.core_valid && !(|pa_valid));

  c_cdc_231_0_1_1:
    cover property (@(posedge core_clk) disable iff (!rst_n)
      dut.u_cdc.advance && (dut.u_cdc.rem_count_q < 4'd8) && !dut.u_cdc.fifo_rd_valid &&
      !dut.u_cdc.stream_started_q && !dut.u_cdc.out_valid_q && !dut.core_draining);

  c_interp2_66_0_1:
    cover property (@(posedge core_clk) disable iff (!rst_n)
      (dut.u_frontend.g_interp2_centered.u_interp_2.q_count != 2'd2) &&
      dut.u_frontend.g_interp2_centered.u_interp_2.q1_start);

  // Non-vacuity witness covers
  c_core_accept:   cover property (@(posedge core_clk) disable iff (!rst_n) dut.core_accept);
  c_output_accept: cover property (@(posedge core_clk) disable iff (!rst_n) dut.output_accept);
  c_drain_done:    cover property (@(posedge core_clk) disable iff (!rst_n)
                     dut.core_tx_active_q && !dut.core_enable && dut.drain_complete);
endmodule

`default_nettype wire
