set out $::env(V21_ECO_OUT)
set db $::env(V21_LIB)/tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db
set mindb $::env(V21_LIB)/tcbn28hpcplusbwp7t40p140ffg0p99vm40c.db
set_app_var target_library [list $db]
set_app_var link_library [list * $db $mindb]
set_min_library $db -min_version $mindb
set_app_var enable_recovery_removal_arcs true
read_verilog $out/netlist/eco_input.v
set fd [open $out/top.txt r];set top [string trim [read $fd]];close $fd
current_design $top
if {![link]} {error "link failed"}
source $::env(V21_ECO_SDC)
redirect -file $out/reports/post_repair_area.rpt {report_area -hierarchy}
redirect -file $out/reports/post_repair_qor.rpt {report_qor}
redirect -file $out/reports/post_repair_setup.rpt {report_timing -delay_type max -max_paths 20 -input_pins -nets -transition_time -capacitance -nosplit}
redirect -file $out/reports/post_repair_hold.rpt {report_timing -delay_type min -max_paths 20 -input_pins -nets -transition_time -capacitance -nosplit}
redirect -file $out/reports/post_repair_constraints.rpt {report_constraint -all_violators -nosplit}
redirect -file $out/reports/check_design.rpt {check_design}
redirect -file $out/reports/check_timing.rpt {check_timing}
redirect -file $out/reports/clock_gating.rpt {report_clock_gating}
write_file -format verilog -hierarchy -output $out/netlist/design.v
write_file -format ddc -hierarchy -output $out/netlist/design.ddc
write_sdc -nosplit $out/netlist/design.sdc
puts "V21_SYNTH_COMPLETE $::env(V21_ECO_VARIANT) $::env(V21_ECO_SCOPE)"
exit 0
