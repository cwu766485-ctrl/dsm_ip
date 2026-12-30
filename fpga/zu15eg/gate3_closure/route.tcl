# Resume a candidate with completed synthesis. Use only one route at a time.
if {[llength $argv] != 1} { error "usage: route.tcl candidate_output" }
set out [file normalize [lindex $argv 0]]
set closure [file dirname [file normalize [info script]]]
open_project [file join $out project gate2.xpr]
if {[get_property PROGRESS [get_runs synth_1]] ne "100%" ||
    ![string match "*Complete*" [get_property STATUS [get_runs synth_1]]]} {
    error "Candidate synthesis is incomplete"
}
set ref_path [file join $out incremental-reference.txt]
if {[file isfile $ref_path]} {
    set fid [open $ref_path r]
    set reference [file normalize [string trim [read $fid]]]
    close $fid
    if {![file isfile $reference]} { error "Missing checked incremental reference DCP" }
    set_property INCREMENTAL_CHECKPOINT $reference [get_runs impl_1]
}
set_param general.maxThreads 8
launch_runs impl_1 -to_step route_design -jobs 1
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] ne "100%" ||
    ![string match "route_design Complete*" [get_property STATUS [get_runs impl_1]]]} {
    error "Candidate routing is incomplete"
}
open_run impl_1
source [file join $closure ../gate1a/report.tcl]
report_bus_skew -file [file join $out bus_skew.rpt]
