`timescale 1ns/1ps
`default_nettype none

module thermo5_v18_mailbox_reset_replay;
  bit axil_clk, core_clk;
  logic axil_rst_n = 1;
  logic core_rst_n = 1;
  logic commit = 0;
  logic boundary = 0;
  logic [7:0] address;
  logic [31:0] data;
  always #5 axil_clk = !axil_clk;
  always #2.286 core_clk = !core_clk;

  thermo5_axil_cfg_coverage_harness cfg (
    .axil_clk(axil_clk), .axil_rst_n(axil_rst_n),
    .core_clk(core_clk), .core_rst_n(core_rst_n),
    .awaddr(address), .awvalid(commit), .wdata(data), .wstrb(4'hf),
    .wvalid(commit), .bready(1'b1), .araddr(8'h00), .arvalid(1'b0),
    .rready(1'b1), .dpd_config_boundary(boundary)
  );

  task automatic write_register(input logic [7:0] reg_addr, input logic [31:0] value);
    @(negedge axil_clk);
    address = reg_addr;
    data = value;
    commit = 1;
    @(posedge axil_clk);
    if (!cfg.awready || !cfg.wready) $fatal(1, "CONTROL write was not accepted");
    @(negedge axil_clk);
    commit = 0;
    if (!cfg.bvalid || cfg.bresp != 0) $fatal(1, "Register write response was not OKAY");
  endtask

  task automatic issue_commit;
    write_register(8'h10,32'h3000);
    write_register(8'h00,32'h2);
    wait (cfg.dut.cfg_pending_valid && cfg.dut.cfg_req_sync2);
  endtask

  task automatic check_mailbox(input bit request, pending, ack);
    if ({cfg.dut.cfg_req_sync2, cfg.dut.cfg_pending_valid, cfg.dut.cfg_ack_core}
        !== {request, pending, ack})
      $fatal(1, "Mailbox state differs at t=%0t", $time);
    $display("MAILBOX t=%0t axil_rst_n=%b core_rst_n=%b source_request=%b request=%b pending=%b ack=%b",
             $time, axil_rst_n, core_rst_n, cfg.dut.cfg_req_q, request, pending, ack);
  endtask

  initial begin
    #1;
    axil_rst_n = 0;
    core_rst_n = 0;
    #20;
    axil_rst_n = 1;
    core_rst_n = 1;
    issue_commit();
    @(negedge core_clk);
    check_mailbox(1, 1, 0);
    axil_rst_n = 0;
    @(negedge core_clk);
    check_mailbox(1, 1, 0);
    @(negedge core_clk);
    check_mailbox(0, 1, 0);
    boundary = 1;
    @(posedge core_clk);
    if (cfg.c1_re !== 64'h3000 || cfg.dut.cfg_active_core[383:320] !== 64'h4000)
      $fatal(1, "Expected stale pending C1 at DPD boundary while active bank retained reset image");
    $display("MAILBOX_RESET_SKEW_BOUNDARY_C1 observed=%0d active=%0d",cfg.c1_re,
             cfg.dut.cfg_active_core[383:320]);
    @(negedge core_clk);
    boundary = 0;
    check_mailbox(0, 0, 0);
    if (cfg.dut.cfg_active_core[383:320] !== 64'h4000)
      $fatal(1, "Unexpected active-bank update with absent request");
    $display("MAILBOX_INDEPENDENT_RESET_PENDING_IDLE_WITNESS");

    axil_rst_n = 1;
    issue_commit();
    @(negedge core_clk);
    check_mailbox(1, 1, 0);
    axil_rst_n = 0;
    core_rst_n = 0;
    @(negedge core_clk);
    check_mailbox(0, 0, 0);
    $display("MAILBOX_COMMON_RESET_REPLAY_PASS");
    $finish;
  end

  initial begin
    #1000;
    $fatal(1, "Mailbox replay timed out");
  end
endmodule
`default_nettype wire
