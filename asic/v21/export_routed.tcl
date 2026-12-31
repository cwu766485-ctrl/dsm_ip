set out $::env(V21_APR_OUT)
open_lib $out/design.ndm
open_block routed
redirect -file $out/route_pg_connectivity.rpt {check_pg_connectivity}
redirect -file $out/route_pg_drc.rpt {check_pg_drc}
write_sdc -output $out/postroute.sdc
write_parasitics -format spef -output $out/postroute
puts V21_APR_ROUTE_COMPLETE
exit
