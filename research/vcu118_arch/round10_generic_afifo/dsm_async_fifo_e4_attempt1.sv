`timescale 1ns/1ps
`default_nettype none

// Research-only Generic AFIFO candidate. Reset assertion from either domain
// flushes both domains; interfaces remain isolated until both local clocks
// have synchronized reset release and each domain has observed peer-online.
module dsm_async_fifo #(
  parameter int DATA_W = 32,
  parameter int ADDR_W = 4
) (
  input  wire logic              wr_clk,
  input  wire logic              wr_rst_n,
  input  wire logic [DATA_W-1:0] wr_data,
  input  wire logic              wr_valid,
  output wire logic              wr_ready,
  output wire logic              wr_full,
  input  wire logic              rd_clk,
  input  wire logic              rd_rst_n,
  output wire logic [DATA_W-1:0] rd_data,
  output wire logic              rd_valid,
  input  wire logic              rd_ready,
  output wire logic              rd_empty,
  output wire logic [ADDR_W:0]    rd_count
);
  localparam int PTR_W = ADDR_W + 1;
  logic [DATA_W-1:0] mem [0:(1<<ADDR_W)-1];
  logic [DATA_W-1:0] rd_data_q;
  logic [PTR_W-1:0] wr_bin_q, wr_gray_q, rd_bin_q, rd_gray_q;
  (* ASYNC_REG = "TRUE" *) logic [PTR_W-1:0] rd_gray_wr_sync1_q, rd_gray_wr_sync2_q;
  (* ASYNC_REG = "TRUE" *) logic [PTR_W-1:0] wr_gray_rd_sync1_q, wr_gray_rd_sync2_q;
  (* ASYNC_REG = "TRUE" *) logic rd_online_wr_sync1_q, rd_online_wr_sync2_q;
  (* ASYNC_REG = "TRUE" *) logic wr_online_rd_sync1_q, wr_online_rd_sync2_q;
  logic wr_full_q, rd_empty_q;
  wire shared_reset_n = wr_rst_n && rd_rst_n;
  wire wr_local_online, wr_reset_active;
  wire rd_local_online, rd_reset_active;
  wire wr_domain_online = wr_local_online && rd_online_wr_sync2_q;
  wire rd_domain_online = rd_local_online && wr_online_rd_sync2_q;

  dsm_fifo_wr_reset_sync u_wr_reset_sync (
    .clk(wr_clk), .reset_n(shared_reset_n),
    .local_online(wr_local_online), .reset_active(wr_reset_active)
  );
  dsm_fifo_rd_reset_sync u_rd_reset_sync (
    .clk(rd_clk), .reset_n(shared_reset_n),
    .local_online(rd_local_online), .reset_active(rd_reset_active)
  );

  function automatic logic [PTR_W-1:0] bin2gray(input logic [PTR_W-1:0] value);
    bin2gray = (value >> 1) ^ value;
  endfunction

  function automatic logic [PTR_W-1:0] gray2bin(input logic [PTR_W-1:0] value);
    logic [PTR_W-1:0] result;
    begin
      result[PTR_W-1] = value[PTR_W-1];
      for (int bit_idx = PTR_W-2; bit_idx >= 0; bit_idx--)
        result[bit_idx] = result[bit_idx+1] ^ value[bit_idx];
      return result;
    end
  endfunction

  assign wr_full = !wr_domain_online || wr_full_q;
  assign wr_ready = !wr_full;
  assign rd_empty = !rd_domain_online || rd_empty_q;
  assign rd_valid = !rd_empty;
  assign rd_data = rd_data_q;
  assign rd_count = rd_domain_online
                  ? gray2bin(wr_gray_rd_sync2_q) - rd_bin_q : '0;

  // Internal events are exactly the external ready/valid handshakes.
  wire wr_push = wr_valid && wr_ready;
  wire rd_pop  = rd_valid && rd_ready;
  wire [PTR_W-1:0] wr_bin_next  = wr_bin_q + wr_push;
  wire [PTR_W-1:0] rd_bin_next  = rd_bin_q + rd_pop;
  wire [PTR_W-1:0] wr_gray_next = bin2gray(wr_bin_next);
  wire [PTR_W-1:0] rd_gray_next = bin2gray(rd_bin_next);
  wire wr_full_next = (wr_gray_next ==
                       {~rd_gray_wr_sync2_q[PTR_W-1:PTR_W-2],
                         rd_gray_wr_sync2_q[PTR_W-3:0]});
  wire rd_empty_next = (rd_gray_next == wr_gray_rd_sync2_q);

  // The payload array is intentionally unreset. A write is possible only
  // after local reset control has synchronously flushed and both domains are
  // online. The public read-valid remains low throughout the flush.
  always_ff @(posedge wr_clk) begin
    if (wr_push)
      mem[wr_bin_q[ADDR_W-1:0]] <= wr_data;
  end

  // Register the bundled asynchronous-memory read in rd_clk. This process
  // deliberately has no reset or enable: when the FIFO is stalled, rd_bin_q
  // is stable and the unread memory word cannot be overwritten before pop.
  always_ff @(posedge rd_clk)
    rd_data_q <= mem[rd_bin_next[ADDR_W-1:0]];

  always_ff @(posedge wr_clk or negedge shared_reset_n) begin
    if (!shared_reset_n) begin
      rd_online_wr_sync1_q <= 1'b0;
      rd_online_wr_sync2_q <= 1'b0;
    end else if (wr_reset_active || !rd_online_wr_sync2_q) begin
      rd_gray_wr_sync1_q <= '0;
      rd_gray_wr_sync2_q <= '0;
      wr_bin_q <= '0;
      wr_gray_q <= '0;
      wr_full_q <= 1'b0;
      rd_online_wr_sync1_q <= 1'b0;
      rd_online_wr_sync2_q <= 1'b0;
    end else begin
      rd_gray_wr_sync1_q <= rd_gray_q;
      rd_gray_wr_sync2_q <= rd_gray_wr_sync1_q;
      rd_online_wr_sync1_q <= rd_local_online;
      rd_online_wr_sync2_q <= rd_online_wr_sync1_q;
      wr_bin_q <= wr_bin_next;
      wr_gray_q <= wr_gray_next;
      wr_full_q <= wr_full_next;
    end
  end

  always_ff @(posedge rd_clk or negedge shared_reset_n) begin
    if (!shared_reset_n) begin
      wr_online_rd_sync1_q <= 1'b0;
      wr_online_rd_sync2_q <= 1'b0;
    end else if (rd_reset_active || !wr_online_rd_sync2_q) begin
      wr_gray_rd_sync1_q <= '0;
      wr_gray_rd_sync2_q <= '0;
      rd_bin_q <= '0;
      rd_gray_q <= '0;
      rd_empty_q <= 1'b1;
      wr_online_rd_sync1_q <= 1'b0;
      wr_online_rd_sync2_q <= 1'b0;
    end else begin
      wr_gray_rd_sync1_q <= wr_gray_q;
      wr_gray_rd_sync2_q <= wr_gray_rd_sync1_q;
      wr_online_rd_sync1_q <= wr_local_online;
      wr_online_rd_sync2_q <= wr_online_rd_sync1_q;
      rd_bin_q <= rd_bin_next;
      rd_gray_q <= rd_gray_next;
      rd_empty_q <= rd_empty_next;
    end
  end

