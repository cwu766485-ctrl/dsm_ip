`timescale 1ns/1ps
`default_nettype none

// Candidate-only VC Formal harness for the Generic AFIFO reset ECO.
// Both clocks and runtime reset requests remain independent symbolic formal
// inputs. The watched transaction is selected nondeterministically from any
// accepted write and is checked at its matching public read handshake.
module thermo5_afifo_e4_formal (
  input wire wr_clk,
  input wire rd_clk,
  input wire por_n,
  input wire runtime_n,
  input wire wr_valid,
  input wire rd_ready,
  input wire [465:0] wr_data
);
  localparam int DATA_W = 466;
  localparam int ADDR_W = 4;
  localparam int PTR_W = ADDR_W + 1;

  wire common_aresetn = por_n && runtime_n;
  wire wr_rst_n, rd_rst_n;
  dsm_reset_sync u_wr_reset_sync (
    .clk(wr_clk), .arst_n(common_aresetn), .srst_n(wr_rst_n)
  );
  dsm_reset_sync u_rd_reset_sync (
    .clk(rd_clk), .arst_n(common_aresetn), .srst_n(rd_rst_n)
  );
  wire wr_ready, wr_full, rd_valid, rd_empty;
  wire [DATA_W-1:0] rd_data;
  wire [ADDR_W:0] rd_count;

  dsm_async_fifo #(.DATA_W(DATA_W), .ADDR_W(ADDR_W)) dut (
    .wr_clk(wr_clk), .wr_rst_n(wr_rst_n), .wr_data(wr_data),
    .wr_valid(wr_valid), .wr_ready(wr_ready), .wr_full(wr_full),
    .rd_clk(rd_clk), .rd_rst_n(rd_rst_n), .rd_data(rd_data),
    .rd_valid(rd_valid), .rd_ready(rd_ready), .rd_empty(rd_empty),
    .rd_count(rd_count)
  );

  function automatic logic [PTR_W-1:0] f_bin2gray(input logic [PTR_W-1:0] b);
    f_bin2gray = (b >> 1) ^ b;
  endfunction

  wire wr_push = wr_valid && wr_ready;
  wire rd_pop = rd_valid && rd_ready;
  (* anyseq *) logic watch_pick;
  logic watch_active;
  logic watch_returned;
  logic [PTR_W-1:0] watch_ptr;
  logic [DATA_W-1:0] watch_data;
  wire watch_live = watch_active && !watch_returned && common_aresetn && wr_rst_n && rd_rst_n;

  // This monitor is discarded by either domain's asynchronous abort. Its
  // reset is verification-only and does not alter the candidate FIFO.
  always @(posedge wr_clk or negedge common_aresetn) begin
    if (!common_aresetn) begin
      watch_active <= 1'b0;
    end else if (wr_push && watch_pick && !watch_active) begin
      watch_active <= 1'b1;
      watch_ptr <= dut.wr_bin_q;
      watch_data <= wr_data;
    end
  end

  // Observe completion only in the destination clock domain. This avoids a
  // checker-only CDC race where rd_pop is sampled on wr_clk.
  always @(posedge rd_clk or negedge common_aresetn) begin
    if (!common_aresetn)
      watch_returned <= 1'b0;
    else if (watch_live && rd_pop && dut.rd_bin_q == watch_ptr)
      watch_returned <= 1'b1;
  end

`ifdef AFIFO_F1
  a_f1_wr_gray_encoding: assert property (@(posedge wr_clk)
    wr_rst_n && !dut.wr_reset_active && dut.rd_online_wr_sync2_q |->
      dut.wr_gray_q == f_bin2gray(dut.wr_bin_q));
  a_f1_rd_gray_encoding: assert property (@(posedge rd_clk)
    rd_rst_n && !dut.rd_reset_active && dut.wr_online_rd_sync2_q |->
      dut.rd_gray_q == f_bin2gray(dut.rd_bin_q));
  a_f1_wr_gray_step: assert property (@(posedge wr_clk)
    wr_rst_n && !dut.wr_reset_active && dut.rd_online_wr_sync2_q |->
      $onehot0(dut.wr_gray_next ^ dut.wr_gray_q));
  a_f1_rd_gray_step: assert property (@(posedge rd_clk)
    rd_rst_n && !dut.rd_reset_active && dut.wr_online_rd_sync2_q |->
      $onehot0(dut.rd_gray_next ^ dut.rd_gray_q));
  c_f1_write_wrap: cover property (@(posedge wr_clk)
    wr_push ##[1:40] dut.wr_bin_q[ADDR_W]);
`endif

