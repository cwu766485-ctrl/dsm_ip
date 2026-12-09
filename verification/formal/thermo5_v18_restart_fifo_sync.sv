`timescale 1ns/1ps
`default_nettype none

module thermo5_v18_restart_fifo_sync (
  input wire logic source_clk,
  input wire logic core_clk,
  input wire logic rst_n,
  input wire logic wr_valid_raw,
  input wire logic rd_ready,
  input wire logic ingress_closed_s
);
  logic s_rst_n, c_rst_n;
  logic wr_ready, wr_full, rd_valid, rd_empty;
  logic ingress_closed_sq, ingress_closed_c1, ingress_closed_c2, ingress_closed_c3;

  dsm_reset_sync u_s_reset (.clk(source_clk), .arst_n(rst_n), .srst_n(s_rst_n));
  dsm_reset_sync u_c_reset (.clk(core_clk), .arst_n(rst_n), .srst_n(c_rst_n));

  wire logic wr_valid = wr_valid_raw && !ingress_closed_s;

  dsm_async_fifo #(.DATA_W(1), .ADDR_W(4)) u_async_fifo (
    .wr_clk(source_clk), .wr_rst_n(s_rst_n), .wr_data(1'b0),
    .wr_valid(wr_valid), .wr_ready(wr_ready), .wr_full(wr_full),
    .rd_clk(core_clk), .rd_rst_n(c_rst_n), .rd_data(),
    .rd_valid(rd_valid), .rd_ready(rd_ready), .rd_empty(rd_empty)
  );

  always_ff @(posedge source_clk or negedge s_rst_n) begin
    if (!s_rst_n)
      ingress_closed_sq <= 1'b0;
    else
      ingress_closed_sq <= ingress_closed_s;
  end

  always_ff @(posedge core_clk or negedge c_rst_n) begin
    if (!c_rst_n) begin
      ingress_closed_c1 <= 1'b0;
      ingress_closed_c2 <= 1'b0;
      ingress_closed_c3 <= 1'b0;
    end else begin
      ingress_closed_c1 <= ingress_closed_sq;
      ingress_closed_c2 <= ingress_closed_c1;
      ingress_closed_c3 <= ingress_closed_c2;
    end
  end

  // Exact monotonic-close assumption proved in restart_epoch_ctrl during stopped epoch:
  // While ingress_closed_c1..c3 is asserted without a reopening, ingress_closed_sq
  // and ingress_closed_s remain asserted.
  as_close_monotonic: assume property (@(posedge source_clk) disable iff (!rst_n)
    (ingress_closed_sq && (ingress_closed_c1 || ingress_closed_c2 || ingress_closed_c3)) |-> ingress_closed_s);

  // Inductive synchronization & empty-flag invariants
  a_c1_sync1_aligned: assert property (@(posedge core_clk) disable iff (!rst_n)
    ingress_closed_c1 |-> (u_async_fifo.wr_gray_rd_sync1_q == u_async_fifo.wr_gray_q));
  a_c2_sync2_aligned: assert property (@(posedge core_clk) disable iff (!rst_n)
    ingress_closed_c2 |-> (u_async_fifo.wr_gray_rd_sync1_q == u_async_fifo.wr_gray_q) &&
                          (u_async_fifo.wr_gray_rd_sync2_q == u_async_fifo.wr_gray_q));
  a_c3_empty_exact: assert property (@(posedge core_clk) disable iff (!rst_n)
    ingress_closed_c3 |-> (u_async_fifo.wr_gray_rd_sync1_q == u_async_fifo.wr_gray_q) &&
                          (u_async_fifo.wr_gray_rd_sync2_q == u_async_fifo.wr_gray_q) &&
                          (rd_empty == (u_async_fifo.rd_gray_q == u_async_fifo.wr_gray_q)));

  c_c3_empty: cover property (@(posedge core_clk) disable iff (!rst_n)
    ingress_closed_c3 && rd_empty);
endmodule

`default_nettype wire