`ifndef SYNTHESIS
  always_ff @(posedge wr_clk) begin
    if (wr_domain_online) begin
      assert ($onehot0(wr_gray_next ^ wr_gray_q))
        else $error("DSM FIFO write Gray pointer changed by more than one bit");
      assert (!(wr_push && wr_full_q))
        else $error("DSM FIFO write accepted while full");
    end
  end
  always_ff @(posedge rd_clk) begin
    if (rd_domain_online) begin
      assert ($onehot0(rd_gray_next ^ rd_gray_q))
        else $error("DSM FIFO read Gray pointer changed by more than one bit");
      assert (!(rd_pop && rd_empty_q))
        else $error("DSM FIFO read accepted while empty");
    end
  end
`endif
endmodule

// Each reset synchronizer is a standalone native-recognizable cell. The first
// stage asynchronously captures a short assertion; functional state uses only
// the final clocked stage. Public outputs are isolated by local_online.
module dsm_fifo_wr_reset_sync (
  input wire clk, reset_n,
  output wire local_online, reset_active
);
  (* ASYNC_REG = "TRUE" *) reg reset_request_capture;
  (* ASYNC_REG = "TRUE" *) reg [1:0] reset_request_sync;
  always_ff @(posedge clk or negedge reset_n) begin
    if (!reset_n) reset_request_capture <= 1'b1;
    else reset_request_capture <= 1'b0;
  end
  always_ff @(posedge clk)
    reset_request_sync <= {reset_request_sync[0], reset_request_capture};
  assign reset_active = reset_request_sync[1];
  assign local_online = reset_n && !reset_request_capture &&
                        !reset_request_sync[0] && !reset_request_sync[1];
endmodule

module dsm_fifo_rd_reset_sync (
  input wire clk, reset_n,
  output wire local_online, reset_active
);
  (* ASYNC_REG = "TRUE" *) reg reset_request_capture;
  (* ASYNC_REG = "TRUE" *) reg [1:0] reset_request_sync;
  always_ff @(posedge clk or negedge reset_n) begin
    if (!reset_n) reset_request_capture <= 1'b1;
    else reset_request_capture <= 1'b0;
  end
  always_ff @(posedge clk)
    reset_request_sync <= {reset_request_sync[0], reset_request_capture};
  assign reset_active = reset_request_sync[1];
  assign local_online = reset_n && !reset_request_capture &&
                        !reset_request_sync[0] && !reset_request_sync[1];
endmodule

`default_nettype wire
