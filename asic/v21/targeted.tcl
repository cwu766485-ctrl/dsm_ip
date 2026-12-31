# Diagnostic path attribution on the exact native mapped point and SDC.
set out $::env(V21_TARGET_OUT)
set variant $::env(V21_TARGET_VARIANT)
set_host_options -max_cores 2
set_app_var link_path [list * $::env(V21_TARGET_DB)]
read_verilog $::env(V21_TARGET_NETLIST)
current_design $::env(V21_TARGET_TOP)
if {![link_design]} {error "link failed"}
if {![read_sdc $::env(V21_TARGET_SDC)]} {error "SDC rejected"}
set_timing_derate -early 0.95
set_timing_derate -late 1.05
update_timing -full
set count_file [open $out/register_counts.txt w]
proc register_pins {cells direction} {
 if {$direction eq "from"} {return [get_pins -quiet -of_objects $cells -filter {direction == in && full_name =~ */CP}]}
 return [get_pins -quiet -of_objects $cells -filter {direction == in && full_name =~ */D}]
}
proc pair_report {name source sink} {
 global out count_file
 puts $count_file "$name [sizeof_collection $source] [sizeof_collection $sink]"
 if {[sizeof_collection $source] && [sizeof_collection $sink]} {
  set start [register_pins $source from];set end [register_pins $sink to]
  if {[sizeof_collection $start] && [sizeof_collection $end]} {
   foreach type {max min} {
    redirect -file $out/${name}_${type}.rpt {report_timing -from $start -to $end -delay_type $type -max_paths 20 -slack_lesser_than 1000 -input_pins -nets -transition_time -capacitance -nosplit -significant_digits 6}
   }
  }
 }
}
if {$variant eq "A0"} {
 set pipe [get_cells -hierarchical -quiet -filter {is_sequential == true && full_name !~ *clk_gate* && (full_name =~ *in_i_pipe_reg* || full_name =~ *in_q_pipe_reg*)}]
 set q0 [get_cells -hierarchical -quiet -regexp {.*a_[iq]_reg_[0-9]+__0__.*}]
 set q1 [get_cells -hierarchical -quiet -regexp {.*a_[iq]_reg_[0-9]+__1__.*}]
 set q30 [get_cells -hierarchical -quiet -regexp {.*a_[iq]_reg_[0-9]+__30__.*}]
 set q31 [get_cells -hierarchical -quiet -regexp {.*a_[iq]_reg_[0-9]+__31__.*}]
 set residual [get_cells -hierarchical -quiet -filter {is_sequential == true && full_name !~ *clk_gate* && full_name =~ *feedback_local_reg*}]
 set value [get_cells -hierarchical -quiet -filter {is_sequential == true && full_name !~ *clk_gate* && (full_name =~ *v_i_reg* || full_name =~ *v_q_reg*)}]
 pair_report input_capture $pipe $q0
 pair_report prefix_first $q0 $q1
 pair_report prefix_last $q30 $q31
 pair_report residual_update $q31 $residual
 pair_report residual_broadcast $residual $value
} else {
 set pipe [get_cells -hierarchical -quiet -filter {is_sequential == true && full_name !~ *clk_gate* && (full_name =~ *pipe_i_reg_* || full_name =~ *pipe_q_reg_*)}]
 set first [get_cells -hierarchical -quiet -filter {is_sequential == true && full_name !~ *clk_gate* && full_name =~ *stage_reg_0__*}]
 pair_report prefix_first $pipe $first
 set depth [expr {$variant eq "K4" ? 8 : 2}]
 set prev $first
 for {set s 1} {$s<$depth} {incr s} {
  set next [get_cells -hierarchical -quiet -filter "is_sequential == true && full_name !~ *clk_gate* && full_name =~ *stage_reg_${s}__*"]
  pair_report prefix_stage_${s} $prev $next
  set prev $next
 }
 set residual [get_cells -hierarchical -quiet -filter {is_sequential == true && full_name !~ *clk_gate* && full_name =~ *residual_reg_*}]
 set value [get_cells -hierarchical -quiet -filter {is_sequential == true && full_name !~ *clk_gate* && full_name =~ *v_reg_*}]
 set pad1 [get_cells -hierarchical -quiet -filter {is_sequential == true && full_name !~ *clk_gate* && full_name =~ *pad_word_reg_1__*}]
 set pad2 [get_cells -hierarchical -quiet -filter {is_sequential == true && full_name !~ *clk_gate* && full_name =~ *pad_word_reg_2__*}]
 pair_report residual_update $prev $residual
 pair_report residual_broadcast $residual $value
 pair_report value_to_pad $value $pad1
 pair_report pad_delay $pad1 $pad2
}
set residual_nets [get_nets -quiet -of_objects [get_pins -quiet -of_objects $residual -filter {direction == out}]]
if {[sizeof_collection $residual_nets]} {redirect -file $out/residual_net_load.rpt {report_net -connections -nosplit $residual_nets}}
foreach first {6 7} second {7 8} {
 set src [get_cells -hierarchical -quiet -filter "is_sequential == true && full_name !~ *clk_gate* && full_name =~ *u_dpd* && full_name =~ *_s${first}_reg*"]
 set dst [get_cells -hierarchical -quiet -filter "is_sequential == true && full_name !~ *clk_gate* && full_name =~ *u_dpd* && full_name =~ *_s${second}_reg*"]
 pair_report dpd_s${first}_s${second} $src $dst
}
set ready [get_ports -quiet -filter {direction == in && full_name =~ *ready*}]
if {[sizeof_collection $ready]} {redirect -file $out/ready.rpt {report_timing -from $ready -delay_type max -max_paths 20 -slack_lesser_than 1000 -nosplit}}
redirect -file $out/clock_gating.rpt {report_clock_gating_check}
close $count_file
puts V21_TARGET_COMPLETE
exit
