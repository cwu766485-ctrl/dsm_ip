set_fml_appmode FPV
set repo [file dirname [file normalize [info script]]]
# Walk up to the checkout root, so real, verification/uvm/formal and dv/ paths all work.
while {!([file isdirectory $repo/rtl] && [file isdirectory $repo/verification])} {
  if {$repo eq [file dirname $repo]} {error "repository root not found above [info script]"}
  set repo [file dirname $repo]
}
set top thermo5_v18_mash11_encoder_harness
read_file -top $top -format sverilog -sva -vcs [list \
  $repo/rtl/datapath/dsm/mash11/thermo5_mash_fourplane_encoder.sv \
  $repo/verification/formal/${top}.sv]
create_clock clk -period 10
create_reset rst_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_max_time 90s
set_fml_var fml_property_time_limit 30s
check_fv -block
report_fv -list > [file join [pwd] properties.txt]
