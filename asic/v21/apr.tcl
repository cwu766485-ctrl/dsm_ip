# Digital standard-cell block implementation, common physical rules and dimensions.
set out $::env(V21_APR_OUT)
set pdk $::env(V21_PDK)
set tech $pdk/full/tech/N28_PRTF_Syn_v1d5a/tsmcn28_9lm4X2Y2RUTRDL.tf
set ref $pdk/full/ndm/tcbn28hpcplusbwp7t40p140.ndm
set_host_options -max_cores 4
create_lib -technology $tech -ref_libs [list $ref] $out/design.ndm
read_verilog -top $::env(V21_APR_TOP) $::env(V21_APR_NETLIST)
link_block
read_sdc $::env(V21_APR_SDC)
read_parasitic_tech -tlup $pdk/rc/cln28hpc+_1p09m+ut-alrdl_4x2y2r_typical.tluplus -name typical
set_parasitic_parameters -early_spec typical -late_spec typical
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
create_pg_std_cell_conn_pattern rail_pattern -layers M1
set_pg_strategy rail_strategy -core -pattern {{pattern: rail_pattern} {nets: {VDD VSS}}}
create_pg_mesh_pattern mesh_pattern -layers {
  {{vertical_layer: M8} {width: 1.0} {spacing: interleaving} {pitch: 20} {offset: 3}}
  {{horizontal_layer: M7} {width: 0.4} {spacing: interleaving} {pitch: 20} {offset: 3}}
  {{vertical_layer: M6} {width: 0.3} {spacing: interleaving} {pitch: 20} {offset: 3}}
}
set_pg_strategy mesh_strategy -core -pattern {{pattern: mesh_pattern} {nets: {VDD VSS}}}
compile_pg -strategies {rail_strategy mesh_strategy}
redirect -file $out/pg_connectivity.rpt {check_pg_connectivity}
redirect -file $out/pg_drc.rpt {check_pg_drc}
save_block -as floorplan
redirect -file $out/floorplan.rpt {report_design -floorplan}
puts V21_APR_FLOORPLAN_COMPLETE
place_opt
save_block -as placed
redirect -file $out/place_qor.rpt {report_qor}
redirect -file $out/place_congestion.rpt {report_congestion}
puts V21_APR_PLACE_COMPLETE
clock_opt
save_block -as cts
redirect -file $out/cts_qor.rpt {report_qor}
redirect -file $out/clock.rpt {report_clock_qor}
puts V21_APR_CTS_COMPLETE
route_auto
route_opt
save_block -as routed
redirect -file $out/route_qor.rpt {report_qor}
redirect -file $out/route_check.rpt {check_routes}
write_verilog $out/postroute.v
write_sdc $out/postroute.sdc
write_parasitics -format spef -output $out/postroute
puts V21_APR_ROUTE_COMPLETE
exit
