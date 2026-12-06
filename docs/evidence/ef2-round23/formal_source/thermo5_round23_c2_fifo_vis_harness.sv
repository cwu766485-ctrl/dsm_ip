`timescale 1ns/1ps
`default_nettype none

// Sound over-approximation stub for u_frontend ONLY: leaves in_ready,
// pa_valid, pa_data, and dpd_config_boundary as unconstrained free inputs.
// All of u_cfg, u_cdc (including real dsm_async_fifo Gray pointers, syncs,
// registered rd_empty_q, dsm_reset_sync, and 14:8 gearbox), and Product Top
// prefill/ingress/lifecycle control are 100% exact unmodified RTL.
module tid32_thermo5_frontend_tx #(
  parameter int W = 1,
  parameter int IN_LANES = 8,
  parameter int DPD_LANES = 16,
  parameter int GAIN_W = 1,
  parameter int STEP = 5120,
  parameter int TIDSM_ORDER = 2,
  parameter int MAX_TAPS = 1,
  parameter int INTERP_TAPS = 2,
  parameter bit INTERP_CENTERED_CUBIC = 1'b1,
  parameter bit BYPASS_DPD = 1'b0
) (
  input  logic clk,
  input  logic rst_n,
  input  logic enable,
  input  logic in_valid,
  output logic in_ready,
  input  logic in_frame_start,
  input  logic in_frame_end,
  input  logic signed [GAIN_W-1:0] in_frame_gain,
  input  logic [IN_LANES*W-1:0] in_i_vec,
  input  logic [IN_LANES*W-1:0] in_q_vec,
  input  logic [2:0] dpd_active_taps,
  input  logic [MAX_TAPS*16-1:0] c1_re,
  input  logic [MAX_TAPS*16-1:0] c1_im,
  input  logic [MAX_TAPS*16-1:0] c3_re,
  input  logic [MAX_TAPS*16-1:0] c3_im,
  input  logic [MAX_TAPS*16-1:0] c5_re,
  input  logic [MAX_TAPS*16-1:0] c5_im,
  output logic [3:0] pa_valid,
  output logic [63:0] pa_data [0:3],
  output logic dpd_config_boundary,
  input  logic [3:0] pa_ready
);
endmodule

