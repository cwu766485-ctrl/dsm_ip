set_fml_appmode FPV
set formal [file dirname [file normalize [info script]]]
set repo [file dirname [file normalize [info script]]]
# Walk up to the checkout root, so real, verification/uvm/formal and dv/ paths all work.
while {!([file isdirectory $repo/rtl] && [file isdirectory $repo/verification])} {
  if {$repo eq [file dirname $repo]} {error "repository root not found above [info script]"}
  set repo [file dirname $repo]
}
set top thermo5_axil_cfg_coverage_harness
read_file -top $top -format sverilog -sva -vcs [list \
  $repo/rtl/interface/axi_lite/thermo5_dpd_axi_lite_cfg.sv \
  $formal/thermo5_axil_cfg_coverage_harness.sv $formal/thermo5_v18_one_tap_checks.sv]
create_clock axil_clk -period 20
create_clock core_clk -period 9
create_reset axil_rst_n -sense low
create_reset core_rst_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_max_time 50s
set_fml_var fml_coi_reduction true
check_fv -property $top.dut.one_tap_checks.* -block
report_fv -list > properties.txt
report_fml_engines -list -no_summary > engines.txt
