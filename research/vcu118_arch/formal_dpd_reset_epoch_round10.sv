`timescale 1ns/1ps
`default_nettype none
// One actual product-width DPD lane. The ghost valid, payload operand, and
// epoch-tag pipelines advance only when the DUT accepts a pipeline step. They
// prove that a valid output is backed by payload operands accepted in the
// current run-time epoch; they do not prove arithmetic or system FIFO logic.
module formal_dpd_reset_epoch_round10 (
  input wire clk, por_n, epoch_n, in_valid, out_ready,
  input wire signed [15:0] i_in, q_in,
  input wire signed [15:0] c1_re, c1_im, c3_re, c3_im, c5_re, c5_im
);
`ifdef ROUND10_POR_ONLY
  // Isolated power-on initialization proof. Runtime epoch reset is disabled
  // only in this POR-specific instance; the separate runtime proof below is
  // compiled without this define and keeps epoch_n completely unconstrained.
  wire runtime_epoch_n = 1'b1;
`else
  wire runtime_epoch_n = epoch_n;
`endif
`ifdef ROUND10_MUTATE_GHOST
  // Negative control: the independent payload shadow must detect a deliberate
  // source-tag mutation. This define is used only by the mutation run.
  wire ghost_mutate = 1'b1;
`else
  wire ghost_mutate = 1'b0;
`endif
  wire rst_n = por_n && runtime_epoch_n;
  wire in_ready, out_valid;
  wire signed [15:0] i_out, q_out;
  reg [10:0] epoch_valid;
  reg [7:0] active_epoch;
  reg epoch_reset_pending;
  reg [7:0] payload_epoch [0:10];
  reg signed [15:0] payload_i [0:10];
  reg signed [15:0] payload_q [0:10];
  reg signed [15:0] payload_c1_re [0:10];
  reg signed [15:0] payload_c1_im [0:10];
  reg signed [15:0] payload_c3_re [0:10];
  reg signed [15:0] payload_c3_im [0:10];
  reg signed [15:0] payload_c5_re [0:10];
  reg signed [15:0] payload_c5_im [0:10];
  integer stage;
  wire [7:0] accepted_epoch = epoch_reset_pending ? active_epoch + 8'd1 : active_epoch;

  dpd_memory_poly #(.MAX_TAPS(1), .USE_EXTERNAL_TAPS(1)) dut (
    .clk(clk), .rst_n(rst_n), .active_taps(3'd1),
    .c1_re(c1_re), .c1_im(c1_im), .c3_re(c3_re), .c3_im(c3_im),
    .c5_re(c5_re), .c5_im(c5_im), .i_in(i_in), .q_in(q_in),
    .i_tap_vec(i_in), .q_tap_vec(q_in), .in_valid(in_valid),
    .in_ready(in_ready), .i_out(i_out), .q_out(q_out), .out_valid(out_valid),
    .out_ready(out_ready), .sample_count(), .saturation_count()
  );
  always @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      epoch_valid <= '0;
      for (stage = 0; stage <= 10; stage = stage + 1) begin
        payload_epoch[stage] <= '0;
        payload_i[stage] <= '0;
        payload_q[stage] <= '0;
        payload_c1_re[stage] <= '0;
        payload_c1_im[stage] <= '0;
        payload_c3_re[stage] <= '0;
        payload_c3_im[stage] <= '0;
        payload_c5_re[stage] <= '0;
        payload_c5_im[stage] <= '0;
      end
    end else if (in_ready) begin
      epoch_valid <= {epoch_valid[9:0], in_valid};
      payload_epoch[0] <= accepted_epoch;
      payload_i[0] <= ghost_mutate ? (i_in ^ 16'h0001) : i_in;
      payload_q[0] <= q_in;
      payload_c1_re[0] <= c1_re;
      payload_c1_im[0] <= c1_im;
      payload_c3_re[0] <= c3_re;
      payload_c3_im[0] <= c3_im;
      payload_c5_re[0] <= c5_re;
      payload_c5_im[0] <= c5_im;
      for (stage = 1; stage <= 10; stage = stage + 1) begin
        payload_epoch[stage] <= payload_epoch[stage-1];
        payload_i[stage] <= payload_i[stage-1];
        payload_q[stage] <= payload_q[stage-1];
        payload_c1_re[stage] <= payload_c1_re[stage-1];
        payload_c1_im[stage] <= payload_c1_im[stage-1];
        payload_c3_re[stage] <= payload_c3_re[stage-1];
        payload_c3_im[stage] <= payload_c3_im[stage-1];
        payload_c5_re[stage] <= payload_c5_re[stage-1];
        payload_c5_im[stage] <= payload_c5_im[stage-1];
      end
    end

  // Track runtime reset release synchronously so epoch_n is never used as a
  // clock. It remains a free run-time input after the initialized formal reset.
  always @(posedge clk or negedge por_n) begin
    if (!por_n) begin
      active_epoch <= '0;
      epoch_reset_pending <= 1'b1;
    end else if (!runtime_epoch_n) begin
      epoch_reset_pending <= 1'b1;
    end else if (epoch_reset_pending) begin
      active_epoch <= active_epoch + 1'b1;
      epoch_reset_pending <= 1'b0;
    end
  end

  a_epoch_valid: assert property (@(posedge clk) disable iff (!por_n)
    out_valid == epoch_valid[10]);
  // The ECO's synchronously consumed reset request must suppress the public
  // interface immediately while it clears functional control state.
  a_reset_isolation: assert property (@(posedge clk) disable iff (!por_n)
    dut.reset_isolated |-> !out_valid && !in_ready);
`ifndef ROUND10_POR_ONLY
  a_reset_clears: assert property (@(posedge clk) disable iff (!por_n)
    !runtime_epoch_n |-> !out_valid);
`endif
  a_output_current_epoch: assert property (@(posedge clk) disable iff (!por_n)
    out_valid |-> epoch_valid[10] &&
                  payload_epoch[10] == active_epoch &&
                  dut.valid_pipe[10]);
  a_payload_stage0: assert property (@(posedge clk) disable iff (!por_n)
    epoch_valid[0] |-> dut.i_s0[0] == payload_i[0] &&
                      dut.q_s0[0] == payload_q[0] &&
                      dut.c1_re_s0[0] == payload_c1_re[0] &&
                      dut.c1_im_s0[0] == payload_c1_im[0] &&
                      dut.c3_re_s0[0] == payload_c3_re[0] &&
                      dut.c3_im_s0[0] == payload_c3_im[0] &&
                      dut.c5_re_s0[0] == payload_c5_re[0] &&
                      dut.c5_im_s0[0] == payload_c5_im[0]);
  a_payload_stage3: assert property (@(posedge clk) disable iff (!por_n)
    epoch_valid[3] |-> dut.i_s3[0] == payload_i[3] &&
                      dut.q_s3[0] == payload_q[3] &&
                      dut.c1_re_s3[0] == payload_c1_re[3] &&
                      dut.c1_im_s3[0] == payload_c1_im[3] &&
                      dut.c5_re_s3[0] == payload_c5_re[3] &&
                      dut.c5_im_s3[0] == payload_c5_im[3]);
  a_payload_cubic_coeff_stage2: assert property (@(posedge clk) disable iff (!por_n)
    epoch_valid[2] |-> dut.c3_re_s2[0] == payload_c3_re[2] &&
                      dut.c3_im_s2[0] == payload_c3_im[2]);
  a_payload_stage6: assert property (@(posedge clk) disable iff (!por_n)
    epoch_valid[6] |-> dut.i_s6[0] == payload_i[6] &&
                      dut.q_s6[0] == payload_q[6]);
`ifdef ROUND10_POR_ONLY
  c_por_nonzero_output: cover property (@(posedge clk) disable iff (!por_n)
    runtime_epoch_n && in_valid && in_ready ##[11:25]
      out_valid && payload_epoch[10] == active_epoch &&
      (i_out != 0 || q_out != 0));
`else
  c_abort_inflight: cover property (@(posedge clk) disable iff (!por_n)
    (|epoch_valid) ##1 !runtime_epoch_n);
  c_restart_output: cover property (@(posedge clk) disable iff (!por_n)
    !runtime_epoch_n ##1 runtime_epoch_n ##[1:5] (in_valid && in_ready) ##[11:25]
      out_valid && payload_epoch[10] == active_epoch);
  c_payload_after_abort: cover property (@(posedge clk) disable iff (!por_n)
    (|epoch_valid) ##1 !runtime_epoch_n ##1 runtime_epoch_n ##[1:5]
      (in_valid && in_ready) ##[11:25] out_valid && payload_epoch[10] == active_epoch &&
      (i_out != 0 || q_out != 0));
`endif
  c_stall: cover property (@(posedge clk) disable iff (!rst_n)
    out_valid && !out_ready ##1 out_valid && !out_ready);
endmodule
`default_nettype wire
