set_app_var target_library [list $::env(R2_LIB)]
set_app_var link_library [list * $::env(R2_LIB)]
set_host_options -max_cores 2
define_design_lib WORK -path ./work
analyze -format sverilog $::env(R2_ROOT)/research/v2/round2/sim/v20_shared_group.sv
elaborate v20_group_compare -parameters "G=$::env(R2_G),SHARED=$::env(R2_SHARE)"
link
set_max_delay 3.571428 -from [all_inputs] -to [all_outputs]
set_load 0.015 [all_outputs]
set_max_transition 0.200 [current_design]
set_max_fanout 24 [current_design]
compile_ultra -no_autoungroup
report_area -hierarchy > area.rpt
report_timing -max_paths 5 -significant_digits 5 -nosplit > timing.rpt
report_qor > qor.rpt
puts "R2_GROUP_SYNTH_COMPLETE"
exit
