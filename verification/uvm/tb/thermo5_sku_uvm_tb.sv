`timescale 1ns/1ps

`ifdef THERMO5_TIDSM_ORDER
module thermo5_sku_uvm_tb #(parameter int DSM_ARCH=`THERMO5_TIDSM_ORDER, parameter int EF1_IMPL=0, parameter bit DPD_IDLE_HOLD=0,
                            parameter bit [2:0] DPD_ACTIVE_POWER=0);
`else
module thermo5_sku_uvm_tb #(parameter int DSM_ARCH=2, parameter int EF1_IMPL=0, parameter bit DPD_IDLE_HOLD=0,
                            parameter bit [2:0] DPD_ACTIVE_POWER=0);
`endif
  import uvm_pkg::*;
  import thermo5_sku_uvm_pkg::*;
`ifdef THERMO5_XPM_FIFO
  localparam bit USE_XPM_FIFO = 1'b1;
`else
  localparam bit USE_XPM_FIFO = 1'b0;
`endif
`ifdef THERMO5_CENTERED_CUBIC
  localparam bit USE_CENTERED_CUBIC = 1'b1;
`else
  localparam bit USE_CENTERED_CUBIC = 1'b1;
`endif
`ifdef THERMO5_LOW_POWER
  localparam bit USE_LOW_POWER_CTRL = 1'b1;
`else
  localparam bit USE_LOW_POWER_CTRL = 1'b0;
`endif
  localparam int USE_TIDSM_ORDER = (DSM_ARCH == 1) ? 1 : 2;
`ifdef THERMO5_STEP
  localparam int USE_STEP = `THERMO5_STEP;
`else
  localparam int USE_STEP = 5120;
`endif
`ifdef THERMO5_DPD_MAX_TAPS
  localparam int USE_DPD_MAX_TAPS = `THERMO5_DPD_MAX_TAPS;
`else
  localparam int USE_DPD_MAX_TAPS = 4;
