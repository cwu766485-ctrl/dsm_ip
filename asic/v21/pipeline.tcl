set_fml_appmode FPV
set root $::env(V21_ROOT)
set out $::env(V21_FORMAL_OUT)
fv_setup_config -check reset -disable
set sources [list $root/rtl/rf_interface/gt_tx_user_bridge.sv $root/rtl/rf_interface/gt_tx_raw64_boundary.sv $root/rtl/datapath/dsm/ef1/tid32_cartesian_fs4_gt_tx.sv $root/rtl/datapath/dsm/ef1/tid32_ef1_prefix_gt_tx.sv $root/verification/v21/prefix_pipeline.sv]
read_file -top prefix_pipeline -format sverilog -sva -vcs [concat [list +define+SYNTHESIS +define+THERMO5_V21_ALLOW_P2 +define+V21_SEC_IMPL=$::env(V21_IMPL)] $sources]
create_clock clk -period 10
create_reset rst_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_max_time 3m
set_fml_var fml_property_time_limit 90s
set_fml_var fml_max_mem 2GB
check_fv -block
report_fv -list > $out/properties.txt
puts V21_FORMAL_COMPLETE
exit
