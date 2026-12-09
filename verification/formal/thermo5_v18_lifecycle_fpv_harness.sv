`timescale 1ns/1ps
`default_nettype none

module thermo5_v18_lifecycle_fpv_harness #(
  parameter int DSM_ARCH = 1
) (
  input logic axil_clk,
  input logic source_clk,
  input logic core_clk,
  input logic rst_n,
  input logic [3:0] pa_ready,
  input logic source_valid,
  input logic run_req_drive,
  input logic start_axil_write
);
  logic [7:0] awaddr, araddr;
  logic awvalid, awready, wvalid, wready, bvalid, arvalid, arready, rvalid;
  logic [31:0] wdata, rdata;
  logic [3:0] wstrb;
  logic [1:0] bresp, rresp;
  logic [223:0] source_i, source_q;
  logic source_ready, source_last, source_frame_start;
  logic signed [15:0] source_gain;
  logic source_fifo_full;
  logic core_underflow, core_protocol_error, core_run_request, core_tx_active;
  logic [3:0] pa_valid;
  logic [63:0] pa_data [0:3];
  logic cfg_busy, cfg_done, cfg_error;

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
    .W(16), .GAIN_W(16),
    .STEP(DSM_ARCH == 1 ? 7168 : 5120),
    .DPD_MAX_TAPS(1), .INTERP_TAPS(2), .INTERP_CENTERED_CUBIC(1'b1),
    .BYPASS_DPD(1'b0), .FPGA_USE_XPM_FIFO(1'b0),
    .TIDSM_ORDER(DSM_ARCH == 1 ? 1 : 2), .DSM_ARCH(DSM_ARCH)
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

  logic [1:0] occ_i1_buf, occ_dpd_buf, occ_i2;
  logic [3:0] occ_dpd;
  logic [7:0] backend_words_in_flight, real_words_in_flight;

  generate
    if (DSM_ARCH == 1) begin : g_ef1_backend_occ
      assign backend_words_in_flight =
        {7'd0, dut.u_frontend.g_tidsm_product.u_tid.g_branch[0].g_order1.u_tid.bank_enable[0]} +
        {7'd0, dut.u_frontend.g_tidsm_product.u_tid.g_branch[0].g_order1.u_tid.tid_valid} +
        {7'd0, pa_valid[0]};
      a_h_tid_branches_lockstep: assert property (@(posedge core_clk) disable iff (!rst_n)
        (pa_valid == {4{pa_valid[0]}}) &&
        (dut.u_frontend.g_tidsm_product.u_tid.g_branch[1].g_order1.u_tid.bank_enable[0] ==
         dut.u_frontend.g_tidsm_product.u_tid.g_branch[0].g_order1.u_tid.bank_enable[0]) &&
        (dut.u_frontend.g_tidsm_product.u_tid.g_branch[2].g_order1.u_tid.bank_enable[0] ==
         dut.u_frontend.g_tidsm_product.u_tid.g_branch[0].g_order1.u_tid.bank_enable[0]) &&
        (dut.u_frontend.g_tidsm_product.u_tid.g_branch[3].g_order1.u_tid.bank_enable[0] ==
         dut.u_frontend.g_tidsm_product.u_tid.g_branch[0].g_order1.u_tid.bank_enable[0]) &&
        (dut.u_frontend.g_tidsm_product.u_tid.g_branch[1].g_order1.u_tid.tid_valid ==
         dut.u_frontend.g_tidsm_product.u_tid.g_branch[0].g_order1.u_tid.tid_valid) &&
        (dut.u_frontend.g_tidsm_product.u_tid.g_branch[2].g_order1.u_tid.tid_valid ==
         dut.u_frontend.g_tidsm_product.u_tid.g_branch[0].g_order1.u_tid.tid_valid) &&
        (dut.u_frontend.g_tidsm_product.u_tid.g_branch[3].g_order1.u_tid.tid_valid ==
         dut.u_frontend.g_tidsm_product.u_tid.g_branch[0].g_order1.u_tid.tid_valid));
    end else begin : g_mash11_backend_occ
      assign backend_words_in_flight =
        {4'd0, dut.u_frontend.g_mash11_product.u_mash11.core_pending_q} +
        {3'd0, dut.u_frontend.g_mash11_product.u_mash11.fifo_count_q} +
        {7'd0, pa_valid[0]};
      a_h_tid_branches_lockstep: assert property (@(posedge core_clk) disable iff (!rst_n)
        (pa_valid == {4{pa_valid[0]}}) &&
        (dut.u_frontend.g_mash11_product.u_mash11.core_pending_q <= 4'd7) &&
        (dut.u_frontend.g_mash11_product.u_mash11.fifo_count_q <= 5'd16) &&
        (dut.u_frontend.g_mash11_product.u_mash11.reserved_slots <= 6'd17));
    end
  endgenerate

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
      backend_words_in_flight;
  end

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

  a_h_enable_sticky_until_drain:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      (dut.core_datapath_enable && !(!dut.core_enable && dut.drain_complete)) |=>
        dut.core_datapath_enable);

  a_inductive_conservation:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      (dut.outstanding_words_q == real_words_in_flight) &&
      (dut.core_datapath_enable || (real_words_in_flight == 8'd0)));

  // Target assertions
  a_outstanding_bound:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      dut.outstanding_words_q <= (DSM_ARCH == 1 ? 8'd29 : 8'd43));
  a_no_counter_saturation:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      (dut.core_accept && !dut.output_accept) |-> (dut.outstanding_words_q != 8'hff));
  a_no_counter_underflow:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      (!dut.core_accept && dut.output_accept) |-> (dut.outstanding_words_q != 8'd0));
  a_pa_valid_implies_outstanding_nonzero:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      (|pa_valid) |-> (dut.outstanding_words_q != 8'd0));
  a_core_data_empty_implies_not_core_valid:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      dut.core_data_empty |-> !dut.core_valid);
  a_enable_low_implies_interp_empty:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      !dut.core_datapath_enable |->
        ((dut.u_frontend.g_interp1_centered.u_interp_1.q_count == 2'd0) &&
         !dut.u_frontend.g_interp1_centered.u_interp_1.tail_pending_q &&
         (dut.u_frontend.g_interp2_centered.u_interp_2.q_count == 2'd0)));
  a_active_q_low_implies_no_prefill_or_drain:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      !dut.core_tx_active_q |-> !(dut.startup_prefill_done || dut.core_draining));

  // Shared combinational/parameter invariants for residual code closure
  a_cdc_frame_start_requires_valid:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      dut.u_cdc.core_frame_start |-> dut.u_cdc.core_valid);
  a_frontend_in_valid_requires_enable:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      dut.u_frontend.in_valid |-> dut.u_frontend.enable);
  a_frontend_i1_buf_start_requires_valid:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      dut.u_frontend.i1_buf_frame_start |-> dut.u_frontend.i1_buf_valid);
  a_gain_markers_require_valid:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      (dut.u_frontend.u_frame_gain.in_frame_start ||
       dut.u_frontend.u_frame_gain.in_frame_end) |->
        dut.u_frontend.u_frame_gain.in_valid);
  a_interp2_no_tail_out:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      !dut.u_frontend.i2_tail);
  a_i2_fifo_meta_zero:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      (dut.u_frontend.u_interp2_to_tid_fifo.in_meta == 1'b0) &&
      (dut.u_frontend.u_interp2_to_tid_fifo.out_meta == 1'b0));
  a_interp1_append_tail_const:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      dut.u_frontend.g_interp1_centered.u_interp_1.APPEND_TAIL_VECTOR == 1'b1);

  // Non-vacuity witness covers
  c_core_accept:   cover property (@(posedge core_clk) disable iff (!rst_n) dut.core_accept);
  c_output_accept: cover property (@(posedge core_clk) disable iff (!rst_n) dut.output_accept);
  c_drain_done:    cover property (@(posedge core_clk) disable iff (!rst_n)
                     dut.core_tx_active_q && !dut.core_enable && dut.drain_complete);
endmodule

`default_nettype wire