`endif
  logic src_clk=0, core_clk=0;
  logic axil_clk=0;
  logic axil_rst_n;
  initial begin
    int unsigned source_phase_ps;
    source_phase_ps=0;
    void'($value$plusargs("SOURCE_CLOCK_PHASE_PS=%d",source_phase_ps));
    if (source_phase_ps>=8000) $fatal(1,"SOURCE_CLOCK_PHASE_PS must be in [0,7999]");
    #(source_phase_ps * 1ps);
    forever #4 src_clk=~src_clk;
  end
  always #2.286 core_clk=~core_clk;
  initial begin
    int unsigned axil_phase_ps;
    axil_phase_ps=0;
    void'($value$plusargs("AXIL_CLOCK_PHASE_PS=%d",axil_phase_ps));
    if (axil_phase_ps>=10000) $fatal(1,"AXIL_CLOCK_PHASE_PS must be in [0,9999]");
    #(axil_phase_ps * 1ps);
    forever #5 axil_clk=~axil_clk;
  end
  // Share the common reset assertion epoch, but release AXI-Lite reset
  // synchronously to its own clock domain.
  always_ff @(posedge axil_clk or negedge bus.core_rst_n) begin
    if (!bus.core_rst_n) axil_rst_n <= 1'b0;
    else axil_rst_n <= 1'b1;
  end
  thermo5_sku_if bus(src_clk,core_clk);
  thermo5_axil_if axil_bus(axil_clk,axil_rst_n);
  logic [15:0] identity_c1 = 16'd16384;
`ifdef THERMO5_AXIL_CONTROL
  tid32_thermo5_axi_lite_axis_frontend_tx #(
    .STEP(USE_STEP),.TIDSM_ORDER(USE_TIDSM_ORDER),.DSM_ARCH(DSM_ARCH), .EF1_IMPL(EF1_IMPL),
    .DPD_IDLE_HOLD(DPD_IDLE_HOLD),
    .DPD_ACTIVE_POWER(DPD_ACTIVE_POWER),
    .INTERP_TAPS(2),.INTERP_CENTERED_CUBIC(USE_CENTERED_CUBIC),
    .DPD_MAX_TAPS(USE_DPD_MAX_TAPS),.BYPASS_DPD(1'b0),.FPGA_USE_XPM_FIFO(USE_XPM_FIFO)
  ) dut (
    .s_axil_aclk(axil_clk),.s_axil_aresetn(axil_rst_n),
    .s_axil_awaddr(axil_bus.awaddr),.s_axil_awvalid(axil_bus.awvalid),.s_axil_awready(axil_bus.awready),
    .s_axil_wdata(axil_bus.wdata),.s_axil_wstrb(axil_bus.wstrb),.s_axil_wvalid(axil_bus.wvalid),.s_axil_wready(axil_bus.wready),
    .s_axil_bresp(axil_bus.bresp),.s_axil_bvalid(axil_bus.bvalid),.s_axil_bready(axil_bus.bready),
    .s_axil_araddr(axil_bus.araddr),.s_axil_arvalid(axil_bus.arvalid),.s_axil_arready(axil_bus.arready),
    .s_axil_rdata(axil_bus.rdata),.s_axil_rresp(axil_bus.rresp),.s_axil_rvalid(axil_bus.rvalid),.s_axil_rready(axil_bus.rready),
    .s_axis_aclk(src_clk),.s_axis_aresetn(bus.src_rst_n),
    .s_axis_tvalid(bus.src_valid),.s_axis_tready(bus.src_ready),
    .s_axis_tlast(bus.src_last),
    .s_axis_i_vec(bus.src_i),.s_axis_q_vec(bus.src_q),
    .s_axis_tuser_frame_start(bus.frame_start),.s_axis_tuser_frame_gain(bus.frame_gain),
    .s_axis_fifo_full(bus.fifo_full),.core_clk(core_clk),.core_aresetn(bus.core_rst_n),
    .core_underflow(bus.underflow),.core_protocol_error(bus.protocol_error),
    .core_run_request(bus.core_run_request),.core_tx_active(bus.core_tx_active),
    .pa_valid(bus.pa_valid),.pa_data(bus.pa_data),.pa_ready(bus.pa_ready),
    .cfg_busy(bus.cfg_busy),.cfg_done(bus.cfg_done),.cfg_error(bus.cfg_error)
  );
  assign bus.dpd_active_taps=dut.dpd_active_taps;
  assign bus.dpd_config_boundary=dut.dpd_config_boundary;
  assign bus.cfg_mailbox_payload=dut.u_cfg.cfg_mailbox_q;
  assign bus.cfg_pending_payload=dut.u_cfg.cfg_pending_core;
  assign bus.cfg_pending_valid=dut.u_cfg.cfg_pending_valid;
  assign bus.cfg_ack_core=dut.u_cfg.cfg_ack_core;
  assign bus.cfg_mailbox_request=dut.u_cfg.cfg_req_sync2;
  assign bus.axil_outstanding_words=dut.outstanding_words_q;
  assign bus.axil_run_write_fire = dut.u_cfg.write_fire &&
    dut.u_cfg.write_addr == 8'h00 && dut.u_cfg.write_resp == 0 &&
    dut.u_cfg.write_strb[0] && dut.u_cfg.write_data[0];
  assign bus.core_draining=dut.core_draining;
  assign bus.core_drain_complete=dut.drain_complete;
  assign bus.cfg_active_payload=dut.u_cfg.cfg_active_core;
