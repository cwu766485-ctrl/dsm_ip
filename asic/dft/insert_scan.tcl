# Insert uncompressed single-clock chains into a frozen Thermo5 DDC.
# The runner supplies verified paths and executes each SKU in an isolated directory.
set top thermo5_asic_tx_top
set db $::env(DSM_DFT_DB)
set min_db $::env(DSM_DFT_MIN_DB)
set_app_var target_library [list $db]
set_app_var link_library [list * $db $min_db]
set_min_library $db -min_version $min_db
set_app_var verilogout_no_tri true
set_host_options -max_cores 4
set_svf scan.svf

read_ddc $::env(DSM_DFT_DDC)
current_design $top
if {![link]} {
    puts stderr "DFT input failed to link"
    exit 2
}

puts "DFT_SCAN_LIBRARY_CANDIDATES [sizeof_collection [get_lib_cells */SDF*]]"
puts "DFT_ICG_LIBRARY_CANDIDATES [sizeof_collection [get_lib_cells */CKLNQ*]]"
report_area > input_area.rpt
check_design > input_check_design.rpt

set test_default_period 100
set test_default_delay 0
set test_default_strobe 40
foreach clock {s_axil_aclk s_axis_aclk core_clk} {
    set_dft_signal -view existing_dft -type ScanClock -port $clock -timing {45 55}
}
foreach reset {s_axil_aresetn s_axis_aresetn core_aresetn} {
    set_dft_signal -view existing_dft -type Reset -port $reset -active_state 0
}

# The input DDC records the ICG test pin as a scan-enable control.
# Keep that control independent of the scan multiplexer enable.
create_port -direction in {test_se test_reset_disable scan_enable}
set_dft_signal -view spec -type ScanEnable -port test_se -active_state 1 -usage clock_gating
set_dft_signal -view spec -type TestMode -port test_reset_disable -active_state 1
set_dft_signal -view spec -type ScanEnable -port scan_enable -active_state 1 -usage scan
# Hold derived asynchronous controls inactive in both shift and capture.
# AutoFix applies gates to the controls identified by D2/D3 checking.
set_dft_configuration -scan enable -connect_clock_gating enable -fix_reset enable -fix_set enable
foreach type {reset set} {
    if {![set_autofix_configuration -type $type -method gate -control_signal test_reset_disable]} {exit 4}
}
set_scan_configuration -style multiplexed_flip_flop -clock_mixing no_mix \
    -create_dedicated_scan_out_ports true -add_lockup true \
    -chain_count $::env(DSM_DFT_CHAINS)
create_test_protocol
dft_drc -pre_dft -verbose > pre_dft.rpt
preview_dft -show all > preview_dft.rpt
if {![insert_dft]} {
    puts stderr "DFT insertion command failed"
    exit 3
}
dft_drc -verbose > post_dft.rpt
report_scan_path -view existing_dft -chain all > scan_chains.rpt
report_scan_path -view existing_dft -cell all > scan_cells.rpt
report_dft_signal -view existing_dft > dft_signals.rpt
set icgs [get_cells -hierarchical -filter {ref_name =~ CKLNQ*}]
set checks [open icg_test_enable.rpt w]
set bad_icgs 0
foreach_in_collection icg $icgs {
    set te [get_pins -of_objects $icg -filter {name == TE}]
    set sources {}
    if {[sizeof_collection $te] == 1} {
        set sources [get_object_name [all_fanin -to $te -flat -startpoints_only -trace_arcs all]]
    }
    if {$sources ne "test_se"} {
        puts $checks "[get_object_name $icg] TE sources: $sources"
        incr bad_icgs
    }
}
puts $checks "ICG_COUNT [sizeof_collection $icgs]"
puts $checks "ICG_TE_SOURCE_MISMATCHES $bad_icgs"
close $checks
report_area > scan_area.rpt
check_design > scan_check_design.rpt
write -format verilog -hierarchy -output scan.v
write -format ddc -hierarchy -output scan.ddc
write_sdc scan_functional.sdc
write_test_protocol -output scan.spf
set_svf -off
puts "THERMO5_SCAN_EXPORT_COMPLETE"
exit
