`timescale 1ns/1ps
module thermo5_gate2_status (
  input wire clk, reset_n,
  input wire [11:0] awaddr, araddr,
  input wire awvalid, wvalid, bready, arvalid, rready,
  input wire [31:0] wdata,
  input wire [3:0] wstrb,
  output wire awready, wready, arready,
  output logic bvalid, rvalid,
  output logic [1:0] bresp, rresp,
  output logic [31:0] rdata,
  input wire [31:0] faults, epoch, inputs, outputs, status_bits,
  input wire [7:0] capture_count,
  input wire [255:0] capture_data,
  output logic [6:0] capture_addr,
  output logic [3:0] source_control,
  output logic reset_request
);
  logic have_aw, have_w;
  logic [11:0] address;
  logic [31:0] data;
  logic [3:0] strobes;
  assign awready = reset_n && !have_aw && !bvalid;
  assign wready = reset_n && !have_w && !bvalid;
  assign arready = reset_n && !rvalid;

  always_ff @(posedge clk) begin
    if (!reset_n) begin
      have_aw <= 0;
      have_w <= 0;
      bvalid <= 0;
      rvalid <= 0;
      bresp <= 0;
      rresp <= 0;
      rdata <= 0;
      source_control <= 0;
      capture_addr <= 0;
      reset_request <= 0;
    end else begin
      reset_request <= 0;
      if (awvalid && awready) begin
        address <= awaddr;
        have_aw <= 1;
      end
      if (wvalid && wready) begin
        data <= wdata;
        strobes <= wstrb;
        have_w <= 1;
      end
      if (bvalid && bready) bvalid <= 0;
      if (have_aw && have_w) begin
        have_aw <= 0;
        have_w <= 0;
        bvalid <= 1;
        bresp <= 0;
        case (address)
          12'h018: if (strobes[0]) source_control <= data[3:0];
          12'h01c: if (strobes[0] && data[0]) begin
            reset_request <= 1;
            source_control <= 0;
          end
          12'h024: if (strobes[0]) capture_addr <= data[6:0];
          default: bresp <= 2'b10;
        endcase
      end
      if (rvalid && rready) rvalid <= 0;
      if (arvalid && arready) begin
        rvalid <= 1;
        rresp <= 0;
        case (araddr)
          12'h000: rdata <= 32'h47415432;
          12'h004: rdata <= faults;
          12'h008: rdata <= epoch;
          12'h00c: rdata <= inputs;
          12'h010: rdata <= outputs;
          12'h014: rdata <= status_bits;
          12'h018: rdata <= {28'b0, source_control};
          12'h020: rdata <= {24'b0, capture_count};
          12'h024: rdata <= {25'b0, capture_addr};
          12'h040, 12'h044, 12'h048, 12'h04c, 12'h050, 12'h054, 12'h058, 12'h05c:
            rdata <= capture_data[32*araddr[4:2] +: 32];
          default: begin rdata <= 0; rresp <= 2'b10; end
        endcase
      end
    end
  end
endmodule
