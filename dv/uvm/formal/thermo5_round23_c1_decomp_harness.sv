`timescale 1ns/1ps
`default_nettype none

// Sound over-approximation stub for u_frontend ONLY (W=1, GAIN_W=1).
// Retains 100% real Generic FIFO pointers/syncs/empty, real 14:8 gearbox,
// real AXI-Lite config, real prefill & ingress_closed_c1/c2/c3, and real
// outstanding_words_q accounting.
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

// Round 23 Task 3: C1 Predicate Decomposition Harness
// C1 := ingress_closed_c3 && !core_data_empty && (outstanding_words_q == 0)
//       && !core_valid && !(|pa_valid)
// Decomposes !core_data_empty into {fifo_rd_valid, rem_count_q!=0, out_valid_q}
// crossed with core_datapath_enable in {0, 1}.
module thermo5_round23_c1_decomp_harness (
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
  assign source_gain        = '0;

  always_ff @(posedge source_clk or negedge rst_n) begin
    if (!rst_n) source_phase <= 5'd0;
    else if (source_valid && source_ready) source_phase <= source_phase + 5'd1;
  end

  as_source_hold_when_stalled:
    assume property (@(posedge source_clk) disable iff (!rst_n)
      source_valid && !source_ready |=> source_valid);

  // Reuse proven Round 21 Outstanding Conservation contract at the blackboxed
  // u_frontend boundary: pa_valid can only be asserted when outstanding > 0.
  // (Proven unboundedly in thermo5_product_lifecycle_fpv_harness:
  //  a_pa_valid_implies_outstanding_nonzero.)
  as_proven_pa_requires_outstanding:
    assume property (@(posedge core_clk) disable iff (!rst_n)
      (|pa_valid) |-> (dut.outstanding_words_q != 8'd0));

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

  // Predicate decomposition of C1
  wire c1_base = dut.ingress_closed_c3 && (dut.outstanding_words_q == 8'd0) &&
                 !dut.core_valid && !(|pa_valid);
  wire en      = dut.core_datapath_enable;
  wire f_vis   = dut.u_cdc.fifo_rd_valid;
  wire r_nz    = (dut.u_cdc.rem_count_q != 4'd0);
  wire o_val   = dut.u_cdc.out_valid_q;

  // Completeness of decomposition
  a_c1_decomp_complete: assert property (@(posedge core_clk) disable iff (!rst_n)
    !dut.core_data_empty == (f_vis || r_nz || o_val));

  // Sub-case 1: out_valid_q == 1, enable == 1 (purely combinational contradiction with !core_valid)
  a_c1_en1_outval: assert property (@(posedge core_clk) disable iff (!rst_n) !(c1_base &&  en && o_val));
  // Sub-case 2: out_valid_q == 1, enable == 0
  a_c1_en0_outval: assert property (@(posedge core_clk) disable iff (!rst_n) !(c1_base && !en && o_val));
  c_c1_en0_outval: cover property  (@(posedge core_clk) disable iff (!rst_n)  (c1_base && !en && o_val));
  // Sub-case 3: rem_count_q != 0, enable == 0
  a_c1_en0_remnz:  assert property (@(posedge core_clk) disable iff (!rst_n) !(c1_base && !en && r_nz));
  c_c1_en0_remnz:  cover property  (@(posedge core_clk) disable iff (!rst_n)  (c1_base && !en && r_nz));
  // Sub-case 4: rem_count_q != 0, enable == 1
  a_c1_en1_remnz:  assert property (@(posedge core_clk) disable iff (!rst_n) !(c1_base &&  en && r_nz));
  c_c1_en1_remnz:  cover property  (@(posedge core_clk) disable iff (!rst_n)  (c1_base &&  en && r_nz));
  // Sub-case 5: fifo_rd_valid == 1, enable == 0
  a_c1_en0_fifo:   assert property (@(posedge core_clk) disable iff (!rst_n) !(c1_base && !en && f_vis));
  c_c1_en0_fifo:   cover property  (@(posedge core_clk) disable iff (!rst_n)  (c1_base && !en && f_vis));
  // Sub-case 6: fifo_rd_valid == 1, enable == 1
  a_c1_en1_fifo:   assert property (@(posedge core_clk) disable iff (!rst_n) !(c1_base &&  en && f_vis));
  c_c1_en1_fifo:   cover property  (@(posedge core_clk) disable iff (!rst_n)  (c1_base &&  en && f_vis));
endmodule

`default_nettype wire
