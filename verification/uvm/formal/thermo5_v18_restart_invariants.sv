`timescale 1ns/1ps
`default_nettype none

// Raw pointer distance is a digital observer for a shared reset epoch.
// Local flags use synchronized pointers and have their own assertions.
module thermo5_v18_fifo_invariants #(parameter int ADDR_W=4) (
  input wire wr_clk, rd_clk, wr_rst_n, rd_rst_n,
  input wire wr_push, rd_pop, wr_full_q, rd_empty_q,
  input wire [ADDR_W:0] wr_bin_q, rd_bin_q, wr_gray_q, rd_gray_q,
  input wire [ADDR_W:0] wr_gray_rd_sync2_q, rd_gray_wr_sync2_q
);
  localparam logic [ADDR_W:0] CAPACITY = (1 << ADDR_W);
  wire [ADDR_W:0] occupancy = wr_bin_q - rd_bin_q;

  a_write_pointer_step: assert property (@(posedge wr_clk) disable iff (!wr_rst_n)
    1'b1 |=> wr_bin_q == ($past(wr_bin_q) + {{ADDR_W{1'b0}},$past(wr_push)}));
  a_read_pointer_step: assert property (@(posedge rd_clk) disable iff (!rd_rst_n)
    1'b1 |=> rd_bin_q == ($past(rd_bin_q) + {{ADDR_W{1'b0}},$past(rd_pop)}));
  a_write_gray_step: assert property (@(posedge wr_clk) disable iff (!wr_rst_n)
    1'b1 |=> $onehot0(wr_gray_q ^ $past(wr_gray_q)));
  a_read_gray_step: assert property (@(posedge rd_clk) disable iff (!rd_rst_n)
    1'b1 |=> $onehot0(rd_gray_q ^ $past(rd_gray_q)));

  a_write_reset_state: assert property (@(posedge wr_clk)
    !wr_rst_n |=> wr_bin_q == 0 && wr_gray_q == 0 && !wr_full_q);
  a_read_reset_state: assert property (@(posedge rd_clk)
    !rd_rst_n |=> rd_bin_q == 0 && rd_gray_q == 0 && rd_empty_q);

  a_empty_uses_read_domain_sample: assert property (@(posedge rd_clk)
    disable iff (!rd_rst_n)
    1'b1 |=> rd_empty_q == (rd_gray_q == $past(wr_gray_rd_sync2_q)));
  a_full_uses_write_domain_sample: assert property (@(posedge wr_clk)
    disable iff (!wr_rst_n)
    1'b1 |=> wr_full_q == (wr_gray_q ==
      {$past(~rd_gray_wr_sync2_q[ADDR_W:ADDR_W-1]),$past(rd_gray_wr_sync2_q[ADDR_W-2:0])}));

  a_write_sample_capacity: assert property (@(posedge wr_clk)
    disable iff (!(wr_rst_n && rd_rst_n)) occupancy <= CAPACITY);
  a_read_sample_capacity: assert property (@(posedge rd_clk)
    disable iff (!(wr_rst_n && rd_rst_n)) occupancy <= CAPACITY);
  a_no_push_when_physically_full: assert property (@(posedge wr_clk)
    disable iff (!(wr_rst_n && rd_rst_n)) occupancy == CAPACITY |-> !wr_push);
  a_no_pop_when_physically_empty: assert property (@(posedge rd_clk)
    disable iff (!(wr_rst_n && rd_rst_n)) occupancy == 0 |-> !rd_pop);
  c_full: cover property (@(posedge wr_clk) wr_rst_n && rd_rst_n && occupancy == CAPACITY);
  c_read_wrap: cover property (@(posedge rd_clk)
    rd_rst_n && rd_bin_q == {ADDR_W+1{1'b1}} && rd_pop ##1 rd_bin_q == 0);
endmodule

bind dsm_async_fifo thermo5_v18_fifo_invariants #(.ADDR_W(ADDR_W)) fifo_invariants (.*);

module thermo5_v18_restart_control_invariants (
  input wire axil_clk, source_clk, core_clk, rst_n,
  input wire [2:0] state,
  input wire restart_write, in_poll_drain, status_complete,
  input wire [1:0] r_resp, b_resp,
  input wire [31:0] r_data,
  input wire write_complete, write_run_bit, run_request, control_run_write,
  input wire aw_pending, w_pending,
  input wire ingress_closed_s, run_s1, source_accept,
  input wire core_enable, core_draining, core_active, drain_complete, fifo_empty,
  input wire core_data_empty, core_accept, output_accept,
  input wire [7:0] outstanding
);
  logic seen_idle, restart_in_flight;
  always_ff @(posedge axil_clk or negedge rst_n) begin
    if (!rst_n) begin
      seen_idle <= 0;
      restart_in_flight <= 0;
    end else begin
      if (in_poll_drain && status_complete && r_resp == 0 && r_data[4:3] == 0)
        seen_idle <= 1;
      if (restart_write) begin
        seen_idle <= 0;
        restart_in_flight <= 1;
      end
      if (write_complete)
        restart_in_flight <= 0;
    end
  end

  a_software_fsm_encoding: assert property (@(posedge axil_clk)
    disable iff (!rst_n) state <= 4);
  a_restart_consumes_idle_response: assert property (@(posedge axil_clk)
    disable iff (!rst_n) restart_write |-> seen_idle);
  a_restart_decodes_real_control_run: assert property (@(posedge axil_clk)
    disable iff (!rst_n) restart_write |-> control_run_write && !run_request);
  a_restart_write_updates_run: assert property (@(posedge axil_clk)
    disable iff (!rst_n) restart_write |=> run_request);
  a_restart_write_consumes_pending_channels: assert property (@(posedge axil_clk)
    disable iff (!rst_n) restart_write |=> !aw_pending && !w_pending);
  a_no_second_write_while_restart_in_flight: assert property (@(posedge axil_clk)
    disable iff (!rst_n) restart_in_flight |-> !restart_write);
  a_stop_response_observes_run_low: assert property (@(posedge axil_clk)
    disable iff (!rst_n) write_complete && b_resp == 0 && !write_run_bit |-> !run_request);
  a_ingress_closure_persists_while_run_pipe_low: assert property (@(posedge source_clk)
    disable iff (!rst_n) ingress_closed_s && !run_s1 |=> ingress_closed_s);
  a_ingress_closure_blocks_accept: assert property (@(posedge source_clk)
    disable iff (!rst_n) ingress_closed_s |-> !source_accept);
  a_drain_consumes_all_inventory: assert property (@(posedge core_clk)
    disable iff (!rst_n) drain_complete |->
    core_data_empty && fifo_empty && outstanding == 0 && !core_accept && !output_accept);
  a_drain_completion_deactivates_core: assert property (@(posedge core_clk)
    disable iff (!rst_n) core_draining && drain_complete |=> !core_active || core_enable);
  a_outstanding_holds_without_exchange: assert property (@(posedge core_clk)
    disable iff (!rst_n) core_accept == output_accept |=> $stable(outstanding));
  a_restart_empty: assert property (@(posedge axil_clk) disable iff (!rst_n)
    restart_write |-> fifo_empty);
  c_restart_empty: cover property (@(posedge axil_clk) disable iff (!rst_n)
    restart_write && fifo_empty);
endmodule

bind thermo5_v18_restart_harness thermo5_v18_restart_control_invariants final_control (
  .axil_clk(axil_clk), .source_clk(source_clk), .core_clk(core_clk), .rst_n(rst_n),
  .state(state),
  .restart_write(restart_request && dut.u_cfg.write_fire),
  .in_poll_drain(state == POLL_DRAIN), .status_complete(status_complete),
  .r_resp(r_resp), .r_data(r_data), .b_resp(b_resp), .write_complete(write_complete),
  .write_run_bit(write_run_bit), .run_request(dut.run_request_async),
  .control_run_write(dut.u_cfg.write_fire && dut.u_cfg.write_addr == 0 &&
    dut.u_cfg.write_data[0] && dut.u_cfg.write_strb[0] && dut.u_cfg.write_resp == 0),
  .aw_pending(dut.u_cfg.aw_pending), .w_pending(dut.u_cfg.w_pending),
  .ingress_closed_s(dut.ingress_closed_s), .run_s1(dut.run_s1), .source_accept(dut.source_accept),
  .core_enable(dut.core_enable), .core_draining(dut.core_draining),
  .core_active(dut.core_tx_active_q), .drain_complete(dut.drain_complete),
  .fifo_empty(dut.u_cdc.fifo_rd_empty), .core_data_empty(dut.core_data_empty),
  .core_accept(dut.core_accept), .output_accept(dut.output_accept),
  .outstanding(dut.outstanding_words_q)
);

`default_nettype wire

// Reuse the actual FIFO and release synchronizers with arbitrary traffic.
module thermo5_v18_fifo_epoch_harness (
  input wire source_clk, core_clk, rst_n, wr_valid, rd_ready
);
  wire wr_rst_n, rd_rst_n;
  dsm_reset_sync wr_release (.clk(source_clk), .arst_n(rst_n), .srst_n(wr_rst_n));
  dsm_reset_sync rd_release (.clk(core_clk), .arst_n(rst_n), .srst_n(rd_rst_n));
  dsm_async_fifo #(.ADDR_W(4), .DATA_W(1)) dut (
    .wr_clk(source_clk), .rd_clk(core_clk), .wr_rst_n(wr_rst_n), .rd_rst_n(rd_rst_n),
    .wr_data(1'b0), .wr_valid(wr_valid), .rd_ready(rd_ready),
    .wr_ready(), .rd_valid(), .wr_full(), .rd_empty(), .rd_data()
  );
endmodule
