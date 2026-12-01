`timescale 1ns/1ps
`default_nettype none

// Targeted formal check for the last 3 OPEN bins on the real product DUT:
//  1. u_cdc:231:0/1/1    (!stream_started_q && !out_valid_q && !core_drain inside advance & !fifo_rd_valid)
//  2. dut:98:1/0/1/1/1   (ingress_closed_c3 && !core_data_empty && outstanding==0 && !core_valid && !|pa_valid)
//  3. u_interp_2:66:0/1  ((q_count != 2) && q1_start) with 7-word (4-beat) DSP frames
module thermo5_r17_last3_fpv_harness (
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

  // Legal 32-beat AXIS packet with 4-beat (7-word) DSP frames (frame_start every 4 beats).
  logic [4:0] source_phase;
  assign source_last        = (source_phase == 5'd31);
  assign source_frame_start = (source_phase[1:0] == 2'd0);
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

  // Target 1: u_cdc:231:0/1/1
  a_cdc_231_0_1_1_unreachable:
    assert property (@(posedge core_clk) disable iff (!rst_n)
      !(dut.u_cdc.advance && (dut.u_cdc.rem_count_q < 4'd8) && !dut.u_cdc.fifo_rd_valid &&
        !dut.u_cdc.stream_started_q && !dut.u_cdc.out_valid_q && !dut.core_draining));

  c_cdc_231_0_1_1:
    cover property (@(posedge core_clk) disable iff (!rst_n)
      dut.u_cdc.advance && (dut.u_cdc.rem_count_q < 4'd8) && !dut.u_cdc.fifo_rd_valid &&
      !dut.u_cdc.stream_started_q && !dut.u_cdc.out_valid_q && !dut.core_draining);

  // Target 2: dut:98:1/0/1/1/1
  c_dut_98_1_0_1_1_1:
    cover property (@(posedge core_clk) disable iff (!rst_n)
      dut.ingress_closed_c3 && !dut.core_data_empty &&
      (dut.outstanding_words_q == 8'd0) && !dut.core_valid && !(|pa_valid));

  // Target 3: u_interp_2:66:0/1 (with 7-word DSP frames!)
  c_interp2_66_0_1:
    cover property (@(posedge core_clk) disable iff (!rst_n)
      (dut.u_frontend.g_interp2_centered.u_interp_2.q_count != 2'd2) &&
      dut.u_frontend.g_interp2_centered.u_interp_2.q1_start);

  c_interp2_frame1:
    cover property (@(posedge core_clk) disable iff (!rst_n)
      dut.u_frontend.g_interp2_centered.u_interp_2.q_count == 2'd2 &&
      dut.u_frontend.g_interp2_centered.u_interp_2.q1_start);
endmodule

`default_nettype wire
