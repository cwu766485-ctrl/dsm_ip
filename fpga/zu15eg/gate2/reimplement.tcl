# Repeat implementation after a constraint-only correction. The caller must
# preserve the previous implementation directory and reports before the reset.
if {[llength $argv] != 1} { error "usage: reimplement.tcl output_directory" }
set out [file normalize [lindex $argv 0]]
set here [file dirname [file normalize [info script]]]
if {![string match 2026.1* [version -short]]} { error "Gate 2 needs Vivado 2026.1" }
set_param general.maxThreads 4
open_project [file join $out project gate2.xpr]
if {[get_property PROGRESS [get_runs synth_1]] ne "100%"} { error "Missing completed synthesis" }
reset_run impl_1
set_property STEPS.INIT_DESIGN.TCL.POST [file join $here apply_constraints.tcl] [get_runs impl_1]
launch_runs impl_1 -to_step route_design -jobs 1
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} { error "Gate 2 implementation failed" }
open_run impl_1
source [file join $here ../gate1a/report.tcl]
report_bus_skew -file [file join $out bus_skew.rpt]
