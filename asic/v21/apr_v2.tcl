# Digital standard-cell block implementation, common physical rules and dimensions.
set out $::env(V21_APR_OUT)
set pdk $::env(V21_PDK)
set tech $pdk/full/tech/N28_PRTF_Syn_v1d5a/tsmcn28_9lm4X2Y2RUTRDL.tf
set ref $pdk/full/ndm/tcbn28hpcplusbwp7t40p140.ndm
set_host_options -max_cores 4
set_svf $out/apr.svf
create_lib -technology $tech -ref_libs [list $ref] $out/design.ndm
read_verilog -top $::env(V21_APR_TOP) $::env(V21_APR_NETLIST)
link_block
# The installed NDM frame VIA1 rules differ from the design technology.
set_app_options -name lib.setting.enable_via_region_override -value true
derive_design_level_via_regions
# Common MCMM scenarios. Typical RC is diagnostic until signoff RC mapping is supplied.
read_parasitic_tech -tlup $pdk/rc/cln28hpc+_1p09m+ut-alrdl_4x2y2r_typical.tluplus -name typical
set pvt_cases {{ssg0p81vm40c 0.81 -40} {ssg0p81v125c 0.81 125} {ffg0p99vm40c 0.99 -40} {ffg0p99v125c 0.99 125} {tt0p9v25c 0.90 25}}
foreach setting $pvt_cases {
  lassign $setting corner voltage temp
  create_corner $corner
  create_scenario -mode default -corner $corner -name $corner
  current_scenario $corner
  read_sdc $::env(V21_APR_SDC)
  set_process_number 1.0 -corners [get_corners $corner]
  set_temperature $temp -corners [get_corners $corner]
  set_voltage $voltage -corners [get_corners $corner]
  set_parasitic_parameters -corners [get_corners $corner] -early_spec typical -late_spec typical -early_temperature $temp -late_temperature $temp
  set_timing_derate -early 0.95
  set_timing_derate -late 1.05
  set_scenario_status $corner -active true -setup true -hold true
}
if {[sizeof_collection [get_scenarios -quiet default]] > 0} {
  set_scenario_status default -active false
}
redirect -file $out/pvt.rpt {report_pvt}
redirect -file $out/pvt_mismatch.rpt {report_pvt -mismatched -object_list [get_cells -hierarchical -filter "is_hierarchical == false"]}
redirect -file $out/corners.rpt {report_corners}
redirect -file $out/scenarios.rpt {report_scenarios}
set side $::env(V21_APR_SIDE)
initialize_floorplan -boundary [list [list 0 0] [list $side $side]] -core_offset {5 5 5 5}
set_ignored_layers -min_routing_layer M2 -max_routing_layer M9
if {[info exists ::env(V21_APR_PIN_REF)] && $::env(V21_APR_PIN_REF) ne ""} {
  read_pin_constraints -file_name $::env(V21_APR_PIN_REF)
}
place_pins -self
write_pin_constraints -file_name $out/pin_constraints.txt -from_existing_pins -self
# Block-level power grid, independent of candidate architecture.
create_net -power VDD
create_net -ground VSS
connect_pg_net -automatic
create_pg_std_cell_conn_pattern rail_pattern -layers M1 -rail_width {0.10 0.10} -rail_shift {0.0 0.0} -mark_as_follow_pin true -check_std_cell_drc true
set_pg_strategy rail_strategy -core -pattern {{pattern: rail_pattern} {nets: {VDD VSS}}}
create_pg_mesh_pattern mesh_pattern -layers {
  {{horizontal_layer: M8} {width: 1.0} {spacing: interleaving} {pitch: 20} {offset: 3}}
  {{vertical_layer: M7} {width: 0.4} {spacing: interleaving} {pitch: 20} {offset: 3}}
  {{horizontal_layer: M6} {width: 0.3} {spacing: interleaving} {pitch: 20} {offset: 3}}
  {{vertical_layer: M5} {width: 0.3} {spacing: interleaving} {pitch: 20} {offset: 3}}
}
set_pg_strategy mesh_strategy -core -pattern {{pattern: mesh_pattern} {nets: {VDD VSS}}}
compile_pg -strategies {rail_strategy mesh_strategy}
redirect -file $out/pg_connectivity.rpt {check_pg_connectivity}
redirect -file $out/pg_drc.rpt {check_pg_drc}
save_block -as floorplan
redirect -file $out/floorplan.rpt {report_design -floorplan}
puts V21_APR_FLOORPLAN_COMPLETE
place_opt
redirect -file $out/place_legality.rpt {check_legality -verbose}
connect_pg_net -automatic
redirect -file $out/place_pg_connectivity.rpt {check_pg_connectivity}
redirect -file $out/place_pg_drc.rpt {check_pg_drc}
save_block -as placed
redirect -file $out/place_qor.rpt {report_qor}
redirect -file $out/place_congestion.rpt {report_congestion}
puts V21_APR_PLACE_COMPLETE
clock_opt
redirect -file $out/cts_legality.rpt {check_legality -verbose}
redirect -file $out/cts_pg_connectivity.rpt {check_pg_connectivity}
redirect -file $out/cts_pg_drc.rpt {check_pg_drc}
save_block -as cts
redirect -file $out/cts_qor.rpt {report_qor}
redirect -file $out/clock.rpt {report_clock_qor}
puts V21_APR_CTS_COMPLETE
# Reapply unchanged block-port budgets after clock-tree propagation.
set boundary_io [file join [file dirname $::env(V21_APR_SDC)] boundary_io.tcl]
if {[file exists $boundary_io]} {
  foreach setting $pvt_cases {
    lassign $setting corner voltage temp
    current_scenario $corner
    source $boundary_io
    set_propagated_clock [all_clocks]
  }
}
route_auto
route_opt
# Complete the standard-cell row fill with the matching 7-track RVT family.
set filler_cells [get_lib_cells -quiet */FILL*BWP7T40P140]
if {[sizeof_collection $filler_cells] == 0} {error "matching filler cells unavailable"}
create_stdcell_fillers -lib_cells $filler_cells -prefix v21_fill
connect_pg_net -automatic
redirect -file $out/route_legality.rpt {check_legality -verbose}
puts V21_APR_FILLER_COMPLETE
save_block -as routed
redirect -file $out/route_qor.rpt {report_qor}
redirect -file $out/route_check.rpt {check_routes}
redirect -file $out/route_pg_connectivity.rpt {check_pg_connectivity}
redirect -file $out/route_pg_drc.rpt {check_pg_drc}
write_verilog $out/postroute.v
current_scenario tt0p9v25c
write_sdc -output $out/postroute.sdc
foreach setting $pvt_cases {
  lassign $setting corner voltage temp
  current_scenario $corner
  write_parasitics -format spef -corner $corner -output $out/postroute_${corner}
}
set_svf -off
puts V21_APR_ROUTE_COMPLETE
exit
