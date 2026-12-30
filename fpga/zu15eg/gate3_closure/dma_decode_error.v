`timescale 1ns/1ps
// AXI4 read-only target for all MM2S addresses outside the physical DDR window.
// Accept one burst at a time and return DECERR for every beat, including RLAST.
module dma_decode_error (
    (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME aclk, ASSOCIATED_BUSIF S_AXI, ASSOCIATED_RESET aresetn" *)
    input wire aclk,
    (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME aresetn, POLARITY ACTIVE_LOW" *)
    input wire aresetn,
    (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME S_AXI, PROTOCOL AXI4, READ_WRITE_MODE READ_ONLY, ADDR_WIDTH 32, DATA_WIDTH 512, HAS_BURST 1" *)
    input wire [31:0] s_axi_araddr,
    input wire [7:0] s_axi_arlen,
    input wire [2:0] s_axi_arsize,
    input wire [1:0] s_axi_arburst,
    input wire s_axi_arvalid,
    output wire s_axi_arready,
    output wire [511:0] s_axi_rdata,
    output wire [1:0] s_axi_rresp,
    output wire s_axi_rlast,
    output reg s_axi_rvalid,
    input wire s_axi_rready
);
    reg [7:0] remaining;
    assign s_axi_arready = aresetn && !s_axi_rvalid;
    assign s_axi_rdata = 512'b0;
    assign s_axi_rresp = 2'b11;
    assign s_axi_rlast = s_axi_rvalid && remaining == 0;

    always @(posedge aclk) begin
        if (!aresetn) begin
            s_axi_rvalid <= 0;
            remaining <= 0;
        end else if (s_axi_arvalid && s_axi_arready) begin
            s_axi_rvalid <= 1;
            remaining <= s_axi_arlen;
        end else if (s_axi_rvalid && s_axi_rready) begin
            if (s_axi_rlast)
                s_axi_rvalid <= 0;
            else
                remaining <= remaining - 1'b1;
        end
    end
endmodule
