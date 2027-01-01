`timescale 1ns/1ps
`default_nettype none

// Thermo5 system wrapper with an AXI4-Lite control plane. The existing
// tid32_thermo5_axis_frontend_tx remains the frozen parallel-config SKU;
// this wrapper adds software-controlled DPD coefficients and run control.
module tid32_thermo5_axi_lite_axis_frontend_tx #(
  parameter int W = 16,
  parameter int GAIN_W = 16,
  parameter int STEP = 5120,
  parameter int DPD_MAX_TAPS = 4,
  parameter int INTERP_TAPS = 2,
  parameter bit INTERP_CENTERED_CUBIC = 1'b1,
  parameter bit BYPASS_DPD = 1'b0,
  parameter bit FPGA_USE_XPM_FIFO = 1'b1,
  parameter int TIDSM_ORDER = 2,
  parameter int DSM_ARCH = 0,
  parameter int MASH_ACC_W = 18,
  parameter int MASH_IN_SHIFT = 0,
  parameter bit MASH_SATURATE = 1'b1,
  parameter int EF1_IMPL = 0,
    parameter bit DPD_IDLE_HOLD = 1'b0,
    parameter bit [2:0] DPD_ACTIVE_POWER = 3'b000
) (
  input  wire logic         s_axil_aclk,
  input  wire logic         s_axil_aresetn,
  input  wire logic [7:0]   s_axil_awaddr,
  input  wire logic         s_axil_awvalid,
  output wire logic         s_axil_awready,
  input  wire logic [31:0]  s_axil_wdata,
  input  wire logic [3:0]   s_axil_wstrb,
  input  wire logic         s_axil_wvalid,
  output wire logic         s_axil_wready,
  output wire logic [1:0]   s_axil_bresp,
  output wire logic         s_axil_bvalid,
  input  wire logic         s_axil_bready,
  input  wire logic [7:0]   s_axil_araddr,
  input  wire logic         s_axil_arvalid,
  output wire logic         s_axil_arready,
  output wire logic [31:0]  s_axil_rdata,
  output wire logic [1:0]   s_axil_rresp,
  output wire logic         s_axil_rvalid,
  input  wire logic         s_axil_rready,

  input  wire logic                            s_axis_aclk,
  input  wire logic                            s_axis_aresetn,
  input  wire logic                            s_axis_tvalid,
  output wire logic                            s_axis_tready,
  input  wire logic                            s_axis_tlast,
  input  wire logic signed [14*W-1:0]          s_axis_i_vec,
  input  wire logic signed [14*W-1:0]          s_axis_q_vec,
  input  wire logic                            s_axis_tuser_frame_start,
  input  wire logic signed [GAIN_W-1:0]        s_axis_tuser_frame_gain,
  output wire logic                            s_axis_fifo_full,

  input  wire logic                            core_clk,
  input  wire logic                            core_aresetn,
  output wire logic                            core_underflow,
  output wire logic                            core_protocol_error,
  // Core-clocked view of software RUN for adjacent always-running output
  // logic such as the GT serializer boundary.
  output wire logic                            core_run_request,
  // Remains high after RUN is cleared until all accepted frame data has
  // drained through the four-plane output.
  output wire logic                            core_tx_active,
  output wire logic [3:0]                      pa_valid,
  output wire logic [63:0]                     pa_data [0:3],
  input  wire logic [3:0]                      pa_ready,
  output wire logic                            cfg_busy,
  output wire logic                            cfg_done,
  output wire logic                            cfg_error
);
  logic core_enable, run_request_async;
  logic [2:0] dpd_active_taps;
  logic signed [63:0] c1_re, c1_im, c3_re, c3_im, c5_re, c5_im;
  logic core_valid, core_ready, core_frame_start, core_frame_end;
  logic signed [8*W-1:0] core_i_vec, core_q_vec;
  logic signed [GAIN_W-1:0] core_frame_gain;
  logic dpd_config_boundary;
  logic cdc_s_ready, cdc_s_valid, core_data_empty, cdc_protocol_error;
  logic core_datapath_enable, core_draining;
  logic [7:0] outstanding_words_q;
  logic core_tx_active_q;
  (* ASYNC_REG = "TRUE" *) logic run_s1, run_s2;
  (* ASYNC_REG = "TRUE" *) logic ingress_closed_c1, ingress_closed_c2, ingress_closed_c3;
  logic run_seen_s;
  logic source_frame_open_q, source_frame_error_q;
  // The TID32 / 56-word GT-user contract fixes one stop-safe quantum at
  // 32 AXI beats. AXIS packets may contain any positive number of quanta.
  localparam int SOURCE_BEATS_PER_QUANTUM = 32;
  logic [4:0] source_phase_q;
  logic ingress_closed_s;
  logic ingress_closed_s_q;
  logic core_tx_active_cdc_q, core_draining_cdc_q;
  (* ASYNC_REG = "TRUE" *) logic source_error_c1, source_error_c2;
  (* ASYNC_REG = "TRUE" *) logic [1:0] prefill_gray_c1, prefill_gray_c2;
  (* ASYNC_REG = "TRUE" *) logic run_s2_c1, run_s2_c2;
  (* ASYNC_REG = "TRUE" *) logic core_active_s1, core_active_s2;
  logic [1:0] prefill_count_s;
  logic [1:0] prefill_gray_s_q;
  wire logic startup_prefill_done = run_s2_c2 && (prefill_gray_c2 == 2'b11);
  wire logic source_legal_last = s_axis_tlast &&
      (source_phase_q == SOURCE_BEATS_PER_QUANTUM-1);
  wire logic source_accept = s_axis_tvalid && s_axis_tready;
  wire logic core_accept = core_valid && core_ready;
  wire logic output_accept = (&pa_valid) && (&pa_ready);
  wire logic drain_complete = ingress_closed_c3 && core_data_empty &&
                              (outstanding_words_q == 0) && !core_valid && !(|pa_valid);
  wire logic source_ingress_open = run_s2 || !run_seen_s || source_frame_open_q;
  assign ingress_closed_s = !run_s2 && run_seen_s && !source_frame_open_q;
  wire logic [1:0] prefill_count_s_next =
      (run_seen_s && ingress_closed_s && !core_active_s2) ? 2'd0 :
      (source_accept && prefill_count_s < 2) ? (prefill_count_s + 2'd1) :
      prefill_count_s;

  // Before the first RUN, preserve FIFO prefill. After RUN falls, continue
  // accepting only the already-open AXIS packet through its legal TLAST.
  assign s_axis_tready = cdc_s_ready && source_ingress_open;
  assign cdc_s_valid = s_axis_tvalid && source_ingress_open;

  always_ff @(posedge s_axis_aclk or negedge s_axis_aresetn) begin
    if (!s_axis_aresetn) begin
      run_s1 <= 1'b0;
      run_s2 <= 1'b0;
      prefill_count_s <= '0;
      prefill_gray_s_q <= '0;
      ingress_closed_s_q <= 1'b0;
      core_active_s1 <= 1'b0;
      core_active_s2 <= 1'b0;
      run_seen_s <= 1'b0;
      source_frame_open_q <= 1'b0;
      source_frame_error_q <= 1'b0;
      source_phase_q <= '0;
    end else begin
      run_s1 <= run_request_async;
      run_s2 <= run_s1;
      core_active_s1 <= core_tx_active_cdc_q;
      core_active_s2 <= core_active_s1;
      ingress_closed_s_q <= ingress_closed_s;

      // Accumulate startup prefill before the first RUN. After a completed
      // STOP/drain, clear the count only when ingress is closed and the core
      // activity status has crossed back into the source domain. The next RUN
      // therefore waits for two newly accepted beats before starting the
      // 14:8 gearbox from an empty FIFO.
      prefill_count_s <= prefill_count_s_next;
      prefill_gray_s_q <= prefill_count_s_next ^ (prefill_count_s_next >> 1);

      if (run_s2) run_seen_s <= 1'b1;

      if (source_accept) begin
        if (source_legal_last)
          source_frame_open_q <= 1'b0;
        else
          source_frame_open_q <= 1'b1;

        if (s_axis_tlast && !source_legal_last)
          source_frame_error_q <= 1'b1;

        if (source_phase_q == SOURCE_BEATS_PER_QUANTUM-1)
          source_phase_q <= '0;
        else
          source_phase_q <= source_phase_q + 1'b1;
      end
    end
  end

  // Source-domain frame errors are diagnostic status. Synchronize the sticky
  // indication into the core domain before combining it with gearbox errors.
  always_ff @(posedge core_clk or negedge core_aresetn) begin
    if (!core_aresetn) begin
      source_error_c1 <= 1'b0;
      source_error_c2 <= 1'b0;
      prefill_gray_c1 <= '0;
      prefill_gray_c2 <= '0;
      run_s2_c1 <= 1'b0;
      run_s2_c2 <= 1'b0;
    end else begin
      source_error_c1 <= source_frame_error_q;
      source_error_c2 <= source_error_c1;
      prefill_gray_c1 <= prefill_gray_s_q;
      prefill_gray_c2 <= prefill_gray_c1;
      run_s2_c1 <= run_s2;
      run_s2_c2 <= run_s2_c1;
    end
  end
  assign core_protocol_error = cdc_protocol_error | source_error_c2;

  /*
   * Stop/drain follows accepted AXI-Stream TLAST. Legal packet lengths are
   * positive multiples of 32 source beats, preserving the 56-output-word
   * GT-user granularity and the 56-sample gearbox alignment. An early TLAST
   * is sticky-diagnosed but does not close ingress or alter beat alignment.
   */

  // The extra synchronizer stage is conservative relative to the FIFO's
  // two-stage write-pointer synchronization.
  always_ff @(posedge core_clk or negedge core_aresetn) begin
    if (!core_aresetn) begin
      ingress_closed_c1 <= 1'b0;
      ingress_closed_c2 <= 1'b0;
      ingress_closed_c3 <= 1'b0;
    end else begin
      ingress_closed_c1 <= ingress_closed_s_q;
      ingress_closed_c2 <= ingress_closed_c1;
      ingress_closed_c3 <= ingress_closed_c2;
    end
  end

  // RUN is a request. Retain the core enable and GT user activity through
  // drain; a fresh RUN activation waits for two source beats to cross into the
  // core domain before the gearbox starts consuming data.
  always_ff @(posedge core_clk or negedge core_aresetn) begin
    if (!core_aresetn) begin
      core_tx_active_q <= 1'b0;
      core_tx_active_cdc_q <= 1'b0;
      core_draining_cdc_q <= 1'b0;
      outstanding_words_q <= '0;
    end else begin
      case ({core_accept, output_accept})
        2'b10: if (!(&outstanding_words_q)) outstanding_words_q <= outstanding_words_q + 1'b1;
        2'b01: if (outstanding_words_q != 0) outstanding_words_q <= outstanding_words_q - 1'b1;
        default: ;
      endcase

      if (core_enable)
        core_tx_active_q <= 1'b1;
      else if (core_tx_active_q && drain_complete)
        core_tx_active_q <= 1'b0;

      core_tx_active_cdc_q <= core_tx_active;
      core_draining_cdc_q <= core_draining;
    end
  end

  assign core_draining = core_tx_active_q && !core_enable;
  assign core_datapath_enable = core_tx_active_q &&
                                (startup_prefill_done || core_draining);
  assign core_tx_active = core_enable || core_tx_active_q;

  thermo5_dpd_axi_lite_cfg #(.MAX_TAPS(DPD_MAX_TAPS)) u_cfg (
    .s_axil_aclk(s_axil_aclk), .s_axil_aresetn(s_axil_aresetn),
    .s_axil_awaddr(s_axil_awaddr), .s_axil_awvalid(s_axil_awvalid), .s_axil_awready(s_axil_awready),
    .s_axil_wdata(s_axil_wdata), .s_axil_wstrb(s_axil_wstrb), .s_axil_wvalid(s_axil_wvalid), .s_axil_wready(s_axil_wready),
    .s_axil_bresp(s_axil_bresp), .s_axil_bvalid(s_axil_bvalid), .s_axil_bready(s_axil_bready),
    .s_axil_araddr(s_axil_araddr), .s_axil_arvalid(s_axil_arvalid), .s_axil_arready(s_axil_arready),
    .s_axil_rdata(s_axil_rdata), .s_axil_rresp(s_axil_rresp), .s_axil_rvalid(s_axil_rvalid), .s_axil_rready(s_axil_rready),
    .core_clk(core_clk), .core_aresetn(core_aresetn),
    .dpd_config_boundary(dpd_config_boundary), .core_tx_active(core_tx_active_cdc_q),
    .core_draining(core_draining_cdc_q), .core_enable(core_enable),
    .run_request(run_request_async),
    .dpd_active_taps(dpd_active_taps), .c1_re(c1_re), .c1_im(c1_im),
    .c3_re(c3_re), .c3_im(c3_im), .c5_re(c5_re), .c5_im(c5_im),
    .cfg_busy(cfg_busy), .cfg_done(cfg_done), .cfg_error(cfg_error)
  );

  assign core_run_request = core_enable;

  dsm_axis14_to_core8_cdc #(
    .W(W), .GAIN_W(GAIN_W), .USE_XPM_FIFO(FPGA_USE_XPM_FIFO)
  ) u_cdc (
    .s_axis_aclk(s_axis_aclk), .s_axis_aresetn(s_axis_aresetn),
    .s_axis_tvalid(cdc_s_valid), .s_axis_tready(cdc_s_ready),
    .s_axis_i_vec(s_axis_i_vec), .s_axis_q_vec(s_axis_q_vec),
    .s_axis_tuser_frame_start(s_axis_tuser_frame_start),
    .s_axis_tlast(source_legal_last),
    .s_axis_tuser_frame_gain(s_axis_tuser_frame_gain), .s_axis_fifo_full(s_axis_fifo_full),
    .core_clk(core_clk), .core_aresetn(core_aresetn),
    .core_enable(core_datapath_enable), .core_drain(core_draining),
    .core_valid(core_valid), .core_ready(core_ready), .core_i_vec(core_i_vec), .core_q_vec(core_q_vec),
    .core_frame_start(core_frame_start), .core_frame_end(core_frame_end),
    .core_frame_gain(core_frame_gain),
    .core_data_empty(core_data_empty), .core_underflow(core_underflow),
    .core_protocol_error(cdc_protocol_error)
  );

  tid32_thermo5_frontend_tx #(
    .W(W), .IN_LANES(8), .DPD_LANES(16), .GAIN_W(GAIN_W), .STEP(STEP),
    .TIDSM_ORDER(TIDSM_ORDER), .DSM_ARCH(DSM_ARCH), .EF1_IMPL(EF1_IMPL),
      .DPD_IDLE_HOLD(DPD_IDLE_HOLD), .DPD_ACTIVE_POWER(DPD_ACTIVE_POWER),
    .MASH_ACC_W(MASH_ACC_W), .MASH_IN_SHIFT(MASH_IN_SHIFT),
    .MASH_SATURATE(MASH_SATURATE),
    .MAX_TAPS(DPD_MAX_TAPS), .INTERP_TAPS(INTERP_TAPS),
    .INTERP_CENTERED_CUBIC(INTERP_CENTERED_CUBIC), .BYPASS_DPD(BYPASS_DPD)
  ) u_frontend (
    .clk(core_clk), .rst_n(core_aresetn), .enable(core_datapath_enable),
    .in_valid(core_valid), .in_ready(core_ready), .in_frame_start(core_frame_start),
    .in_frame_end(core_frame_end),
    .in_frame_gain(core_frame_gain), .in_i_vec(core_i_vec), .in_q_vec(core_q_vec),
    .dpd_active_taps(dpd_active_taps), .c1_re(c1_re[DPD_MAX_TAPS*16-1:0]),
    .c1_im(c1_im[DPD_MAX_TAPS*16-1:0]), .c3_re(c3_re[DPD_MAX_TAPS*16-1:0]),
    .c3_im(c3_im[DPD_MAX_TAPS*16-1:0]), .c5_re(c5_re[DPD_MAX_TAPS*16-1:0]),
    .c5_im(c5_im[DPD_MAX_TAPS*16-1:0]), .pa_valid(pa_valid), .pa_data(pa_data),
    .dpd_config_boundary(dpd_config_boundary), .pa_ready(pa_ready)
  );

  // Elaboration-selected guard: present only for an illegal parameter value.
  if (DPD_MAX_TAPS < 1 || DPD_MAX_TAPS > 4) begin : g_param_guard
    initial $error("DPD_MAX_TAPS must be in [1,4]; got %0d", DPD_MAX_TAPS);
  end

endmodule

`default_nettype wire
