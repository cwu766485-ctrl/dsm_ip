set out $::env(V21_APR_OUT)
open_lib $out/design.ndm
open_block routed
check_pg_drc -no_gui -output $out/diagnostics/pg_all_errors.txt
# Diagnostic contrasts only; the full check remains the closure criterion.
redirect -file $out/diagnostics/pg_ignore_std_diagnostic.rpt {check_pg_drc -ignore_std_cells -no_gui -output $out/diagnostics/pg_ignore_std_errors.txt}
redirect -file $out/diagnostics/pg_without_lib_shapes_diagnostic.rpt {check_pg_drc -do_not_check_shapes_in_lib_cells -no_gui -output $out/diagnostics/pg_without_lib_shapes_errors.txt}
puts V21_PG_DETAIL_COMPLETE
exit