`else
  tid32_thermo5_axis_frontend_tx #(
    .STEP(USE_STEP),.TIDSM_ORDER(USE_TIDSM_ORDER),.DSM_ARCH(DSM_ARCH), .EF1_IMPL(EF1_IMPL),
    .DPD_IDLE_HOLD(DPD_IDLE_HOLD),
    .DPD_ACTIVE_POWER(DPD_ACTIVE_POWER),
    .INTERP_TAPS(2),.INTERP_CENTERED_CUBIC(USE_CENTERED_CUBIC),
    .DPD_MAX_TAPS(1),.BYPASS_DPD(1'b0),.FPGA_USE_XPM_FIFO(USE_XPM_FIFO),
    .ENABLE_LOW_POWER_CTRL(USE_LOW_POWER_CTRL)
  ) dut (
    .s_axis_aclk(src_clk),.s_axis_aresetn(bus.src_rst_n),
    .s_axis_tvalid(bus.src_valid),.s_axis_tready(bus.src_ready),
    .s_axis_tlast(bus.src_last),
    .s_axis_i_vec(bus.src_i),.s_axis_q_vec(bus.src_q),
    .s_axis_tuser_frame_start(bus.frame_start),.s_axis_tuser_frame_gain(bus.frame_gain),
    .s_axis_fifo_full(bus.fifo_full),
    .core_clk(core_clk),.core_aresetn(bus.core_rst_n),.core_enable(bus.core_enable),
    .core_underflow(bus.underflow),.core_protocol_error(bus.protocol_error),
    .dpd_active_taps(3'd1),.c1_re({48'd0,identity_c1}),.c1_im(64'd0),
    .c3_re(64'd0),.c3_im(64'd0),.c5_re(64'd0),.c5_im(64'd0),
    .pa_valid(bus.pa_valid),.pa_data(bus.pa_data),.pa_ready(bus.pa_ready)
  );
  assign bus.cfg_busy=1'b0;
  assign bus.cfg_done=1'b0;
  assign bus.cfg_error=1'b0;
  assign bus.dpd_active_taps=3'd1;
  assign bus.dpd_config_boundary=1'b0;
  assign bus.cfg_mailbox_payload='0;
  assign bus.cfg_pending_payload='0;
  assign bus.cfg_active_payload='0;
  assign bus.cfg_pending_valid=1'b0;
  assign bus.cfg_ack_core=1'b0;
  assign bus.cfg_mailbox_request=1'b0;
  assign bus.axil_outstanding_words='0;
  assign bus.core_draining=1'b0;
  assign bus.core_drain_complete=1'b0;
  assign bus.core_run_request=1'b0;
  assign bus.axil_run_write_fire=1'b0;
  assign bus.core_tx_active=1'b0;
`endif
  assign bus.centered_cubic_enabled = USE_CENTERED_CUBIC;
  assign bus.ef2_order2_enabled = (DSM_ARCH == 2);
  assign bus.fifo_empty = dut.u_cdc.fifo_rd_empty;
  assign bus.gearbox_empty = dut.u_cdc.core_data_empty;
`ifdef THERMO5_XPM_FIFO
  assign bus.fifo_generic_pointers_available = 1'b0;
  assign bus.fifo_generic_pointers_equal = 1'b0;
`else
  assign bus.fifo_generic_pointers_available = 1'b1;
  assign bus.fifo_generic_pointers_equal =
    dut.u_cdc.g_generic_fifo.u_async_fifo.wr_gray_q ==
    dut.u_cdc.g_generic_fifo.u_async_fifo.rd_gray_q;
