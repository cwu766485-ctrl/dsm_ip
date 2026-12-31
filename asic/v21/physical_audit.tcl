set out $::env(V21_APR_OUT)
open_lib $out/design.ndm
open_block routed
redirect -file $out/diagnostics/corners.rpt {report_corners}
redirect -file $out/diagnostics/scenarios.rpt {report_scenarios}
redirect -file $out/diagnostics/pg_check.rpt {check_pg_drc}
man get_drc_errors
man report_drc_errors
man set_temperature
man set_process_number
man set_voltage
exit
