set out $::env(V21_APR_OUT)
open_lib $out/design.ndm
open_block routed
man set_parasitic_parameters
man write_parasitics
man set_scenario_status
man report_lib
man report_pvt
man fix_pg_drc
exit
