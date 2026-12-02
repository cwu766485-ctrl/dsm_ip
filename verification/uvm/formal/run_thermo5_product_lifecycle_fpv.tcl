set_fml_appmode FPV
set repo $::env(THERMO5_FORMAL_REPO)
set out $::env(THERMO5_FORMAL_OUT)
set top thermo5_product_lifecycle_fpv_harness
file mkdir $out
fv_setup_config -check reset -disable
fv_setup_config -check {clock comb_loop glitch multi_driver osc_loop osc_seq} -enable -severity error -verbosity verbose
read_file -top $top -format sverilog -sva -vcs [list \
  $repo/rtl/common/reset/dsm_reset_sync.sv \
  $repo/rtl/common/fifo/dsm_async_fifo.sv \
  $repo/rtl/datapath/gearbox/dsm_axis14_to_core8_cdc.sv \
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
  $repo/rtl/interface/axi_lite/thermo5_dpd_axi_lite_cfg.sv \
  $repo/rtl/core/tid32_thermo5_axi_lite_axis_frontend_tx.sv \
  $repo/verification/uvm/formal/$top.sv]
create_clock axil_clk -period 20
create_clock source_clk -period 20
create_clock core_clk -period 10
create_reset rst_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 3m
set_fml_var fml_property_time_limit 90s
set_fml_var fml_max_mem 8GB
check_fv_setup -check {clock comb_loop glitch multi_driver osc_loop osc_seq} -block
report_fv_setup -list > $out/setup.txt

# Stage 1: Prove base helper lemmas sequentially, promoting each proven lemma
set base_lemmas {
  a_h_interp1_no_tail
  a_h_interp_q_count_le2
  a_h_tid_branches_lockstep
  a_h_ctrl_fsm_inv
  a_h_enable_sticky_until_drain
}
foreach p $base_lemmas {
  set full "$top.$p"
  check_fv -property $full -subtype property -block
  report_fv -list > $out/tmp_stage1.txt
  set fd [open $out/tmp_stage1.txt r]
  set s1 [read $fd]
  close $fd
  if {[regexp [format {\][[:space:]]*proven.*-[[:space:]]+%s($|[[:space:]])} $full] $s1]} {
    puts "PROMOTING_BASE_LEMMA=$full"
    fvassume $full
  } else {
    puts "WARN_BASE_LEMMA_NOT_PROVEN=$full"
  }
}
report_fv -list > $out/properties_stage1.txt

# Stage 2: Prove 1-cycle inductive conservation conjunction
check_fv -property "$top.a_inductive_conservation" -subtype property -block
report_fv -list > $out/properties_stage2.txt
set fd [open $out/properties_stage2.txt r]
set s2 [read $fd]
close $fd
if {[regexp [format {\][[:space:]]*proven.*-[[:space:]]+%s\.a_inductive_conservation($|[[:space:]])} $top] $s2]} {
  puts "PROMOTING_CONSERVATION=$top.a_inductive_conservation"
  fvassume "$top.a_inductive_conservation"
}

# Stage 3: Prove all target assertions and check covers
check_fv -block
report_fv -list > $out/properties.txt
puts "THERMO5_PRODUCT_LIFECYCLE_FPV_DONE"
