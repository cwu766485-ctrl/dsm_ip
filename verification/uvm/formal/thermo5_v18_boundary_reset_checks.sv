`timescale 1ns/1ps
`default_nettype none

module thermo5_v18_boundary_reset_checks (
  input wire core_clk,
  input wire axil_n, source_n, core_n,
  input wire mute_request, payload
);
  a_core_reset_mutes_boundary: assert property (@(posedge core_clk)
    !core_n |-> mute_request && !payload);
  c_reset_then_release: cover property (@(posedge core_clk)
    !axil_n && !source_n && !core_n ##[1:8] axil_n && source_n && core_n);
  c_boundary_permits_axil_only_reset: cover property (@(posedge core_clk)
    !axil_n && source_n && core_n);
endmodule

bind thermo5_asic_tx_top thermo5_v18_boundary_reset_checks boundary_reset (
  .core_clk(core_clk),
  .axil_n(s_axil_aresetn), .source_n(s_axis_aresetn), .core_n(core_aresetn),
  .mute_request(rf_mute_request), .payload(rf_payload)
);

`default_nettype wire
