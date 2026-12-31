set root $::env(R2_ROOT)
set cfg $::env(R2_CFG)
set lib $::env(R2_LIB)
set_app_var target_library [list $lib]
set_app_var link_library [list * $lib]
set_host_options -max_cores 4
define_design_lib WORK -path ./work
analyze -format sverilog [list $root/rtl/rf_interface/gt_tx_user_bridge.sv $root/rtl/rf_interface/gt_tx_raw64_boundary.sv $root/rtl/datapath/dsm/ef1/tid32_cartesian_fs4_gt_tx.sv $root/research/v2/round2/sim/v20_prefix_core.sv]
if {$cfg eq "A0" || $cfg eq "A1opt_tool"} {elaborate tid32_cartesian_fs4_gt_tx} else {
  switch $cfg { A1opt {set params "K=0,G=0"} K2 {set params "K=2,G=0"} K4 {set params "K=4,G=0"} B1G8 {set params "K=2,G=8"} }
  elaborate v20_prefix_core -parameters $params
}
link
if {![check_design]} {puts "CHECK_DESIGN_REPORT"}
create_clock -name core_clk -period 4.571428 [get_ports clk]
set_input_delay 0.5 -clock core_clk [remove_from_collection [all_inputs] [get_ports {clk rst_n}]]
set_output_delay 0.5 -clock core_clk [all_outputs]
set_clock_uncertainty -setup 0.450 [get_clocks core_clk]
set_clock_uncertainty -hold 0.080 [all_clocks]
set_false_path -from [get_ports rst_n]
set_load 0.015 [all_outputs]
set_max_transition 0.200 [current_design]
set_max_fanout 24 [current_design]
set_clock_gating_style -sequential_cell latch -positive_edge_logic integrated -control_point before -control_signal scan_enable -minimum_bitwidth 8 -max_fanout 32
set_fix_multiple_port_nets -all -buffer_constants
if {$cfg eq "A1opt_tool"} {
  compile_ultra -no_autoungroup -gate_clock -retime
} else {
  compile_ultra -no_autoungroup -gate_clock
}
compile_ultra -incremental
report_area -hierarchy > area.rpt
report_qor > qor.rpt
report_timing -delay_type max -max_paths 5 -nosplit -significant_digits 5 > timing.rpt
report_power > vectorless_power.rpt
report_clock_gating > clock_gating.rpt
check_design > check_design.rpt
puts "R2_SYNTH_COMPLETE $cfg"
exit
