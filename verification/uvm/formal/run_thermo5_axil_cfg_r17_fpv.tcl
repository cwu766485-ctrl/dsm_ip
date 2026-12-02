set_fml_appmode FPV
set repo $::env(THERMO5_FORMAL_REPO)
set out $::env(THERMO5_FORMAL_OUT)
file mkdir $out
fv_setup_config -check reset -disable
fv_setup_config -check {clock comb_loop glitch multi_driver osc_loop osc_seq} -enable -severity error -verbosity verbose
read_file -top thermo5_axil_cfg_r17_harness -format sverilog -sva -vcs [list \
  $repo/rtl/interface/axi_lite/thermo5_dpd_axi_lite_cfg.sv \
  $repo/verification/uvm/formal/thermo5_axil_cfg_r17_harness.sv]
create_clock axil_clk -period 35
create_clock core_clk -period 16
create_reset rst_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 2m
set_fml_var fml_property_time_limit 1m
set_fml_var fml_max_mem 4GB
check_fv_setup -check {clock comb_loop glitch multi_driver osc_loop osc_seq} -block
report_fv_setup -list > $out/setup.txt
check_fv -block
report_fv -list > $out/properties.txt
puts "THERMO5_AXIL_CFG_R17_FPV_DONE"
