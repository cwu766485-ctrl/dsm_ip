`timescale 1ns/1ps

// The full-wrapper experiment keeps the public STATUS polling driver in
// thermo5_v18_restart_harness. These lemmas expose the proof boundaries.
module thermo5_v18_restart_lemmas (
  input wire src_clk, src_reset_n, src_closed, src_accept,
  input wire core_clk, core_reset_n, fifo_reset_n,
  input wire [7:0] outstanding,
  input wire core_accept, output_accept, drain_complete, core_data_empty,
  input wire fifo_empty, fifo_valid, gearbox_output_valid, residual_empty,
  input wire [4:0] read_gray, write_gray, synchronized_write_gray,
  input wire axil_clk, axil_reset_n, status_ar_accept, rvalid,
  input wire [1:0] status_sync, status_response
);
  a_ingress_closure_blocks_accept: assert property (@(posedge src_clk)
    disable iff (!src_reset_n) src_closed |-> !src_accept);
  a_outstanding_holds_without_transfer: assert property (@(posedge core_clk)
    disable iff (!core_reset_n) !core_accept && !output_accept |=> $stable(outstanding));
  a_drain_exhausts_core_inventory: assert property (@(posedge core_clk)
    disable iff (!core_reset_n) drain_complete |-> outstanding == 0 && core_data_empty);
  a_empty_exhausts_gearbox_inventory: assert property (@(posedge core_clk)
    disable iff (!fifo_reset_n)
    core_data_empty |-> fifo_empty && !fifo_valid && residual_empty && !gearbox_output_valid);
  logic fifo_clocked;
  always_ff @(posedge core_clk or negedge fifo_reset_n)
    if (!fifo_reset_n) fifo_clocked <= 0;
    else fifo_clocked <= 1;
  a_read_empty_matches_sampled_pointer: assert property (@(posedge core_clk)
    disable iff (!fifo_reset_n)
    fifo_clocked && fifo_empty |-> read_gray == $past(synchronized_write_gray));
  a_coherent_empty_has_equal_real_pointers: assert property (@(posedge core_clk)
    disable iff (!fifo_reset_n)
    fifo_clocked && fifo_empty && $past(synchronized_write_gray) == write_gray
      |-> read_gray == write_gray);
  a_status_response_preserves_sample: assert property (@(posedge axil_clk)
    disable iff (!axil_reset_n)
    status_ar_accept |=> rvalid && status_response == $past(status_sync));

  c_core_drain: cover property (@(posedge core_clk) disable iff (!core_reset_n) drain_complete);
  c_status_response: cover property (@(posedge axil_clk)
    disable iff (!axil_reset_n) status_ar_accept ##1 rvalid);
endmodule

bind tid32_thermo5_axi_lite_axis_frontend_tx thermo5_v18_restart_lemmas candidate_restart (
  .src_clk(s_axis_aclk), .src_reset_n(s_axis_aresetn), .src_closed(ingress_closed_s),
  .src_accept(source_accept), .core_clk(core_clk), .core_reset_n(core_aresetn),
  .fifo_reset_n(u_cdc.c_rst_n), .outstanding(outstanding_words_q),
  .core_accept(core_accept), .output_accept(output_accept),
  .drain_complete(drain_complete), .core_data_empty(core_data_empty),
  .fifo_empty(u_cdc.fifo_rd_empty), .fifo_valid(u_cdc.fifo_rd_valid),
  .gearbox_output_valid(u_cdc.out_valid_q), .residual_empty(u_cdc.rem_count_q == 0),
  .read_gray(u_cdc.g_generic_fifo.u_async_fifo.rd_gray_q),
  .write_gray(u_cdc.g_generic_fifo.u_async_fifo.wr_gray_q),
  .synchronized_write_gray(u_cdc.g_generic_fifo.u_async_fifo.wr_gray_rd_sync2_q),
  .axil_clk(s_axil_aclk), .axil_reset_n(s_axil_aresetn),
  .status_ar_accept(s_axil_arvalid && s_axil_arready && s_axil_araddr == 8'h04),
  .rvalid(s_axil_rvalid), .status_sync({u_cfg.draining_sync2,u_cfg.tx_active_sync2}),
  .status_response(s_axil_rdata[4:3])
);