`endif
  generate
    if (DSM_ARCH == 2) begin : g_ef2_observe
      for (genvar b = 0; b < 4; b = b + 1) begin : g_branch_observe
        wire ef2_valid = dut.u_frontend.g_tidsm_product.u_tid.g_branch[b].g_order2.u_tid.in_valid;
        wire ef2_ready = dut.u_frontend.g_tidsm_product.u_tid.g_branch[b].g_order2.u_tid.in_ready;
        wire ef2_pos = dut.u_frontend.g_tidsm_product.u_tid.g_branch[b].g_order2.u_tid.clamp_positive_comb;
        wire ef2_neg = dut.u_frontend.g_tidsm_product.u_tid.g_branch[b].g_order2.u_tid.clamp_negative_comb;
        wire [19:0] e1i = dut.u_frontend.g_tidsm_product.u_tid.g_branch[b].g_order2.u_tid.err1_i_q;
        wire [19:0] e2i = dut.u_frontend.g_tidsm_product.u_tid.g_branch[b].g_order2.u_tid.err2_i_q;
        wire [19:0] e1q = dut.u_frontend.g_tidsm_product.u_tid.g_branch[b].g_order2.u_tid.err1_q_q;
        wire [19:0] e2q = dut.u_frontend.g_tidsm_product.u_tid.g_branch[b].g_order2.u_tid.err2_q_q;
        assign bus.ef2_pos_clamp_event[b] = ef2_valid && ef2_ready && ef2_pos;
        assign bus.ef2_neg_clamp_event[b] = ef2_valid && ef2_ready && ef2_neg;
        assign bus.ef2_pos_clamp_candidate[b] =
          dut.u_frontend.g_tidsm_product.u_tid.in_valid && ef2_pos;
        assign bus.ef2_neg_clamp_candidate[b] =
          dut.u_frontend.g_tidsm_product.u_tid.in_valid && ef2_neg;
        assign bus.ef2_state_at_rail[b] =
          (e1i == 20'sh7ffff) || (e1i == -20'sh80000) ||
          (e2i == 20'sh7ffff) || (e2i == -20'sh80000) ||
          (e1q == 20'sh7ffff) || (e1q == -20'sh80000) ||
          (e2q == 20'sh7ffff) || (e2q == -20'sh80000);
        assign bus.ef2_state_zero[b] = (e1i == 0) && (e2i == 0) &&
                                       (e1q == 0) && (e2q == 0);
        assign bus.ef2_err1_i[b] = e1i;
        assign bus.ef2_err2_i[b] = e2i;
        assign bus.ef2_err1_q[b] = e1q;
        assign bus.ef2_err2_q[b] = e2q;
      end
      assign bus.ef2_tidsm_stalled =
        dut.u_frontend.g_tidsm_product.u_tid.in_valid &&
        !dut.u_frontend.g_tidsm_product.u_tid.in_ready &&
        (bus.pa_valid == 4'hf) && (bus.pa_ready != 4'hf);
      assign bus.ef2_clamp_stalled =
        (|bus.ef2_pos_clamp_candidate || |bus.ef2_neg_clamp_candidate) &&
        bus.ef2_tidsm_stalled;
    end else begin : g_no_ef2_observe
      assign bus.ef2_pos_clamp_event = '0;
      assign bus.ef2_neg_clamp_event = '0;
      assign bus.ef2_pos_clamp_candidate = '0;
      assign bus.ef2_neg_clamp_candidate = '0;
      assign bus.ef2_state_at_rail = '0;
      assign bus.ef2_state_zero = '1;
      assign bus.ef2_clamp_stalled = 1'b0;
      assign bus.ef2_tidsm_stalled = 1'b0;
      for (genvar b = 0; b < 4; b = b + 1) begin : g_zero_state
        assign bus.ef2_err1_i[b] = '0;
        assign bus.ef2_err2_i[b] = '0;
        assign bus.ef2_err1_q[b] = '0;
        assign bus.ef2_err2_q[b] = '0;
      end
    end
  endgenerate
  generate
    if (DSM_ARCH == 3) begin : g_mash11_fifo_probe
      assign bus.mash11_output_fifo_count =
        dut.u_frontend.g_mash11_product.u_mash11.u_mash_core.output_fifo_count;
    end else begin : g_no_mash11_fifo_probe
      assign bus.mash11_output_fifo_count = 'x;
    end
    if (DSM_ARCH == 2) begin : g_selected_ef2_state
      assign bus.tidsm_state_zero = bus.ef2_state_zero;
    end else if (DSM_ARCH == 3) begin : g_selected_mash_state
      wire mash_i_zero = (dut.u_frontend.g_mash11_product.u_mash11.u_mash_core.u_stage1.v_i[0] == '0) &&
                         (dut.u_frontend.g_mash11_product.u_mash11.u_mash_core.u_stage2.v_i[0] == '0) &&
                         (dut.u_frontend.g_mash11_product.u_mash11.fifo_count_q == '0);
      wire mash_q_zero = (dut.u_frontend.g_mash11_product.u_mash11.u_mash_core.u_stage1.v_q[0] == '0) &&
                         (dut.u_frontend.g_mash11_product.u_mash11.u_mash_core.u_stage2.v_q[0] == '0) &&
                         (dut.u_frontend.g_mash11_product.u_mash11.core_pending_q == '0);
      assign bus.tidsm_state_zero = {2'b11,mash_q_zero,mash_i_zero};
    end else if (EF1_IMPL == 0) begin : g_selected_ef1_state
      for (genvar b = 0; b < 4; b = b + 1) begin : g_branch_state
        wire [31:0] vi_zero;
        wire [31:0] vq_zero;
        wire [7:0] feedback_i_zero;
        wire [7:0] feedback_q_zero;
        wire [7:0] bank_enable_zero;
        for (genvar lane = 0; lane < 32; lane = lane + 1) begin : g_lane
          assign vi_zero[lane] =
            (dut.u_frontend.g_tidsm_product.u_tid.g_branch[b].g_order1.u_tid.v_i[lane] == '0);
          assign vq_zero[lane] =
            (dut.u_frontend.g_tidsm_product.u_tid.g_branch[b].g_order1.u_tid.v_q[lane] == '0);
        end
        for (genvar bank = 0; bank < 8; bank = bank + 1) begin : g_bank
          assign feedback_i_zero[bank] =
            (dut.u_frontend.g_tidsm_product.u_tid.g_branch[b].g_order1.u_tid.v_i_feedback_local[bank] == '0);
          assign feedback_q_zero[bank] =
            (dut.u_frontend.g_tidsm_product.u_tid.g_branch[b].g_order1.u_tid.v_q_feedback_local[bank] == '0);
          assign bank_enable_zero[bank] =
            !dut.u_frontend.g_tidsm_product.u_tid.g_branch[b].g_order1.u_tid.bank_enable[bank];
        end
        assign bus.tidsm_state_zero[b] = (&vi_zero) && (&vq_zero) &&
          (&feedback_i_zero) && (&feedback_q_zero) && (&bank_enable_zero);
      end
    end else begin : g_selected_prefix_state
      for (genvar b=0; b<4; b++) begin : g_branch_state
        wire [31:0] vi_zero, vq_zero;
        for (genvar lane=0; lane<32; lane++) begin : g_lane
          assign vi_zero[lane] = dut.u_frontend.g_tidsm_product.u_tid.g_branch[b].g_order1_prefix.u_tid.v[0][lane] == '0;
          assign vq_zero[lane] = dut.u_frontend.g_tidsm_product.u_tid.g_branch[b].g_order1_prefix.u_tid.v[1][lane] == '0;
        end
        assign bus.tidsm_state_zero[b] = (&vi_zero) && (&vq_zero) &&
          dut.u_frontend.g_tidsm_product.u_tid.g_branch[b].g_order1_prefix.u_tid.residual[0] == '0 &&
          dut.u_frontend.g_tidsm_product.u_tid.g_branch[b].g_order1_prefix.u_tid.residual[1] == '0 &&
          !dut.u_frontend.g_tidsm_product.u_tid.g_branch[b].g_order1_prefix.u_tid.bank;
      end
    end
  endgenerate
`ifdef THERMO5_LOW_POWER
  assign bus.low_power_state=dut.lp_state;
  assign bus.low_power_active=dut.lp_datapath_enable;
  assign bus.low_power_outstanding=dut.lp_outstanding;
