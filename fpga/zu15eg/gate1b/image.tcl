# Run only after qualify.py has reviewed the complete post-route report set.
if {[llength $argv] != 1} { error "usage: image.tcl gate1b_output_directory" }
if {![string match 2026.1* [version -short]]} { error "Gate 1B requires Vivado 2026.1" }
set out [file normalize [lindex $argv 0]]
set routed [file join $out project gate1b.runs impl_1 thermo5_gate1b_top_routed.dcp]
set_param general.maxThreads 4
open_checkpoint $routed
foreach type {max min} {
  set path [get_timing_paths -delay_type $type -max_paths 1]
  if {[llength $path] != 1 || [get_property SLACK $path] < 0.0} {
    error "Cannot generate an image for a profile with failed $type timing"
  }
}
write_debug_probes -force [file join $out gate1b.ltx]
write_bitstream -force [file join $out gate1b.bit]
puts "GATE1B_IMAGE_COMPLETE"
