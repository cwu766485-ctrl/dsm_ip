set_fml_appmode FPV
set repo [file dirname [file normalize [info script]]]
# Walk up to the checkout root, so real, verification/uvm/formal and dv/ paths all work.
while {!([file isdirectory $repo/rtl] && [file isdirectory $repo/verification])} {
  if {$repo eq [file dirname $repo]} {error "repository root not found above [info script]"}
  set repo [file dirname $repo]
}
set top thermo5_axil_cfg_coverage_harness
read_file -top $top -format sverilog -sva -vcs [list \
  $repo/rtl/interface/axi_lite/thermo5_dpd_axi_lite_cfg.sv \
  $repo/verification/formal/${top}.sv \
  $repo/verification/formal/thermo5_v18_mailbox_bins.sv]
create_clock axil_clk -period 10
create_clock core_clk -period 4.571
create_reset axil_rst_n -sense low
create_reset core_rst_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 90s
set_fml_var fml_property_time_limit 45s
check_fv -block
report_fv -list > [file join [pwd] properties.txt]

if {[info exists ::env(THERMO5_MAILBOX_EXTENDED_PROOF)] && $::env(THERMO5_MAILBOX_EXTENDED_PROOF) eq "1"} {
  set_fml_var fml_effort high
  set_fml_var fml_max_time 3m
  set_fml_var fml_property_time_limit 120s
  check_fv -property $top.dut.v18_mailbox_bins.a_pending_has_request -subtype property -block
  report_fv -list > [file join [pwd] extended_properties.txt]
}
