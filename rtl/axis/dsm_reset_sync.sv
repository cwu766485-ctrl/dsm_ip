`timescale 1ns/1ps
`default_nettype none

// Asynchronous assertion, two-flop synchronous deassertion reset synchronizer.
// Instantiate one per clock domain; the input reset may be shared.
module dsm_reset_sync (
  input  wire logic clk,
  input  wire logic arst_n,
  output wire logic srst_n
);
  (* ASYNC_REG = "TRUE" *) logic [1:0] sync_q;

  always_ff @(posedge clk or negedge arst_n) begin
    if (!arst_n)
      sync_q <= 2'b00;
    else
      sync_q <= {sync_q[0], 1'b1};
  end

  assign srst_n = sync_q[1];

`ifndef SYNTHESIS
  // Reset may assert at any time, but release must traverse both local-clock
  // synchronizer stages.  In particular, srst_n cannot rise on the first
  // local clock edge after asynchronous reset is released.
  always_ff @(posedge clk) begin
    // Do not inspect the pre-NBA value of sync_q[1] on the same clock edge
    // that asserts arst_n.  The asynchronous reset updates sync_q in the NBA
    // region; including !arst_n here can therefore report a false failure
    // when reset assertion happens exactly on clk.  The release check is the
    // relevant contract: while reset is inactive but stage 0 has not yet
    // sampled release, stage 1 must still be low.
    if (arst_n && !sync_q[0]) begin
      assert (!srst_n)
        else $error("DSM synchronized reset released before two local clock edges");
    end
  end
`endif
endmodule

// Reset sequencer for one clock domain whose reset-domain control drives
// reset-less storage (payload pipelines, FIFO data banks).
//
// arst_n is sampled as data by a two-flop synchronizer; no output flop has an
// asynchronous pin, so freeze_n and rst_n change only on local clock edges.
//   Assertion: freeze_n falls first; rst_n falls HOLD cycles later
//              (HOLD values below 2 are treated as 2).
//   Release:   rst_n rises first; freeze_n rises one cycle later.
// freeze_n is ANDed into the load enable of every reset-less register that
// is fed by rst_n-domain control. While reset-domain control changes (both
// at assertion and at release), no reset-less register can load, so a
// reset can never leave a metastable or partially updated reset-less value.
// A started assertion sequence always completes, even if arst_n is released
// early, so rst_n is never left half-sequenced.
//
// Contract: the local clock runs while arst_n is asserted. Once an assertion
// is sampled, the sequence completes even for a shorter arst_n pulse.
//
// Peer ordering (ACK_TIMEOUT > 0): rst_n additionally waits for peer_ack from
// dsm_freeze_handshake, which is asserted only when the peer echoes this
// request's Gray epoch, i.e. the peer is holding for the current request.
// This orders the local reset after the peer's protection without any
// clock-ratio assumption. If the peer never answers (for example its clock is stopped),
// rst_n asserts after ACK_TIMEOUT local cycles; that escape is safe only when
// the peer cannot act on the protected path, and is reported by timed_out.
module dsm_reset_seq #(
  parameter int HOLD = 2,
  parameter int ACK_TIMEOUT = 0
) (
  input  wire logic clk,
  input  wire logic arst_n,
  input  wire logic peer_ack,
  output wire logic freeze_n,
  output wire logic rst_n,
  output wire logic timed_out
);
  // At least two hold cycles are always used.
  localparam int HOLD_CYCLES = (HOLD < 2) ? 2 : HOLD;
  (* ASYNC_REG = "TRUE" *) logic [1:0] req_n_q;
  logic [HOLD_CYCLES-1:0] hold_q;
  logic freeze_n_q, rst_n_q;
  localparam int TMO_CYCLES = (ACK_TIMEOUT > 0) ? ACK_TIMEOUT : 1;
  // Unary timeout: a shift register of ones, so unknown power-up state
  // resolves after TMO_CYCLES clocks without a reset.
  logic [TMO_CYCLES-1:0] tmo_q;
  logic timed_out_q;
  wire logic ack_ok = (ACK_TIMEOUT == 0) || peer_ack || tmo_q[TMO_CYCLES-1];
  // Release only when the synchronized request is inactive and no started
  // assertion sequence (datapath frozen, rst_n not yet asserted) is pending.
  // hold_q[0] distinguishes a pending assertion from the release cycle. The
  // release branch is taken only on a definite 1, so unknown power-up state
  // follows the freeze/assert branch.
  wire logic release_ok = req_n_q[1] && !(!freeze_n_q && rst_n_q && hold_q[0]);

  always_ff @(posedge clk) begin
    req_n_q <= {req_n_q[0], arst_n};
    if (release_ok) begin
      hold_q <= '0;
      rst_n_q <= 1'b1;
      freeze_n_q <= rst_n_q;
      tmo_q <= '0;
      timed_out_q <= 1'b0;
    end else begin
      freeze_n_q <= 1'b0;
      hold_q <= {hold_q[HOLD_CYCLES-2:0], 1'b1};
      tmo_q <= {tmo_q, 1'b1};
      if (hold_q[HOLD_CYCLES-1] && ack_ok) begin
        if (rst_n_q) timed_out_q <= !peer_ack && (ACK_TIMEOUT != 0);
        rst_n_q <= 1'b0;
      end
    end
  end

  assign freeze_n = freeze_n_q;
  assign rst_n = rst_n_q;
  assign timed_out = timed_out_q;

`ifndef SYNTHESIS
  // Executable ordering contract used by the SpyGlass RDC qualifier.
  logic seq_checked_q = 1'b0;
  logic freeze_n_prev_q, rst_n_prev_q;
  always @(posedge clk) begin
    freeze_n_prev_q <= freeze_n_q;
    rst_n_prev_q <= rst_n_q;
    if (!$isunknown({freeze_n_q, rst_n_q})) seq_checked_q <= 1'b1;
    if (seq_checked_q && !$isunknown({freeze_n_q, rst_n_q, freeze_n_prev_q, rst_n_prev_q})) begin
      assert (!(freeze_n_q && !rst_n_q))
        else $error("dsm_reset_seq released freeze while reset is asserted");
      if (rst_n_prev_q && !rst_n_q)
        assert (!freeze_n_prev_q)
          else $error("dsm_reset_seq asserted reset before freezing the datapath");
      if (!freeze_n_prev_q && freeze_n_q)
        assert (rst_n_prev_q)
          else $error("dsm_reset_seq released freeze before reset release");
    end
  end
`endif
endmodule

// Freeze request/acknowledge between a requesting domain (whose dsm_reset_seq
// freeze_n is req_freeze_n) and a peer domain.
//
// The requester encodes its request as a 2-bit Gray state that advances one
// step on every request change: idle0 (00) -> req0 (01) -> idle1 (11) ->
// req1 (10) -> idle0. Only one bit changes per step, so the state crosses
// through plain two-flop synchronizers. The peer keeps its own copy p_q that
// advances at most one Gray step per peer clock toward the synchronized
// value (so the echo also changes one bit at a time even if the peer missed
// states), holds (peer_hold) while p_q is a request state, and echoes p_q
// back. ack is asserted only when the echo equals the requester's current
// request state, so an echo of the previous request can never acknowledge
// the current one. Limitation: a peer clock stopped across two complete
// request cycles can alias epochs; the requester's timeout escape covers a
// stopped peer, and ordering resumes once the handshake has converged.
// All flops are reset-less so the handshake works through both resets.
module dsm_freeze_handshake (
  input  wire logic req_clk,
  input  wire logic req_freeze_n,
  input  wire logic peer_clk,
  output wire logic peer_hold,
  output wire logic ack
);
  // Requester Gray state. Any value is a legal state (the handshake converges
  // from any power-up state; Round 13 F4). The declaration value gives
  // simulation and SpyGlass formal analysis a defined start state; synthesis
  // ignores it (SpyGlass SYNTH_89, waived with this justification).
  logic [1:0] r_q = 2'b00;
  (* ASYNC_REG = "TRUE" *) logic [1:0] c1_q, c_q;    // peer view of r_q
  logic [1:0] p_q = 2'b00;                           // peer stepping state
  (* ASYNC_REG = "TRUE" *) logic [1:0] a1_q, a_q;    // requester view of c_q
  wire logic r_is_req = r_q[0] ^ r_q[1];

  // Plain always: r_q and p_q carry a declaration value.
  always @(posedge req_clk) begin
    if (r_is_req != !req_freeze_n)
      r_q <= {r_q[0], ~r_q[1]};                      // next Gray step
    {a_q, a1_q} <= {a1_q, p_q};
  end
  always @(posedge peer_clk) begin
    {c_q, c1_q} <= {c1_q, r_q};
    if (p_q != c_q)
      p_q <= {p_q[0], ~p_q[1]};                      // one Gray step
  end

  assign peer_hold = p_q[0] ^ p_q[1];
  assign ack = r_is_req && (a_q == r_q);
endmodule

`default_nettype wire
