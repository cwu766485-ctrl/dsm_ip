set_fml_appmode FPV
set formal [file dirname [file normalize [info script]]]
set repo [file dirname [file normalize [info script]]]
# Walk up to the checkout root, so real, verification/uvm/formal and dv/ paths all work.
while {!([file isdirectory $repo/rtl] && [file isdirectory $repo/verification])} {
  if {$repo eq [file dirname $repo]} {error "repository root not found above [info script]"}
  set repo [file dirname $repo]
}
set arch $::env(THERMO5_DSM_ARCH)
set top thermo5_v18_tail_metadata_fpv_harness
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
lappend files $formal/${top}.sv
read_file -top $top -format sverilog -sva -vcs [concat [lsort -unique $files] [list -pvalue+${top}.DSM_ARCH=$arch]]
create_clock clk -period 10
create_reset rst_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 3m
set_fml_var fml_property_time_limit 60s
set_fml_var fml_max_mem 8GB

set chain {
  a_l1_in_end_start
  a_l2_f0_preserves
  a_l3_gain_preserves
  a_l4_interp1_invariants
  a_l5_b1_preserves
  a_l6_dpd_preserves
  a_l7_b2_preserves
  a_l8_interp2_queue
}
foreach p $chain {
  set full "$top.$p"
  check_fv -property $full -subtype property -block
  report_fv -list > tmp_prop.txt
  set fd [open tmp_prop.txt r]
  set txt [read $fd]
  close $fd
  if {[regexp [format {\][[:space:]]*proven.*-[[:space:]]+%s($|[[:space:]])} $full] $txt]} {
    fvassume $full
  } else {
    puts "STOP_NOT_PROVEN=$full"
    break
  }
}

check_fv -block
report_fv -list > properties.txt
report_fml_engines -list -no_summary > engines.txt
exit
