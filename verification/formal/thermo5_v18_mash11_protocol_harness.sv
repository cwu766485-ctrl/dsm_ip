`timescale 1ns/1ps
`default_nettype none

module thermo5_v18_mash11_protocol_harness (
  input wire clk,
  input wire formal_reset_n,
  input wire reset_request,
  input wire in_valid,
  input wire signed [511:0] in_i_vec,
  input wire signed [511:0] in_q_vec,
  input wire [3:0] pa_ready
);
  wire rst_n = formal_reset_n && !reset_request;
  wire in_ready;
  wire [3:0] pa_valid;
  wire [63:0] pa_data [0:3];

  tid32_mash11_weighted_pa_tx #(.W(16), .CHANNELS(32)) dut (.*);

  wire accept = in_valid && in_ready;
  wire retire = (&pa_valid) && (&pa_ready);
  logic [5:0] balance;
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      balance <= '0;
    else begin
      case ({accept, retire})
        2'b10: balance <= balance + 6'd1;
        2'b01: balance <= balance - 6'd1;
        default: ;
      endcase
    end
  end

  default clocking cb @(posedge clk); endclocking

  // Start each checked epoch with a sampled reset. The request also allows
  // an in-flight reset after the tool's initialization reset is released.
  logic sampled;
  always_ff @(posedge clk or negedge formal_reset_n) begin
    if (!formal_reset_n)
      sampled <= 1'b0;
    else
      sampled <= 1'b1;
  end
  env_initial_reset: assume property (!sampled |-> reset_request);

  a_valid_lockstep: assert property (disable iff (!rst_n) pa_valid == {4{pa_valid[0]}});
  a_valid_hold: assert property (disable iff (!rst_n)
    pa_valid[0] && !(&pa_ready) |=> pa_valid[0]);
  a_no_unaccepted_retire: assert property (disable iff (!rst_n) retire |-> balance != 0);
  a_credits_conserved: assert property (disable iff (!rst_n) balance == dut.reserved_slots);
  a_capacity_bounded: assert property (disable iff (!rst_n) balance <= 6'd17);
  a_no_fifo_overwrite: assert property (disable iff (!rst_n)
    dut.fifo_push && !dut.fifo_pop |-> dut.fifo_count_q < 16);
  a_core_accepts_issued_word: assert property (disable iff (!rst_n)
    accept |-> dut.u_mash_core.in_ready);
  a_reset_clears_valid: assert property (!rst_n |=> !pa_valid[0]);

  for (genvar plane = 0; plane < 4; plane++) begin : g_hold
    a_payload_hold: assert property (disable iff (!rst_n)
      pa_valid[0] && !(&pa_ready) |=> $stable(pa_data[plane]));
  end

  c_accept: cover property (disable iff (!rst_n) accept);
  c_inflight_reset: cover property (pa_valid[0] ##1 reset_request ##1 !pa_valid[0]);
  c_partial_ready_then_retire: cover property (disable iff (!rst_n)
    pa_valid[0] && pa_ready == 4'b0111 ##1 retire);
  c_full_then_reopen: cover property (disable iff (!rst_n)
    !in_ready && retire ##1 in_ready);
endmodule

`default_nettype wire
