# Run the frozen project flow with one insertion after the board design is built.
# Evaluate at global scope so the original flow and its helper procedures agree.
set closure [file dirname [file normalize [info script]]]
set gate2 [file normalize [file join $closure ../gate2]]
set file [open [file join $gate2 project.tcl] r]
set flow [read $file]
close $file
set anchor {source [file join $here ps_bd.tcl]}
if {[string first $anchor $flow] < 0} { error "Missing Gate 2 BD construction hook" }
set flow [string map [list {set here [file dirname [file normalize [info script]]]} {set here $gate2} \
    $anchor "$anchor\nsource \[file join \$closure route_dma_error.tcl\]"] $flow]
if {[lindex $argv 1] eq "socsim"} {
  set original [open [file join $gate2 tb_gate2_soc.sv] r]
  set bench [read $original]
  close $original
  set expected {if ((dma_status & 32'h70) !== 32'h20) $fatal(1,"Expected DMA slave error");}
  if {[string first $expected $bench] < 0} { error "Missing PS VIP DMA fault check" }
  set bench [string map [list $expected \
    {if ((dma_status & 32'h70) !== 32'h40) $fatal(1,"Expected DMA decode error");}] $bench]
  set candidate [file join [lindex $argv 2] tb_gate2_soc.sv]
  set generated [open $candidate w]
  puts -nonewline $generated $bench
  close $generated
  set flow [string map [list {[file join $here tb_gate2_soc.sv]} {$candidate}] $flow]
}
if {[info exists ::env(CLOSURE_SYNTH_ONLY)] && $::env(CLOSURE_SYNTH_ONLY) eq "1"} {
  set flow [string map [list {launch_runs impl_1 -to_step route_design -jobs 1} {exit}] $flow]
}
eval $flow
