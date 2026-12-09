set_fml_appmode FPV
set formal [file dirname [file normalize [info script]]]
set repo [file dirname [file normalize [info script]]]
# Walk up to the checkout root, so real, verification/uvm/formal and dv/ paths all work.
while {!([file isdirectory $repo/rtl] && [file isdirectory $repo/verification])} {
  if {$repo eq [file dirname $repo]} {error "repository root not found above [info script]"}
  set repo [file dirname $repo]
}
set arch $::env(THERMO5_DSM_ARCH)
set top thermo5_v18_lifecycle_fpv_harness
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
create_clock axil_clk -period 20
create_clock source_clk -period 20
create_clock core_clk -period 10
create_reset rst_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 4m
set_fml_var fml_property_time_limit 150s
set_fml_var fml_max_mem 8GB

set lockstep [expr {$arch == 1 ? "g_ef1_backend_occ.a_h_tid_branches_lockstep" : "g_mash11_backend_occ.a_h_tid_branches_lockstep"}]
set base_lemmas [list \
  a_h_interp1_no_tail \
  a_h_interp_q_count_le2 \
  $lockstep \
  a_h_ctrl_fsm_inv \
  a_h_enable_sticky_until_drain \
]
foreach p $base_lemmas {
  set full "$top.$p"
  check_fv -property $full -subtype property -block
  report_fv -list > tmp_stage1.txt
  set fd [open tmp_stage1.txt r]
  set s1 [read $fd]
  close $fd
  if {[regexp [format {\][[:space:]]*proven.*-[[:space:]]+%s($|[[:space:]])} $full] $s1]} {
    fvassume $full
  }
}

check_fv -property [list "$top.a_inductive_conservation" "$top.a_outstanding_bound" "$top.a_no_counter_saturation" "$top.a_no_counter_underflow" "$top.a_pa_valid_implies_outstanding_nonzero"] -block
report_fv -list > tmp_stage2.txt
set fd [open tmp_stage2.txt r]
set s2 [read $fd]
close $fd
if {[regexp [format {\][[:space:]]*proven.*-[[:space:]]+%s\.a_inductive_conservation($|[[:space:]])} $top] $s2]} {
  fvassume "$top.a_inductive_conservation"
}

check_fv -block
report_fv -list > properties.txt
report_fml_engines -list -no_summary > engines.txt
exit
