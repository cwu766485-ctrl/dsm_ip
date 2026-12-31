set out $::env(V21_PT_OUT)
set_app_var link_path [list * $::env(V21_PT_DB)]
set_app_var timing_remove_clock_reconvergence_pessimism true
set_app_var timing_report_unconstrained_paths true
read_verilog $::env(V21_PT_NETLIST)
current_design $::env(V21_PT_TOP)
if {![link_design]} {error "link failed"}
if {![read_sdc $::env(V21_PT_SDC)]} {error "SDC rejected"}
set_timing_derate -early 0.95
set_timing_derate -late 1.05
update_timing -full
redirect -file $out/check_timing.rpt {check_timing -verbose}
redirect -file $out/global_timing.rpt {report_global_timing -separate_all_groups}
redirect -file $out/coverage.rpt {report_analysis_coverage}
redirect -file $out/untested.rpt {report_analysis_coverage -status_details untested -nosplit}
redirect -file $out/constraints.rpt {report_constraint -all_violators -nosplit}
redirect -file $out/setup.rpt {report_timing -delay_type max -max_paths 20 -slack_lesser_than 1000 -input_pins -nets -transition_time -capacitance -nosplit -significant_digits 6}
redirect -file $out/hold.rpt {report_timing -delay_type min -max_paths 20 -slack_lesser_than 1000 -input_pins -nets -transition_time -capacitance -nosplit -significant_digits 6}
redirect -file $out/recovery.rpt {report_timing -delay_type max -max_paths 10 -slack_lesser_than 1000 -to [all_registers -async_pins] -nosplit}
redirect -file $out/removal.rpt {report_timing -delay_type min -max_paths 10 -slack_lesser_than 1000 -to [all_registers -async_pins] -nosplit}
redirect -file $out/clock_gating.rpt {report_analysis_coverage -check_type {clock_gating_setup clock_gating_hold} -status_details {met violated untested} -significant_digits 6 -nosplit}
set fd [open $out/summary.txt w]
foreach name {setup hold} type {max min} {
 set p [get_timing_paths -delay_type $type -max_paths 1 -slack_lesser_than 1000]
 if {[sizeof_collection $p]} {puts $fd "$name=[get_attribute [index_collection $p 0] slack]"} else {puts $fd "$name=NA"}
}
close $fd
if {[info exists ::env(V21_PT_SCOPE)] && $::env(V21_PT_SCOPE) eq "top" && [string match ssg* $::env(V21_PT_CORNER)]} {
 source $::env(V21_PT_ROOT)/asic/constraints/thermo5_asic_tx_top_cdc_bounds.pt.tcl
 update_timing
 set f [open $out/cdc_crossings.tsv w]
 puts $f "from_clock\tto_clock\tstartpoint\tendpoint\tarrival\trequired\tslack\tcells"
 foreach a {s_axil_aclk s_axis_aclk core_clk} {foreach b {s_axil_aclk s_axis_aclk core_clk} {if {$a ne $b} {
  set paths [get_timing_paths -from [get_clocks $a] -to [get_clocks $b] -max_paths 100000 -nworst 1 -slack_lesser_than 1e6]
  foreach_in_collection p $paths {
   set cells {}
   foreach_in_collection point [get_attribute $p points] {
    set obj [get_attribute $point object]
    if {[get_attribute -quiet $obj object_class] eq "pin"} {set cell [get_cells -of_objects $obj];if {![get_attribute $cell is_sequential]} {lappend cells [get_object_name $cell]}}
   }
   puts $f "$a\t$b\t[get_object_name [get_attribute $p startpoint]]\t[get_object_name [get_attribute $p endpoint]]\t[get_attribute $p arrival]\t[get_attribute $p required]\t[get_attribute $p slack]\t[llength [lsort -unique $cells]]"
  }
 }}}
 close $f
 redirect -file $out/cdc_exceptions.rpt {report_exceptions}
 redirect -file $out/cdc_worst.rpt {report_timing -from [get_clocks s_axis_aclk] -to [get_clocks core_clk] -max_paths 10 -nosplit}
}
if {[info exists ::env(V21_PT_SCOPE)] && (($::env(V21_PT_SCOPE) eq "four" && $::env(V21_PT_CORNER) eq "tt0p9v25c") || ($::env(V21_PT_SCOPE) eq "top" && $::env(V21_PT_CORNER) in {ssg0p81vm40c ffg0p99vm40c}))} {
 if {[catch {write_sdf -version 3.0 $out/delay.sdf} reason]} {puts "V21_SDF_BLOCKED $reason"} else {puts V21_SDF_READY}
}
puts V21_PT_COMPLETE
exit
