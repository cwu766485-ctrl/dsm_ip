`timescale 1ns/1ps
`default_nettype none

// Block-level proof wrapper for the production 466-bit x 16 Generic AFIFO.
// boot_n and epoch_n remain independent free-running reset inputs after the
// formal startup sequence; no internal DUT state is constrained.
module thermo5_generic_fifo466_epoch_harness(
  input logic wc, rc, boot_n, epoch_n,
  input logic wvalid, rready,
  input logic [465:0] wdata
);
  logic [15:0] ghost_valid;
  logic [31:0] ghost_data [0:15];
  logic [4:0] ghost_wptr, ghost_rptr;
  wire common_n = boot_n && epoch_n;
  wire wn, rn, wr_ready, wr_full, rd_valid, rd_empty;
  wire [465:0] rd_data;
  wire [4:0] rd_count;

  dsm_reset_sync u_wr_reset (.clk(wc), .arst_n(common_n), .srst_n(wn));
  dsm_reset_sync u_rd_reset (.clk(rc), .arst_n(common_n), .srst_n(rn));

  dsm_async_fifo #(.DATA_W(466), .ADDR_W(4)) dut (
    .wr_clk(wc), .wr_rst_n(wn), .wr_data(wdata), .wr_valid(wvalid),
    .wr_ready(wr_ready), .wr_full(wr_full),
    .rd_clk(rc), .rd_rst_n(rn), .rd_data(rd_data), .rd_valid(rd_valid),
    .rd_ready(rready), .rd_empty(rd_empty), .rd_count(rd_count)
  );

  always_ff @(posedge wc or negedge common_n) begin
    if (!common_n) begin
      ghost_valid <= '0;
      ghost_wptr <= '0;
    end else if (!wn) begin
      ghost_wptr <= '0;
    end else if (wvalid && wr_ready) begin
      ghost_valid[ghost_wptr[3:0]] <= 1'b1;
      ghost_data[ghost_wptr[3:0]] <= wdata[31:0];
      ghost_wptr <= ghost_wptr + 1'b1;
    end
  end

  always_ff @(posedge rc or negedge common_n) begin
    if (!common_n)
      ghost_rptr <= '0;
    else if (!rn)
      ghost_rptr <= '0;
    else if (rd_valid && rready)
      ghost_rptr <= ghost_rptr + 1'b1;
  end

  a_write_gray_onehot: assert property (@(posedge wc) disable iff (!wn)
    $onehot0(dut.wr_gray_next ^ dut.wr_gray_q));
  a_read_gray_onehot: assert property (@(posedge rc) disable iff (!rn)
    $onehot0(dut.rd_gray_next ^ dut.rd_gray_q));
  a_write_pointer_matches_scoreboard: assert property (@(posedge wc) disable iff (!wn)
    dut.wr_bin_q == ghost_wptr);
  a_read_pointer_matches_scoreboard: assert property (@(posedge rc) disable iff (!rn)
    dut.rd_bin_q == ghost_rptr);
  a_current_epoch_slot_valid: assert property (@(posedge rc) disable iff (!rn)
    rd_valid |-> ghost_valid[ghost_rptr[3:0]]);
  a_read_data_order: assert property (@(posedge rc) disable iff (!rn)
    rd_valid |-> rd_data[31:0] == ghost_data[ghost_rptr[3:0]]);
  a_read_count_bounded: assert property (@(posedge rc) disable iff (!rn)
    rd_count <= 16);

  c_full: cover property (@(posedge wc) wn && wr_full);
  c_full_backpressure: cover property (@(posedge wc) wn && wr_full && wvalid);
  c_read_stall: cover property (@(posedge rc) rn && rd_valid && !rready);
  c_write_wrap: cover property (@(posedge wc) wn && wvalid && wr_ready &&
    dut.wr_bin_q[3:0] == 4'hf);
  c_read_wrap: cover property (@(posedge rc) rn && rd_valid && rready &&
    dut.rd_bin_q[3:0] == 4'hf);
  c_runtime_reset_while_nonempty: cover property (@(posedge rc)
    rn && rd_valid ##1 !epoch_n ##1 epoch_n ##[1:12] rn);
  c_post_reset_restart: cover property (@(posedge wc)
    !epoch_n ##1 epoch_n ##[1:12] wn && wvalid && wr_ready);
endmodule

`default_nettype wire
