set_fml_appmode FPV
set repo [file dirname [file normalize [info script]]]
# Walk up to the checkout root, so real, verification/uvm/formal and dv/ paths all work.
while {!([file isdirectory $repo/rtl] && [file isdirectory $repo/verification])} {
  if {$repo eq [file dirname $repo]} {error "repository root not found above [info script]"}
  set repo [file dirname $repo]
}
set formal $repo/verification/formal
set files [list $formal/thermo5_v18_candidate_local.sv \
  $repo/rtl/interface/axi_lite/thermo5_dpd_axi_lite_cfg.sv \
  $repo/rtl/datapath/dsm/mash11/thermo5_mash_cartesian_stage.sv \
  $repo/rtl/datapath/dsm/mash11/thermo5_mash11_core.sv]
set mode $::env(THERMO5_CANDIDATE_FORMAL)
if {$mode eq "fsm"} {
  set top thermo5_mash11_core
} else {
  set top thermo5_v18_mailbox_reset_harness
  set common [expr {$mode ne "independent"}]
  set sync_release [expr {$mode eq "common_sync"}]
  lappend files $formal/thermo5_axil_cfg_coverage_harness.sv $formal/${top}.sv
  lappend files $repo/rtl/common/reset/dsm_reset_sync.sv
  lappend files -pvalue+${top}.COMMON_RESET=$common -pvalue+${top}.SYNCHRONIZED_RELEASE=$sync_release
}
read_file -top $top -format sverilog -sva -vcs $files
if {$mode eq "fsm"} {
  create_clock clk -period 10
  create_reset rst_n -sense low
} else {
  # Integral grid for 100 MHz AXI-Lite and 218.75 MHz core.
  create_clock axil_clk -period 35
  create_clock core_clk -period 16
  create_reset boot_n -sense low
}
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 180s
set_fml_var fml_property_time_limit 140s
check_fv -block
report_fv -list > [file join [pwd] properties.txt]
