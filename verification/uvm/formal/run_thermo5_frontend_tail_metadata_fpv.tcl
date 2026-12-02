set_fml_appmode FPV
set repo $::env(THERMO5_FORMAL_REPO)
set out $::env(THERMO5_FORMAL_OUT)
set top thermo5_frontend_tail_metadata_fpv_harness
file mkdir $out
fv_setup_config -check reset -disable
fv_setup_config -check {clock comb_loop glitch multi_driver osc_loop osc_seq} -enable -severity error -verbosity verbose
read_file -top $top -format sverilog -sva -vcs [list \
  $repo/rtl/datapath/dsm_frame_gain_vector.sv \
  $repo/rtl/datapath/interpolation/dsm_interp_x2_centered_cubic_vector.sv \
  $repo/rtl/datapath/interpolation/dsm_interp_x2_polyphase_vector.sv \
  $repo/rtl/datapath/dpd/dpd_poly.v \
  $repo/rtl/datapath/dpd/dpd_memory_poly_core.v \
  $repo/rtl/datapath/dpd/dpd_memory_poly.v \
  $repo/rtl/datapath/dpd/dpd_vector16_memory_poly.sv \
  $repo/rtl/rf_interface/gt_tx_user_bridge.sv \
  $repo/rtl/rf_interface/gt_tx_raw64_boundary.sv \
  $repo/rtl/datapath/dsm/experimental/ef2/tid32_cartesian_ef2_fs4_gt_tx.sv \
  $repo/rtl/datapath/ti_duc/tid32_thermo5_fs4_multipa_tx.sv \
  $repo/rtl/core/tid32_thermo5_frontend_tx.sv \
  $repo/verification/uvm/formal/$top.sv]
create_clock clk -period 10
create_reset rst_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 3m
set_fml_var fml_property_time_limit 60s
set_fml_var fml_max_mem 8GB
check_fv_setup -check {clock comb_loop glitch multi_driver osc_loop osc_seq} -block
report_fv_setup -list > $out/setup.txt

# Compositional 1-cycle induction chain: prove each stage lemma, then promote via fvassume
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
  report_fv -list > $out/tmp_prop.txt
  set fd [open $out/tmp_prop.txt r]
  set txt [read $fd]
  close $fd
  if {[regexp [format {\][[:space:]]*proven.*-[[:space:]]+%s($|[[:space:]])} $full] $txt]} {
    puts "PROMOTING=$full"
    fvassume $full
  } else {
    puts "STOP_NOT_PROVEN=$full"
    break
  }
}

check_fv -block
report_fv -list > $out/properties.txt
puts "THERMO5_FRONTEND_TAIL_METADATA_FPV_DONE"