`ifdef AFIFO_F2
  a_f2_no_write_when_full: assert property (@(posedge wr_clk)
    wr_push |-> !wr_full);
  a_f2_no_read_when_empty: assert property (@(posedge rd_clk)
    rd_pop |-> !rd_empty);
  a_f2_public_push_definition: assert property (@(posedge wr_clk)
    wr_push == (wr_valid && wr_ready));
  a_f2_public_pop_definition: assert property (@(posedge rd_clk)
    rd_pop == (rd_valid && rd_ready));
  c_f2_full_boundary: cover property (@(posedge wr_clk)
    wr_full ##1 runtime_n ##[1:8] wr_push);
  c_f2_empty_boundary: cover property (@(posedge rd_clk)
    rd_empty ##1 rd_ready ##[1:8] rd_pop);
`endif

`ifdef AFIFO_F3
  a_f3_watched_data_provenance: assert property (@(posedge rd_clk)
    watch_live && rd_pop && dut.rd_bin_q == watch_ptr |-> rd_data == watch_data);
  c_f3_watched_transaction_selected: cover property (@(posedge wr_clk)
    wr_push && watch_pick);
  c_f3_watched_transaction_returns: cover property (@(posedge rd_clk)
    watch_live && rd_pop && dut.rd_bin_q == watch_ptr && rd_data == watch_data);
`endif

`ifdef AFIFO_F4
  a_f4_wr_isolation: assert property (@(posedge wr_clk)
    dut.wr_reset_isolated |-> !wr_ready && wr_full);
  a_f4_rd_isolation: assert property (@(posedge rd_clk)
    dut.rd_reset_isolated |-> !rd_valid && rd_empty && rd_count == '0);
  a_f4_wr_flush: assert property (@(posedge wr_clk)
    $past(dut.wr_reset_active || !dut.rd_online_wr_sync2_q) |->
      dut.wr_bin_q == '0 && dut.wr_gray_q == '0 && !dut.wr_full_q);
  a_f4_rd_flush: assert property (@(posedge rd_clk)
    $past(dut.rd_reset_active || !dut.wr_online_rd_sync2_q) |->
      dut.rd_bin_q == '0 && dut.rd_gray_q == '0 && dut.rd_empty_q);
  c_f4_runtime_write_reset: cover property (@(posedge wr_clk)
    runtime_n && wr_push ##1 !runtime_n ##1 runtime_n ##[1:20] wr_ready);
  c_f4_runtime_read_reset: cover property (@(posedge rd_clk)
    runtime_n && rd_pop ##1 !runtime_n ##1 runtime_n ##[1:20] rd_valid);
`endif

`ifdef AFIFO_F5
  a_f5_wr_gray_encoding: assert property (@(posedge wr_clk)
    wr_rst_n && !dut.wr_reset_active && dut.rd_online_wr_sync2_q |->
      dut.wr_gray_q == f_bin2gray(dut.wr_bin_q));
  a_f5_rd_gray_encoding: assert property (@(posedge rd_clk)
    rd_rst_n && !dut.rd_reset_active && dut.wr_online_rd_sync2_q |->
      dut.rd_gray_q == f_bin2gray(dut.rd_bin_q));
  a_f5_wr_step: assert property (@(posedge wr_clk)
    wr_rst_n && !dut.wr_reset_active && dut.rd_online_wr_sync2_q |->
      $onehot0(dut.wr_gray_next ^ dut.wr_gray_q));
  a_f5_rd_step: assert property (@(posedge rd_clk)
    rd_rst_n && !dut.rd_reset_active && dut.wr_online_rd_sync2_q |->
      $onehot0(dut.rd_gray_next ^ dut.rd_gray_q));
  a_f5_watched_provenance: assert property (@(posedge rd_clk)
    watch_live && rd_pop && dut.rd_bin_q == watch_ptr |-> rd_data == watch_data);
  a_f5_wr_isolation: assert property (@(posedge wr_clk)
    dut.wr_reset_isolated |-> !wr_ready && wr_full);
  a_f5_rd_isolation: assert property (@(posedge rd_clk)
    dut.rd_reset_isolated |-> !rd_valid && rd_empty && rd_count == '0);
  a_f5_no_overflow_accept: assert property (@(posedge wr_clk)
    wr_push |-> !wr_full);
  a_f5_no_underflow_accept: assert property (@(posedge rd_clk)
    rd_pop |-> !rd_empty);
  c_f5_watch_returns: cover property (@(posedge wr_clk)
    wr_push && watch_pick ##[1:80]
      (rd_pop && dut.rd_bin_q == watch_ptr && rd_data == watch_data));
  c_f5_reset_abort_restart: cover property (@(posedge wr_clk)
    wr_push ##1 !runtime_n ##1 runtime_n ##[1:20] wr_ready);
`endif
endmodule

`default_nettype wire
