set out $::env(V21_APR_OUT)
open_lib $out/design.ndm
open_block routed
check_pg_drc
catch {set errs [get_drc_error_data *]; puts "ERROR_DATA: [get_object_name $errs]"; report_drc_error -error_data $errs -report_type detailed} err
puts "DRC_REPORT status: $err"
man derive_design_level_via_regions
man create_pg_std_cell_conn_pattern
set_temperature 25.0 -corners [all_corners]
redirect -file $out/diagnostics/corners_25.rpt {report_corners}
write_parasitics -format spef -output $out/diagnostics/postroute_25
puts V21_PHYSICAL_DIAGNOSTICS_COMPLETE
exit
