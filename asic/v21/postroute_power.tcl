# =============================================================================
# Thermo5 V1.6 PrimePower Activity-Based Power Analysis Script
# Required env:
#   DSM_PWR_SKU        : ef1 | mash11
#   DSM_PWR_SCENARIO   : active_256qam | duty_50 | duty_10 | idle_muted | vectorless
#   DSM_PWR_CORNER     : corner name (e.g. tt0p9v25c)
#   DSM_PWR_NETLIST    : path to mapped Verilog netlist
#   DSM_PWR_SDC        : path to SDC constraints
#   DSM_PWR_LIB_DB     : path to corner .db library
#   DSM_PWR_RUN_DIR    : output report directory for this run
# Optional env:
#   DSM_PWR_SAIF       : path to SAIF activity file (required unless vectorless)
#   DSM_PWR_STRIP_PATH : SAIF instance strip path (default tb_thermo5_asic_power/dut)
# =============================================================================

foreach v {DSM_PWR_SKU DSM_PWR_SCENARIO DSM_PWR_CORNER DSM_PWR_NETLIST DSM_PWR_SDC DSM_PWR_LIB_DB DSM_PWR_RUN_DIR} {
  if {![info exists ::env($v)] || $::env($v) eq ""} {
    error "Missing required environment variable: $v"
  }
}

set sku      $::env(DSM_PWR_SKU)
set scenario $::env(DSM_PWR_SCENARIO)
set corner   $::env(DSM_PWR_CORNER)
set netlist  [file normalize $::env(DSM_PWR_NETLIST)]
set sdc      [file normalize $::env(DSM_PWR_SDC)]
set db       [file normalize $::env(DSM_PWR_LIB_DB)]
set run      [file normalize $::env(DSM_PWR_RUN_DIR)]

set strip_path "tb_thermo5_asic_power/dut"
if {[info exists ::env(DSM_PWR_STRIP_PATH)] && $::env(DSM_PWR_STRIP_PATH) ne ""} {
  set strip_path $::env(DSM_PWR_STRIP_PATH)
}

set name_map ""
if {[info exists ::env(DSM_PWR_NAME_MAP)] && $::env(DSM_PWR_NAME_MAP) ne ""} {
  set name_map [file normalize $::env(DSM_PWR_NAME_MAP)]
}

set saif ""
if {$scenario ne "vectorless"} {
  if {![info exists ::env(DSM_PWR_SAIF)] || $::env($v) eq ""} {
    # check DSM_PWR_SAIF explicitly
  }
  if {![info exists ::env(DSM_PWR_SAIF)] || $::env(DSM_PWR_SAIF) eq ""} {
    error "Missing DSM_PWR_SAIF for scenario '$scenario'"
  }
  set saif [file normalize $::env(DSM_PWR_SAIF)]
  if {![file exists $saif]} {
    error "SAIF file not found: $saif"
  }
}

file mkdir $run

set_app_var power_enable_analysis true
set_app_var power_analysis_mode averaged
set_app_var target_library [list $db]
set_app_var link_path [list * $db]

read_verilog $netlist
current_design $::env(V21_PWR_TOP)
link_design

if {![read_sdc $sdc]} {
  error "Failed to read SDC cleanly: $sdc"
}

if {$scenario ne "vectorless"} {
  if {$name_map ne "" && [file exists $name_map]} {
    puts "INFO: Sourcing RTL-to-gate SAIF name map: $name_map"
    source $name_map
  }
  read_saif -strip_path $strip_path $saif
}

read_parasitics $::env(V21_POST_SPEF)
set_propagated_clock [all_clocks]
update_timing -full
check_power
update_power

redirect -file $run/check_power.rpt               {check_power -verbose}
source [file join [file dirname [info script]] ramp_audit.tcl]
v21_audit_ramps $run
redirect -file $run/switching_activity.rpt        {report_switching_activity -coverage}
redirect -file $run/switching_activity_hier.rpt   {report_switching_activity -coverage -hierarchy}
catch {redirect -file $run/switching_activity_summary.rpt {report_switching_activity -include_mapping_types}}
redirect -file $run/power_summary.rpt           {report_power -nosplit}
redirect -file $run/power_hierarchy.rpt         {report_power -hierarchy -levels 4 -nosplit}
redirect -file $run/power_clock_network.rpt {report_power -groups clock_network -nosplit}
redirect -file $run/clock_activity.rpt {
  puts "Primary clock ports"
  puts [get_switching_activity -toggle_rate [get_ports -quiet {core_clk s_axis_aclk s_axil_aclk clk}]]
  set icg_cells [get_cells -hierarchical -quiet -filter {ref_name =~ CKLNQ* || ref_name =~ CKLHQ*}]
  if {[sizeof_collection $icg_cells] > 0} {
    puts "ICG clock outputs"
    set icg_outputs [get_pins -of_objects $icg_cells -filter {direction == out}]
    foreach activity [get_switching_activity -toggle_rate $icg_outputs] {
      puts $activity
    }
  }
}

set f [open $run/summary.txt w]
puts $f "sku=$sku"
puts $f "scenario=$scenario"
puts $f "corner=$corner"
puts $f "saif=$saif"
close $f

set_app_var power_clock_network_include_register_clock_pin_power false
redirect -file $run/clock_network_without_register_pin.rpt {report_power -groups clock_network -nosplit}
set_app_var power_clock_network_include_register_clock_pin_power true
redirect -file $run/units.rpt {report_units}
puts "THERMO5_V16_POWER_COMPLETE SKU=$sku SCENARIO=$scenario CORNER=$corner"
exit 0
