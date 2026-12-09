set_fml_appmode FPV
set formal [file dirname [file normalize [info script]]]
set repo [file dirname [file normalize [info script]]]
# Walk up to the checkout root, so real, verification/uvm/formal and dv/ paths all work.
while {!([file isdirectory $repo/rtl] && [file isdirectory $repo/verification])} {
  if {$repo eq [file dirname $repo]} {error "repository root not found above [info script]"}
  set repo [file dirname $repo]
}
set top thermo5_v18_mash11_internal_check
read_file -top $top -format sverilog -sva -vcs [list \
  $repo/rtl/rf_interface/gt_tx_user_bridge.sv \
  $repo/rtl/rf_interface/gt_tx_raw64_boundary.sv \
  $repo/rtl/datapath/dsm/mash11/thermo5_mash_cartesian_stage.sv \
  $repo/rtl/datapath/dsm/mash11/thermo5_mash11_core.sv \
  $repo/rtl/datapath/dsm/mash11/thermo5_mash_fourplane_encoder.sv \
  $repo/rtl/datapath/dsm/mash11/tid32_mash11_weighted_pa_tx.sv \
  $formal/${top}.sv]
create_clock clk -period 9
create_reset rst_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 60s
set_fml_var fml_property_time_limit 45s

foreach h {a_h_stage_always_ready a_h_reset_phase_fifo} {
  check_fv -property $top.$h -subtype property -block
  report_fv -list > tmp_h.txt
  set fd [open tmp_h.txt r]
  set txt [read $fd]
  close $fd
  if {[regexp [format {\][[:space:]]*proven.*-[[:space:]]+%s\.%s($|[[:space:]])} $top $h] $txt]} {
    fvassume $top.$h
  }
}
check_fv -block
report_fv -list > properties.txt
report_fml_engines -list -no_summary > engines.txt
exit