// Round 23 Task 2: C2 FIFO Visibility Proof Harness
// Abstracts IQ payload width (W=1, GAIN_W=1) and u_frontend while retaining
// 100% real Generic FIFO pointers/syncs/empty, real Prefill Gray sync, real
// 14:8 gearbox, and real AXI-Lite RUN/STOP/Restart sequencer.
module thermo5_round23_c2_fifo_vis_harness (
  input logic       axil_clk,
  input logic       source_clk,
  input logic       core_clk,
  input logic       rst_n,
  input logic [3:0] pa_ready,
  input logic       source_valid,
  input logic       run_req_drive,
  input logic       start_axil_write
);
  logic [7:0] awaddr, araddr;
  logic awvalid, awready, wvalid, wready, bvalid, arvalid, arready, rvalid;
  logic [31:0] wdata, rdata;
  logic [3:0] wstrb;
  logic [1:0] bresp, rresp;

  logic [13:0] source_i, source_q;
  logic source_ready, source_last, source_frame_start;
  logic signed [0:0] source_gain;
  logic source_fifo_full;
  logic core_underflow, core_protocol_error, core_run_request, core_tx_active;
  logic [3:0] pa_valid;
  logic [63:0] pa_data [0:3];
  logic cfg_busy, cfg_done, cfg_error;

  // Legal AXI-Lite RUN/STOP/Restart sequencer (same contract as Product Top)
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

  // Legal 32-beat AXIS source (arbitrary bubbles)
  logic [4:0] source_phase;
  assign source_last        = (source_phase == 5'd31);
  assign source_frame_start = (source_phase == 5'd0);
  assign source_i           = '0;
  assign source_q           = '0;
  assign source_gain        = '0;

  always_ff @(posedge source_clk or negedge rst_n) begin
    if (!rst_n) source_phase <= 5'd0;
    else if (source_valid && source_ready) source_phase <= source_phase + 5'd1;
  end

  as_source_hold_when_stalled:
    assume property (@(posedge source_clk) disable iff (!rst_n)
      source_valid && !source_ready |=> source_valid);

  tid32_thermo5_axi_lite_axis_frontend_tx #(
    .W(1), .GAIN_W(1), .STEP(5120), .DPD_MAX_TAPS(1),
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

  // Exact C2 target: Gearbox L231 0/1/1
  wire c2_target = dut.u_cdc.advance && (dut.u_cdc.rem_count_q < 4'd8) &&
                   !dut.u_cdc.fifo_rd_valid && !dut.u_cdc.stream_started_q &&
                   !dut.u_cdc.out_valid_q && !dut.u_cdc.core_drain;

  // Inductive helper lemmas (PROVED FIRST, never assumed without proof!):
  // L1: Before first FIFO pop (!stream_started_q && !out_valid_q), the FIFO
  //     read pointer is 0, residual is 0, and write pointer tracks prefill.
  wire [4:0] wr_bin  = dut.u_cdc.g_generic_fifo.u_async_fifo.wr_bin_q;
  wire [4:0] rd_bin  = dut.u_cdc.g_generic_fifo.u_async_fifo.rd_bin_q;
  wire [4:0] wr_gray = dut.u_cdc.g_generic_fifo.u_async_fifo.wr_gray_q;
  wire [4:0] rd_gray = dut.u_cdc.g_generic_fifo.u_async_fifo.rd_gray_q;
  wire [4:0] wg_s1   = dut.u_cdc.g_generic_fifo.u_async_fifo.wr_gray_rd_sync1_q;
  wire [4:0] wg_s2   = dut.u_cdc.g_generic_fifo.u_async_fifo.wr_gray_rd_sync2_q;
  wire       rd_emp  = dut.u_cdc.g_generic_fifo.u_async_fifo.rd_empty_q;

  // L0: Before stream_started_q rises, any pending output word has out_frame_start_q==1
  //     (so consuming it sets stream_started_q<=1; !stream_started_q && !out_valid_q
  //      can never be re-entered after the first FIFO pop).
  a_l0_first_out_has_start: assert property (@(posedge core_clk) disable iff (!rst_n)
    (!dut.u_cdc.stream_started_q && dut.u_cdc.out_valid_q) -> dut.u_cdc.out_frame_start_q);

  a_l1_first_pop_state: assert property (@(posedge core_clk) disable iff (!rst_n)
    (!dut.u_cdc.stream_started_q && !dut.u_cdc.out_valid_q) ->
      (rd_bin == 5'd0 && rd_gray == 5'd0 && dut.u_cdc.rem_count_q == 4'd0 &&
       wr_bin <= 5'd16 && ((wr_bin == 5'd0) == (wr_gray == 5'd0)) &&
       (dut.prefill_count_s == 2'd0 -> wr_bin == 5'd0) &&
       (dut.prefill_count_s == 2'd1 -> wr_bin == 5'd1) &&
       (dut.prefill_count_s == 2'd2 -> wr_bin >= 5'd2) &&
       (dut.prefill_gray_s_q == (dut.prefill_count_s ^ (dut.prefill_count_s >> 1)))));

  // L1b (source_clk): Because T_source > T_core, whenever prefill_count_s >= 1
  //     at a posedge source_clk, at least one posedge core_clk has already
  //     sampled wr_gray != 0 into wg_s1.
  a_l1b_src_wg_s1_nonzero: assert property (@(posedge source_clk) disable iff (!rst_n)
    (!dut.u_cdc.stream_started_q && !dut.u_cdc.out_valid_q && dut.prefill_count_s >= 2'd1) ->
      (wg_s1 != 5'd0));

  // L2a/L2b/L2c (core_clk): 1-cycle inductive shift of FIFO visibility leading prefill.
  a_l2a_s_to_wg1: assert property (@(posedge core_clk) disable iff (!rst_n)
    (!dut.u_cdc.stream_started_q && !dut.u_cdc.out_valid_q && dut.prefill_gray_s_q == 2'b11) ->
      (wg_s1 != 5'd0));

  a_l2b_c1_to_wg2: assert property (@(posedge core_clk) disable iff (!rst_n)
    (!dut.u_cdc.stream_started_q && !dut.u_cdc.out_valid_q && dut.prefill_gray_c1 == 2'b11) ->
      (wg_s2 != 5'd0));

  a_l2c_c2_to_rd_valid: assert property (@(posedge core_clk) disable iff (!rst_n)
    (!dut.u_cdc.stream_started_q && !dut.u_cdc.out_valid_q && dut.prefill_gray_c2 == 2'b11) ->
      !rd_emp);

  // Target C2 assertion & cover
  a_c2: assert property (@(posedge core_clk) disable iff (!rst_n) !c2_target);
  c_c2: cover property  (@(posedge core_clk) disable iff (!rst_n)  c2_target);

  // FIFO visibility lemma (NOT assumed — proved!)
  a_c2_fifo_vis_at_startup: assert property (@(posedge core_clk) disable iff (!rst_n)
    dut.u_cdc.advance && dut.startup_prefill_done &&
    !dut.u_cdc.stream_started_q && !dut.u_cdc.out_valid_q |-> dut.u_cdc.fifo_rd_valid);

  // Supporting non-vacuity covers
  c_c2_first_pop: cover property (@(posedge core_clk) disable iff (!rst_n)
    dut.u_cdc.advance && dut.startup_prefill_done && !dut.u_cdc.stream_started_q && dut.u_cdc.fifo_rd_valid);
  c_c2_stream_started: cover property (@(posedge core_clk) disable iff (!rst_n)
    dut.u_cdc.stream_started_q);
endmodule

`default_nettype wire
