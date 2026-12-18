# Run separately from the PS-DDR SoC project.
if {[llength $argv] != 1} { error "usage: mig.tcl output_directory" }
set out [file normalize [lindex $argv 0]]
set_param general.maxThreads 4
create_project mig [file join $out mig] -part xczu15eg-ffvb1156-2-i
source -notrace [file join $out board_preset.tcl]
create_ip -name ddr4 -vendor xilinx.com -library ip -module_name ddr4_diag
set_property -dict $ddr4_preset [get_ips ddr4_diag]
generate_target all [get_ips ddr4_diag]
report_property -file [file join $out mig_properties.rpt] [get_ips ddr4_diag]
open_example_project -dir [file join $out example] -in_process [get_ips ddr4_diag]
set_property xsim.simulate.runtime 0ns [get_filesets sim_1]
launch_simulation
run 2ms
close_sim
