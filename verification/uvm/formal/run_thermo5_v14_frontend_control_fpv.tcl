set_fml_appmode FPV
set repo $::env(THERMO5_FORMAL_REPO)
set out $::env(THERMO5_FORMAL_OUT)
set top thermo5_v14_frontend_control_harness
file mkdir $out
fv_setup_config -check reset -disable
fv_setup_config -check {clock comb_loop glitch multi_driver osc_loop osc_seq} -enable -severity error
lappend sources -assert svaext
read_file -top $top -format sverilog -sva -vcs [list \
  $repo/rtl/common/reset/dsm_reset_sync.sv \
  $repo/rtl/common/fifo/dsm_async_fifo.sv \
  $repo/rtl/datapath/gearbox/dsm_axis14_to_core8_cdc.sv \
  $repo/rtl/core/tid32_thermo5_frontend_tx.sv \
  $repo/verification/uvm/formal/thermo5_v14_frontend_control_harness.sv]
create_clock s_axis_aclk -period 8
create_clock core_clk -period 4.572
create_reset rst_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 3m
set_fml_var fml_property_time_limit 90s
set_fml_var fml_max_mem 8GB
set_fml_var fml_cov_gen_trace on
check_fv_setup -check {clock comb_loop glitch multi_driver osc_loop osc_seq} -block
report_fv_setup -list > $out/setup.txt
check_fv -block
report_fv -list > $out/properties.txt
report_fml_engines -list -no_summary > $out/engines.txt
puts "THERMO5_V14_FRONTEND_CONTROL_OUT=$out"
