# Compare the inserted implementation against the promoted Verilog in functional mode.
set top thermo5_asic_tx_top
set_host_options -max_cores 4
set_app_var synopsys_auto_setup true
set_svf $::env(DSM_DFT_SCAN_SVF)
read_db -technology_library $::env(DSM_DFT_DB)
read_verilog -r $::env(DSM_DFT_REFERENCE)
set_top r:/WORK/$top
read_verilog -i $::env(DSM_DFT_SCAN_NETLIST)
set_top i:/WORK/$top

foreach port $::env(DSM_DFT_FUNCTIONAL_TEST_INPUTS) {
    if {![set_constant i:/WORK/$top/$port 0]} {exit 2}
}
foreach port $::env(DSM_DFT_SCAN_OUTPUTS) {
    if {![set_dont_verify_points i:/WORK/$top/$port]} {exit 2}
}
report_dont_verify_points > excluded_scan_outputs.rpt
match
report_guidance -summary > guidance.rpt
report_black_boxes -all > black_boxes.rpt
report_unmatched_points > unmatched.rpt
set passed [verify]
report_status > status.rpt
report_failing_points > failing.rpt
report_aborted_points > aborted.rpt
if {!$passed} {exit 1}
puts "THERMO5_DFT_FUNCTIONAL_LEC_PASS"
exit 0
