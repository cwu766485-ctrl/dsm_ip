`timescale 1ns/1ps

package thermo5_stimulus_qualification_pkg;
  import uvm_pkg::*;
  import thermo5_sku_uvm_pkg::*;
  `include "uvm_macros.svh"

  `include "checker_unit/thermo5_stimulus_integrity_test.svh"
endpackage

module thermo5_stimulus_integrity_tb;
  import uvm_pkg::*;
  import thermo5_stimulus_qualification_pkg::*;

  logic src_clk=0, axil_clk=0;
  always #4 src_clk=~src_clk;
  always #5 axil_clk=~axil_clk;
  thermo5_sku_if bus(src_clk,src_clk);
  thermo5_axil_if axil(axil_clk,bus.core_rst_n);
  logic seen_aw=0, seen_w=0;
  logic [31:0] committed_data, captured_data;

  assign bus.src_ready=bus.core_enable && bus.src_rst_n;
  assign bus.pa_valid=4'h0;
  assign axil.awready=axil.aresetn && !seen_aw && !axil.bvalid;
  assign axil.wready=axil.aresetn && !seen_w && !axil.bvalid;
  assign axil.arready=axil.aresetn && !axil.rvalid;
  assign axil.bresp=2'b00;
  assign axil.rresp=2'b00;

  always @(posedge axil_clk or negedge axil.aresetn) begin
    if (!axil.aresetn) begin
      seen_aw<=0;
      seen_w<=0;
      captured_data<=0;
      committed_data<=0;
      axil.bvalid<=0;
      axil.rvalid<=0;
      axil.rdata<=0;
    end else begin
      if (axil.awvalid && axil.awready) seen_aw<=1;
      if (axil.wvalid && axil.wready) begin
        seen_w<=1;
        captured_data<=axil.wdata;
      end
      if (seen_aw && seen_w && !axil.bvalid) begin
        committed_data<=captured_data;
        axil.bvalid<=1;
      end
      if (axil.bvalid && axil.bready) begin
        seen_aw<=0;
        seen_w<=0;
        axil.bvalid<=0;
      end
      if (axil.arvalid && axil.arready) begin
        axil.rvalid<=1;
        axil.rdata<=committed_data;
      end
      if (axil.rvalid && axil.rready) axil.rvalid<=0;
    end
  end

  initial begin
    uvm_config_db#(virtual thermo5_sku_if)::set(null,"uvm_test_top*","vif",bus);
    uvm_config_db#(virtual thermo5_axil_if)::set(null,"uvm_test_top","axil_vif",axil);
    run_test();
  end

  initial begin
    #20000;
    $fatal(1,"Stimulus qualification watchdog expired");
  end
endmodule
