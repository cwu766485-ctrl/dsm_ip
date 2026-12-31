set out $::env(V21_SDF_OUT)
set_app_var link_path [list * $::env(V21_SDF_DB)]
set_app_var timing_remove_clock_reconvergence_pessimism true
set_app_var timing_report_unconstrained_paths true
read_verilog $::env(V21_SDF_NETLIST)
current_design $::env(V21_SDF_TOP)
if {![link_design]} {error "link failed"}
if {![read_sdc $::env(V21_SDF_SDC)]} {error "SDC rejected"}
set_timing_derate -early 0.95
set_timing_derate -late 1.05
update_timing -full
set fd [open $out/summary.txt w]
foreach name {setup hold} type {max min} {
 set p [get_timing_paths -delay_type $type -max_paths 1 -slack_lesser_than 1000]
 if {[sizeof_collection $p]} {puts $fd "$name=[get_attribute [index_collection $p 0] slack]"} else {puts $fd "$name=NA"}
}
close $fd
write_sdf -version 3.0 $out/delay.sdf
puts V21_SDF_READY
exit