`else
  assign bus.low_power_state='0;
  assign bus.low_power_active=1'b0;
  assign bus.low_power_outstanding='0;
`endif
`ifdef THERMO5_AXIL_CONTROL
  int unsigned axil_phase_trace_cycle = 0;
  always @(posedge core_clk) begin
    axil_phase_trace_cycle <= axil_phase_trace_cycle + 1;
    if ($test$plusargs("THERMO5_AXIL_PHASE_TRACE") &&
        (dut.u_cfg.cfg_req_sync2 || dut.u_cfg.cfg_pending_valid || bus.dpd_config_boundary))
      $display("THERMO5_AXIL_PHASE_TRACE t=%0t cycle=%0d req_sync2=%b pending=%b boundary=%b",
        $time,axil_phase_trace_cycle,dut.u_cfg.cfg_req_sync2,
        dut.u_cfg.cfg_pending_valid,bus.dpd_config_boundary);
  end
`endif
  // Verification-only DPD lane status counters. They mirror the scalar
  // dpd_memory_poly counters (accepted samples; saturated output samples)
  // from the lane core handshake and live in the testbench, outside the
  // DUT coverage hierarchy. The product vector DPD does not carry them.
  for(genvar lane=0;lane<16;lane++) begin : g_dpd_observe
    logic [31:0] sample_count_q, saturation_count_q;
    always @(posedge dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[lane].u_dpd.clk or
             negedge dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[lane].u_dpd.rst_n) begin
      if (!dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[lane].u_dpd.rst_n) begin
        sample_count_q <= 32'd0;
        saturation_count_q <= 32'd0;
      end else if (dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[lane].u_dpd.in_ready) begin
        if (dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[lane].u_dpd.in_valid)
          sample_count_q <= sample_count_q + 32'd1;
        if (dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[lane].u_dpd.out_valid &&
            dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[lane].u_dpd.sat_out)
          saturation_count_q <= saturation_count_q + 32'd1;
      end
    end
    assign bus.dpd_sample_count[lane]=sample_count_q;
    assign bus.dpd_saturation_count[lane]=saturation_count_q;
  end
  assign bus.cdc_residual = dut.u_cdc.rem_count_q;
  assign bus.cdc_core_valid = dut.core_valid;
  assign bus.cdc_core_ready = dut.core_ready;
  assign bus.cdc_frame_start = dut.core_frame_start;
  assign bus.cdc_frame_end = dut.core_frame_end;
  assign bus.cdc_core_i_vec = dut.core_i_vec;
  assign bus.cdc_core_q_vec = dut.core_q_vec;
  assign bus.cdc_core_frame_gain = dut.core_frame_gain;
  assign bus.cdc_end_pending = dut.u_cdc.end_pending_q;
  // Round 15: the CDC keeps only a pending flag; a pending legal frame end
  // always has exactly eight residual samples left.
  assign bus.cdc_end_remaining = dut.u_cdc.end_pending_q ? 5'd8 : 5'd0;
  assign bus.cdc_source_reset_released = dut.u_cdc.s_rst_n;
  assign bus.ef2_input_valid = dut.u_frontend.i2_fifo_valid;
  assign bus.ef2_input_ready = dut.u_frontend.tid_ready;
  assign bus.ef2_input_i_vec = dut.u_frontend.i2_fifo_i;
  assign bus.ef2_input_q_vec = dut.u_frontend.i2_fifo_q;
  // The former end_remaining > 8 arm no longer exists in the CDC.
  assign bus.cdc_end_false_arm = 1'b0;
