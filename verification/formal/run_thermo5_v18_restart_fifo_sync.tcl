set_fml_appmode FPV
set formal [file dirname [file normalize [info script]]]
set repo [file dirname [file normalize [info script]]]
# Walk up to the checkout root, so real, verification/uvm/formal and dv/ paths all work.
while {!([file isdirectory $repo/rtl] && [file isdirectory $repo/verification])} {
  if {$repo eq [file dirname $repo]} {error "repository root not found above [info script]"}
  set repo [file dirname $repo]
}
set top thermo5_v18_restart_fifo_sync
read_file -top $top -format sverilog -sva -vcs [list \
  $repo/rtl/common/reset/dsm_reset_sync.sv \
  $repo/rtl/common/fifo/dsm_async_fifo.sv \
  $formal/${top}.sv]
create_clock source_clk -period 16
create_clock core_clk -period 9
create_reset rst_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 60s
set_fml_var fml_property_time_limit 30s
check_fv -block
report_fv -list > properties.txt
report_fml_engines -list -no_summary > engines.txt
exit
