`timescale 1ps/1fs
`default_nettype none

// Ideal observation model. Parallel capture uses the common word clock and
// emits bit zero first, with all four serial lanes sharing the same UI.
module thermo5_rf_serializer_model (
  input wire logic clk, rst_n, payload,
  input wire logic [255:0] parallel_data,
  output logic [3:0] serial_data,
  output logic serial_payload, sample_toggle,
  output int bit_index
);
  logic [255:0] captured;
  initial sample_toggle = 0;
  always @(posedge clk) begin
    if (rst_n) begin
      captured = parallel_data;
      serial_payload = payload;
      for (int bit_number = 0; bit_number < 64; bit_number++) begin
        if (!rst_n) break;
        bit_index = bit_number;
        for (int lane = 0; lane < 4; lane++)
          serial_data[lane] = captured[64*lane + bit_number];
        sample_toggle = ~sample_toggle;
        // End slightly before the next digital word edge at this precision.
        #71.428;
      end
    end
  end
endmodule

`default_nettype wire
