set root $::env(V21_ROOT)
set run $::env(V21_OUT)
set variant $::env(V21_VARIANT)
set scope $::env(V21_SCOPE)
set db $::env(V21_LIB)/tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db
set min_db $::env(V21_LIB)/tcbn28hpcplusbwp7t40p140ffg0p99vm40c.db
set_host_options -max_cores 4
file mkdir $run/work $run/reports $run/netlist
define_design_lib WORK -path $run/work
set_app_var target_library [list $db]
set_app_var link_library [list * $db $min_db]
set_min_library $db -min_version $min_db
set_app_var hdlin_check_no_latch true
set_app_var verilogout_no_tri true
set_app_var enable_recovery_removal_arcs true
set_svf $run/netlist/design.svf
set impl $::env(V21_IMPL)
set src [list $root/rtl/rf_interface/gt_tx_user_bridge.sv $root/rtl/rf_interface/gt_tx_raw64_boundary.sv $root/rtl/datapath/dsm/ef1/tid32_cartesian_fs4_gt_tx.sv $root/rtl/datapath/dsm/ef1/tid32_ef1_prefix_gt_tx.sv]
set defines {SYNTHESIS THERMO5_V21_ALLOW_P2}
if {$scope eq "top"} {
 set fd [open $::env(V21_FILELIST) r];set src {};foreach line [split [read $fd] "\n"] {if {$line ne ""} {lappend src [file normalize [file join $root $line]]}};close $fd
 analyze -format sverilog -define $defines $src
 set params "DSM_ARCH=1,EF1_IMPL=$impl"
 if {[info exists ::env(V22_DPD_IDLE_HOLD)]} {append params ",DPD_IDLE_HOLD=$::env(V22_DPD_IDLE_HOLD)"}
 if {[info exists ::env(V24_DPD_ACTIVE_POWER)]} {append params ",DPD_ACTIVE_POWER=$::env(V24_DPD_ACTIVE_POWER)"}
 elaborate thermo5_asic_tx_top -parameters $params
} elseif {$scope eq "four"} {
 lappend src $root/rtl/datapath/ti_duc/tid32_thermo5_fs4_multipa_tx.sv
 analyze -format sverilog -define $defines $src
 elaborate tid32_thermo5_fs4_multipa_tx -parameters "W=16,CHANNELS=32,STEP=7168,TIDSM_ORDER=1,EF1_IMPL=$impl"
} else {
 analyze -format sverilog -define $defines $src
 if {$impl == 0} {elaborate tid32_cartesian_fs4_gt_tx} else {elaborate tid32_ef1_prefix_gt_tx -parameters "EF1_IMPL=$impl"}
}
set top [get_object_name [current_design]]
current_design $top
if {![link]} {error "unresolved design"}
proc constraints {} {
 global scope root
 if {$scope eq "top"} {source $root/asic/constraints/thermo5_asic_tx_top.sdc} else {
  create_clock -name core_clk -period 4.571 [get_ports clk]
  set ins [remove_from_collection [all_inputs] [get_ports {clk rst_n}]]
  set_input_delay -max 0.9 -clock core_clk $ins
  set_input_delay -min 0.1 -clock core_clk $ins
  set_input_delay -max 0.9 -clock core_clk [get_ports rst_n]
  set_input_delay -min 0.25 -clock core_clk [get_ports rst_n]
  set_output_delay -max 0.9 -clock core_clk [all_outputs]
  set_output_delay -min 0.1 -clock core_clk [all_outputs]
  set_input_transition 0.1 [all_inputs];set_load 0.015 [all_outputs]
  set_clock_transition 0.08 [all_clocks]
  set_clock_uncertainty -setup 0.150 [all_clocks];set_clock_uncertainty -hold 0.050 [all_clocks]
  set_max_transition 0.250 [current_design];set_max_fanout 32 [current_design]
 }
 set_dont_touch_network [all_clocks]
}
constraints
set_clock_uncertainty -setup 0.450 [get_clocks core_clk]
set_clock_uncertainty -hold 0.080 [all_clocks]
set_max_transition 0.200 [current_design]
set_max_fanout 24 [current_design]
set_clock_gating_style -sequential_cell latch -positive_edge_logic integrated -control_point before -control_signal scan_enable -minimum_bitwidth 8 -max_fanout 32
set cg_exclude_cells [get_cells -quiet -hierarchical -filter "full_name =~ *u_s_reset* || full_name =~ *u_c_reset* || full_name =~ *sync_q* || full_name =~ *sync1* || full_name =~ *sync2* || full_name =~ *u_async_fifo*gray* || full_name =~ *u_async_fifo*rptr_s* || full_name =~ *u_async_fifo*wptr_s*"]
if {[sizeof_collection $cg_exclude_cells] > 0} {set_clock_gating_objects -exclude $cg_exclude_cells}
set_fix_multiple_port_nets -all -buffer_constants
compile_ultra -no_autoungroup -gate_clock
compile_ultra -incremental
proc report_stage {name} {
 global run
 redirect -file $run/reports/${name}_area.rpt {report_area -hierarchy}
 redirect -file $run/reports/${name}_qor.rpt {report_qor}
 redirect -file $run/reports/${name}_setup.rpt {report_timing -delay_type max -max_paths 20 -input_pins -nets -transition_time -capacitance -nosplit}
 redirect -file $run/reports/${name}_hold.rpt {report_timing -delay_type min -max_paths 20 -input_pins -nets -transition_time -capacitance -nosplit}
 redirect -file $run/reports/${name}_constraints.rpt {report_constraint -all_violators -nosplit}
}
report_stage pre_repair
set_fix_hold [all_clocks]
compile -incremental -only_hold_time
compile -incremental -only_design_rule
reset_design
constraints
set_clock_uncertainty -setup 0.450 [get_clocks core_clk]
set_clock_uncertainty -hold 0.080 [all_clocks]
set_max_transition 0.200 [current_design]
set_max_fanout 24 [current_design]
change_names -rules verilog -hierarchy
report_stage post_repair
redirect -file $run/reports/hierarchy.rpt {report_hierarchy}
redirect -file $run/reports/clock.rpt {report_clock}
redirect -file $run/reports/check_design.rpt {check_design}
redirect -file $run/reports/check_timing.rpt {check_timing}
redirect -file $run/reports/clock_gating.rpt {report_clock_gating}
write_file -format verilog -hierarchy -output $run/netlist/design.v
write_file -format ddc -hierarchy -output $run/netlist/design.ddc
write_sdc -nosplit $run/netlist/design.sdc
set_svf -off
set f [open $run/top.txt w];puts $f [get_object_name [current_design]];close $f
set unmapped [get_cells -quiet -hierarchical -filter "is_unmapped == true"];if {[sizeof_collection $unmapped]!=0} {error "unmapped cells"}
puts "V21_SYNTH_COMPLETE $variant $scope"
exit 0