`ifdef THERMO5_XPM_FIFO
  // Monitor only: expose the exact XPM FWFT state and synchronous read reset.
  assign bus.xpm_fwft_state = dut.u_cdc.g_xpm_fifo.u_async_fifo.u_xpm_fifo_async.gnuram_async_fifo.xpm_fifo_base_inst.curr_fwft_state;
  assign bus.xpm_rd_rst_i = dut.u_cdc.g_xpm_fifo.u_async_fifo.u_xpm_fifo_async.gnuram_async_fifo.xpm_fifo_base_inst.rd_rst_i;
`else
  assign bus.xpm_fwft_state = '0;
  assign bus.xpm_rd_rst_i = 1'b0;
`endif
`ifdef THERMO5_CENTERED_CUBIC
  assign bus.interp1_empty_blocked = !dut.u_frontend.i1_valid && !dut.u_frontend.i1_ready;
  assign bus.interp1_stage1_held = 1'b0;
  assign bus.interp1_stage1_empty_blocked = 1'b0;
  assign bus.interp1_stall_window = 1'b0;
  assign bus.interp1_stage0_held = 1'b0;
  assign bus.interp2_stage1_held = 1'b0;
  assign bus.interp1_output_held = dut.u_frontend.i1_valid && !dut.u_frontend.i1_ready;
  assign bus.interp2_output_held = dut.u_frontend.i2_valid && !dut.u_frontend.i2_ready;
  assign bus.interp1_output_empty_blocked = !dut.u_frontend.i1_valid && !dut.u_frontend.i1_ready;
  assign bus.interp2_stage1_empty_blocked = 1'b0;
  assign bus.interp2_empty_blocked = !dut.u_frontend.i2_valid && !dut.u_frontend.i2_ready;
  assign bus.interp1_centered_pop_push =
      (dut.u_frontend.g_interp1_centered.u_interp_1.q_count == 1) &&
      dut.u_frontend.g_interp1_centered.u_interp_1.pop_head &&
      dut.u_frontend.g_interp1_centered.u_interp_1.push_input;
  assign bus.interp2_centered_pop_push =
      (dut.u_frontend.g_interp2_centered.u_interp_2.q_count == 1) &&
      dut.u_frontend.g_interp2_centered.u_interp_2.pop_head &&
      dut.u_frontend.g_interp2_centered.u_interp_2.push_input;
  assign bus.interp1_centered_state = {
      dut.u_frontend.g_interp1_centered.u_interp_1.q_count,
      dut.u_frontend.g_interp1_centered.u_interp_1.q0_end,
      dut.u_frontend.g_interp1_centered.u_interp_1.pop_head,
      dut.u_frontend.g_interp1_centered.u_interp_1.push_input,
      dut.u_frontend.g_interp1_centered.u_interp_1.in_valid,
      dut.u_frontend.g_interp1_centered.u_interp_1.in_ready,
      dut.u_frontend.g_interp1_centered.u_interp_1.out_ready};
  assign bus.interp2_centered_state = {
      dut.u_frontend.g_interp2_centered.u_interp_2.q_count,
      dut.u_frontend.g_interp2_centered.u_interp_2.q0_end,
      dut.u_frontend.g_interp2_centered.u_interp_2.pop_head,
      dut.u_frontend.g_interp2_centered.u_interp_2.push_input,
      dut.u_frontend.g_interp2_centered.u_interp_2.in_valid,
      dut.u_frontend.g_interp2_centered.u_interp_2.in_ready,
      dut.u_frontend.g_interp2_centered.u_interp_2.out_ready};
  assign bus.interp1_tail_fire =
      dut.u_frontend.g_interp1_centered.u_interp_1.tail_fire;
  assign bus.interp2_tail_accept =
      dut.u_frontend.g_interp2_centered.u_interp_2.push_input &&
      dut.u_frontend.g_interp2_centered.u_interp_2.in_tail;
  assign bus.interp2_tail_drop =
      dut.u_frontend.g_interp2_centered.u_interp_2.drop_head_tail;
  assign bus.interp1_tail_assert_context =
      (dut.u_frontend.g_interp1_centered.u_interp_1.q_count == 2) &&
      dut.u_frontend.g_interp1_centered.u_interp_1.q0_end &&
      !dut.u_frontend.g_interp1_centered.u_interp_1.q1_start;
  assign bus.interp2_tail_assert_context =
      (dut.u_frontend.g_interp2_centered.u_interp_2.q_count == 2) &&
      dut.u_frontend.g_interp2_centered.u_interp_2.q0_end &&
      !dut.u_frontend.g_interp2_centered.u_interp_2.q1_start;
  assign bus.interp1_q1_tail = dut.u_frontend.g_interp1_centered.u_interp_1.q1_tail;
  // Report-only counts of the single-entry pop+push queue event, used to
  // find legal product schedules that reach it.
  int unsigned interp1_pop_push_hits = 0, interp2_pop_push_hits = 0;
  always @(posedge dut.u_frontend.clk) begin
    if (bus.interp1_centered_pop_push) interp1_pop_push_hits++;
    if (bus.interp2_centered_pop_push) interp2_pop_push_hits++;
  end
  final $display("THERMO5_INTERP_POP_PUSH_HITS i1=%0d i2=%0d",
                 interp1_pop_push_hits, interp2_pop_push_hits);
  assign bus.interp2_q1_tail = dut.u_frontend.g_interp2_centered.u_interp_2.q1_tail;
