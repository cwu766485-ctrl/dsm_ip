set out $::env(V21_PWR_OUT)
set_app_var power_enable_analysis true
set_app_var power_analysis_mode averaged
set_app_var link_path [list * $::env(V21_PWR_DB)]
read_verilog $::env(V21_PWR_NETLIST)
current_design $::env(V21_PWR_TOP)
if {![link_design]} {error "link failed"}
if {![read_sdc $::env(V21_PWR_SDC)]} {error "SDC failed"}
read_saif -strip_path tb_four_gate/dut $::env(V21_PWR_SAIF)
update_timing -full
check_power
update_power
redirect -file $out/check_power.rpt {check_power -verbose}
source [file join [file dirname [info script]] ramp_audit.tcl]
v21_audit_ramps $out
redirect -file $out/switching_activity.rpt {report_switching_activity -coverage}
redirect -file $out/switching_activity_hier.rpt {report_switching_activity -coverage -hierarchy}
redirect -file $out/power_summary.rpt {report_power -nosplit}
redirect -file $out/power_hierarchy.rpt {report_power -hierarchy -levels 4 -nosplit}
redirect -file $out/power_clock_network.rpt {report_power -groups clock_network -nosplit}
set_app_var power_clock_network_include_register_clock_pin_power false
redirect -file $out/clock_network_without_register_pin.rpt {report_power -groups clock_network -nosplit}
set_app_var power_clock_network_include_register_clock_pin_power true
catch {redirect -file $out/switching_activity_summary.rpt {report_switching_activity -include_mapping_types}}
redirect -file $out/units.rpt {report_units}
puts V21_POWER_COMPLETE
exit
