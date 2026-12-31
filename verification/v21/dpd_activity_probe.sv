`timescale 1ps/1fs
// Diagnostic observation only. Bound to each actual DPD lane in RTL simulation.
module v21_dpd_activity_probe #(parameter int W=16, ACC_W=64, PIPE_STAGES=11)(
    input wire clk, rst_n, pipe_ce, input wire [PIPE_STAGES-1:0] valid_pipe,
    input wire [W-1:0] i_s6,q_s6, input wire [ACC_W-1:0] i_gr_s7,q_gi_s7,i_gi_s7,q_gr_s7);
  int cycles, enabled, empty_cycles, empty_enabled, s6_changes, s7_changes;
  logic [2*W-1:0] previous_s6;
  logic [4*ACC_W-1:0] previous_s7;
  bit previous_valid;
  always @(posedge clk) begin
    if (rst_n && tb_thermo5_asic_power.capture_active) begin
      cycles++; enabled += int'(pipe_ce); empty_cycles += int'(valid_pipe=='0);
      empty_enabled += int'(pipe_ce && valid_pipe=='0);
      if(previous_valid) begin
        s6_changes += $countones({i_s6,q_s6} ^ previous_s6);
        s7_changes += $countones({i_gr_s7,q_gi_s7,i_gi_s7,q_gr_s7} ^ previous_s7);
      end
      previous_s6={i_s6,q_s6}; previous_s7={i_gr_s7,q_gi_s7,i_gi_s7,q_gr_s7}; previous_valid=1;
    end else previous_valid=0;
  end
  final $display("V21_DPD_DIAG %m cycles=%0d ce=%0d empty=%0d empty_ce=%0d s6_toggle_bits=%0d s7_toggle_bits=%0d",cycles,enabled,empty_cycles,empty_enabled,s6_changes,s7_changes);
endmodule
bind dpd_memory_poly_core v21_dpd_activity_probe #(.W(W),.ACC_W(ACC_W),.PIPE_STAGES(PIPE_STAGES)) u_v21_dpd_diag(
  .clk(clk),.rst_n(rst_n),.pipe_ce(pipe_ce),.valid_pipe(valid_pipe),.i_s6(i_s6[0]),.q_s6(q_s6[0]),
  .i_gr_s7(i_gr_s7[0]),.q_gi_s7(q_gi_s7[0]),.i_gi_s7(i_gi_s7[0]),.q_gr_s7(q_gr_s7[0]));
