# Exercise the standard-cell models and exact exported test protocol.
read_netlist -library $::env(DSM_DFT_CELL_VERILOG)
read_netlist $::env(DSM_DFT_SCAN_NETLIST)
run_build_model thermo5_asic_tx_top
set_drc $::env(DSM_DFT_SCAN_SPF)
run_drc
report_rules -fail
report_scan_chains
set_faults -model stuck
add_faults -all
if {[info exists ::env(DSM_DFT_ATPG_ABORT_LIMIT)]} {
    set_atpg -abort_limit $::env(DSM_DFT_ATPG_ABORT_LIMIT)
}
run_atpg
report_faults -summary
report_faults -class AU -max 40
report_faults -class ND -max 40
write_patterns stuck_at.stil -format STIL -replace
write_patterns serial_validation.stil -format STIL -serial -first 0 -last 7 -replace
run_simulation -sequential -last_pattern 7 -max_fails 20
puts "THERMO5_STUCK_AT_RUN_COMPLETE"
exit -force