`else
  assign bus.interp1_empty_blocked = !dut.u_frontend.g_interp1_causal.u_interp_1.s2_valid &&
                                     !dut.u_frontend.g_interp1_causal.u_interp_1.s3_ready;
  assign bus.interp1_stage1_held = dut.u_frontend.g_interp1_causal.u_interp_1.s1_valid &&
                                   !dut.u_frontend.g_interp1_causal.u_interp_1.s2_ready;
  assign bus.interp1_stage1_empty_blocked = !dut.u_frontend.g_interp1_causal.u_interp_1.s1_valid &&
                                            !dut.u_frontend.g_interp1_causal.u_interp_1.s2_ready;
  assign bus.interp1_stall_window = !dut.u_frontend.g_interp1_causal.u_interp_1.s1_valid &&
                                    dut.u_frontend.g_interp1_causal.u_interp_1.s2_valid &&
                                    dut.u_frontend.g_interp1_causal.u_interp_1.out_valid;
  assign bus.interp1_stage0_held = dut.u_frontend.g_interp1_causal.u_interp_1.s0_valid &&
                                   !dut.u_frontend.g_interp1_causal.u_interp_1.s1_ready;
  assign bus.interp2_stage1_held = dut.u_frontend.g_interp2_causal.u_interp_2.s1_valid &&
                                   !dut.u_frontend.g_interp2_causal.u_interp_2.s2_ready;
  assign bus.interp1_output_held = dut.u_frontend.g_interp1_causal.u_interp_1.out_valid &&
                                   !dut.u_frontend.g_interp1_causal.u_interp_1.out_ready;
  assign bus.interp2_output_held = dut.u_frontend.g_interp2_causal.u_interp_2.out_valid &&
                                   !dut.u_frontend.g_interp2_causal.u_interp_2.out_ready;
  assign bus.interp1_output_empty_blocked = !dut.u_frontend.g_interp1_causal.u_interp_1.out_valid &&
                                            !dut.u_frontend.g_interp1_causal.u_interp_1.out_ready;
  assign bus.interp2_stage1_empty_blocked = !dut.u_frontend.g_interp2_causal.u_interp_2.s1_valid &&
                                            !dut.u_frontend.g_interp2_causal.u_interp_2.s2_ready;
  assign bus.interp2_empty_blocked = !dut.u_frontend.g_interp2_causal.u_interp_2.s2_valid &&
                                     !dut.u_frontend.g_interp2_causal.u_interp_2.s3_ready;
  assign bus.dpd_empty_blocked = !dut.u_frontend.dpd_valid &&
                                 !dut.u_frontend.dpd_ready;
  assign bus.interp1_centered_pop_push = 1'b0;
  assign bus.interp2_centered_pop_push = 1'b0;
  assign bus.interp1_centered_state = '0;
  assign bus.interp2_centered_state = '0;
  assign bus.interp1_tail_fire = 1'b0;
  assign bus.interp2_tail_accept = 1'b0;
  assign bus.interp2_tail_drop = 1'b0;
  assign bus.interp1_tail_assert_context = 1'b0;
  assign bus.interp2_tail_assert_context = 1'b0;
  assign bus.interp1_q1_tail = 1'b0;
  assign bus.interp2_q1_tail = 1'b0;
`endif
  // Observe the candidate edge without driving any DUT state.
  int unsigned r6_fifo_full_cycles, r6_fill_edges, r6_fill_then_bubble, r6_target_cycles;
  bit r6_dpd_probe;
  initial r6_dpd_probe = $test$plusargs("ROUND6_DPD_PROBE");
  always @(posedge core_clk) if (r6_dpd_probe && bus.core_rst_n) begin
    if (dut.u_frontend.u_dpd_to_interp_elastic.count_q == 2)
      r6_fifo_full_cycles++;
    if (dut.u_frontend.u_dpd_to_interp_elastic.count_q == 1 &&
        dut.u_frontend.u_dpd_to_interp_elastic.push &&
        !dut.u_frontend.u_dpd_to_interp_elastic.pop) begin
      r6_fill_edges++;
      if (!dut.u_frontend.g_memory_dpd.u_memory_dpd.g_lane[0].u_dpd.valid_pipe[9])
        r6_fill_then_bubble++;
    end
    if (!dut.u_frontend.dpd_ready && !dut.u_frontend.dpd_valid)
      r6_target_cycles++;
  end
  final if (r6_dpd_probe)
    $display("ROUND6_DPD_PROBE full=%0d fill=%0d fill_bubble=%0d target=%0d",
             r6_fifo_full_cycles,r6_fill_edges,r6_fill_then_bubble,r6_target_cycles);
  initial begin
    string testname;
    bus.dsm_arch = DSM_ARCH;
    uvm_config_db#(virtual thermo5_sku_if)::set(null,"uvm_test_top*","vif",bus);
