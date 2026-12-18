`timescale 1ns/1ps
module tb_gate2 #(parameter int ARCH=1, ORDER=1, STEP=7168);
  localparam int DSM=0, BOARD=1;
  logic core_clk=0, src_clk=0, ps_reset_n=0, locked=0;
  always #(32.0/7.0) core_clk = ~core_clk;
  always #8 src_clk = ~src_clk;
  wire system_n, core_bus_n, source_bus_n, src_data_n;
  logic [11:0] awaddr [0:1];
  logic awvalid [0:1];
  wire awready [0:1];
  logic [31:0] wdata [0:1];
  logic [3:0] wstrb [0:1];
  logic wvalid [0:1];
  wire wready [0:1];
  wire [1:0] bresp [0:1];
  wire bvalid [0:1];
  logic bready [0:1];
  logic [11:0] araddr [0:1];
  logic arvalid [0:1];
  wire arready [0:1];
  wire [31:0] rdata [0:1];
  wire [1:0] rresp [0:1];
  wire rvalid [0:1];
  logic rready [0:1];
  logic [511:0] dma_data = 0;
  logic [63:0] dma_keep = '1;
  logic dma_valid=0, dma_last=0, dma_error_irq=0;
  wire dma_ready, pa_fire, stream_valid, stream_ready, stream_last;
  wire [255:0] pa_word;
  wire [3:0] pa_valid;
  logic [447:0] stimulus [0:63];
  logic [255:0] captured [0:511];
  int count=0;
  int fd;
  thermo5_gate2_logic #(.ARCH(ARCH), .ORDER(ORDER), .STEP(STEP), .STAGE_W(7)) dut (
    .core_clk(core_clk), .src_clk(src_clk), .ps_reset_n(ps_reset_n), .locked(locked),
    .system_n(system_n), .core_bus_n(core_bus_n), .source_bus_n(source_bus_n), .src_data_n(src_data_n),
    .dsm_awaddr(awaddr[0]),
    .dsm_awvalid(awvalid[0]),
    .dsm_awready(awready[0]),
    .dsm_wdata(wdata[0]),
    .dsm_wstrb(wstrb[0]),
    .dsm_wvalid(wvalid[0]),
    .dsm_wready(wready[0]),
    .dsm_bresp(bresp[0]),
    .dsm_bvalid(bvalid[0]),
    .dsm_bready(bready[0]),
    .dsm_araddr(araddr[0]),
    .dsm_arvalid(arvalid[0]),
    .dsm_arready(arready[0]),
    .dsm_rdata(rdata[0]),
    .dsm_rresp(rresp[0]),
    .dsm_rvalid(rvalid[0]),
    .dsm_rready(rready[0]),
    .board_awaddr(awaddr[1]),
    .board_awvalid(awvalid[1]),
    .board_awready(awready[1]),
    .board_wdata(wdata[1]),
    .board_wstrb(wstrb[1]),
    .board_wvalid(wvalid[1]),
    .board_wready(wready[1]),
    .board_bresp(bresp[1]),
    .board_bvalid(bvalid[1]),
    .board_bready(bready[1]),
    .board_araddr(araddr[1]),
    .board_arvalid(arvalid[1]),
    .board_arready(arready[1]),
    .board_rdata(rdata[1]),
    .board_rresp(rresp[1]),
    .board_rvalid(rvalid[1]),
    .board_rready(rready[1]),
    .dma_data(dma_data), .dma_keep(dma_keep), .dma_valid(dma_valid), .dma_last(dma_last),
    .dma_error_irq(dma_error_irq), .dma_ready(dma_ready),
    .pa_word(pa_word), .pa_valid(pa_valid), .pa_fire(pa_fire),
    .stream_valid(stream_valid), .stream_ready(stream_ready), .stream_last(stream_last)
  );
  always @(posedge core_clk) if (pa_fire) begin
    captured[count] = pa_word;
    count++;
  end

  task automatic axwrite(input int bus, input logic [11:0] addr, input logic [31:0] data);
    @(negedge core_clk);
    awaddr[bus]=addr; awvalid[bus]=1;
    do @(posedge core_clk); while (!awready[bus]);
    @(negedge core_clk); awvalid[bus]=0;
    // Exercise independent AW/W acceptance.
    @(negedge core_clk); wdata[bus]=data; wvalid[bus]=1;
    do @(posedge core_clk); while (!wready[bus]);
    @(negedge core_clk); wvalid[bus]=0;
    do @(posedge core_clk); while (!bvalid[bus]);
    if (bresp[bus] != 0) $fatal(1,"Write response bus=%d offset=%h",bus,addr);
    @(negedge core_clk); bready[bus]=1;
    @(negedge core_clk); bready[bus]=0;
  endtask

  task automatic axread(input int bus, input logic [11:0] addr, output logic [31:0] data);
    @(negedge core_clk);
    araddr[bus]=addr; arvalid[bus]=1;
    do @(posedge core_clk); while (arready[bus] !== 1'b1);
    @(negedge core_clk); arvalid[bus]=0;
    do @(posedge core_clk); while (rvalid[bus] !== 1'b1);
    if (rresp[bus] != 0) $fatal(1,"Read response bus=%d offset=%h",bus,addr);
    data=rdata[bus];
    @(negedge core_clk); rready[bus]=1;
    @(negedge core_clk); rready[bus]=0;
  endtask

  task automatic wait_reg(input int bus, input logic [11:0] addr,
                         input logic [31:0] mask, expected);
    logic [31:0] data;
    for (int n=0; n<400; n++) begin
      axread(bus,addr,data);
      if ((data & mask) == expected) return;
    end
    $fatal(1,"Poll timeout bus=%0d addr=%h value=%h mask=%h expected=%h",bus,addr,data,mask,expected);
  endtask

  task automatic dma_beat(input logic [511:0] data, input logic [63:0] keep, input bit tail);
    @(negedge src_clk);
    dma_data=data; dma_keep=keep; dma_last=tail; dma_valid=1;
    do @(posedge src_clk); while (!dma_ready);
    @(negedge src_clk); dma_valid=0; dma_last=0;
  endtask

  task automatic packet(input int base, input logic [15:0] frame_gain);
    for(int n=0;n<32;n++)
      dma_beat({47'b0,(n==0),frame_gain,stimulus[base+n]}, '1, n==31);
    wait_reg(BOARD,12'h014,32'h2,32'h2);
  endtask

  task automatic compare_capture(input string scenario, input int base, input int words);
    for(int n=0;n<words;n++)
      $fdisplay(fd,"%s,%0d,%064h",scenario,n,captured[base+n]);
  endtask

  task automatic drain(input int end_count, input bit stall);
    logic [31:0] data;
    axwrite(BOARD,12'h018,stall ? 9 : 1);
    axwrite(DSM,12'h000,1);
    wait_reg(DSM,12'h004,32'h8,32'h8);
    if (stall) axwrite(BOARD,12'h018,1);
    // STOP takes effect at the staged descriptor's TLAST.
    axwrite(DSM,12'h000,0);
    wait_reg(DSM,12'h004,32'h18,0);
    wait_reg(BOARD,12'h010,32'hffffffff,32'(end_count));
    wait_reg(BOARD,12'h004,32'hffffffff,0);
    axwrite(BOARD,12'h018,0);
  endtask

`ifdef GATE2_DPI
  import "DPI-C" context task gate2_tx_run(output int status);
  export "DPI-C" task gate2_mmio_read;
  export "DPI-C" task gate2_mmio_write;
  export "DPI-C" task gate2_stage_packet;

  task automatic gate2_mmio_read(input int address, output int data);
    logic [31:0] result;
    axread(address[16] ? BOARD : DSM, address[11:0], result);
    data = int'(result);
  endtask

  task automatic gate2_mmio_write(input int address, data);
    axwrite(address[16] ? BOARD : DSM, address[11:0], 32'(data));
  endtask

  task automatic gate2_stage_packet;
    for (int beat=0;beat<128;beat++) begin
      dma_beat({47'b0,(beat==0 || beat==64),((beat<64) ? 16'h4000 : 16'h3800),
                stimulus[(beat<64 ? 32 : 0) + beat % 32]}, '1, beat==127);
    end
    wait_reg(BOARD,12'h014,32'h2,32'h2);
  endtask
`endif

  initial begin
    fd=$fopen("soc_capture.csv","w");
    $readmemh("stimulus.mem",stimulus);
    for(int i=0;i<2;i++) begin
      awvalid[i]=0; wvalid[i]=0; bready[i]=0; arvalid[i]=0; rready[i]=0;
      awaddr[i]=0; araddr[i]=0; wdata[i]=0; wstrb[i]='1;
    end
    repeat (10) @(negedge core_clk);
    ps_reset_n=1; locked=1;
    wait(core_bus_n);
    $display("GATE2_BFM bus reset released at %t", $time);
    wait_reg(BOARD,12'h000,32'hffffffff,32'h47415432);
    wait_reg(BOARD,12'h014,32'h1,32'h1);
    wait_reg(DSM,12'h00c,32'hffffffff,32'h54483501);
`ifdef GATE2_DPI
    begin
      int status;
      gate2_tx_run(status);
      if (status != 0) $fatal(1,"C tx_basic failed rc=%0d",status);
      compare_capture("software_commit",0,224);
      $fclose(fd);
      $display("GATE2_DPI_PASS SKU=%0d",ARCH);
      $finish;
    end
`endif
    $display("GATE2_BFM loading first descriptor at %t", $time);
    packet(32,16'h4000);
    wait_reg(BOARD,12'h00c,32'hffffffff,0);
    $display("GATE2_BFM starting first descriptor at %t", $time);
    drain(56,1);
    compare_capture("backpressure",0,56);
    packet(0,16'h4000);
    drain(112,0);
    compare_capture("restart",56,56);

    // Drive malformed TKEEP and DMA fault indication through hardware ports.
    dma_beat({47'b0,1'b1,16'h4000,stimulus[0]},64'h7fff_ffff_ffff_ffff,0);
    @(negedge core_clk); dma_error_irq=1;
    wait_reg(BOARD,12'h004,32'h18,32'h18);
    @(negedge core_clk); dma_error_irq=0;
    axwrite(BOARD,12'h01c,1);
    wait_reg(BOARD,12'h008,32'hffffffff,1);
    wait_reg(BOARD,12'h014,32'h1,1);
    wait_reg(BOARD,12'h004,32'hffffffff,0);
    wait_reg(BOARD,12'h010,32'hffffffff,0);

    packet(32,16'h4000);
    drain(56,0);
    compare_capture("reset",112,56);
    wait_reg(BOARD,12'h020,32'hff,56);
    axwrite(BOARD,12'h024,0);
    wait_reg(BOARD,12'h040,32'hffffffff,captured[112][31:0]);

    axwrite(BOARD,12'h01c,1);
    wait_reg(BOARD,12'h008,32'hffffffff,2);
    wait_reg(BOARD,12'h014,32'h1,1);
    for (int beat=0;beat<64;beat++) begin
      dma_beat({47'b0,(beat==0 || beat==32),((beat<32) ? 16'h4000 : 16'h3800),
                stimulus[beat ^ 32]}, '1, beat==63);
    end
    wait_reg(BOARD,12'h014,32'h2,32'h2);
    axwrite(BOARD,12'h018,1);
    axwrite(DSM,12'h000,1);
    wait_reg(DSM,12'h004,32'h8,32'h8);
    // Change the shadow coefficient while RUN is active, and commit at frame 2.
    axwrite(DSM,12'h010,32'h3800);
    axwrite(DSM,12'h000,3);
    wait_reg(DSM,12'h004,32'h3,32'h2);
    axwrite(DSM,12'h000,0);
    wait_reg(DSM,12'h004,32'h18,0);
    wait_reg(BOARD,12'h010,32'hffffffff,112);
    wait_reg(BOARD,12'h004,32'hffffffff,0);
    compare_capture("runtime_commit",168,112);

    axwrite(BOARD,12'h018,0);
    packet(0,16'h4000);
    axwrite(BOARD,12'h018,1);
    axwrite(DSM,12'h000,1);
    wait_reg(BOARD,12'h004,32'h1,1);
    axwrite(BOARD,12'h01c,1);
    wait_reg(BOARD,12'h008,32'hffffffff,3);
    wait_reg(BOARD,12'h014,32'h1,1);
    wait_reg(BOARD,12'h004,32'hffffffff,0);

    packet(0,16'h4000);
    axwrite(BOARD,12'h018,1);
    axwrite(DSM,12'h000,1);
    repeat (4) begin
      do @(posedge src_clk); while (!(stream_valid && stream_ready));
    end
    #1 ps_reset_n=0;
    #1;
    if (system_n !== 0 || src_data_n !== 0 || core_bus_n !== 0)
      $fatal(1,"PS reset did not assert the common epoch asynchronously");
    repeat (10) @(negedge core_clk);
    ps_reset_n=1;
    wait(core_bus_n);
    wait_reg(BOARD,12'h014,32'h1,1);
    wait_reg(BOARD,12'h008,32'hffffffff,0);
    wait_reg(BOARD,12'h004,32'hffffffff,0);
    wait_reg(BOARD,12'h010,32'hffffffff,0);

    $fclose(fd);
    $display("GATE2_BFM_PASS SKU=%0d captured=%0d",ARCH,count);
    $finish;
  end
  initial #500000 $fatal(1,"SoC watchdog expired bus=%b data=%b, AR=%b/%b R=%b/%b (board), pa_count=%0d",
                        core_bus_n, system_n, arvalid[BOARD], arready[BOARD], rvalid[BOARD], rready[BOARD], count);
endmodule
