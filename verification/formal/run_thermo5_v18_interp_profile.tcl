set_fml_appmode FPV
set formal [file dirname [file normalize [info script]]]
set repo [file dirname [file normalize [info script]]]
# Walk up to the checkout root, so real, verification/uvm/formal and dv/ paths all work.
while {!([file isdirectory $repo/rtl] && [file isdirectory $repo/verification])} {
  if {$repo eq [file dirname $repo]} {error "repository root not found above [info script]"}
  set repo [file dirname $repo]
}
set top thermo5_v18_interp_profile
set append $::env(THERMO5_INTERP_APPEND)
read_file -top $top -format sverilog -sva -vcs [list \
  $repo/rtl/datapath/interpolation/dsm_interp_x2_centered_cubic_vector.sv \
  $formal/thermo5_v18_interp_profile.sv -pvalue+$top.APPEND=$append]
create_clock clk -period 10
create_reset rst_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 45s
check_fv -block
report_fv -list > properties.txt
report_fml_engines -list -no_summary > engines.txt
