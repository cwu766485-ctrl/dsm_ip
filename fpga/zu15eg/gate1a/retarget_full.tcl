# Implement full rate from a fresh, unplaced optimized netlist of the same SKU.
if {[llength $argv] != 3} {
  error "usage: retarget_full.tcl ef1|mash11 low_output_directory full_output_directory"
}
if {![string match 2026.1* [version -short]]} { error "Gate 1A requires Vivado 2026.1" }
lassign $argv sku low out
set here [file dirname [file normalize [info script]]]
set out [file normalize $out]
set root [file join $out project gate1a.runs impl_1 thermo5_gate1a_top]
set low_root [file join [file normalize $low] project gate1a.runs impl_1 thermo5_gate1a_top]
switch -- $sku {
  ef1 { set div 2 }
  mash11 { set div 4 }
  default { error "Unknown SKU $sku" }
}
if {![file isfile ${low_root}_routed.dcp] || ![file isfile [file join $low status.tsv]]} {
  error "Complete the low-rate route and reports before retargeting"
}
if {[file exists [file dirname $root]]} { error "Use a fresh full-rate project directory" }
file mkdir [file dirname $root]
set_param general.maxThreads 4
open_checkpoint ${low_root}_opt.dcp
set mmcm [get_cells clocks]
if {[llength $mmcm] != 1 || [get_property CLKOUT0_DIVIDE_F $mmcm] != 7 * $div ||
    [get_property CLKOUT1_DIVIDE $mmcm] != 4 * $div ||
    [llength [get_clocks -quiet board_refclk]] != 1} {
  error "Low-rate checkpoint does not match the specified SKU and Gate 0 clock"
}
set_property CLKOUT0_DIVIDE_F 7.000 $mmcm
set_property CLKOUT1_DIVIDE 4 $mmcm
foreach {pin mhz} {CLKOUT0 125.0 CLKOUT1 218.75} {
  set clk [get_clocks -of_objects [get_pins clocks/$pin]]
  if {[llength $clk] != 1 || abs([get_property PERIOD $clk] - 1000.0 / $mhz) > 0.005} {
    error "Failed to derive the requested $mhz MHz clock on $pin"
  }
}
place_design
write_checkpoint ${root}_placed.dcp
route_design -directive RuntimeOptimized
write_checkpoint ${root}_routed.dcp
source [file join $here report.tcl]
