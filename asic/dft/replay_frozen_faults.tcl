read_netlist -library $::env(DSM_DFT_CELL_VERILOG)
read_netlist $::env(DSM_DFT_SCAN_NETLIST)
run_build_model thermo5_asic_tx_top
set_drc $::env(DSM_DFT_SCAN_SPF)
run_drc
report_rules -fail
report_scan_chains
set_faults -model stuck
add_faults -all
set_patterns -external $::env(DSM_DFT_STUCK_AT)
report_patterns -summary
run_fault_sim
report_faults -summary
set_patterns -external $::env(DSM_DFT_SERIAL)
run_simulation -sequential -last_pattern 7 -max_fails 20
puts "THERMO5_FROZEN_PATTERN_FAULTSIM_COMPLETE"
exit -force
