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
  parameter bit COMMON_RESET_EPOCH = 1'b0,
  parameter int TIDSM_ORDER = 2,
  parameter bit ENABLE_RUNTIME_DSM = 1'b0,
  parameter int STATIC_DSM_ARCH = -1,
  // When set, s_axil_aresetn, s_axis_aresetn and core_aresetn are raw
  // asynchronous resets. Each domain then uses one dsm_reset_seq: the
  // reset-less datapath is frozen before the domain reset asserts and stays
  // frozen until after it releases. AXI-Lite handshakes, AXIS ready and PA
  // valid/ready are held inactive while their domain is frozen. When clear,
  // the inputs are already local-clock reset synchronized and the original
  // behavior is unchanged.
  parameter bit RESET_SEQUENCER = 1'b0,
  // AXI-Lite freeze-to-reset hold (cycles). The AXI-Lite reset additionally
  // waits for the core-domain freeze acknowledge (dsm_freeze_handshake), so
  // no clock-ratio relation is required. AXIL_ACK_TIMEOUT is the escape used
  // only if the core never answers (core clock stopped).
  parameter int AXIL_RESET_HOLD = 2,
  parameter int AXIL_ACK_TIMEOUT = 32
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
  output wire logic                            cfg_error,
  output wire logic [1:0]                      active_dsm_arch,
  output wire logic                            pa_contract_weighted,
  output wire logic [3:0]                      pa_channel_mask,
  output wire logic                            dsm_switch_busy,
  output wire logic                            pa_frame_start,pa_frame_end,pa_tail,
  output wire logic [15:0]                     pa_config_id
);
  logic core_enable, run_request_async;
  logic axil_rst_n, axis_rst_n, core_rst_n;
  logic axil_freeze_n, axis_freeze_n, core_freeze_n;
  // axil_hold_c: core-domain view of the AXI-Lite freeze request. While high
  // the core does not capture the AXI-Lite configuration mailbox.
  logic axil_hold_c, axil_freeze_ack, axil_reset_timed_out;
  wire logic cfg_capture_ok = core_freeze_n && !axil_hold_c;
  logic [3:0] pa_valid_raw, pa_ready_q;

  generate
    if (RESET_SEQUENCER) begin : g_reset_seq
      dsm_reset_seq #(.HOLD(AXIL_RESET_HOLD), .ACK_TIMEOUT(AXIL_ACK_TIMEOUT)) u_axil_reset_seq (
        .clk(s_axil_aclk), .arst_n(s_axil_aresetn), .peer_ack(axil_freeze_ack),
        .freeze_n(axil_freeze_n), .rst_n(axil_rst_n), .timed_out(axil_reset_timed_out)
      );
      dsm_freeze_handshake u_axil_core_freeze_hs (
        .req_clk(s_axil_aclk), .req_freeze_n(axil_freeze_n),
        .peer_clk(core_clk), .peer_hold(axil_hold_c), .ack(axil_freeze_ack)
      );
      dsm_reset_seq u_axis_reset_seq (
        .clk(s_axis_aclk), .arst_n(s_axis_aresetn), .peer_ack(1'b1),
        .freeze_n(axis_freeze_n), .rst_n(axis_rst_n), .timed_out()
      );
      dsm_reset_seq u_core_reset_seq (
        .clk(core_clk), .arst_n(core_aresetn), .peer_ack(1'b1),
        .freeze_n(core_freeze_n), .rst_n(core_rst_n), .timed_out()
      );
`ifndef SYNTHESIS
      // Cross-domain ordering contract used by the AXI-Lite -> core mailbox
      // RDC qualifier: unless the acknowledge timed out, the AXI-Lite reset
      // is asserted only while the core blocks mailbox capture.
      always @(posedge s_axil_aclk) begin
        if (axil_rst_n === 1'b0 && axil_reset_timed_out === 1'b0)
          assert (axil_hold_c === 1'b1)
            else $error("AXI-Lite reset asserted while the core may capture the mailbox");
      end
`endif
    end else begin : g_reset_direct
      assign axil_rst_n = s_axil_aresetn;
      assign axil_freeze_n = 1'b1;
      assign axis_rst_n = s_axis_aresetn;
      assign core_rst_n = core_aresetn;
      assign axis_freeze_n = 1'b1;
      assign core_freeze_n = 1'b1;
      assign axil_hold_c = 1'b0;
      assign axil_freeze_ack = 1'b0;
      assign axil_reset_timed_out = 1'b0;
    end
  endgenerate
  // No AXI-Lite handshake is offered or accepted while that domain is frozen.
  logic cfg_awready, cfg_wready, cfg_bvalid, cfg_arready, cfg_rvalid;
  assign s_axil_awready = cfg_awready && axil_freeze_n;
  assign s_axil_wready = cfg_wready && axil_freeze_n;
  assign s_axil_bvalid = cfg_bvalid && axil_freeze_n;
  assign s_axil_arready = cfg_arready && axil_freeze_n;
  assign s_axil_rvalid = cfg_rvalid && axil_freeze_n;
  // No PA transfer is offered or accepted while the core datapath is frozen.
  assign pa_valid = pa_valid_raw & {4{core_freeze_n}};
  assign pa_ready_q = pa_ready & {4{core_freeze_n}};
  logic [2:0] dpd_active_taps;
  logic signed [63:0] c1_re, c1_im, c3_re, c3_im, c5_re, c5_im;
  logic core_valid, core_ready, core_frame_start, core_frame_end;
  logic signed [8*W-1:0] core_i_vec, core_q_vec;
  logic signed [GAIN_W-1:0] core_frame_gain;
  logic dpd_config_boundary;
  logic cdc_s_ready, cdc_s_valid, core_data_empty, core_prefill_ready;
  logic [7:0] core_pop_count;
  logic core_gearbox_empty;
  // Drain snapshot: accepted source beats (mod 256) when ingress was closed
  // for the acknowledged request, and its core-domain copy.
  logic [7:0] src_accept_count_q, drain_snap_s, drain_snap_c;
  wire logic [7:0] drain_pop_ahead = core_pop_count - drain_snap_c;
  logic cdc_protocol_error;
  logic core_datapath_enable, core_draining;
  logic core_prefill_seen_q;
  logic [7:0] outstanding_words_q;
  logic core_tx_active_q;
  logic [1:0] runtime_arch;
  logic runtime_reset,arch_switch_pending;
  logic [15:0] runtime_config_id;
  (* ASYNC_REG="TRUE" *) logic arch_lock_s1,arch_lock_s2;
  (* ASYNC_REG="TRUE" *) logic arch_locked_c1,arch_locked_c2,arch_locked_c3;
  logic pre_valid,pre_ready,pre_fs,pre_fe,pre_tail;
  logic signed [32*W-1:0] pre_i,pre_q;
  logic [15:0] pre_config,pre_epoch;
  logic [3:0] legacy_pa_valid;
  logic [63:0] legacy_pa_data[0:3];
  logic backend_overflow;
  wire runtime_idle;
  generate
    if (ENABLE_RUNTIME_DSM) begin : g_runtime_idle_qualifier
      // Runtime DSM switching is allowed only after all independently
      // synchronized idle/error indications have converged in core_clk.
      assign runtime_idle = !core_tx_active && core_data_empty && !core_valid &&
                            outstanding_words_q==0 && !pre_valid && !(|pa_valid) &&
                            !core_protocol_error;
    end else begin : g_static_dsm_idle
      // The compile-time Product Top has no runtime architecture switch.
      // Keep its unused config input inactive from the CDC cone entirely.
      assign runtime_idle = 1'b1;
    end
  endgenerate
  (* ASYNC_REG = "TRUE" *) logic run_s1, run_s2;
  // Drain confirmation is a four-phase request/acknowledge between the core
  // and source domains, so a closure indication from an earlier stop can never
  // be applied to a later stop (see drain_req_c below).
  localparam logic [2:0] DRAIN_IDLE = 3'd0, DRAIN_REQ = 3'd1, DRAIN_CANCEL = 3'd2,
                         DRAIN_ACKED = 3'd3, DRAIN_DROP = 3'd4;
  logic [2:0] drain_state_q, drain_state_d;
  // Registered so that only a single flop drives the source-domain
  // synchronizer (no decode glitch crosses the clock boundary).
  logic drain_req_c;
  (* ASYNC_REG = "TRUE" *) logic drain_req_s1, drain_req_s2;
  (* ASYNC_REG = "TRUE" *) logic drain_ack_c1, drain_ack_c2, drain_ack_c3;
  logic run_seen_s;
  logic source_frame_open_q, source_frame_error_q;
  // The TID32 / 56-word GT-user contract fixes one stop-safe quantum at
  // 32 AXI beats. AXIS packets may contain any positive number of quanta.
  localparam int SOURCE_BEATS_PER_QUANTUM = 32;
  logic [4:0] source_phase_q;
  logic ingress_closed_s;
  logic drain_ack_s;
  logic tx_active_status_c, draining_status_c;
  logic [2:0] status_hold_count_q;
  (* ASYNC_REG = "TRUE" *) logic source_error_c1, source_error_c2;
  wire logic source_accept = s_axis_tvalid && s_axis_tready;
  wire logic core_accept = core_valid && core_ready;
  wire logic output_accept = ((pa_valid & pa_channel_mask)==pa_channel_mask) &&
                             ((pa_ready_q & pa_channel_mask)==pa_channel_mask);
  // Drain completes once every beat accepted before the acknowledged closure
  // has left the FIFO (pop count reached the snapshot; beats of a later
  // reopen may already have been popped), the gearbox is empty, and nothing
  // is in flight downstream. No FIFO pointer synchronizer is involved.
  wire logic drain_complete = (drain_state_q == DRAIN_ACKED) && drain_ack_c3 &&
                              !drain_pop_ahead[7] && core_gearbox_empty &&
                              (outstanding_words_q == 0) && !core_valid && !(|pa_valid);
  wire logic source_ingress_open = (run_s2 || !run_seen_s || source_frame_open_q) &&
                                   !arch_lock_s2;
  assign ingress_closed_s = !run_s2 && run_seen_s && !source_frame_open_q;

  // Before the first RUN, preserve FIFO prefill. After RUN falls, continue
  // accepting only the already-open AXIS packet through its legal TLAST.
  assign s_axis_tready = cdc_s_ready && source_ingress_open && axis_freeze_n;
  assign cdc_s_valid = s_axis_tvalid && source_ingress_open && axis_freeze_n;

  // Source-domain two-flop data synchronizers.
  always_ff @(posedge s_axis_aclk or negedge axis_rst_n) begin
    if (!axis_rst_n) begin
      run_s1 <= 1'b0;
      run_s2 <= 1'b0;
      arch_lock_s1 <= 1'b0;
      arch_lock_s2 <= 1'b0;
      drain_req_s1 <= 1'b0;
      drain_req_s2 <= 1'b0;
    end else begin
      run_s1 <= run_request_async;
      run_s2 <= run_s1;
      arch_lock_s1 <= arch_switch_pending;
      arch_lock_s2 <= arch_lock_s1;
      drain_req_s1 <= drain_req_c;
      drain_req_s2 <= drain_req_s1;
    end
  end

  always_ff @(posedge s_axis_aclk or negedge axis_rst_n) begin
    if (!axis_rst_n) begin
      run_seen_s <= 1'b0;
      source_frame_open_q <= 1'b0;
      source_frame_error_q <= 1'b0;
      source_phase_q <= '0;
      drain_ack_s <= 1'b0;
      src_accept_count_q <= '0;
    end else begin
      // Four-phase acknowledge: rises only for a request seen while ingress
      // is closed, and falls only when the request is released, so its low
      // phase always means "request released".
      drain_ack_s <= drain_req_s2 && (drain_ack_s || ingress_closed_s);
      if (source_accept)
        src_accept_count_q <= src_accept_count_q + 8'd1;

      if (run_s2) run_seen_s <= 1'b1;

      if (source_accept) begin
        if (s_axis_tlast && source_phase_q == SOURCE_BEATS_PER_QUANTUM-1)
          source_frame_open_q <= 1'b0;
        else
          source_frame_open_q <= 1'b1;

        if (s_axis_tlast && source_phase_q != SOURCE_BEATS_PER_QUANTUM-1)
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
  always_ff @(posedge core_clk or negedge core_rst_n) begin
    if (!core_rst_n) begin
      source_error_c1 <= 1'b0;
      source_error_c2 <= 1'b0;
    end else begin
      source_error_c1 <= source_frame_error_q;
      source_error_c2 <= source_error_c1;
    end
  end
  assign core_protocol_error = cdc_protocol_error | source_error_c2 | backend_overflow;

  /*
   * Stop/drain follows accepted AXI-Stream TLAST. Legal packet lengths are
   * positive multiples of 32 source beats, preserving the 56-output-word
   * GT-user granularity and the 56-sample gearbox alignment. An early TLAST
   * is sticky-diagnosed but does not close ingress or alter beat alignment.
   */

  // Drain snapshot (reset-less: its value is used only while the acknowledge
  // is high, so a source reset must not disturb it while the core may be
  // capturing it). Taken on the acknowledge's rising edge, when ingress is
  // closed (no beat is accepted on that edge), and held while the acknowledge
  // is high: bundled data qualified by the acknowledge. axis_freeze_n is the
  // final write-enable term (reset-sequencing qualifier).
  always_ff @(posedge s_axis_aclk) begin
    if (drain_req_s2 && !drain_ack_s && ingress_closed_s && axis_rst_n && axis_freeze_n)
      drain_snap_s <= src_accept_count_q;
  end

  // Four-phase drain handshake. A request, once raised, is held until its
  // acknowledge arrives; it is released only after that, and a new request
  // waits until the released acknowledge has been observed low. Therefore any
  // acknowledge observed while requesting was generated after the source
  // domain saw the current request. If RUN returns while a request is
  // outstanding (DRAIN_CANCEL), that acknowledge describes a closure that has
  // since reopened: the handshake completes but its result is discarded.
  // Completion is decided by comparing the core pop count with the source
  // snapshot carried by the acknowledge, so no clock-ratio relation between
  // the domains is needed.
  always_comb begin
    drain_state_d = drain_state_q;
    case (drain_state_q)
      DRAIN_IDLE:   if (core_draining && !drain_ack_c3) drain_state_d = DRAIN_REQ;
      DRAIN_REQ:    if (!core_draining) drain_state_d = DRAIN_CANCEL;
                    else if (drain_ack_c3) drain_state_d = DRAIN_ACKED;
      DRAIN_CANCEL: if (drain_ack_c3) drain_state_d = DRAIN_DROP;
      DRAIN_ACKED:  if (!core_draining) drain_state_d = DRAIN_DROP;
      default:      if (!drain_ack_c3) drain_state_d = DRAIN_IDLE;
    endcase
  end

  // Drain acknowledge synchronizer.
  always_ff @(posedge core_clk or negedge core_rst_n) begin
    if (!core_rst_n) begin
      drain_ack_c1 <= 1'b0;
      drain_ack_c2 <= 1'b0;
      drain_ack_c3 <= 1'b0;
    end else begin
      drain_ack_c1 <= drain_ack_s;
      drain_ack_c2 <= drain_ack_c1;
      drain_ack_c3 <= drain_ack_c2;
    end
  end

  always_ff @(posedge core_clk or negedge core_rst_n) begin
    if (!core_rst_n) begin
      drain_state_q <= DRAIN_IDLE;
      drain_req_c <= 1'b0;
      drain_snap_c <= '0;
    end else begin
      // Capture the snapshot when the synchronized acknowledge rises; it is
      // stable at the source from before the acknowledge rose.
      if (drain_ack_c2 && !drain_ack_c3)
        drain_snap_c <= drain_snap_s;
      drain_state_q <= drain_state_d;
      drain_req_c <= (drain_state_d == DRAIN_REQ) || (drain_state_d == DRAIN_CANCEL) ||
                     (drain_state_d == DRAIN_ACKED);
    end
  end

  // RUN is a request. Retain the core enable and GT user activity through
  // drain; startup waits until the FIFO's synchronized read-domain occupancy
  // shows two source beats owned by this run.
  always_ff @(posedge core_clk or negedge core_rst_n) begin
    if (!core_rst_n) begin
      core_tx_active_q <= 1'b0;
      core_prefill_seen_q <= 1'b0;
      tx_active_status_c <= 1'b0;
      draining_status_c <= 1'b0;
      status_hold_count_q <= '0;
      outstanding_words_q <= '0;
    end else begin
      // Hold each sampled status level for four core clocks so slow AXI can
      // observe it; transient changes may coalesce because these are levels.
      if (status_hold_count_q != 0) begin
        status_hold_count_q <= status_hold_count_q - 1'b1;
      end else if ({draining_status_c, tx_active_status_c} !=
                   {core_draining, core_tx_active}) begin
        {draining_status_c, tx_active_status_c} <= {core_draining, core_tx_active};
        status_hold_count_q <= 3'd3;
      end
      case ({core_accept, output_accept})
        2'b10: if (!(&outstanding_words_q)) outstanding_words_q <= outstanding_words_q + 1'b1;
        2'b01: if (outstanding_words_q != 0) outstanding_words_q <= outstanding_words_q - 1'b1;
        default: ;
      endcase

      if (!core_tx_active_q)
        core_prefill_seen_q <= 1'b0;
      else if (core_prefill_ready)
        core_prefill_seen_q <= 1'b1;

      if (core_enable)
        core_tx_active_q <= 1'b1;
      else if (core_tx_active_q && drain_complete)
        core_tx_active_q <= 1'b0;
    end
  end

  assign core_draining = core_tx_active_q && !core_enable;
  assign core_datapath_enable = core_tx_active_q &&
                                (core_prefill_seen_q || core_prefill_ready || core_draining);
  assign core_tx_active = core_enable || core_tx_active_q;

  always_ff @(posedge core_clk or negedge core_rst_n) begin
    if(!core_rst_n) begin arch_locked_c1<=0;arch_locked_c2<=0;arch_locked_c3<=0;end
    else begin
      arch_locked_c1<=arch_lock_s2;arch_locked_c2<=arch_locked_c1;arch_locked_c3<=arch_locked_c2;
    end
  end

  thermo5_dpd_axi_lite_cfg #(.MAX_TAPS(DPD_MAX_TAPS),
    .ENABLE_RUNTIME_DSM(ENABLE_RUNTIME_DSM)) u_cfg (
    .s_axil_aclk(s_axil_aclk), .s_axil_aresetn(axil_rst_n),
    .s_axil_awaddr(s_axil_awaddr), .s_axil_awvalid(s_axil_awvalid && axil_freeze_n), .s_axil_awready(cfg_awready),
    .s_axil_wdata(s_axil_wdata), .s_axil_wstrb(s_axil_wstrb), .s_axil_wvalid(s_axil_wvalid && axil_freeze_n), .s_axil_wready(cfg_wready),
    .s_axil_bresp(s_axil_bresp), .s_axil_bvalid(cfg_bvalid), .s_axil_bready(s_axil_bready && axil_freeze_n),
    .s_axil_araddr(s_axil_araddr), .s_axil_arvalid(s_axil_arvalid && axil_freeze_n), .s_axil_arready(cfg_arready),
    .s_axil_rdata(s_axil_rdata), .s_axil_rresp(s_axil_rresp), .s_axil_rvalid(cfg_rvalid), .s_axil_rready(s_axil_rready && axil_freeze_n),
    .core_clk(core_clk), .core_freeze_n(cfg_capture_ok), .core_aresetn(core_rst_n),
    .dpd_config_boundary(dpd_config_boundary), .core_tx_active(tx_active_status_c),
    .core_draining(draining_status_c), .core_enable(core_enable),
    .run_request(run_request_async),
    .dpd_active_taps(dpd_active_taps), .c1_re(c1_re), .c1_im(c1_im),
    .c3_re(c3_re), .c3_im(c3_im), .c5_re(c5_re), .c5_im(c5_im),
    .cfg_busy(cfg_busy), .cfg_done(cfg_done), .cfg_error(cfg_error),
    .dsm_switch_idle(runtime_idle),.dsm_source_locked(arch_locked_c3),
    .dsm_switch_pending(arch_switch_pending),.dsm_switch_busy(dsm_switch_busy),
    .dsm_arch(runtime_arch),.dsm_reset_pulse(runtime_reset),.dsm_config_id(runtime_config_id)
  );

  assign core_run_request = core_enable;

  dsm_axis14_to_core8_cdc #(
    .W(W), .GAIN_W(GAIN_W), .USE_XPM_FIFO(FPGA_USE_XPM_FIFO),
    .COMMON_RESET_EPOCH(COMMON_RESET_EPOCH),
    .INPUT_RESET_SYNCED(RESET_SEQUENCER)
  ) u_cdc (
    .s_axis_aclk(s_axis_aclk), .s_axis_aresetn(axis_rst_n), .s_axis_freeze_n(axis_freeze_n),
    .s_axis_tvalid(cdc_s_valid), .s_axis_tready(cdc_s_ready),
    .s_axis_i_vec(s_axis_i_vec), .s_axis_q_vec(s_axis_q_vec),
    .s_axis_tuser_frame_start(s_axis_tuser_frame_start),
    .s_axis_tlast(s_axis_tlast),
    .s_axis_tuser_frame_gain(s_axis_tuser_frame_gain), .s_axis_fifo_full(s_axis_fifo_full),
    .core_clk(core_clk), .core_aresetn(core_rst_n),
    .core_enable(core_datapath_enable), .core_drain(core_draining),
    .core_valid(core_valid), .core_ready(core_ready), .core_i_vec(core_i_vec), .core_q_vec(core_q_vec),
    .core_prefill_ready(core_prefill_ready),
    .core_frame_start(core_frame_start), .core_frame_end(core_frame_end),
    .core_frame_gain(core_frame_gain),
    .core_data_empty(core_data_empty), .core_underflow(core_underflow),
    .core_pop_count(core_pop_count), .core_gearbox_empty(core_gearbox_empty),
    .core_protocol_error(cdc_protocol_error)
  );

  tid32_thermo5_frontend_tx #(
    .W(W), .IN_LANES(8), .DPD_LANES(16), .GAIN_W(GAIN_W), .STEP(STEP),
    .TIDSM_ORDER(TIDSM_ORDER),
    .MAX_TAPS(DPD_MAX_TAPS), .INTERP_TAPS(INTERP_TAPS),
    .INTERP_CENTERED_CUBIC(INTERP_CENTERED_CUBIC), .BYPASS_DPD(BYPASS_DPD),
    .USE_EXTERNAL_DSM(ENABLE_RUNTIME_DSM || (STATIC_DSM_ARCH >= 0))
  ) u_frontend (
    .clk(core_clk), .rdc_freeze_n(core_freeze_n), .rst_n(core_rst_n), .enable(core_datapath_enable),
    .in_valid(core_valid), .in_ready(core_ready), .in_frame_start(core_frame_start),
    .in_frame_end(core_frame_end),
    .in_config_id(runtime_config_id),.in_reset_epoch(16'd0),
    .in_frame_gain(core_frame_gain), .in_i_vec(core_i_vec), .in_q_vec(core_q_vec),
    .dpd_active_taps(dpd_active_taps), .c1_re(c1_re[DPD_MAX_TAPS*16-1:0]),
    .c1_im(c1_im[DPD_MAX_TAPS*16-1:0]), .c3_re(c3_re[DPD_MAX_TAPS*16-1:0]),
    .c3_im(c3_im[DPD_MAX_TAPS*16-1:0]), .c5_re(c5_re[DPD_MAX_TAPS*16-1:0]),
    .c5_im(c5_im[DPD_MAX_TAPS*16-1:0]), .pa_valid(legacy_pa_valid), .pa_data(legacy_pa_data),
    .dpd_config_boundary(dpd_config_boundary), .pa_ready(pa_ready_q),
    .pre_dsm_valid(pre_valid),.pre_dsm_ready(pre_ready),.pre_dsm_i_vec(pre_i),.pre_dsm_q_vec(pre_q),
    .pre_dsm_frame_start(pre_fs),.pre_dsm_frame_end(pre_fe),.pre_dsm_tail(pre_tail),
    .pre_dsm_config_id(pre_config),.pre_dsm_reset_epoch(pre_epoch)
  );

  assign active_dsm_arch = ENABLE_RUNTIME_DSM ? runtime_arch :
                           (STATIC_DSM_ARCH >= 0 ? 2'(STATIC_DSM_ARCH) :
                            (TIDSM_ORDER==1 ? 2'd0 : 2'd1));
  generate
    if(ENABLE_RUNTIME_DSM) begin : g_runtime_dsm
      thermo5_runtime_dsm_backend #(.W(W),.STEP_EF2(STEP)) u_backend(
        .clk(core_clk),.rst_n(core_rst_n),.reset_arch(runtime_reset),.arch(runtime_arch),
        .in_valid(pre_valid),.in_ready(pre_ready),.in_i_vec(pre_i),.in_q_vec(pre_q),
        .in_frame_start(pre_fs),.in_frame_end(pre_fe),.in_tail(pre_tail),
        .in_config_id(pre_config),.in_epoch(pre_epoch),
        .pa_valid(pa_valid_raw),.pa_ready(pa_ready_q),.pa_data(pa_data),
        .out_frame_start(pa_frame_start),.out_frame_end(pa_frame_end),.out_tail(pa_tail),
        .out_config_id(pa_config_id),.out_epoch(),
        .weighted_contract(pa_contract_weighted),.channel_mask(pa_channel_mask),
        .overflow_error(backend_overflow));
    end else if(STATIC_DSM_ARCH >= 0) begin : g_compiletime_dsm
      thermo5_compiletime_dsm_backend #(.W(W),.DSM_ARCH(STATIC_DSM_ARCH)) u_backend(
        .clk(core_clk),.rdc_freeze_n(core_freeze_n), .rst_n(core_rst_n),
        .in_valid(pre_valid),.in_ready(pre_ready),.in_i_vec(pre_i),.in_q_vec(pre_q),
        .in_frame_start(pre_fs),.in_frame_end(pre_fe),.in_tail(pre_tail),
        .in_config_id(pre_config),.in_epoch(pre_epoch),
        .pa_valid(pa_valid_raw),.pa_ready(pa_ready_q),.pa_data(pa_data),
        .out_frame_start(pa_frame_start),.out_frame_end(pa_frame_end),.out_tail(pa_tail),
        .out_config_id(pa_config_id),.out_epoch(),
        .weighted_contract(pa_contract_weighted),.channel_mask(pa_channel_mask),
        .overflow_error(backend_overflow));
    end else begin : g_legacy_static_dsm
      assign pa_valid_raw=legacy_pa_valid;
      for(genvar p=0;p<4;p=p+1) assign pa_data[p]=legacy_pa_data[p];
      assign pa_contract_weighted=0;assign pa_channel_mask=4'hf;
      assign pre_ready=0;assign backend_overflow=0;
      assign pa_frame_start=0;assign pa_frame_end=0;assign pa_tail=0;assign pa_config_id=0;
    end
  endgenerate

  // Elaboration-time parameter check for simulation; not synthesized.
  // synopsys translate_off
  initial begin
    if (DPD_MAX_TAPS < 1 || DPD_MAX_TAPS > 4)
      $error("DPD_MAX_TAPS must be in [1,4]; got %0d", DPD_MAX_TAPS);
    if (STATIC_DSM_ARCH < -1 || STATIC_DSM_ARCH > 2)
      $error("STATIC_DSM_ARCH must be -1 (legacy/runtime) or 0/1/2; got %0d", STATIC_DSM_ARCH);
  end
  // synopsys translate_on

endmodule

`default_nettype wire
