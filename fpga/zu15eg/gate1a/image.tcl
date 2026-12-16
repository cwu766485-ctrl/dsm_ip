# Generate volatile programming files from a manually qualified routed profile.
if {[llength $argv] != 1} { error "usage: image.tcl gate1a_output_directory" }
set out [file normalize [lindex $argv 0]]
set routed [file join $out project gate1a.runs impl_1 thermo5_gate1a_top_routed.dcp]
if {![file isfile $routed] || ![file isfile [file join $out status.tsv]]} {
  error "Missing routed checkpoint or Gate 1A reports"
}
open_checkpoint $routed
foreach type {max min} {
  set path [get_timing_paths -delay_type $type -max_paths 1]
  if {[llength $path] != 1 || [get_property SLACK $path] < 0.0} {
    error "Refusing bitstream generation for failed or missing $type timing"
  }
}
write_debug_probes -force [file join $out gate1a.ltx]
write_bitstream -force [file join $out gate1a.bit]
