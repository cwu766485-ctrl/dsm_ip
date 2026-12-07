`timescale 1ns/1ps
`default_nettype none

// Check the exact read-side empty flag used by the UVM occupancy sampler.
// The software driver issues RUN after its own successful idle STATUS read.
module thermo5_v18_restart_bin_checks (
  input wire axil_clk, rst_n, restart_write, fifo_empty
);
  a_restart_write_samples_empty_fifo: assert property (@(posedge axil_clk)
    disable iff (!rst_n) restart_write |-> fifo_empty);
  c_restart_write_samples_empty_fifo: cover property (@(posedge axil_clk)
    disable iff (!rst_n) restart_write && fifo_empty);
endmodule

bind thermo5_v18_restart_harness thermo5_v18_restart_bin_checks occupancy_bins (
  .axil_clk(axil_clk), .rst_n(rst_n),
  .restart_write(restart_request && dut.u_cfg.write_fire),
  .fifo_empty(dut.u_cdc.fifo_rd_empty)
);

`default_nettype wire
