`timescale 1ns/1ps
module tb_dma_decode_error;
    logic clk = 0;
    always #5 clk = ~clk;
    logic reset_n = 0, arvalid = 0, rready = 0;
    logic [7:0] len = 0;
    wire arready, rvalid, rlast;
    wire [511:0] rdata;
    wire [1:0] rresp;
    dma_decode_error dut(
        .aclk(clk), .aresetn(reset_n), .s_axi_araddr(32'h90000000),
        .s_axi_arlen(len), .s_axi_arsize(3'd6), .s_axi_arburst(2'b01),
        .s_axi_arvalid(arvalid), .s_axi_arready(arready), .s_axi_rdata(rdata),
        .s_axi_rresp(rresp), .s_axi_rlast(rlast), .s_axi_rvalid(rvalid),
        .s_axi_rready(rready)
    );

    task automatic address(input int unsigned beats);
        @(negedge clk);
        if (!arready) $fatal(1, "Expected idle address channel");
        len = 8'(beats - 1);
        arvalid = 1;
        @(negedge clk);
        arvalid = 0;
    endtask

    task automatic burst(input int unsigned beats);
        address(beats);
        for (int i = 0; i < beats; i++) begin
            for (int stall = 0; stall < i % 3; stall++) begin
                if (!rvalid || rdata !== 0 || rresp != 3 || rlast != (i == beats - 1) || arready)
                    $fatal(1, "Response must hold through backpressure at beat %0d", i);
                @(negedge clk);
            end
            if (!rvalid || rdata !== 0 || rresp != 3 || rlast != (i == beats - 1) || arready)
                $fatal(1, "Invalid DECERR response at beat %0d", i);
            rready = 1;
            @(negedge clk);
            rready = 0;
        end
        if (rvalid || !arready) $fatal(1, "Burst did not retire");
    endtask

    initial begin
        repeat (2) @(negedge clk);
        reset_n = 1;
        @(negedge clk);
        burst(1);
        burst(2);
        burst(16);
        burst(256);
        address(8);
        reset_n = 0;
        @(negedge clk);
        if (rvalid || arready) $fatal(1, "Reset did not clear outstanding error");
        reset_n = 1;
        @(negedge clk);
        burst(4);
        $display("DMA_DECERR_DIRECTED_PASS");
        $finish;
    end
    initial #30000 $fatal(1, "DMA DECERR test timeout");
endmodule
