`timescale 1ns/1ps
`default_nettype none

// Round 11 research candidate. The two reset inputs must share asynchronous
// assertion; each domain may release synchronously on its own clock. Payload
// RAM and read-data storage remain unreset. Public handshakes are the only
// events that can move either pointer or write memory.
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
  localparam int DEPTH = 1 << ADDR_W;
  localparam int RAM_AW = ADDR_W;
  typedef enum logic [1:0] {
    FIFO_ISOLATED,
    FIFO_FLUSH,
    FIFO_WAIT_PEER,
    FIFO_ACTIVE
  } fifo_state_t;

  logic [DATA_W-1:0] mem [0:DEPTH-1];
  logic [DATA_W-1:0] rd_data_q;
  logic [PTR_W-1:0] wr_bin_q, wr_gray_q, rd_bin_q, rd_gray_q;
  (* ASYNC_REG = "TRUE" *) logic [PTR_W-1:0] rd_gray_wr_sync1_q, rd_gray_wr_sync2_q;
  (* ASYNC_REG = "TRUE" *) logic [PTR_W-1:0] wr_gray_rd_sync1_q, wr_gray_rd_sync2_q;
  (* ASYNC_REG = "TRUE" *) logic wr_peer_flush_sync1_q, wr_peer_flush_sync2_q;
  (* ASYNC_REG = "TRUE" *) logic rd_peer_flush_sync1_q, rd_peer_flush_sync2_q;
  logic wr_reset_active, rd_reset_active;
  logic wr_reset_busy, rd_reset_busy;
  logic wr_full_q, rd_empty_q;
  logic wr_flush_done_q, rd_flush_done_q;
  fifo_state_t wr_state_q, rd_state_q;

  dsm_fifo_wr_reset_sync u_wr_reset_sync (
    .clk(wr_clk), .reset_n(wr_rst_n),
    .functional_reset_active(wr_reset_active), .reset_busy(wr_reset_busy)
  );
  dsm_fifo_rd_reset_sync u_rd_reset_sync (
    .clk(rd_clk), .reset_n(rd_rst_n),
    .functional_reset_active(rd_reset_active), .reset_busy(rd_reset_busy)
  );
  dsm_fifo_wr_flush_ack_sync u_wr_flush_ack_sync (
    .clk(wr_clk), .remote_flush_done(rd_flush_done_q && !rd_reset_busy),
    .peer_flush_done(wr_peer_flush_sync2_q)
  );
  dsm_fifo_rd_flush_ack_sync u_rd_flush_ack_sync (
    .clk(rd_clk), .remote_flush_done(wr_flush_done_q && !wr_reset_busy),
    .peer_flush_done(rd_peer_flush_sync2_q)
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

  wire wr_active = wr_rst_n && !wr_reset_busy && !wr_reset_active &&
                   (wr_state_q == FIFO_ACTIVE) && wr_flush_done_q &&
                   wr_peer_flush_sync2_q;
  wire rd_active = rd_rst_n && !rd_reset_busy && !rd_reset_active &&
                   (rd_state_q == FIFO_ACTIVE) && rd_flush_done_q &&
                   rd_peer_flush_sync2_q;
  wire wr_reset_isolated = !wr_active;
  wire rd_reset_isolated = !rd_active;

  assign wr_full = !wr_active || wr_full_q;
  assign wr_ready = !wr_full;
  assign rd_empty = !rd_active || rd_empty_q;
  assign rd_valid = !rd_empty;
  assign rd_data = rd_data_q;
  assign rd_count = rd_active
                  ? gray2bin(wr_gray_rd_sync2_q) - rd_bin_q : '0;

  // Transaction contract: internal commits exactly match public handshakes.
  wire wr_push = wr_valid && wr_ready;
  wire rd_pop = rd_valid && rd_ready;
  // In an active epoch the pointer steps are exactly the public handshakes.
  // During reset isolation an already-in-flight beat may move speculatively;
  // local FSM flush and the two fresh peer acknowledgments discard that epoch
  // before either interface can reopen.
  wire wr_ptr_step = wr_valid && !wr_full_q && wr_peer_flush_sync2_q;
  wire rd_ptr_step = rd_ready && !rd_empty_q && rd_peer_flush_sync2_q;
  wire [PTR_W-1:0] wr_bin_next = wr_bin_q + wr_ptr_step;
  wire [PTR_W-1:0] rd_bin_next = rd_bin_q + rd_ptr_step;
  wire [PTR_W-1:0] wr_gray_next = bin2gray(wr_bin_next);
  wire [PTR_W-1:0] rd_gray_next = bin2gray(rd_bin_next);
  wire wr_full_next = (wr_gray_next ==
                       {~rd_gray_wr_sync2_q[PTR_W-1:PTR_W-2],
                         rd_gray_wr_sync2_q[PTR_W-3:0]});
  wire rd_empty_next = (rd_gray_next == wr_gray_rd_sync2_q);

  // In ACTIVE this write is exactly the public handshake. In ISOLATED,
  // FLUSH, or WAIT_PEER it may speculatively overwrite the current uncommitted
  // slot; pointer state is held at zero and rd_valid remains low until both
  // fresh flush acknowledgments arrive, so the slot is unowned and hidden.
  wire wr_mem_write = wr_valid && !wr_full_q && wr_peer_flush_sync2_q;
  always_ff @(posedge wr_clk) begin
    if (wr_mem_write)
      mem[wr_bin_q[RAM_AW-1:0]] <= wr_data;
  end

  // Gray pointers cross only through two-stage ASYNC_REG synchronizers.
  always_ff @(posedge wr_clk) begin
    rd_gray_wr_sync1_q <= rd_gray_q;
    rd_gray_wr_sync2_q <= rd_gray_wr_sync1_q;
  end
  always_ff @(posedge rd_clk) begin
    wr_gray_rd_sync1_q <= wr_gray_q;
    wr_gray_rd_sync2_q <= wr_gray_rd_sync1_q;
  end

  // Read data is prefetched from the next owned slot and remains stable while
  // the consumer stalls. It is never valid until both domains complete a
  // fresh post-reset flush handshake.
  always_ff @(posedge rd_clk) begin
    if (!rd_empty_next)
      rd_data_q <= mem[rd_bin_next[RAM_AW-1:0]];
  end

  // ACTIVE -> ISOLATED on reset; then each local pointer/full/empty state is
  // synchronously flushed, a registered local_flush_done is raised, and the
  // domain waits for the peer's fresh post-flush acknowledgment before ACTIVE.
  always_ff @(posedge wr_clk) begin
    if (wr_reset_active || wr_state_q == FIFO_ISOLATED)
      wr_flush_done_q <= 1'b0;
    else if (wr_state_q == FIFO_FLUSH)
      wr_flush_done_q <= 1'b1;
  end

  always_ff @(posedge rd_clk) begin
    if (rd_reset_active || rd_state_q == FIFO_ISOLATED)
      rd_flush_done_q <= 1'b0;
    else if (rd_state_q == FIFO_FLUSH)
      rd_flush_done_q <= 1'b1;
  end

  always_ff @(posedge wr_clk) begin
    if (wr_reset_active) begin
      wr_state_q <= FIFO_ISOLATED;
      wr_bin_q <= '0;
      wr_gray_q <= '0;
      wr_full_q <= 1'b0;
    end else begin
      case (wr_state_q)
        FIFO_ISOLATED: begin
          wr_state_q <= FIFO_FLUSH;
          wr_bin_q <= '0;
          wr_gray_q <= '0;
          wr_full_q <= 1'b0;
        end
        FIFO_FLUSH: begin
          wr_state_q <= FIFO_WAIT_PEER;
          wr_bin_q <= '0;
          wr_gray_q <= '0;
          wr_full_q <= 1'b0;
        end
        FIFO_WAIT_PEER: begin
          wr_bin_q <= '0;
          wr_gray_q <= '0;
          wr_full_q <= 1'b0;
          if (wr_peer_flush_sync2_q)
            wr_state_q <= FIFO_ACTIVE;
        end
        FIFO_ACTIVE: begin
          wr_bin_q <= wr_bin_next;
          wr_gray_q <= wr_gray_next;
          wr_full_q <= wr_full_next;
        end
        default: begin
          wr_state_q <= FIFO_ISOLATED;
          wr_bin_q <= '0;
          wr_gray_q <= '0;
          wr_full_q <= 1'b0;
        end
      endcase
    end
  end

  always_ff @(posedge rd_clk) begin
    if (rd_reset_active) begin
      rd_state_q <= FIFO_ISOLATED;
      rd_bin_q <= '0;
      rd_gray_q <= '0;
      rd_empty_q <= 1'b1;
    end else begin
      case (rd_state_q)
        FIFO_ISOLATED: begin
          rd_state_q <= FIFO_FLUSH;
          rd_bin_q <= '0;
          rd_gray_q <= '0;
          rd_empty_q <= 1'b1;
        end
        FIFO_FLUSH: begin
          rd_state_q <= FIFO_WAIT_PEER;
          rd_bin_q <= '0;
          rd_gray_q <= '0;
          rd_empty_q <= 1'b1;
        end
        FIFO_WAIT_PEER: begin
          rd_bin_q <= '0;
          rd_gray_q <= '0;
          rd_empty_q <= 1'b1;
          if (rd_peer_flush_sync2_q)
            rd_state_q <= FIFO_ACTIVE;
        end
        FIFO_ACTIVE: begin
          rd_bin_q <= rd_bin_next;
          rd_gray_q <= rd_gray_next;
          rd_empty_q <= rd_empty_next;
        end
        default: begin
          rd_state_q <= FIFO_ISOLATED;
          rd_bin_q <= '0;
          rd_gray_q <= '0;
          rd_empty_q <= 1'b1;
        end
      endcase
    end
  end

`ifndef SYNTHESIS
  always_ff @(posedge wr_clk) begin
    if (wr_active) begin
      assert (wr_ptr_step == wr_push && wr_mem_write == wr_push)
        else $error("active write commits differ from public handshake");
    end
    if (!wr_full)
      assert ($onehot0(wr_gray_next ^ wr_gray_q))
        else $error("DSM FIFO write Gray pointer changed by more than one bit");
    assert (!(wr_push && wr_full_q))
      else $error("DSM FIFO write accepted while full");
  end
  always_ff @(posedge rd_clk) begin
    if (rd_active) begin
      assert (rd_ptr_step == rd_pop)
        else $error("active read commit differs from public handshake");
    end
    if (!rd_empty)
      assert ($onehot0(rd_gray_next ^ rd_gray_q))
        else $error("DSM FIFO read Gray pointer changed by more than one bit");
    assert (!(rd_pop && rd_empty_q))
      else $error("DSM FIFO read accepted while empty");
  end
`endif
endmodule

module dsm_fifo_wr_reset_sync (
  input wire clk, reset_n,
  output wire functional_reset_active,
  output wire reset_busy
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
endmodule

module dsm_fifo_rd_reset_sync (
  input wire clk, reset_n,
  output wire functional_reset_active,
  output wire reset_busy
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
endmodule

module dsm_fifo_wr_flush_ack_sync (
  input wire clk, remote_flush_done,
  output wire peer_flush_done
);
  (* ASYNC_REG = "TRUE" *) reg [1:0] sync_q;
  always_ff @(posedge clk)
    sync_q <= {sync_q[0], remote_flush_done};
  assign peer_flush_done = sync_q[1];
endmodule

module dsm_fifo_rd_flush_ack_sync (
  input wire clk, remote_flush_done,
  output wire peer_flush_done
);
  (* ASYNC_REG = "TRUE" *) reg [1:0] sync_q;
  always_ff @(posedge clk)
    sync_q <= {sync_q[0], remote_flush_done};
  assign peer_flush_done = sync_q[1];
endmodule

`default_nettype wire
