set out $::env(V21_APR_OUT)
open_lib $out/design.ndm
open_block routed
current_scenario ssg0p81vm40c
set port [get_ports {in_i_poly_vec[378]}]
set_input_delay -clock [get_clocks core_clk] -min 0.10 -network_latency_included $port
set_input_delay -clock [get_clocks core_clk] -max 0.90 -network_latency_included $port
update_timing
redirect -file $out/diagnostics/icc2_input_hold_boundary.rpt {report_timing -delay_type min -from $port -max_paths 3 -path_type full_clock_expanded}
man set_input_delay
man set_output_delay
puts V21_IO_BOUNDARY_AUDIT_COMPLETE
exit
