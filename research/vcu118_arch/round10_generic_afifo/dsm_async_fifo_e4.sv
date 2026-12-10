`timescale 1ns/1ps
`default_nettype none

// Research-only Generic AFIFO candidate. The two local resets share an
// asynchronous assertion contract. Their combined request asynchronously
// clears only the local release synchronizers; FIFO state is flushed by the
// final synchronizer stage in each clock domain.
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
  logic rd_online_wr_sync2_q, wr_online_rd_sync2_q;
  logic wr_reset_active, rd_reset_active;
  logic wr_reset_busy, rd_reset_busy;
  logic wr_reset_isolated, rd_reset_isolated;
  logic wr_full_q, rd_empty_q;

  dsm_fifo_wr_reset_sync u_wr_reset_sync (
    .clk(wr_clk), .reset_n(wr_rst_n),
    .functional_reset_active(wr_reset_active),
    .reset_busy(wr_reset_busy),
    .reset_isolated(wr_reset_isolated)
  );
  dsm_fifo_rd_reset_sync u_rd_reset_sync (
    .clk(rd_clk), .reset_n(rd_rst_n),
    .functional_reset_active(rd_reset_active),
    .reset_busy(rd_reset_busy),
    .reset_isolated(rd_reset_isolated)
  );
  dsm_fifo_wr_online_sync u_wr_online_sync (
    .clk(wr_clk), .remote_reset_busy(rd_reset_busy),
    .peer_online(rd_online_wr_sync2_q)
  );
  dsm_fifo_rd_online_sync u_rd_online_sync (
    .clk(rd_clk), .remote_reset_busy(wr_reset_busy),
    .peer_online(wr_online_rd_sync2_q)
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

  assign wr_full = wr_reset_isolated || !rd_online_wr_sync2_q || wr_full_q;
  assign wr_ready = !wr_full;
  assign rd_empty = rd_reset_isolated || !wr_online_rd_sync2_q || rd_empty_q;
  assign rd_valid = !rd_empty;
  assign rd_data = rd_data_q;
  assign rd_count = !rd_reset_isolated && wr_online_rd_sync2_q
                  ? gray2bin(wr_gray_rd_sync2_q) - rd_bin_q : '0;

  // Public handshakes remain the only accepted transactions. During the
  // asynchronous abort window, pointer movement may advance speculatively;
  // the final local synchronous reset flushes that state before isolation is
  // removed, so no such movement becomes an accepted or visible transaction.
  wire wr_push = wr_valid && wr_ready;
  wire rd_pop  = rd_valid && rd_ready;
  wire wr_ptr_step = wr_valid && !wr_full_q;
  wire rd_ptr_step = rd_ready && !rd_empty_q;
  wire [PTR_W-1:0] wr_bin_next  = wr_bin_q + wr_ptr_step;
  wire [PTR_W-1:0] rd_bin_next  = rd_bin_q + rd_ptr_step;
  wire [PTR_W-1:0] wr_gray_next = bin2gray(wr_bin_next);
  wire [PTR_W-1:0] rd_gray_next = bin2gray(rd_bin_next);
  wire wr_full_next = (wr_gray_next ==
                       {~rd_gray_wr_sync2_q[PTR_W-1:PTR_W-2],
                         rd_gray_wr_sync2_q[PTR_W-3:0]});
  wire rd_empty_next = (rd_gray_next == wr_gray_rd_sync2_q);

  // The async reset request isolates the interface immediately. While that
  // isolation is pending, a write may only touch the current uncommitted slot;
  // the synchronous pointer flush prevents it from becoming valid.
  always_ff @(posedge wr_clk) begin
    if (wr_valid && !wr_full_q && rd_online_wr_sync2_q)
      mem[wr_bin_q[ADDR_W-1:0]] <= wr_data;
  end

  // Pointer synchronizer stages are deliberately not reset. The reset
  // release synchronizer keeps consumers disabled until two local edges have
  // replaced both stages with the remote pointer value.
  always_ff @(posedge wr_clk) begin
    rd_gray_wr_sync1_q <= rd_gray_q;
    rd_gray_wr_sync2_q <= rd_gray_wr_sync1_q;
  end
  always_ff @(posedge rd_clk) begin
    wr_gray_rd_sync1_q <= wr_gray_q;
    wr_gray_rd_sync2_q <= wr_gray_rd_sync1_q;
  end

  // A clocked bundled-data sample holds the head word stable during stalls.
  // The read pointer advances on the same edge that selects the next head.
  always_ff @(posedge rd_clk) begin
    if (!rd_empty_next)
      rd_data_q <= mem[rd_bin_next[ADDR_W-1:0]];
  end

  // Functional pointer and full state reset synchronously in wr_clk. The
  // async boundary isolation may temporarily advance pointers, but the
  // synchronous flush clears them before any public handshake can resume.
  always_ff @(posedge wr_clk) begin
    if (wr_reset_active || !rd_online_wr_sync2_q) begin
      wr_bin_q <= '0;
      wr_gray_q <= '0;
      wr_full_q <= 1'b0;
    end else begin
      wr_bin_q <= wr_bin_next;
      wr_gray_q <= wr_gray_next;
      wr_full_q <= wr_full_next;
    end
  end

  // Functional pointer and empty state reset synchronously in rd_clk.
  always_ff @(posedge rd_clk) begin
    if (rd_reset_active || !wr_online_rd_sync2_q) begin
      rd_bin_q <= '0;
      rd_gray_q <= '0;
      rd_empty_q <= 1'b1;
    end else begin
      rd_bin_q <= rd_bin_next;
      rd_gray_q <= rd_gray_next;
      rd_empty_q <= rd_empty_next;
    end
  end

`ifndef SYNTHESIS
  always_ff @(posedge wr_clk) begin
    if (!wr_full) begin
      assert ($onehot0(wr_gray_next ^ wr_gray_q))
        else $error("DSM FIFO write Gray pointer changed by more than one bit");
      assert (!(wr_push && wr_full_q))
        else $error("DSM FIFO write accepted while full");
    end
  end
  always_ff @(posedge rd_clk) begin
    if (!rd_empty) begin
      assert ($onehot0(rd_gray_next ^ rd_gray_q))
        else $error("DSM FIFO read Gray pointer changed by more than one bit");
      assert (!(rd_pop && rd_empty_q))
        else $error("DSM FIFO read accepted while empty");
    end
  end
`endif
endmodule

// An asynchronous assertion is captured in the first stage and the request
// then traverses two local clock stages. Functional state consumes only
// functional_reset_active and therefore sees a synchronous reset request.
module dsm_fifo_wr_reset_sync (
  input wire clk, reset_n,
  output wire functional_reset_active,
  output wire reset_busy,
  output wire reset_isolated
);
  (* ASYNC_REG = "TRUE" *) reg reset_request_capture;
  (* ASYNC_REG = "TRUE" *) reg [1:0] reset_request_sync;
  always_ff @(posedge clk or negedge reset_n) begin
    if (!reset_n) reset_request_capture <= 1'b1;
    else reset_request_capture <= 1'b0;
  end
  always_ff @(posedge clk)
    reset_request_sync <= {reset_request_sync[0], reset_request_capture};
  assign functional_reset_active = reset_request_sync[1];
  assign reset_busy = reset_request_capture ||
                      reset_request_sync[0] || reset_request_sync[1];
  assign reset_isolated = !reset_n || reset_request_capture ||
                          reset_request_sync[0] || reset_request_sync[1];
endmodule

module dsm_fifo_rd_reset_sync (
  input wire clk, reset_n,
  output wire functional_reset_active,
  output wire reset_busy,
  output wire reset_isolated
);
  (* ASYNC_REG = "TRUE" *) reg reset_request_capture;
  (* ASYNC_REG = "TRUE" *) reg [1:0] reset_request_sync;
  always_ff @(posedge clk or negedge reset_n) begin
    if (!reset_n) reset_request_capture <= 1'b1;
    else reset_request_capture <= 1'b0;
  end
  always_ff @(posedge clk)
    reset_request_sync <= {reset_request_sync[0], reset_request_capture};
  assign functional_reset_active = reset_request_sync[1];
  assign reset_busy = reset_request_capture ||
                      reset_request_sync[0] || reset_request_sync[1];
  assign reset_isolated = !reset_n || reset_request_capture ||
                          reset_request_sync[0] || reset_request_sync[1];
endmodule

// Each domain waits for the other domain's reset synchronizer to release.
// This is a real two-flop CDC, with no assumption about relative clock phase.
module dsm_fifo_wr_online_sync (
  input wire clk, remote_reset_busy,
  output wire peer_online
);
  (* ASYNC_REG = "TRUE" *) reg [1:0] peer_online_sync;
  always_ff @(posedge clk)
    peer_online_sync <= {peer_online_sync[0], !remote_reset_busy};
  assign peer_online = peer_online_sync[1];
endmodule

module dsm_fifo_rd_online_sync (
  input wire clk, remote_reset_busy,
  output wire peer_online
);
  (* ASYNC_REG = "TRUE" *) reg [1:0] peer_online_sync;
  always_ff @(posedge clk)
    peer_online_sync <= {peer_online_sync[0], !remote_reset_busy};
  assign peer_online = peer_online_sync[1];
endmodule

`default_nettype wire
