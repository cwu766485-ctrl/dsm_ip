set out $::env(V21_APR_OUT)
open_lib $out/design.ndm
open_block routed
current_scenario ssg0p81vm40c
redirect -file $out/diagnostics/icc2_input_hold_before.rpt {report_timing -delay_type min -from [get_ports {in_i_poly_vec[378]}] -max_paths 3 -path_type full_clock_expanded}
redirect -file $out/diagnostics/icc2_clocks_before.rpt {report_clock -skew}
set_clock_latency -min 0 [get_clocks core_clk]
set_clock_latency -max 0 [get_clocks core_clk]
update_timing
redirect -file $out/diagnostics/icc2_input_hold_after.rpt {report_timing -delay_type min -from [get_ports {in_i_poly_vec[378]}] -max_paths 3 -path_type full_clock_expanded}
redirect -file $out/diagnostics/icc2_clocks_after.rpt {report_clock -skew}
puts V21_IO_HOLD_AUDIT_COMPLETE
exit
