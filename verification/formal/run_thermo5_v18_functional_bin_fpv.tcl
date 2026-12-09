set_fml_appmode FPV
set repo [file dirname [file normalize [info script]]]
# Walk up to the checkout root, so real, verification/uvm/formal and dv/ paths all work.
while {!([file isdirectory $repo/rtl] && [file isdirectory $repo/verification])} {
  if {$repo eq [file dirname $repo]} {error "repository root not found above [info script]"}
  set repo [file dirname $repo]
}
set formal $repo/verification/formal
set mode $::env(THERMO5_BIN_PROOF_MODE)
set files [list $formal/thermo5_v18_functional_bin_checks.sv \
  $formal/thermo5_v18_mash11_encoder_harness.sv \
  $formal/thermo5_v18_mailbox_reset_harness.sv \
  $formal/thermo5_axil_cfg_coverage_harness.sv \
  $repo/rtl/interface/axi_lite/thermo5_dpd_axi_lite_cfg.sv \
  $repo/rtl/common/reset/dsm_reset_sync.sv \
  $repo/rtl/datapath/dsm/mash11/thermo5_mash_fourplane_encoder.sv]

if {$mode eq "encoder"} {
  set top thermo5_v18_mash11_encoder_harness
  read_file -top $top -format sverilog -sva -vcs $files
  create_clock clk -period 10
  create_reset rst_n -sense low
} elseif {$mode in {mailbox_common mailbox_independent}} {
  set top thermo5_v18_mailbox_reset_harness
  set common [expr {$mode eq "mailbox_common"}]
  lappend files -pvalue+$top.COMMON_RESET=$common -pvalue+$top.SYNCHRONIZED_RELEASE=1
  read_file -top $top -format sverilog -sva -vcs $files
  create_clock axil_clk -period 35
  create_clock core_clk -period 16
  create_reset boot_n -sense low
} else {
  error "Unknown functional bin proof mode $mode"
}
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 90s
set_fml_var fml_property_time_limit 75s
if {$mode eq "encoder"} {
  check_fv -block
} else {
  foreach property {a_reset_sample_pending_requires_request a_reset_sample_pending_excludes_ack
                    c_reset_sample_pending_request c_reset_sample_pending_idle} {
    check_fv -property $top.reset_bins.$property -subtype property -block
  }
}
report_fv -list > properties.txt
