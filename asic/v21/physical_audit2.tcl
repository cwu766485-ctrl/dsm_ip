set out $::env(V21_APR_OUT)
open_lib $out/design.ndm
open_block routed
check_pg_drc
redirect -file $out/diagnostics/pg_error_types.rpt {report_drc_error -error_data DRC_report_by_check_pg_drc -report_type error_type}
redirect -file $out/diagnostics/pg_error_layers.rpt {report_drc_error -error_data DRC_report_by_check_pg_drc -report_type error_layer}
redirect -file $out/diagnostics/pg_error_detail.rpt {report_drc_error -error_data DRC_report_by_check_pg_drc -report_type detailed}
set_temperature 25.0 -corners [all_corners]
redirect -file $out/diagnostics/corners_25.rpt {report_corners}
write_parasitics -format spef -output $out/diagnostics/postroute_25
puts V21_PHYSICAL_DIAGNOSTICS_COMPLETE
exit
