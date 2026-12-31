set_fml_appmode FPV
set out $::env(V21_FORMAL_OUT)
fv_setup_config -check reset -disable
read_file -top v21_formal_components -format sverilog -sva -vcs [list $::env(V21_ROOT)/research/v2/entry_v21/sim/formal_components.sv]
create_clock clk -period 10
create_reset rst_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_max_time 3m
set_fml_var fml_property_time_limit 90s
set_fml_var fml_max_mem 1GB
check_fv -block
report_fv -list > $out/properties.txt
puts V21_FORMAL_COMPLETE
exit
