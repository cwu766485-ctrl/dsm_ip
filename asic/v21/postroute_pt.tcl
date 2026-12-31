set out $::env(V21_POST_OUT)
set_app_var link_path [list * $::env(V21_POST_DB)]
set_app_var timing_remove_clock_reconvergence_pessimism true
set_app_var timing_report_unconstrained_paths true
read_verilog $::env(V21_POST_NETLIST)
current_design $::env(V21_POST_TOP)
if {![link_design]} {error "postroute link failed"}
if {![read_sdc $::env(V21_POST_SDC)]} {error "postroute SDC failed"}
## ICC2 reports set_max_fanout unsupported and omits it on export.
## Restore the unchanged DC design-rule limit for independent STA.
if {[info exists ::env(V21_POST_FANOUT)]} {
 set_max_fanout $::env(V21_POST_FANOUT) [current_design]
} else {
 set_max_fanout 24 [current_design]
}
read_parasitics $::env(V21_POST_SPEF)
set_propagated_clock [all_clocks]
set_timing_derate -early 0.95
set_timing_derate -late 1.05
update_timing -full
redirect -file $out/parasitic_annotation.rpt {report_annotated_parasitics -check}
redirect -file $out/check_timing.rpt {check_timing -verbose}
redirect -file $out/global_timing.rpt {report_global_timing -separate_all_groups}
redirect -file $out/constraints.rpt {report_constraint -all_violators -significant_digits 6 -nosplit}
redirect -file $out/coverage.rpt {report_analysis_coverage}
redirect -file $out/setup.rpt {report_timing -delay_type max -max_paths 20 -slack_lesser_than 1000 -significant_digits 6 -nosplit}
redirect -file $out/hold.rpt {report_timing -delay_type min -max_paths 20 -slack_lesser_than 1000 -significant_digits 6 -nosplit}
set fd [open $out/summary.txt w]
foreach name {setup hold} type {max min} {
 set p [get_timing_paths -delay_type $type -max_paths 1 -slack_lesser_than 1000]
 if {[sizeof_collection $p]} {puts $fd "$name=[get_attribute [index_collection $p 0] slack]"} else {puts $fd "$name=NA"}
}
close $fd
write_sdf -version 3.0 $out/postroute.sdf
puts V21_POSTROUTE_PT_COMPLETE
exit
