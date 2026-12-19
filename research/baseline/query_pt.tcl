# Read the frozen pre-DFT clock-gated mapping only.
set_app_var link_path [list * $::env(PH0_DB)]
if {$::env(PH0_MODE) eq "power"} {
  set_app_var power_enable_analysis true
  set_app_var power_analysis_mode averaged
}
read_verilog $::env(PH0_NETLIST)
current_design thermo5_asic_tx_top
if {![link_design]} {exit 2}
if {![read_sdc $::env(PH0_SDC)]} {exit 3}
if {$::env(PH0_MODE) eq "timing"} {
  set_timing_derate -early 0.95
  set_timing_derate -late 1.05
  update_timing -full
  report_timing -delay_type max -max_paths 100 -nworst 1 -slack_lesser_than 1000 -nosplit -input_pins -nets > top100.rpt
  report_global_timing > global_timing.rpt
  set target_regs [filter_collection [all_registers] {full_name =~ *g_tidsm_product_u_tid* || full_name =~ *u_mash_core*}]
  if {[sizeof_collection $target_regs] == 0} {error "no DSM registers found"}
  report_timing -from $target_regs -to $target_regs -delay_type max -max_paths 100 -nworst 1 -slack_lesser_than 1000 -nosplit -input_pins -nets > dsm_top100.rpt
} else {
  source $::env(PH0_MAP)
  read_saif -strip_path tb_thermo5_asic_power/dut $::env(PH0_SAIF)
  update_timing -full
  update_power
  report_power -hierarchy -levels 8 -nosplit > power_hierarchy.rpt
  report_power -groups clock_network -nosplit > clock_network.rpt
  set_app_var power_clock_network_include_register_clock_pin_power false
  report_power -groups clock_network -nosplit > clock_network_without_register_pin.rpt
  set_app_var power_clock_network_include_register_clock_pin_power true
  report_switching_activity -coverage > activity_coverage.rpt
  report_power -nosplit > power_summary.rpt
}
puts PHASE0_QUERY_COMPLETE
exit
