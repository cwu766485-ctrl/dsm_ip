set out $::env(V21_TARGET_OUT)
set_app_var link_path [list * $::env(V21_TARGET_DB)]
read_verilog $::env(V21_TARGET_NETLIST)
current_design $::env(V21_TARGET_TOP)
if {![link_design]} {error "link failed"}
if {![read_sdc $::env(V21_TARGET_SDC)]} {error "SDC rejected"}
set_timing_derate -early 0.95
set_timing_derate -late 1.05
update_timing -full
set pipe [get_cells -hierarchical -quiet -filter {is_sequential == true && (full_name =~ *pipe_i_reg_* || full_name =~ *pipe_q_reg_*)}]
set local [get_cells -hierarchical -quiet -filter {is_sequential == true && full_name =~ *stage_reg_0__*}]
set global [get_cells -hierarchical -quiet -filter {is_sequential == true && full_name =~ *stage_reg_1__*}]
set residual [get_cells -hierarchical -quiet -filter {is_sequential == true && full_name =~ *residual_reg_*}]
set v [get_cells -hierarchical -quiet -filter {is_sequential == true && full_name =~ *v_reg_*}]
set fd [open $out/register_counts.txt w]
foreach name {pipe local global residual v} {puts $fd "$name [sizeof_collection [set $name]]"}
close $fd
foreach name {group_local group_global residual_update residual_broadcast} src {pipe local global residual} dst {local global residual v} {
 set start [get_pins -quiet -of_objects [set $src] -filter {direction == out && full_name =~ */Q}];set end [get_pins -quiet -of_objects [set $dst] -filter {direction == in && full_name =~ */D}]
 if {[sizeof_collection $start] && [sizeof_collection $end]} {
  redirect -file $out/$name.rpt {report_timing -from $start -to $end -delay_type max -max_paths 10 -slack_lesser_than 1000 -input_pins -nets -transition_time -capacitance -nosplit -significant_digits 6}
 }
}
set residual_nets [get_nets -quiet -of_objects [get_pins -of_objects $residual -filter {direction == out}]]
redirect -file $out/residual_net_load.rpt {report_net -connections -nosplit $residual_nets}
redirect -file $out/clock_gating.rpt {report_clock_gating}
puts V21_TARGET_COMPLETE
exit
