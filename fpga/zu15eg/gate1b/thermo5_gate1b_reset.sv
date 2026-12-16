`timescale 1ns/1ps
module thermo5_gate1b_reset (
  input wire core_clk, locked, release_reset,
  output logic reset_n = 1'b0
);
  wire qualified_lock;
  dsm_reset_sync lock_reset (core_clk, locked, qualified_lock);

  // VIO drives release_reset on core_clk. Register the common epoch so
  // the local reset synchronizers receive one glitch-free reset source.
  // Lock loss asserts the epoch without any running destination clock.
  always_ff @(posedge core_clk or negedge qualified_lock)
    if (!qualified_lock) reset_n <= 1'b0;
    else reset_n <= release_reset;
endmodule
