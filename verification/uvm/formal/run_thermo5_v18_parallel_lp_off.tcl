set_fml_appmode FPV
set formal [file dirname [file normalize [info script]]]
set repo [file normalize [file join $formal ../../..]]
set arch $::env(THERMO5_DSM_ARCH)
set top thermo5_v18_parallel_lp_off_check
set files {}
foreach list_name {common.f ef1_backend.f mash11_backend.f} {
  set stream [open [file join $repo filelists $list_name]]
  foreach source [split [read $stream] "\n"] {
    set source [string trim $source]
    if {$source ne ""} {lappend files [file join $repo $source]}
  }
  close $stream
}
lappend files $repo/rtl/datapath/dsm/experimental/ef2/tid32_cartesian_ef2_fs4_gt_tx.sv
lappend files $repo/rtl/interface/axis/tid32_thermo5_axis_frontend_tx.sv
lappend files $formal/${top}.sv
read_file -top $top -format sverilog -sva -vcs [concat [lsort -unique $files] [list -pvalue+${top}.DSM_ARCH=$arch]]
create_clock src_clk -period 16
create_clock core_clk -period 9
create_reset rst_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 60s
set_fml_var fml_property_time_limit 45s
check_fv -block
report_fv -list > properties.txt
report_fml_engines -list -no_summary > engines.txt
exit
