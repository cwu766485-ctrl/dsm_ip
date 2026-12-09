`timescale 1ns/1ps
`default_nettype none

module thermo5_v18_restart_epoch (
  input wire axil_clk, core_clk, source_clk, rst_n,
  input wire stop_accept, restart_accept, run_accept, read_status, idle_response,
  input wire aw_valid, w_valid, b_valid, ar_valid, r_valid, read_pending,
  input wire run_write, write_run_bit, aw_pending, w_pending,
  input wire [1:0] b_resp, r_resp,
  input wire [2:0] sw_state,
  input wire response_pending,
  input wire run_request, core_run_s1, core_enable, core_active, core_active_q, core_draining, drain_complete,
  input wire ingress_closed, ingress_closed_sq, ingress_closed_c1, ingress_closed_c2, ingress_closed_c3,
  input wire run_seen_s, source_run_s1, source_run_s2,
  input wire tx_active_sync1, tx_active_sync2,
  input wire fifo_write_rst_n, fifo_read_rst_n,
  input wire fifo_empty, gearbox_empty, core_valid,
  input wire [7:0] outstanding,
  input wire [4:0] write_gray, read_gray, sync_write_gray1, sync_write_gray
);
  logic stop_seen, waiting_to_run, restarted;
  logic [1:0] stop_id;
  logic [2:0] core_drain_stamp, registered_stamp, stamp_sync1, stamp_sync2, response_stamp;
  wire drained_storage = write_gray == read_gray && fifo_empty &&
                         gearbox_empty && !core_valid && outstanding == 0;
  wire quiescent_storage = drained_storage && ingress_closed && !source_run_s1 &&
       !source_run_s2 && !core_run_s1 && !core_enable && !core_active &&
       sync_write_gray1 == write_gray && sync_write_gray == write_gray;

  // Ghost metadata follows the same registers as the live core STATUS bits.
  // It is written only at the real core drain, and is invisible to the DUT.
  always_ff @(posedge core_clk or negedge rst_n) begin
    if (!rst_n) begin
      core_drain_stamp <= '0;
      registered_stamp <= '0;
    end else begin
      if (core_enable)
        core_drain_stamp <= '0;
      else if (core_draining && drain_complete)
        core_drain_stamp <= {stop_seen, stop_id};
      registered_stamp <= core_drain_stamp;
    end
  end

  always_ff @(posedge axil_clk or negedge rst_n) begin
    if (!rst_n) begin
      stop_id <= '0;
      stop_seen <= 0;
      waiting_to_run <= 0;
      restarted <= 0;
      stamp_sync1 <= '0;
      stamp_sync2 <= '0;
      response_stamp <= '0;
    end else begin
      stamp_sync1 <= registered_stamp;
      stamp_sync2 <= stamp_sync1;
      if (stop_accept) begin
        stop_seen <= 1;
        stop_id <= stop_id + 1'b1;
      end
      if (read_status)
        response_stamp <= stamp_sync2;
      if (idle_response)
        waiting_to_run <= 1;
      if (restart_accept) begin
        waiting_to_run <= 0;
        restarted <= 1;
      end
    end
  end

  a_inactive_fall_follows_drain: assert property (@(posedge core_clk) disable iff (!rst_n)
    core_active && !core_enable && !drain_complete |=> core_active);
  a_closed_ingress_preserves_write: assert property (@(posedge source_clk) disable iff (!rst_n)
    ingress_closed |=> $stable(write_gray));
  a_run_low_holds_closed: assert property (@(posedge source_clk) disable iff (!rst_n)
    ingress_closed && !source_run_s1 |=> ingress_closed);
  a_waiting_keeps_run_low: assert property (@(posedge axil_clk) disable iff (!rst_n)
    waiting_to_run |-> !run_request);
  a_quiescent_core_stays_empty: assert property (@(posedge core_clk) disable iff (!rst_n)
    gearbox_empty && outstanding == 0 && !core_enable && !core_draining &&
    write_gray == sync_write_gray && sync_write_gray == read_gray
    |=> !$stable(write_gray) || (gearbox_empty && outstanding == 0));

  a_idle_status_is_current_drain: assert property (@(posedge axil_clk) disable iff (!rst_n)
    idle_response |-> stop_seen && response_stamp == {1'b1, stop_id});
  a_idle_response_storage_empty: assert property (@(posedge axil_clk) disable iff (!rst_n)
    idle_response |-> drained_storage && ingress_closed && !source_run_s1 && !source_run_s2);
  a_idle_has_stopped_ingress: assert property (@(posedge axil_clk) disable iff (!rst_n)
    idle_response |-> ingress_closed && !source_run_s1 && !source_run_s2 && !run_request);
  a_fifo_write_reset_releases: assert property (@(posedge source_clk) disable iff (!rst_n)
    1'b1 |-> ##2 fifo_write_rst_n);
  a_fifo_read_reset_releases: assert property (@(posedge core_clk) disable iff (!rst_n)
    1'b1 |-> ##2 fifo_read_rst_n);
  a_fifo_resets_released_at_idle: assert property (@(posedge axil_clk) disable iff (!rst_n)
    idle_response |-> fifo_write_rst_n && fifo_read_rst_n);
  a_idle_has_aligned_fifo: assert property (@(posedge axil_clk) disable iff (!rst_n)
    idle_response |-> fifo_empty && write_gray == read_gray &&
    sync_write_gray1 == write_gray && sync_write_gray == write_gray);
  a_idle_reaches_quiescence: assert property (@(posedge axil_clk) disable iff (!rst_n)
    idle_response |-> quiescent_storage && !run_request);
  a_empty_through_run_accept: assert property (@(posedge axil_clk) disable iff (!rst_n)
    waiting_to_run |-> drained_storage);
  a_restart_has_current_empty: assert property (@(posedge axil_clk) disable iff (!rst_n)
    restart_accept |-> waiting_to_run && drained_storage);
  a_quiescent_step_without_run: assert property (@(posedge axil_clk) disable iff (!rst_n)
    quiescent_storage && !run_request && !run_accept |=> quiescent_storage && !run_request);
  a_quiescent_core_step_without_run: assert property (@(posedge core_clk) disable iff (!rst_n)
    quiescent_storage && !run_request |=> run_request || quiescent_storage);
  a_quiescent_source_step_without_run: assert property (@(posedge source_clk) disable iff (!rst_n)
    quiescent_storage && !run_request |=> run_request || quiescent_storage);
  c_quiescent_step_then_run: cover property (@(posedge axil_clk) disable iff (!rst_n)
    quiescent_storage && !run_request && !run_accept ##1 quiescent_storage && restart_accept);

  c_tagged_wait_and_restart: cover property (@(posedge axil_clk) disable iff (!rst_n)
    idle_response && response_stamp == {1'b1, stop_id}
    ##1 (waiting_to_run && drained_storage && !restart_accept)[*4]
    ##[1:12] restart_accept && drained_storage);
  c_second_tagged_drain: cover property (@(posedge axil_clk) disable iff (!rst_n)
    restarted && idle_response && response_stamp == {1'b1, stop_id} && drained_storage);
  c_current_stamp_at_idle: cover property (@(posedge axil_clk) disable iff (!rst_n)
    idle_response && response_stamp == {1'b1, stop_id});

  // Inductive bridge for idle-response quiescence:
  logic [2:0] axil_run_age;
  always_ff @(posedge axil_clk or negedge rst_n) begin
    if (!rst_n)
      axil_run_age <= 3'd0;
    else if (!run_request)
      axil_run_age <= 3'd0;
    else if (axil_run_age != 3'd7)
      axil_run_age <= axil_run_age + 3'd1;
  end

  a_h_axil_fsm_inv: assert property (@(posedge axil_clk) disable iff (!rst_n)
    (sw_state inside {3'd0, 3'd1, 3'd2, 3'd3, 3'd4}) &&
    !aw_pending && !w_pending && (b_resp == 2'b00) && (r_resp == 2'b00) &&
    (aw_valid == w_valid) && (run_write == response_pending) &&
    (response_pending -> (aw_valid != b_valid)) &&
    (!response_pending -> (!aw_valid && !b_valid)) &&
    (read_pending -> (ar_valid != r_valid)) &&
    (!read_pending -> (!ar_valid && !r_valid)) &&
    !(response_pending && read_pending) &&
    ((sw_state == 3'd0) -> (!read_pending && !waiting_to_run && (response_pending -> write_run_bit) && (run_request == b_valid))) &&
    ((sw_state == 3'd1) -> (!response_pending && !waiting_to_run && run_request && (axil_run_age >= 3'd1) && ((read_pending && r_valid) -> (axil_run_age >= 3'd3)))) &&
    ((sw_state == 3'd2) -> (!read_pending && !waiting_to_run && (response_pending -> !write_run_bit) && (run_request == !b_valid) && (!b_valid -> (axil_run_age >= 3'd4)))) &&
    ((sw_state == 3'd3) -> (!response_pending && !waiting_to_run && !run_request)) &&
    ((sw_state == 3'd4) -> (!read_pending && (response_pending -> write_run_bit) && (run_request == b_valid) && (waiting_to_run == !b_valid))));

  a_h_run_clears_source: assert property (@(posedge source_clk) disable iff (!rst_n)
    (run_request && (axil_run_age >= 3'd3)) |->
      (source_run_s1 && source_run_s2 && run_seen_s && !ingress_closed && !ingress_closed_sq));

  a_h_run_clears_core_close: assert property (@(posedge core_clk) disable iff (!rst_n)
    (run_request && (axil_run_age >= 3'd4)) |->
      (!ingress_closed_c1 && !ingress_closed_c2 && !ingress_closed_c3));

  a_h_run_clears_core_stamp: assert property (@(posedge core_clk) disable iff (!rst_n)
    (run_request && (axil_run_age >= 3'd4)) |->
      (core_enable && (core_drain_stamp == '0) && (registered_stamp == '0)));

  a_h_stop_pipe_monotonic: assert property (@(posedge core_clk) disable iff (!rst_n)
    (!run_request && (sw_state inside {3'd2, 3'd3, 3'd4})) ->
      ((ingress_closed -> (!source_run_s1 && !source_run_s2)) &&
       (ingress_closed_sq -> (ingress_closed && !source_run_s1 && !source_run_s2)) &&
       (ingress_closed_c1 -> (ingress_closed_sq && ingress_closed && !source_run_s1 && !source_run_s2)) &&
       (ingress_closed_c2 -> (ingress_closed_c1 && ingress_closed_sq && ingress_closed && !source_run_s1 && !source_run_s2)) &&
       (ingress_closed_c3 -> (ingress_closed_c2 && ingress_closed_c1 && ingress_closed_sq && ingress_closed && !source_run_s1 && !source_run_s2))));

  a_h_stamp_implies_stopped: assert property (@(posedge core_clk) disable iff (!rst_n)
    (!run_request && (sw_state inside {3'd2, 3'd3, 3'd4}) &&
     ((core_drain_stamp == {1'b1, stop_id}) || (registered_stamp == {1'b1, stop_id}) ||
      (stamp_sync1 == {1'b1, stop_id}) || (stamp_sync2 == {1'b1, stop_id}) ||
      (response_stamp == {1'b1, stop_id}))) -> (ingress_closed && !source_run_s1 && !source_run_s2));
endmodule

bind thermo5_v18_restart_harness thermo5_v18_restart_epoch restart_epoch (
  .axil_clk(axil_clk), .core_clk(core_clk), .source_clk(source_clk), .rst_n(rst_n),
  .stop_accept(dut.u_cfg.write_fire && dut.u_cfg.write_resp == 0 && !write_run_bit),
  .restart_accept(restart_request && dut.u_cfg.write_fire),
  .run_accept(dut.u_cfg.write_fire && dut.u_cfg.write_resp == 0 && write_run_bit),
  .read_status(ar_valid && ar_ready),
  .idle_response(state == POLL_DRAIN && status_complete && r_resp == 0 && r_data[4:3] == 0),
  .aw_valid(aw_valid), .w_valid(w_valid), .b_valid(b_valid), .b_resp(b_resp),
  .ar_valid(ar_valid), .r_valid(r_valid), .r_resp(r_resp), .read_pending(read_pending),
  .run_write(run_write), .write_run_bit(write_run_bit),
  .aw_pending(dut.u_cfg.aw_pending), .w_pending(dut.u_cfg.w_pending),
  .sw_state(state),
  .response_pending(response_pending),
  .run_request(dut.run_request_async), .core_run_s1(dut.u_cfg.run_sync1), .core_enable(dut.core_enable),
  .core_active(dut.core_tx_active), .core_active_q(dut.core_tx_active_q),
  .core_draining(dut.core_draining), .drain_complete(dut.drain_complete),
  .ingress_closed(dut.ingress_closed_s), .ingress_closed_sq(dut.ingress_closed_s_q),
  .ingress_closed_c1(dut.ingress_closed_c1), .ingress_closed_c2(dut.ingress_closed_c2),
  .ingress_closed_c3(dut.ingress_closed_c3),
  .run_seen_s(dut.run_seen_s), .source_run_s1(dut.run_s1), .source_run_s2(dut.run_s2),
  .tx_active_sync1(dut.u_cfg.tx_active_sync1), .tx_active_sync2(dut.u_cfg.tx_active_sync2),
  .fifo_write_rst_n(dut.u_cdc.g_generic_fifo.u_async_fifo.wr_rst_n),
  .fifo_read_rst_n(dut.u_cdc.g_generic_fifo.u_async_fifo.rd_rst_n),
  .fifo_empty(dut.u_cdc.fifo_rd_empty), .gearbox_empty(dut.core_data_empty),
  .core_valid(dut.core_valid), .outstanding(dut.outstanding_words_q),
  .write_gray(dut.u_cdc.g_generic_fifo.u_async_fifo.wr_gray_q),
  .read_gray(dut.u_cdc.g_generic_fifo.u_async_fifo.rd_gray_q),
  .sync_write_gray1(dut.u_cdc.g_generic_fifo.u_async_fifo.wr_gray_rd_sync1_q),
  .sync_write_gray(dut.u_cdc.g_generic_fifo.u_async_fifo.wr_gray_rd_sync2_q)
);

`default_nettype wire
