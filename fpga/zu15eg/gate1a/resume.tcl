# Continue a Gate 1A run from its last completed implementation checkpoint.
if {[llength $argv] != 1} { error "usage: resume.tcl gate1a_output_directory" }
if {![string match 2026.1* [version -short]]} { error "Gate 1A requires Vivado 2026.1" }
set here [file dirname [file normalize [info script]]]
set out [file normalize [lindex $argv 0]]
set run [file join $out project gate1a.runs impl_1]
set root [file join $run thermo5_gate1a_top]
set_param general.maxThreads 4
if {[file isfile ${root}_routed.dcp]} {
  open_checkpoint ${root}_routed.dcp
} else {
  if {[file isfile ${root}_placed.dcp]} {
    open_checkpoint ${root}_placed.dcp
  } else {
    open_checkpoint ${root}_opt.dcp
    if {[llength [get_clocks -quiet board_refclk]] != 1} {
      error "Checkpoint is missing the Gate 0 board clock"
    }
    place_design
    write_checkpoint ${root}_placed.dcp
  }
  route_design
  write_checkpoint ${root}_routed.dcp
}
if {[llength [get_clocks -quiet board_refclk]] != 1} {
  error "Checkpoint is missing the Gate 0 board clock"
}
source [file join $here report.tcl]
