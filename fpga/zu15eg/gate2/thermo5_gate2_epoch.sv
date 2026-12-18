`timescale 1ns/1ps
module thermo5_gate2_epoch (
  input wire core_clk, src_clk, ps_reset_n, locked, reset_request,
  output logic system_n = 1'b0,
  output wire core_bus_n, source_bus_n,
  output logic [31:0] epoch
);
  wire qualified_lock;
  logic [3:0] guard;
  // These two asynchronous parent reset sources are both required for
  // operation. Either can assert the epoch; release is core-synchronized.
  wire parents_ready = locked && ps_reset_n;
  dsm_reset_sync parent_epoch (core_clk, parents_ready, qualified_lock);
  dsm_reset_sync core_bus_reset (core_clk, qualified_lock, core_bus_n);
  dsm_reset_sync source_bus_reset (src_clk, qualified_lock, source_bus_n);

  // A software reset flushes the device while the AXI responses remain live.
  // A PS reset or clock loss starts a new supervisor session.
  always_ff @(posedge core_clk) begin
    if (!core_bus_n) begin
      guard <= 4'hf;
      epoch <= 0;
    end else if (reset_request) begin
      guard <= 4'hf;
      epoch <= epoch + 1'b1;
    end else if (guard != 0) guard <= guard - 1'b1;
  end
  always_ff @(posedge core_clk or negedge qualified_lock)
    if (!qualified_lock) system_n <= 0;
    else system_n <= core_bus_n && guard == 0 && !reset_request;
endmodule
