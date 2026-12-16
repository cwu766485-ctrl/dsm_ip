# Synthesis evidence only. Interconnect delays require implementation.
# A reopened synthesis run can omit constraints marked synthesis-only.
if {![llength [get_clocks -quiet board_refclk]]} {
  read_xdc [file join $out primary_synthesis.xdc]
}
foreach {pin period} {CLKOUT0 8.0 CLKOUT1 4.57142857} {
  set clk [get_clocks -of_objects [get_pins clocks/$pin]]
  if {[llength $clk] != 1 || abs([get_property PERIOD $clk] - $period) > 0.005} {
    error "Unexpected full-rate clock period on $pin"
  }
}
report_clocks -file [file join $out clocks_synth.rpt]
report_utilization -hierarchical -file [file join $out utilization_synth.rpt]
report_timing_summary -report_unconstrained -file [file join $out timing_synth.rpt]
set core_clk [get_clocks -of_objects [get_pins clocks/CLKOUT1]]
report_timing -from $core_clk -to $core_clk -delay_type max -max_paths 50   -file [file join $out critical_core_synth.rpt]
report_high_fanout_nets -max_nets 40 -file [file join $out fanout_synth.rpt]
puts "GATE1B_SYNTH_REPORTS_COMPLETE"
