`timescale 1ns/1ps
`default_nettype none

// Sample the same edge and fields as reset_mailbox_cg. The assertion
// samples the pre-reset values, so it deliberately has no reset disable.
module thermo5_v18_mailbox_reset_bin_checks (
  input wire core_rst_n, pending, request, ack
);
  a_reset_sample_pending_requires_request: assert property (@(negedge core_rst_n)
    pending |-> request);
  a_reset_sample_pending_excludes_ack: assert property (@(negedge core_rst_n)
    pending |-> !ack);
  c_reset_sample_pending_request: cover property (@(negedge core_rst_n)
    pending && request && !ack);
  c_reset_sample_pending_idle: cover property (@(negedge core_rst_n)
    pending && !request && !ack);
endmodule

bind thermo5_v18_mailbox_reset_harness
  thermo5_v18_mailbox_reset_bin_checks reset_bins (
    .core_rst_n(core_rst_n), .pending(pending), .request(request), .ack(ack)
  );

// The accepted PA monitor reverses the same Fs/4 polarity and computes
// this weighted level from the physical four planes.
module thermo5_v18_encoder_bin_checks (
  input wire clk, rst_n, out_ready, out_valid,
  input wire [63:0] out_pa_data [0:3]
);
  for (genvar pos=0; pos<64; pos++) begin : g_symbol
    localparam bit NEGATED = (pos%4 == 1 || pos%4 == 2);
    wire [3:0] code = {out_pa_data[3][pos], out_pa_data[2][pos],
                       out_pa_data[1][pos], out_pa_data[0][pos]} ^ {4{NEGATED}};
    wire signed [31:0] level = -3*int'(code[0])-int'(code[1])+
                                int'(code[2])+3*int'(code[3]);
    a_accepted_symbol_matches_codebook: assert property (@(posedge clk)
      disable iff (!rst_n) out_valid && out_ready |->
      ((code == 4'b0001 && level == -3) || (code == 4'b0010 && level == -1) ||
       (code == 4'b0100 && level == 1) || (code == 4'b1000 && level == 3)));
  end
endmodule

bind thermo5_v18_mash11_encoder_harness
  thermo5_v18_encoder_bin_checks accepted_bins (.*);

`default_nettype wire
