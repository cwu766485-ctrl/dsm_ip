`timescale 1ns/1ps
module tb_gate2_soc #(parameter int ARCH=1, ORDER=1, STEP=7168);
  localparam logic [39:0] DSM=40'ha0000000, BOARD=40'ha0010000, DMA=40'ha0020000;
  localparam logic [39:0] RAM=40'h01000000;
  logic refclk=0;
  always #2.5 refclk=~refclk;
  logic [447:0] stimulus[0:63];
  logic [255:0] monitor_words[0:255];
  int monitor_count = 0;
  thermo5_gate2_top #(.ARCH(ARCH), .ORDER(ORDER), .STEP(STEP)) dut (
    .refclk_p(refclk), .refclk_n(!refclk)
  );
  // DS941 public PS-VIP APIs. No DSM internals are used to operate this bench.
  `define PS dut.fabric.ps.inst

  // Independent ILA-equivalent monitor. Also cross-check the first and last
  // captured words through the actual Board Status MMIO readback port.
  always @(posedge dut.core_clk) if (dut.pa_fire) begin
    monitor_words[monitor_count] = dut.pa_word;
    monitor_count++;
  end

`ifdef GATE2_VIP_TRACE
  always @(posedge dut.core_clk) begin
    if (dut.board_arvalid && dut.board_arready)
      $display("GATE2_BOARD_AR %h", dut.board_araddr);
    if (dut.dsm_arvalid && dut.dsm_arready)
      $display("GATE2_DSM_AR %h", dut.dsm_araddr);
    if (dut.board_rvalid && dut.board_rready)
      $display("GATE2_BOARD_R %h %h", dut.board_rresp, dut.board_rdata);
  end
`endif

  task automatic wr(input logic [39:0] addr, input logic [31:0] value);
    logic [1:0] response;
    `PS.write_data(addr, 4, 1024'(value), response);
    if (response !== 0) $fatal(1,"PS write error %h = %b",addr,response);
  endtask

  task automatic rd(input logic [39:0] addr, output logic [31:0] value);
    logic [1023:0] data;
    logic [1:0] response;
    `PS.read_data(addr, 4, data, response);
    if (response !== 0) $fatal(1,"PS read error %h = %b",addr,response);
    value=data[31:0];
  endtask

  task automatic poll(input logic [39:0] addr, input logic [31:0] mask, expected);
    logic [31:0] value;
    bit matched = 0;
    for(int count=0;count<500 && !matched;count++) begin
      rd(addr,value);
      matched = (value & mask) === expected;
    end
    if (!matched)
      $fatal(1,"PS poll timeout %h = %h (mask=%h expected=%h)",addr,value,mask,expected);
  endtask

  task automatic load_packet(input int first);
    for (int beat=0;beat<32;beat++)
      `PS.write_mem({47'b0,(beat==0),16'h4000,stimulus[first+beat]}, RAM + 40'(64*beat), 64);
    wr(DMA,32'h4001);
    wr(DMA+40'h18,RAM[31:0]);
    wr(DMA+40'h28,32*64);
    poll(DMA+4,32'h2,32'h2);
    poll(BOARD+40'h14,32'h2,32'h2);
  endtask

  task automatic run_packet(input int words);
    wr(BOARD+40'h18,1);
    wr(DSM,1);
    #170;
    wr(DSM,0);
    poll(DSM+4,32'h18,0);
    poll(BOARD+40'h10,32'hffffffff,32'(words));
    poll(BOARD+4,32'hffffffff,0);
    wr(BOARD+40'h18,0);
  endtask

  task automatic capture(input int fd, input string name, input int start, input int monitor_start);
    logic [255:0] data;
    logic [31:0] lane;
    for (int sample=0;sample<56;sample++) begin
      if (sample == 0 || sample == 55) begin
        wr(BOARD+40'h24,32'(start+sample));
        for (int word=0;word<8;word++) begin
          rd(BOARD+40'h40+40'(word*4),lane);
          data[32*word +: 32]=lane;
        end
        if (data !== monitor_words[monitor_start+sample])
          $fatal(1,"MMIO capture differs from PA monitor at word %d",sample);
      end
      $fdisplay(fd,"%s,%0d,%064h",name,sample,monitor_words[monitor_start+sample]);
    end
    $display("GATE2_PS_VIP capture %s complete", name);
  endtask

  initial begin
    int fd;
    logic [31:0] dma_status, board_faults;
    fd=$fopen("soc_capture.csv","w");
    $readmemh("stimulus.mem",stimulus);
    `PS.por_srstb_reset(0);
    #200;
    `PS.por_srstb_reset(1);
    `PS.fpga_soft_reset(0);
    #15000;
    poll(BOARD,32'hffffffff,32'h47415432);
    poll(BOARD+40'h14,1,1);
    poll(DSM+40'h0c,32'hffffffff,32'h54483501);
    $display("GATE2_PS_VIP register transport ready");
    load_packet(32);
    run_packet(56);
    capture(fd,"backpressure",0,0);
    load_packet(0);
    run_packet(112);
    capture(fd,"restart",56,56);

    // An unmapped MM2S address causes a slave response error in the PS VIP.
    wr(DMA+40'h18,32'h90000000);
    wr(DMA+40'h28,64);
    #3000;
    rd(DMA+4,dma_status);
    $display("GATE2_PS_VIP DMA error status %08h", dma_status);
    if ((dma_status & 32'h70) !== 32'h20) $fatal(1,"Expected DMA slave error");
    rd(BOARD+4,board_faults);
    $display("GATE2_PS_VIP board fault status %08h", board_faults);
    if ((board_faults & 32'h10) !== 32'h10) $fatal(1,"Missing DMA error indication");
    wr(DMA,4);
    poll(DMA,4,0);
    wr(BOARD+40'h1c,1);
    poll(BOARD+8,32'hffffffff,1);
    poll(BOARD+40'h14,1,1);
    poll(BOARD+4,32'hffffffff,0);
    load_packet(32);
    run_packet(56);
    capture(fd,"reset",0,112);
    $fclose(fd);
    $display("GATE2_PS_VIP_PASS SKU=%0d",ARCH);
    $finish;
  end
  initial #2000000 $fatal(1,"PS VIP watchdog expired");
  `undef PS
endmodule
