# Run with the fully routed design open. Preserve the reports for failed STA.
report_utilization -file [file join $out utilization.rpt]
report_timing_summary -report_unconstrained -check_timing_verbose -file [file join $out timing.rpt]
report_timing -delay_type max -max_paths 50 -file [file join $out critical_setup.rpt]
report_timing -delay_type min -max_paths 50 -file [file join $out critical_hold.rpt]
report_cdc -details -no_waiver -file [file join $out cdc.rpt]
report_clock_interaction -file [file join $out clock_interaction.rpt]
report_clocks -file [file join $out clocks.rpt]
report_drc -file [file join $out drc.rpt]
check_timing -verbose -file [file join $out unconstrained.rpt]
report_route_status -file [file join $out route.rpt]
report_exceptions -file [file join $out exceptions.rpt]
write_debug_probes -force [file join $out gate1a.ltx]

set report [open [file join $out status.tsv] w]
puts $report "tool	[version -short]"
puts $report "part	[get_property PART [current_project]]"
foreach type {max min} {
  set path [get_timing_paths -delay_type $type -max_paths 1]
  if {[llength $path] != 1} { close $report; error "No timing path for $type" }
  puts $report "$type	[get_property SLACK $path]"
}
puts $report "drc_errors	[llength [get_drc_violations -quiet -filter {SEVERITY == Error}]]"
close $report
