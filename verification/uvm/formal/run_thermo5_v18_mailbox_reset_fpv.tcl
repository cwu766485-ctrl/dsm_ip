set_fml_appmode FPV
set repo [file normalize [file join [file dirname [info script]] ../../..]]
set top thermo5_v18_mailbox_reset_harness
set files [list $repo/rtl/interface/axi_lite/thermo5_dpd_axi_lite_cfg.sv \
  $repo/verification/uvm/formal/thermo5_axil_cfg_coverage_harness.sv \
  $repo/verification/uvm/formal/${top}.sv]
set common 0
if {[info exists ::env(THERMO5_COMMON_RESET)]} {
  set common $::env(THERMO5_COMMON_RESET)
}
set commit_only 0
if {[info exists ::env(THERMO5_MAILBOX_COMMIT_ONLY)]} {
  set commit_only $::env(THERMO5_MAILBOX_COMMIT_ONLY)
}
read_file -top $top -format sverilog -sva -vcs [concat $files [list \
  -pvalue+${top}.COMMON_RESET=$common -pvalue+${top}.COMMIT_ONLY=$commit_only]]
create_clock axil_clk -period 10
create_clock core_clk -period 4.571
create_reset boot_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 120s
set_fml_var fml_property_time_limit 90s
check_fv -block
report_fv -list > [file join [pwd] properties.txt]
