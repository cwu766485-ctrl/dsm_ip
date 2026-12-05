# Run from a fresh output directory with sg_shell -tcl <absolute script path>.
# DSM_SG_NETLIST and DSM_SG_LIBERTY identify the mapped netlist and its library.
set root [file normalize [file join [file dirname [info script]] .. .. ..]]
foreach var {DSM_SG_NETLIST DSM_SG_LIBERTY SPYGLASS_HOME} {
  if {![info exists ::env($var)] || $::env($var) eq ""} {
    error "Missing $var"
  }
}

new_project thermo5_structural
set_option top thermo5_asic_tx_top
set_option enable_gateslib_autocompile yes
read_file -type gateslib [file normalize $::env(DSM_SG_LIBERTY)]
read_file -type verilog [file normalize $::env(DSM_SG_NETLIST)]
read_file -type sgdc $root/asic/constraints/thermo5_asic_tx_top_struct.sgdc
current_methodology $::env(SPYGLASS_HOME)/GuideWare/2021.09/block/netlist_handoff

foreach goal {cdc/cdc_verify_struct rdc/rdc_verify_struct} {
  current_goal $goal
  run_goal
  write_report moresimple > [file tail $goal].rpt
  puts "THERMO5_ASIC_STRUCT_REPORT_WRITTEN $goal"
}
exit
