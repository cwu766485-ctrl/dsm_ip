# =============================================================================
# Thermo5 V1.5 Round 8.1 Surgical 1-Buffer ECO for EF1 Internal Reset Removal
# Evaluates inserting a single RVT buffer on:
#   g_product_u_core/u_cdc/u_c_reset/sync_q_reg_1_/Q
# to eliminate the -8.8 ps FFG removal violation on 26 u_cdc/*_reg/CDN pins
# without re-synthesizing or relaxing the formal SDC.
#
# Required env:
#   DSM_ASIC_IN_DDC         : input Round 8 .ddc path
#   DSM_ASIC_STDCELL_DB     : worst setup corner .db (ssg0p81vm40c)
#   DSM_ASIC_MIN_STDCELL_DB : best hold corner .db  (ffg0p99vm40c)
#   DSM_ASIC_RUN_DIR        : output directory
# =============================================================================

set ROOT [file normalize [file join [file dirname [info script]] .. ..]]

foreach v {DSM_ASIC_IN_DDC DSM_ASIC_STDCELL_DB DSM_ASIC_MIN_STDCELL_DB DSM_ASIC_RUN_DIR} {
  if {![info exists ::env($v)] || $::env($v) eq ""} {
    error "Missing required environment variable: $v"
  }
}

set in_ddc [file normalize $::env(DSM_ASIC_IN_DDC)]
set db     [file normalize $::env(DSM_ASIC_STDCELL_DB)]
set min_db [file normalize $::env(DSM_ASIC_MIN_STDCELL_DB)]
set run    [file normalize $::env(DSM_ASIC_RUN_DIR)]

set max_cores 4
if {[info exists ::env(DSM_ASIC_MAX_CORES)] && $::env(DSM_ASIC_MAX_CORES) ne ""} {
  set max_cores $::env(DSM_ASIC_MAX_CORES)
}
set_host_options -max_cores $max_cores

file mkdir $run/reports $run/netlist $run/work
define_design_lib WORK -path $run/work

set_app_var target_library [list $db]
set_app_var link_library   [list * $db $min_db]
set_app_var symbol_library {}
set_app_var verilogout_no_tri true
set_min_library $db -min_version $min_db
set_app_var enable_recovery_removal_arcs true

set_svf $run/netlist/thermo5_asic_ef1_r8p1_eco.svf

read_ddc $in_ddc
current_design thermo5_asic_tx_top
if {![link]} {
  error "Link failed on $in_ddc"
}

# Re-apply official V1.5 formal SDC
reset_design
source $ROOT/asic/constraints/thermo5_asic_tx_top.sdc
set_dont_touch_network [all_clocks]

set target_pin [get_pins -quiet g_product_u_core/u_cdc/u_c_reset/sync_q_reg_1_/Q]
if {[sizeof_collection $target_pin] != 1} {
  error "Expected 1 target pin g_product_u_core/u_cdc/u_c_reset/sync_q_reg_1_/Q, found [sizeof_collection $target_pin]"
}

set eco_cell ""
foreach cand {BUFFD4BWP7T40P140 BUFFD2BWP7T40P140 BUFFD1BWP7T40P140} {
  set c [get_lib_cells -quiet */$cand]
  if {[sizeof_collection $c] > 0} {
    set eco_cell [get_object_name [index_collection $c 0]]
    break
  }
}
if {$eco_cell eq ""} {
  error "Could not find any RVT BUFFD{4,2,1}BWP7T40P140 cell in target_library"
}
puts "INFO: Applying 1-buffer ECO on sync_q_reg_1_/Q using $eco_cell"

insert_buffer $target_pin $eco_cell \
  -new_cell_names u_r8p1_c_reset_rem_buf -new_net_names n_r8p1_c_reset_rem_buf

change_names -rules verilog -hierarchy

redirect -file $run/reports/check_design_post.rpt {check_design}
redirect -file $run/reports/check_timing_post.rpt {check_timing}
redirect -file $run/reports/qor.rpt               {report_qor}
redirect -file $run/reports/area.rpt              {report_area -hierarchy}
redirect -file $run/reports/power.rpt             {report_power -hierarchy}
redirect -file $run/reports/timing_setup.rpt      {report_timing -delay_type max -max_paths 20 -input_pins -nets -transition_time -capacitance}
redirect -file $run/reports/timing_hold.rpt       {report_timing -delay_type min -max_paths 20 -input_pins -nets -transition_time -capacitance}
redirect -file $run/reports/timing_recovery.rpt   {report_timing -delay_type max -group **async_default** -max_paths 10 -input_pins -nets}
redirect -file $run/reports/timing_removal.rpt    {report_timing -delay_type min -group **async_default** -max_paths 10 -input_pins -nets}
redirect -file $run/reports/constraints.rpt       {report_constraint -all_violators}

write_file -format verilog -hierarchy -output $run/netlist/thermo5_asic_ef1_syn.v
write_file -format ddc     -hierarchy -output $run/netlist/thermo5_asic_ef1.ddc
write_sdc -nosplit $run/netlist/thermo5_asic_ef1.sdc
set_svf -off

set unmapped [get_cells -quiet -hierarchical -filter "is_unmapped == true"]
set latches  [all_registers -level_sensitive]
set f [open $run/reports/mapping_status.txt w]
puts $f "sku=ef1"
puts $f "eco_cell=$eco_cell"
puts $f "unmapped_cells=[sizeof_collection $unmapped]"
puts $f "latches=[sizeof_collection $latches]"
close $f

if {[sizeof_collection $unmapped] != 0 || [sizeof_collection $latches] != 0} {
  error "Invalid mapped design: unmapped=[sizeof_collection $unmapped] latches=[sizeof_collection $latches]"
}

puts "THERMO5_V15_R8P1_ECO_COMPLETE SKU=ef1 ECO_CELL=$eco_cell"
exit 0
