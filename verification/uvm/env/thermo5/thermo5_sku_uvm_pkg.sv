package thermo5_sku_uvm_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  localparam int SRC_BEATS = 32;
  localparam int CORE_WORDS = 56;
  localparam int SAMPLES = 448;

  `include "thermo5_sku_config.svh"
  `include "thermo5_source_item.svh"
  `include "thermo5_axil_item.svh"
  class thermo5_pa_word extends uvm_sequence_item;
    bit [63:0] plane[4];
    int unsigned epoch, word_index;
    `uvm_object_utils(thermo5_pa_word)
    function new(string name = "thermo5_pa_word"); super.new(name); endfunction
  endclass

  `uvm_analysis_imp_decl(_src)
  `uvm_analysis_imp_decl(_pa)
  `uvm_analysis_imp_decl(_axil_fire)
  `uvm_analysis_imp_decl(_axil_addr)
  `uvm_analysis_imp_decl(_axil_done)
  `uvm_analysis_imp_decl(_axil_cycle)
  `uvm_analysis_imp_decl(_trace_src)
  `uvm_analysis_imp_decl(_trace_pa)
  `uvm_analysis_imp_decl(_trace_axil_fire)
  `uvm_analysis_imp_decl(_trace_axil_addr)
  `uvm_analysis_imp_decl(_trace_axil_done)
  `uvm_analysis_imp_decl(_trace_axil_cycle)
  `uvm_analysis_imp_decl(_cdc_evt)
  `uvm_analysis_imp_decl(_dsp_evt)
  `uvm_analysis_imp_decl(_ef2_evt)
  `uvm_analysis_imp_decl(_event)
  `uvm_analysis_imp_decl(_pa_cov)
  `include "event_bus/thermo5_transaction_event.svh"
  `include "scoreboard/thermo5_stimulus_checker.svh"
  `include "scoreboard/thermo5_pa_ready_stimulus_checker.svh"
  `include "thermo5_source_sequencer.svh"
  `include "thermo5_source_driver.svh"
  `include "thermo5_source_monitor.svh"
  `include "thermo5_source_agent.svh"
  `include "common/thermo5_source_sequence.svh"
  `include "thermo5_axil_sequencer.svh"
  `include "thermo5_axil_driver.svh"
  `include "thermo5_axil_monitor.svh"
  `include "thermo5_axil_agent.svh"
  `include "thermo5_pa_monitor.svh"
  `include "monitors/thermo5_cdc_core_monitor.svh"
  `include "monitors/thermo5_dsp_boundary_monitor.svh"
  `include "monitors/thermo5_ef2_input_monitor.svh"
  `include "thermo5_pa_sink_driver.svh"
  `include "thermo5_pa_sink_agent.svh"
  `include "control/thermo5_control_agent.svh"
  `include "predictor/thermo5_axil_register_predictor.svh"
  `include "ral/thermo5_axil_regmodel.svh"
  `include "trace/thermo5_trace_recorder.svh"
  `include "scoreboard/thermo5_pa_scoreboard.svh"
  `include "coverage/thermo5_sku_coverage.svh"
  `include "event_bus/thermo5_transaction_event_bus.svh"
  `include "scoreboard/thermo5_unified_scoreboard.svh"
  `include "checker_unit/thermo5_unified_scoreboard_mutation_test.svh"
  `include "thermo5_sku_virtual_sequencer.svh"
  `include "thermo5_sku_env.svh"
  `include "common/thermo5_flow_control.svh"
  `include "common/thermo5_reset_scenario_cfg.svh"
  `include "common/thermo5_random_scenario_cfg.svh"
  `include "base/thermo5_sku_base_test.svh"
  `include "datapath/thermo5_sku_bittrue_test.svh"
  `include "random/thermo5_sku_product_random_test.svh"
  `include "thermo5_sku_corner_tests.svh"
  `include "common/thermo5_axil_access_sequence.svh"
  `include "virtual/thermo5_sku_virtual_sequence.svh"
  `include "base/thermo5_sku_axil_base_test.svh"
  `include "base/thermo5_sku_axil_config_test.svh"
  `include "datapath/thermo5_sku_axil_product_identity_test.svh"
  `include "flow_control/thermo5_sku_cdc_end_remaining_test.svh"
  `include "reset/thermo5_sku_axil_reset_release_source_test.svh"
  `include "datapath/thermo5_sku_axil_mash11_rail_history_test.svh"
  `include "smoke/thermo5_sku_axil_virtual_sequence_smoke_test.svh"
  `include "random/thermo5_sku_axil_random_packet_test.svh"
  `include "lifecycle/thermo5_lifecycle_test.svh"
  `include "negative/thermo5_sku_axil_early_restart_reproducer_test.svh"
  `include "protocol/thermo5_sku_axil_register_access_test.svh"
  `include "virtual/thermo5_sku_stateful_lifecycle_vseq.svh"
  `include "lifecycle/thermo5_sku_axil_stateful_lifecycle_test.svh"
  `include "protocol/thermo5_sku_axil_coeff_transport_test.svh"
  `include "datapath/thermo5_sku_axil_nonlinear_dpd_test.svh"
  `include "datapath/thermo5_dpd_bittrue_test.svh"
  `include "datapath/thermo5_sku_axil_random_dpd_bittrue_test.svh"
  `include "datapath/thermo5_sku_axil_counter_soak_test.svh"
  `include "datapath/thermo5_sku_axil_ef2_corner_test.svh"
  `include "datapath/thermo5_sku_axil_tap4_identity_test.svh"
  `include "protocol/thermo5_sku_axil_boundary_phase_test.svh"
  `include "negative/thermo5_sku_axil_mailbox_fault_test.svh"
  `include "reset/thermo5_sku_axil_reset_pending_commit_test.svh"
  `include "negative/thermo5_sku_axil_illegal_frame_test.svh"
  `include "negative/thermo5_sku_axil_early_tlast_test.svh"
  `include "reset/thermo5_sku_axil_reset_sweep_test.svh"
  `include "negative/thermo5_sku_axil_starvation_test.svh"
  `include "lifecycle/thermo5_sku_axil_frame_replacement_test.svh"
  `include "protocol/thermo5_sku_axil_outstanding_bounds_test.svh"
  `include "lifecycle/thermo5_sku_low_power_drain_test.svh"
`ifdef THERMO5_SW_DRIVER
  // V1.9 C reference driver over DPI-C; needs sw/thermo5_driver C sources.
  `include "sw/thermo5_sw_dpi.svh"
  `include "sw/thermo5_sku_axil_sw_driver_test.svh"
  `include "sw/thermo5_sku_axil_sw_misuse_test.svh"
`endif
endpackage
