if {[llength $argv] != 2} { error "usage: image.tcl gate2_output_directory bit|xsa" }
lassign $argv out phase
set out [file normalize $out]
open_project [file join $out project gate2.xpr]
open_run impl_1
foreach type {max min} {
  set path [get_timing_paths -delay_type $type -max_paths 1]
  if {[llength $path] != 1 || [get_property SLACK $path] < 0.0} {
    error "Cannot generate an image for failed $type timing"
  }
}
set bit [file join [get_property DIRECTORY [get_runs impl_1]] thermo5_gate2_top.bit]
if {$phase eq "bit"} {
  write_debug_probes -force [file join $out gate2.ltx]
  write_bitstream -force $bit
  puts GATE2_BIT_COMPLETE
} elseif {$phase eq "xsa"} {
  if {![file isfile $bit]} { error "Missing implementation bitstream" }
  file copy -force $bit [file join $out gate2.bit]
  write_hw_platform -fixed -include_bit -force -file [file join $out gate2.xsa]
  puts GATE2_IMAGE_COMPLETE
} else { error "Choose bit or xsa" }
