`timescale 1ns/1ps
`default_nettype none

module thermo5_v18_restart_harness #(
  parameter int DSM_ARCH = 1,
  parameter bit NONEMPTY_WITNESS = 0
) (
  input logic axil_clk, source_clk, core_clk, rst_n,
  input logic [3:0] pa_ready,
  input logic source_valid,
  input logic [223:0] source_i, source_q,
  input logic start_run, start_stop
);
  typedef enum logic [2:0] {
    START, WAIT_ACTIVE, RUNNING, POLL_DRAIN, RESTART
  } software_state_t;
  software_state_t state;
  logic aw_valid, w_valid, response_pending, ar_valid, read_pending;
  logic aw_ready, w_ready, b_valid, ar_ready, r_valid;
  logic [1:0] b_resp, r_resp;
  logic [31:0] r_data;
  logic run_write, write_run_bit;
  logic source_ready;
  logic [4:0] source_phase;
  logic [5:0] witness_beats;
  wire axis_valid = NONEMPTY_WITNESS ? witness_beats < 32 : source_valid;
  wire schedule_run = NONEMPTY_WITNESS || start_run;
  wire schedule_stop = NONEMPTY_WITNESS ? witness_beats >= 16 : start_stop;
  // In the witness only, hold the PA until the first STOP is accepted.
  // The finite legal packet remains live and is never bypassed or forced.
  wire [3:0] pa_ready_drive = NONEMPTY_WITNESS ? {4{state inside {POLL_DRAIN,RESTART}}} : pa_ready;
  always_ff @(posedge source_clk or negedge rst_n)
    if (!rst_n) witness_beats <= 0;
    else if (axis_valid && source_ready && witness_beats < 32)
      witness_beats <= witness_beats + 1'b1;
  wire write_complete = response_pending && b_valid;
  wire status_complete = read_pending && r_valid;
  wire enable_poll = state inside {WAIT_ACTIVE, POLL_DRAIN};
  wire restart_request = state == RESTART && run_write;
  wire [3:0] pa_valid;

  // Poll the public status register after a write response. A fresh RUN
  // requires an active observation in the preceding epoch, then idle after STOP.
  always_ff @(posedge axil_clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= START;
      aw_valid <= 0;
      w_valid <= 0;
      response_pending <= 0;
      ar_valid <= 0;
      read_pending <= 0;
      write_run_bit <= 0;
      run_write <= 0;
    end else begin
      if (aw_valid && aw_ready) aw_valid <= 0;
      if (w_valid && w_ready) w_valid <= 0;
      if (!response_pending && !read_pending && !ar_valid) begin
        if ((state == START && schedule_run) || (state == RESTART && schedule_run) ||
            (state == RUNNING && schedule_stop)) begin
          aw_valid <= 1;
          w_valid <= 1;
          write_run_bit <= (state != RUNNING);
          response_pending <= 1;
          run_write <= 1;
        end else if (enable_poll) begin
          ar_valid <= 1;
          read_pending <= 1;
        end
      end
      if (ar_valid && ar_ready) ar_valid <= 0;
      if (write_complete) begin
        response_pending <= 0;
        run_write <= 0;
        if (b_resp == 0) state <= write_run_bit ? WAIT_ACTIVE : POLL_DRAIN;
      end
      if (status_complete) begin
        read_pending <= 0;
        if (r_resp == 0 && state == WAIT_ACTIVE && r_data[3]) state <= RUNNING;
        if (r_resp == 0 && state == POLL_DRAIN && r_data[4:3] == 0) state <= RESTART;
      end
    end
  end

  always_ff @(posedge source_clk or negedge rst_n)
    if (!rst_n) source_phase <= 0;
    else if (axis_valid && source_ready) source_phase <= source_phase + 1'b1;

  as_stream_stable: assume property (@(posedge source_clk) disable iff (!rst_n)
    axis_valid && !source_ready |=> axis_valid && $stable({source_i, source_q}));

  tid32_thermo5_axi_lite_axis_frontend_tx #(
    .DSM_ARCH(DSM_ARCH), .STEP(DSM_ARCH == 1 ? 7168 : 5120),
    .TIDSM_ORDER(DSM_ARCH == 1 ? 1 : 2),
    .DPD_MAX_TAPS(1), .INTERP_CENTERED_CUBIC(1), .FPGA_USE_XPM_FIFO(0)
  ) dut (
    .s_axil_aclk(axil_clk), .s_axil_aresetn(rst_n),
    .s_axil_awaddr(8'h00), .s_axil_awvalid(aw_valid), .s_axil_awready(aw_ready),
    .s_axil_wdata({31'b0, write_run_bit}), .s_axil_wstrb(4'b0001),
    .s_axil_wvalid(w_valid), .s_axil_wready(w_ready),
    .s_axil_bresp(b_resp), .s_axil_bvalid(b_valid), .s_axil_bready(1'b1),
    .s_axil_araddr(8'h04), .s_axil_arvalid(ar_valid), .s_axil_arready(ar_ready),
    .s_axil_rdata(r_data), .s_axil_rresp(r_resp), .s_axil_rvalid(r_valid), .s_axil_rready(1'b1),
    .s_axis_aclk(source_clk), .s_axis_aresetn(rst_n),
    .s_axis_tvalid(axis_valid), .s_axis_tready(source_ready), .s_axis_tlast(source_phase == 31),
    .s_axis_i_vec(NONEMPTY_WITNESS ? '0 : source_i), .s_axis_q_vec(NONEMPTY_WITNESS ? '0 : source_q),
    .s_axis_tuser_frame_start(source_phase == 0), .s_axis_tuser_frame_gain(16'sd16384),
    .s_axis_fifo_full(), .core_clk(core_clk), .core_aresetn(rst_n),
    .core_underflow(), .core_protocol_error(), .core_run_request(), .core_tx_active(),
    .pa_valid(pa_valid), .pa_data(), .pa_ready(pa_ready_drive), .cfg_busy(), .cfg_done(), .cfg_error()
  );

  wire pointers_equal =
    dut.u_cdc.g_generic_fifo.u_async_fifo.wr_gray_q ==
    dut.u_cdc.g_generic_fifo.u_async_fifo.rd_gray_q;

  a_closed_ingress_no_handshake: assert property (@(posedge source_clk) disable iff (!rst_n)
    dut.ingress_closed_s |-> !(axis_valid && source_ready));
  a_drain_complete_pointers_equal: assert property (@(posedge core_clk) disable iff (!rst_n)
    dut.core_draining && dut.drain_complete |-> pointers_equal);
  // Sample on the actual slave write event, ahead of RUN propagating back to ingress.
  a_drained_restart_empty: assert property (@(posedge axil_clk) disable iff (!rst_n)
    restart_request && dut.u_cfg.write_fire |-> pointers_equal && dut.core_data_empty);
  c_restart_write: cover property (@(posedge axil_clk) disable iff (!rst_n)
    restart_request && dut.u_cfg.write_fire);
  logic stop_with_fifo_data, drained_status_after_data, restart_write_seen;
  always_ff @(posedge axil_clk or negedge rst_n)
    if (!rst_n) begin
      stop_with_fifo_data <= 0;
      drained_status_after_data <= 0;
      restart_write_seen <= 0;
    end else begin
      if (state == RUNNING && write_complete && b_resp == 0 && !write_run_bit)
        stop_with_fifo_data <= !pointers_equal;
      if (state == POLL_DRAIN && stop_with_fifo_data && status_complete &&
          r_resp == 0 && r_data[4:3] == 0)
        drained_status_after_data <= 1;
      if (state != RESTART)
        restart_write_seen <= 0;
      if (restart_request && dut.u_cfg.write_fire) begin
        drained_status_after_data <= 0;
        restart_write_seen <= 1;
      end
    end
  a_run_stays_low_until_restart_write: assert property (@(posedge axil_clk) disable iff (!rst_n)
    state == RESTART && !restart_write_seen |-> !dut.run_request_async);
  a_restart_holds_observed_empty: assert property (@(posedge axil_clk) disable iff (!rst_n)
    state == RESTART && !restart_write_seen && pointers_equal &&
      dut.core_data_empty && !dut.u_cfg.write_fire
    |=> state != RESTART || restart_write_seen || (pointers_equal && dut.core_data_empty));
  c_actual_nonempty_stop_status_restart: cover property (@(posedge axil_clk) disable iff (!rst_n)
    drained_status_after_data && restart_request && dut.u_cfg.write_fire &&
    pointers_equal && dut.core_data_empty);
  c_drain_nonempty_then_restart: cover property (@(posedge axil_clk) disable iff (!rst_n)
    state == POLL_DRAIN && !pointers_equal ##[1:$] (restart_request && dut.u_cfg.write_fire));
endmodule

`default_nettype wire
