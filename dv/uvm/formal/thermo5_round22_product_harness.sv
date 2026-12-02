`timescale 1ns/1ps
`default_nettype none

module thermo5_round22_product_harness (
  input logic axil_clk,
  input logic source_clk,
  input logic core_clk,
  input logic rst_n,
  input logic [3:0] pa_ready,
  input logic source_offer,
  input logic [1:0] packet_quanta,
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
  logic source_ready, source_valid, source_last, source_frame_start;
  logic signed [15:0] source_gain;
  logic source_fifo_full;
  logic core_underflow, core_protocol_error;
  logic core_run_request, core_tx_active;
  logic [3:0] pa_valid;
  logic [63:0] pa_data [0:3];
  logic cfg_busy, cfg_done, cfg_error;

  logic wr_busy, aw_done, w_done, run_bit_q, status_pending;
  typedef enum logic [1:0] {SW_IDLE=2'd0, SW_WAIT_ACTIVE=2'd1, SW_RUNNING=2'd2, SW_WAIT_DRAIN=2'd3} sw_state_t;
  sw_state_t sw_state;
  assign awaddr  = 8'h00;
  assign wdata   = {31'd0, run_bit_q};
  assign wstrb   = 4'b0001;
  assign awvalid = wr_busy && !aw_done;
  assign wvalid  = wr_busy && !w_done;
  assign araddr  = 8'h04;
  assign arvalid = !status_pending && (sw_state inside {SW_WAIT_ACTIVE, SW_WAIT_DRAIN});

  always_ff @(posedge axil_clk or negedge rst_n) begin
    if (!rst_n) status_pending <= 0;
    else if (rvalid) status_pending <= 0;
    else if (arvalid && arready) status_pending <= 1;
  end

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
        SW_WAIT_ACTIVE: if (rvalid && rresp == 0 && rdata[3]) begin
          sw_state  <= SW_RUNNING;
        end
        SW_RUNNING: if (start_axil_write && !run_req_drive) begin
          wr_busy   <= 1'b1;
          aw_done   <= 1'b0;
          w_done    <= 1'b0;
          run_bit_q <= 1'b0;
          sw_state  <= SW_WAIT_DRAIN;
        end
        SW_WAIT_DRAIN: if (rvalid && rresp == 0 && rdata[4:3] == 0) begin
          sw_state  <= SW_IDLE;
        end
      endcase
    end
  end

  // Public AXI-Stream driver. TLAST closes a 32-, 64- or 96-beat packet.
  // A DSP frame start every four beats is aligned to the 56-sample contract.
  logic [6:0] source_index;
  logic [6:0] last_index;
  logic first_source_edge, source_held;
  wire source_accept = source_valid && source_ready;
  assign source_valid = first_source_edge && (source_offer || source_held);
  assign source_last = source_index == last_index;
  assign source_frame_start = source_index[1:0] == 0;
  assign source_i = '0;
  assign source_q = '0;
  assign source_gain = 16'sd16384;

  always_ff @(posedge source_clk or negedge rst_n) begin
    if (!rst_n) begin
      first_source_edge <= 0;
      source_held <= 0;
      source_index <= 0;
      last_index <= 31;
    end else begin
      first_source_edge <= 1;
      source_held <= source_valid && !source_ready;
      if (source_accept) begin
        if (source_last) begin
          source_index <= 0;
          case (packet_quanta)
            2'd1: last_index <= 63;
            2'd2: last_index <= 95;
            default: last_index <= 31;
          endcase
        end else begin
          source_index <= source_index + 1'b1;
        end
      end
    end
  end

  tid32_thermo5_axi_lite_axis_frontend_tx #(
    .W(16), .GAIN_W(16), .STEP(5120), .DPD_MAX_TAPS(1),
    .INTERP_TAPS(2), .INTERP_CENTERED_CUBIC(1'b1),
    .BYPASS_DPD(1'b0), .FPGA_USE_XPM_FIFO(1'b0), .TIDSM_ORDER(2), .DSM_ARCH(2)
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

  // The exact C1 tuple is a continuously evaluated expression. It has no
  // additional core-enable or drain state qualifier.
  wire c1_target = dut.ingress_closed_c3 && !dut.core_data_empty &&
      dut.outstanding_words_q == 0 && !dut.core_valid && !(|pa_valid);
  a_c1: assert property (@(posedge core_clk) disable iff (!rst_n) !c1_target);
  c_c1: cover property (@(posedge core_clk) disable iff (!rst_n) c1_target);
  c_c1_stale_closed: cover property (@(posedge core_clk) disable iff (!rst_n)
      c1_target && !dut.ingress_closed_s_q);
  // Partition the exact failing tuple by what can keep the gearbox nonempty.
  // These covers are independent of lifecycle qualifiers, including drain.
  wire residual_pending = dut.u_cdc.rem_count_q != 0;
  wire output_pending = dut.u_cdc.out_valid_q;
  wire fifo_visible = dut.u_cdc.fifo_rd_valid;
  a_c1_nonempty_partition: assert property (@(posedge core_clk)
      disable iff (!rst_n) !dut.core_data_empty ==
      (fifo_visible || residual_pending || output_pending));
  c_c1_fifo_only: cover property (@(posedge core_clk) disable iff (!rst_n)
      c1_target && fifo_visible && !residual_pending && !output_pending);
  c_c1_residual: cover property (@(posedge core_clk) disable iff (!rst_n)
      c1_target && residual_pending);
  c_c1_gated_output: cover property (@(posedge core_clk) disable iff (!rst_n)
      c1_target && output_pending);
  a_c1_reopen_write_launch: assert property (@(posedge source_clk)
      disable iff (!dut.u_cdc.s_rst_n)
      dut.ingress_closed_s_q && dut.run_s2 && source_accept |=>
      !dut.ingress_closed_s_q &&
      $changed(dut.u_cdc.g_generic_fifo.u_async_fifo.wr_gray_q));
  c_c1_reopen_write_launch: cover property (@(posedge source_clk)
      disable iff (!dut.u_cdc.s_rst_n)
      dut.ingress_closed_s_q && dut.run_s2 && source_accept);
  c_run: cover property (@(posedge axil_clk) disable iff (!rst_n)
      sw_state == SW_RUNNING);
  c_restart: cover property (@(posedge axil_clk) disable iff (!rst_n)
      sw_state == SW_WAIT_DRAIN ##[1:$] sw_state == SW_IDLE
      ##[1:$] sw_state == SW_RUNNING);
  c_pa_transfer: cover property (@(posedge core_clk) disable iff (!rst_n)
      (&pa_valid) && (&pa_ready));

  // C2 uses actual FIFO, source prefill and gearbox control. Inspecting
  // internal wires here adds goals only and does not constrain DUT inputs.
  wire c2_target = dut.u_cdc.advance && dut.u_cdc.rem_count_q < 8 &&
      !dut.u_cdc.fifo_rd_valid && !dut.u_cdc.stream_started_q &&
      !dut.u_cdc.out_valid_q && !dut.u_cdc.core_drain;
  a_c2: assert property (@(posedge core_clk) disable iff (!rst_n) !c2_target);
  c_c2: cover property (@(posedge core_clk) disable iff (!rst_n) c2_target);

  wire fifo_write = dut.u_cdc.s_rst_n &&
      dut.u_cdc.g_generic_fifo.u_async_fifo.wr_push;
  logic [1:0] epoch_writes;
  always_ff @(posedge source_clk or negedge rst_n) begin
    if (!rst_n)
      epoch_writes <= 0;
    else if (dut.run_seen_s && dut.ingress_closed_s && !dut.core_active_s2)
      epoch_writes <= 0;
    else if (fifo_write && epoch_writes < 2)
      epoch_writes <= epoch_writes + 1'b1;
  end

  a_c2_public_accept_is_fifo_write: assert property (
      @(posedge source_clk) disable iff (!rst_n) source_accept == fifo_write);
  a_c2_prefill_count: assert property (@(posedge source_clk) disable iff (!rst_n)
      dut.prefill_count_s == epoch_writes);
  a_c2_empty_before_first_pop: assert property (@(posedge core_clk)
      disable iff (!rst_n)
      dut.u_cdc.advance && dut.startup_prefill_done &&
      !dut.u_cdc.stream_started_q && !dut.u_cdc.out_valid_q |->
      dut.u_cdc.fifo_rd_valid);
  a_c2_first_word_marker: assert property (@(posedge core_clk)
      disable iff (!dut.u_cdc.c_rst_n)
      !dut.u_cdc.stream_started_q && dut.u_cdc.fifo_rd_valid &&
      dut.u_cdc.fifo_rd_ready |=> dut.u_cdc.stream_started_q ||
      (dut.u_cdc.out_valid_q && dut.u_cdc.out_frame_start_q));
  a_c2_first_marker_starts: assert property (@(posedge core_clk)
      disable iff (!dut.u_cdc.c_rst_n)
      dut.core_accept && dut.core_frame_start |=> dut.u_cdc.stream_started_q);
  a_c2_started_monotone: assert property (@(posedge core_clk)
      disable iff (!dut.u_cdc.c_rst_n)
      dut.u_cdc.stream_started_q |=> dut.u_cdc.stream_started_q);
  c_c2_first_marker: cover property (@(posedge core_clk)
      disable iff (!dut.u_cdc.c_rst_n)
      !dut.u_cdc.stream_started_q && dut.core_accept && dut.core_frame_start);

  wire c3_target = dut.u_frontend.g_interp2_centered.u_interp_2.q_count != 2 &&
      dut.u_frontend.g_interp2_centered.u_interp_2.q1_start;
  a_c3_product: assert property (@(posedge core_clk) disable iff (!rst_n) !c3_target);
  c_c3_product: cover property (@(posedge core_clk) disable iff (!rst_n) c3_target);
endmodule

`default_nettype wire
