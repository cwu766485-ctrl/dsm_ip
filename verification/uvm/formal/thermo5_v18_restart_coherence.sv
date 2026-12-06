`timescale 1ns/1ps

module thermo5_v18_restart_coherence (
  input wire source_clk, write_reset_n, ingress_closed,
  input wire write_push,
  input wire [4:0] write_bin,
  input wire core_clk, read_reset_n, fifo_empty,
  input wire [4:0] write_gray, sync1, sync2, read_gray
);
  logic [2:0] core_history;
  always_ff @(posedge core_clk or negedge read_reset_n)
    if (!read_reset_n) core_history <= 0;
    else core_history <= {core_history[1:0],1'b1};

  a_closed_ingress_disables_fifo_push: assert property (@(posedge source_clk)
    disable iff (!write_reset_n) ingress_closed |-> !write_push);
  a_write_gray_matches_binary: assert property (@(posedge source_clk)
    disable iff (!write_reset_n) write_gray == (write_bin ^ (write_bin >> 1)));
  a_no_push_holds_binary: assert property (@(posedge source_clk)
    disable iff (!write_reset_n) !write_push |=> $stable(write_bin));

  a_closed_ingress_holds_write_pointer: assert property (@(posedge source_clk)
    disable iff (!write_reset_n) ingress_closed |=> $stable(write_gray));

  a_write_pointer_sync1_samples: assert property (@(posedge core_clk)
    disable iff (!read_reset_n) 1'b1 |=> sync1 == $past(write_gray));
  a_write_pointer_sync2_samples: assert property (@(posedge core_clk)
    disable iff (!read_reset_n) 1'b1 |=> sync2 == $past(sync1));

  // The registered empty flag consumes the previous second-stage sample.
  a_stable_write_pointer_has_coherent_empty: assert property (@(posedge core_clk)
    disable iff (!read_reset_n)
    core_history[2] && fifo_empty && write_gray == $past(write_gray,3)
      |-> read_gray == write_gray);
endmodule

bind tid32_thermo5_axi_lite_axis_frontend_tx thermo5_v18_restart_coherence restart_coherence (
  .source_clk(s_axis_aclk), .write_reset_n(u_cdc.s_rst_n), .ingress_closed(ingress_closed_s),
  .write_push(u_cdc.g_generic_fifo.u_async_fifo.wr_push),
  .write_bin(u_cdc.g_generic_fifo.u_async_fifo.wr_bin_q),
  .core_clk(core_clk), .read_reset_n(u_cdc.c_rst_n), .fifo_empty(u_cdc.fifo_rd_empty),
  .write_gray(u_cdc.g_generic_fifo.u_async_fifo.wr_gray_q),
  .sync1(u_cdc.g_generic_fifo.u_async_fifo.wr_gray_rd_sync1_q),
  .sync2(u_cdc.g_generic_fifo.u_async_fifo.wr_gray_rd_sync2_q),
  .read_gray(u_cdc.g_generic_fifo.u_async_fifo.rd_gray_q)
);
