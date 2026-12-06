`timescale 1ns/1ps

module thermo5_candidate_mailbox_checks #(
  parameter int WIDTH = 387
)(
  input wire clk, rst_n, pending, request, ack, boundary,
  input wire [WIDTH-1:0] pending_image, active_image, dpd_image
);
  wire apply = request && pending && boundary;
  default clocking cb @(posedge clk); endclocking
  a_apply_sets_ack_and_image: assert property (disable iff (!rst_n)
    apply |=> ack && !pending && active_image == $past(pending_image));
  a_active_image_holds: assert property (disable iff (!rst_n)
    !apply |=> $stable(active_image));
  a_pending_ack_exclusive: assert property (disable iff (!rst_n) !(pending && ack));
  a_dpd_uses_pending_at_boundary: assert property (disable iff (!rst_n)
    pending && boundary |-> dpd_image == pending_image);
  c_apply: cover property (disable iff (!rst_n) apply);
  c_reset_skew_mux_selection: cover property (disable iff (!rst_n)
    !request && pending && boundary && dpd_image != active_image);
endmodule

bind thermo5_dpd_axi_lite_cfg thermo5_candidate_mailbox_checks #(.WIDTH(CFG_W)) candidate_checks (
  .clk(core_clk), .rst_n(core_aresetn), .pending(cfg_pending_valid),
  .request(cfg_req_sync2), .ack(cfg_ack_core), .boundary(dpd_config_boundary),
  .pending_image(cfg_pending_core), .active_image(cfg_active_core), .dpd_image(cfg_for_dpd)
);

module thermo5_candidate_alignment_fsm (
  input wire clk, rst_n,
  input wire [1:0] count, phase_words
);
  default clocking cb @(posedge clk); endclocking
  a_count_matches_phase: assert property (disable iff (!rst_n) count == phase_words);
  a_count_monotone: assert property (disable iff (!rst_n) 1'b1 |=> count >= $past(count));
  a_no_live_one_to_zero: assert property (disable iff (!rst_n) count == 1 |=> count != 0);
  c_live_one_to_two: cover property (disable iff (!rst_n) count == 1 ##1 count == 2);
endmodule

bind thermo5_mash11_core thermo5_candidate_alignment_fsm candidate_fsm (
  .clk(clk), .rst_n(rst_n), .count(output_fifo_count), .phase_words(reset_phase_words)
);
