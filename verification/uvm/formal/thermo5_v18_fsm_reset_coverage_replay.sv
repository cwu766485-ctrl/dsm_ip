`timescale 1ns/1ps

// Exercise the exact alignment FSM reset transition using only public reset
// and valid. The internal state is observed to choose an assertion phase.
module thermo5_v18_fsm_reset_coverage_replay;
  bit clk;
  logic rst_n=1;
  logic in_valid=0;
  wire in_ready, pa_valid;
  always #2.286 clk = !clk;
  thermo5_mash11_core #(.W(16),.CHANNELS(32),.USE_ACCUMULATOR_RESIDUE(1)) dut (
    .clk(clk),.rst_n(rst_n),.in_valid(in_valid),.in_ready(in_ready),
    .in_i_poly_vec(512'b0),.in_q_poly_vec(512'b0),
    .pa_valid(pa_valid),.pa_stage1_data(),.pa_stage2_data()
  );

  initial begin
    #1 rst_n=0;
    repeat(4) @(negedge clk);
    rst_n=1;
    in_valid=1;
    wait(dut.output_fifo_count===2'd1);
    @(negedge clk);
    if (dut.output_fifo_count!==2'd1) $fatal(1,"Expected state one before public reset");
    rst_n=0;
    #1ps;
    if (dut.output_fifo_count!==2'd0 || pa_valid!==0)
      $fatal(1,"Expected asynchronous reset to clear alignment state and PA valid");
    $display("MASH11_FSM_RESET_ONE_TO_ZERO_OBSERVED");
    repeat(4) @(negedge clk);
    rst_n=1;
    wait(dut.output_fifo_count===2'd2);
    repeat(2) @(negedge clk);
    $display("MASH11_FSM_LIVE_ONE_TO_TWO_REPLAY_PASS");
    $finish;
  end

  initial begin
    #2000;
    $fatal(1,"FSM reset coverage replay timed out");
  end
endmodule
