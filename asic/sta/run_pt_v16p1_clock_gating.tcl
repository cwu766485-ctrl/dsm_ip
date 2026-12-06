# =============================================================================
# Thermo5 V1.6.1 PrimeTime Single-Corner STA and ICG Check Coverage
# Required env:
#   DSM_PT_SKU      : ef1 | mash11
#   DSM_PT_CORNER   : corner name (e.g. ssg0p72v125c)
#   DSM_PT_NETLIST  : path to gate-level Verilog netlist
#   DSM_PT_SDC      : path to SDC constraints
#   DSM_PT_LIB_DB   : path to corner .db library
#   DSM_PT_RUN_DIR  : output report directory for this corner
# Optional env:
#   DSM_PT_OCV_EARLY : early timing derate (default 0.95)
#   DSM_PT_OCV_LATE  : late timing derate  (default 1.05)
# =============================================================================

foreach v {DSM_PT_SKU DSM_PT_CORNER DSM_PT_NETLIST DSM_PT_SDC DSM_PT_LIB_DB DSM_PT_RUN_DIR} {
  if {![info exists ::env($v)] || $::env($v) eq ""} {
    error "Missing required environment variable: $v"
  }
}

set sku     $::env(DSM_PT_SKU)
set corner  $::env(DSM_PT_CORNER)
set netlist [file normalize $::env(DSM_PT_NETLIST)]
set sdc     [file normalize $::env(DSM_PT_SDC)]
set db      [file normalize $::env(DSM_PT_LIB_DB)]
set run     [file normalize $::env(DSM_PT_RUN_DIR)]

set ocv_early 0.95
if {[info exists ::env(DSM_PT_OCV_EARLY)] && $::env(DSM_PT_OCV_EARLY) ne ""} {
  set ocv_early $::env(DSM_PT_OCV_EARLY)
}
set ocv_late 1.05
if {[info exists ::env(DSM_PT_OCV_LATE)] && $::env(DSM_PT_OCV_LATE) ne ""} {
  set ocv_late $::env(DSM_PT_OCV_LATE)
}

file mkdir $run

set_app_var target_library [list $db]
set_app_var link_path [list * $db]
set_app_var timing_remove_clock_reconvergence_pessimism true
set_app_var timing_report_unconstrained_paths false

read_verilog $netlist
current_design thermo5_asic_tx_top
link_design

if {![read_sdc $sdc]} {
  error "Failed to read SDC cleanly: $sdc"
}

if {$ocv_early != 1.0 || $ocv_late != 1.0} {
  set_timing_derate -early $ocv_early
  set_timing_derate -late  $ocv_late
}

update_timing -full

redirect -file $run/check_timing.rpt        {check_timing -verbose}
redirect -file $run/qor.rpt                 {report_qor}
redirect -file $run/global_timing.rpt       {report_global_timing -separate_all_groups}
redirect -file $run/analysis_coverage.rpt   {report_analysis_coverage}
redirect -file $run/timing_setup.rpt        {report_timing -delay_type max -max_paths 20 -input_pins -nets -transition_time -capacitance -nosplit}
redirect -file $run/timing_hold.rpt         {report_timing -delay_type min -max_paths 20 -input_pins -nets -transition_time -capacitance -nosplit}
redirect -file $run/timing_recovery.rpt     {report_timing -delay_type max -path_type full -max_paths 10 -nosplit -to [all_registers -async_pins]}
redirect -file $run/timing_removal.rpt      {report_timing -delay_type min -path_type full -max_paths 10 -nosplit -to [all_registers -async_pins]}
redirect -file $run/clock_gating_check.rpt {
  report_analysis_coverage -check_type {clock_gating_setup clock_gating_hold} \
    -status_details {met violated untested} -significant_digits 6 -nosplit
}
redirect -file $run/clock_gating_check_summary.rpt {report_clock_gating_check -nosplit}
redirect -file $run/constraints.rpt         {report_constraint -all_violators -nosplit}

# Extract worst setup & hold slacks directly from PrimeTime collections
set max_paths [get_timing_paths -delay_type max -max_paths 1]
set min_paths [get_timing_paths -delay_type min -max_paths 1]
set setup_wns "NA"
set hold_wns  "NA"
if {[sizeof_collection $max_paths] > 0} {
  set setup_wns [get_attribute [index_collection $max_paths 0] slack]
}
if {[sizeof_collection $min_paths] > 0} {
  set hold_wns [get_attribute [index_collection $min_paths 0] slack]
}

set f [open $run/summary.txt w]
puts $f "sku=$sku"
puts $f "corner=$corner"
puts $f "ocv_early=$ocv_early"
puts $f "ocv_late=$ocv_late"
puts $f "setup_wns=$setup_wns"
puts $f "hold_wns=$hold_wns"
close $f

puts "THERMO5_V15_PT_CORNER_COMPLETE SKU=$sku CORNER=$corner SETUP_WNS=$setup_wns HOLD_WNS=$hold_wns"
exit 0