`ifdef THERMO5_AXIL_CONTROL
    uvm_config_db#(virtual thermo5_axil_if)::set(null,"uvm_test_top.env.axil.*","vif",axil_bus);
    uvm_config_db#(virtual thermo5_axil_if)::set(null,"uvm_test_top","axil_vif",axil_bus);
    uvm_config_db#(virtual thermo5_axil_if)::set(null,
      "uvm_test_top.env.register_predictor","axil_vif",axil_bus);
    uvm_config_db#(virtual thermo5_sku_if)::set(null,
      "uvm_test_top.env.register_predictor","sku_vif",bus);
    uvm_config_db#(virtual thermo5_sku_if)::set(null,
      "uvm_test_top.env.trace_recorder","sku_vif",bus);
    uvm_config_db#(virtual thermo5_axil_if)::set(null,
      "uvm_test_top.env.trace_recorder","axil_vif",axil_bus);
    uvm_config_db#(int)::set(null,
      "uvm_test_top.env.register_predictor","max_taps",USE_DPD_MAX_TAPS);
    // The helper's default arm is defensive: normal register decode must
    // reject these addresses before calling coeff_read_word().  An opt-in
    // unit probe records that arm without corrupting internal mailbox state.
    if ($test$plusargs("THERMO5_AXIL_INTERNAL_COVERAGE_PROBE")) begin
      if (dut.u_cfg.coeff_read_word(8'h40) !== 32'd0)
        $fatal(1,"AXI-Lite coefficient read helper default arm returned nonzero");
      $display("THERMO5_AXIL_HELPER_DEFAULT_PROBE_PASS");
    end
`endif
    if (!$value$plusargs("UVM_TESTNAME=%s",testname)) begin
`ifdef THERMO5_AXIL_CONTROL
      testname="thermo5_sku_axil_config_test";
`else
      testname="thermo5_sku_bittrue_test";
`endif
    end
    run_test(testname);
  end
endmodule
