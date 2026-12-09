`timescale 1ns/1ps
`default_nettype none

module thermo5_v18_restart_bridge (
  input wire source_clk, core_clk, axil_clk, rst_n, wr_rst_n, rd_rst_n,
  input wire ingress_closed, wr_push, rd_pop,
  input wire [4:0] wr_gray, rd_gray, wr_gray_sync,
  input wire read_status, rvalid,
  input wire [1:0] status_mux, status_response,
  input wire core_draining, drain_complete, poll_idle_response,
  input wire restart_accept, fifo_empty
);
  a_closed_ingress_stops_fifo_write: assert property (@(posedge source_clk)
    disable iff (!rst_n || !wr_rst_n) ingress_closed |-> !wr_push);
  a_idle_status_capture: assert property (@(posedge axil_clk) disable iff (!rst_n)
    read_status |=> rvalid && status_response == $past(status_mux));
  a_writer_snapshot_catches_up: assert property (@(posedge core_clk)
    disable iff (!rst_n || !wr_rst_n || !rd_rst_n)
    1'b1 ##1 $stable(wr_gray) ##1 $stable(wr_gray) |-> wr_gray_sync == wr_gray);
  a_no_read_keeps_read_pointer: assert property (@(posedge core_clk)
    disable iff (!rst_n || !rd_rst_n) !rd_pop |=> $stable(rd_gray));
  a_drain_sees_latest_write_pointer: assert property (@(posedge core_clk)
    disable iff (!rst_n || !wr_rst_n || !rd_rst_n)
    core_draining && drain_complete |-> wr_gray_sync == wr_gray);
  a_idle_response_has_empty_fifo: assert property (@(posedge axil_clk)
    disable iff (!rst_n) poll_idle_response |-> fifo_empty);

  c_drained_status_to_run: cover property (@(posedge axil_clk)
    disable iff (!rst_n) poll_idle_response ##[1:16] restart_accept && fifo_empty);
endmodule

bind thermo5_v18_restart_harness thermo5_v18_restart_bridge restart_bridge (
  .source_clk(source_clk), .core_clk(core_clk), .axil_clk(axil_clk), .rst_n(rst_n),
  .wr_rst_n(dut.u_cdc.g_generic_fifo.u_async_fifo.wr_rst_n),
  .rd_rst_n(dut.u_cdc.g_generic_fifo.u_async_fifo.rd_rst_n),
  .ingress_closed(dut.ingress_closed_s),
  .wr_push(dut.u_cdc.g_generic_fifo.u_async_fifo.wr_push),
  .rd_pop(dut.u_cdc.g_generic_fifo.u_async_fifo.rd_pop),
  .wr_gray(dut.u_cdc.g_generic_fifo.u_async_fifo.wr_gray_q),
  .rd_gray(dut.u_cdc.g_generic_fifo.u_async_fifo.rd_gray_q),
  .wr_gray_sync(dut.u_cdc.g_generic_fifo.u_async_fifo.wr_gray_rd_sync2_q),
  .read_status(dut.u_cfg.s_axil_arvalid && dut.u_cfg.s_axil_arready &&
               dut.u_cfg.s_axil_araddr == 8'h04),
  .rvalid(r_valid), .status_mux(dut.u_cfg.read_data_mux[4:3]), .status_response(r_data[4:3]),
  .core_draining(dut.core_draining), .drain_complete(dut.drain_complete),
  .poll_idle_response(state == POLL_DRAIN && status_complete && r_resp == 0 && r_data[4:3] == 0),
  .restart_accept(restart_request && dut.u_cfg.write_fire),
  .fifo_empty(dut.u_cdc.fifo_rd_empty)
);

`default_nettype wire
