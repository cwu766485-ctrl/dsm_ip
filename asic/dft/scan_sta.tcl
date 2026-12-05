# Pre-layout functional, shift and capture timing with the tester protocol.
set mode $::env(DSM_DFT_STA_MODE)
set db $::env(DSM_DFT_DB)
set_app_var link_path [list * $db]
read_verilog $::env(DSM_DFT_SCAN_NETLIST)
current_design thermo5_asic_tx_top
if {![link_design]} {exit 2}

if {$mode eq "functional"} {
    if {![read_sdc $::env(DSM_DFT_FUNCTIONAL_SDC)]} {exit 3}
    set_case_analysis 0 [get_ports $::env(DSM_DFT_FUNCTIONAL_TEST_INPUTS)]
} else {
    set_case_analysis 1 [get_ports {test_se test_reset_disable}]
    set_case_analysis [expr {$mode eq "shift"}] [get_ports scan_enable]
    set_case_analysis 1 [get_ports {s_axil_aresetn s_axis_aresetn core_aresetn}]
    foreach clock {s_axil_aclk s_axis_aclk core_clk} {
        create_clock -name $clock -period 100 -waveform {45 55} [get_ports $clock]
    }
    set_clock_groups -asynchronous -group s_axil_aclk -group s_axis_aclk -group core_clk
    create_clock -name tester_drive -period 100 -waveform {0 50}
    if {$mode eq "shift"} {
        create_clock -name tester_strobe -period 100 -waveform {90 95}
    } else {
        create_clock -name tester_strobe -period 100 -waveform {40 90}
    }
    set functional_inputs [remove_from_collection [all_inputs] \
        [get_ports {s_axil_aclk s_axis_aclk core_clk s_axil_aresetn s_axis_aresetn core_aresetn test_se test_mode test_reset_disable scan_enable}]]
    set scan_inputs {}
    set scan_outputs {}
    foreach {scan_in scan_out clock} $::env(DSM_DFT_CHAIN_IO) {
        lappend scan_inputs $scan_in
        lappend scan_outputs $scan_out
    }
    if {$mode eq "shift"} {
        set test_inputs [get_ports $scan_inputs]
        set test_outputs [get_ports $scan_outputs]
    } else {
        set test_inputs [remove_from_collection $functional_inputs [get_ports $scan_inputs]]
        set test_outputs [remove_from_collection [all_outputs] [get_ports $scan_outputs]]
    }
    set_input_delay -clock tester_drive 0 $test_inputs
    set_output_delay -clock tester_strobe 0 $test_outputs
    # Functional outputs retain their nominal external load during shift,
    # even though the tester only strobes the dedicated scan outputs.
    set_load 0.015 [all_outputs]
}

# Use the v1.6.1 nominal output load for the added scan output pins.
set_load 0.015 [get_ports test_so*]
set_timing_derate -early 0.95
set_timing_derate -late 1.05
update_timing
check_timing -verbose > check_timing.rpt
report_analysis_coverage > analysis_coverage.rpt
report_constraint -all_violators > violations.rpt
report_clock_gating_check > clock_gating.rpt
report_global_timing > global_timing.rpt
report_qor > qor.rpt
set metrics [open timing_summary.txt w]
foreach {name type} {setup max hold min} {
    set path [get_timing_paths -delay_type $type -max_paths 1]
    if {[sizeof_collection $path] == 1} {
        puts $metrics "$name [get_attribute $path slack]"
    } else {
        puts $metrics "$name NA"
    }
}
close $metrics
write_sdc mode.sdc
report_timing -delay_type max -max_paths 10 > setup.rpt
report_timing -delay_type min -max_paths 10 > hold.rpt
puts "THERMO5_DFT_STA_REPORTS_COMPLETE"
exit 0
