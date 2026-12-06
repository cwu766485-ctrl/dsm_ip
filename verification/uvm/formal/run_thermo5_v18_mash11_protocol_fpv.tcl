set_fml_appmode FPV
set repo [file normalize [file join [file dirname [info script]] ../../..]]
set out [pwd]
set rtl [file join $repo rtl datapath dsm mash11]
set top thermo5_v18_mash11_protocol_harness

read_file -top $top -format sverilog -sva -vcs [list \
  $repo/rtl/rf_interface/gt_tx_user_bridge.sv \
  $repo/rtl/rf_interface/gt_tx_raw64_boundary.sv \
  $rtl/thermo5_mash_cartesian_stage.sv \
  $rtl/thermo5_mash11_core.sv \
  $rtl/thermo5_mash_fourplane_encoder.sv \
  $rtl/tid32_mash11_weighted_pa_tx.sv \
  $repo/verification/uvm/formal/${top}.sv]
create_clock clk -period 10
create_reset formal_reset_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 3m
set_fml_var fml_property_time_limit 90s
set_fml_var fml_cov_gen_trace on
check_fv_setup -check {clock comb_loop glitch multi_driver osc_loop osc_seq} -block
report_fv_setup -list > $out/setup.txt
check_fv -block
report_fv -list > $out/properties.txt

# These invariants must be proven on the same full RTL before reuse in
# the credit-bound proof. Stop if either lemma remains inconclusive.
set proof [open $out/properties.txt r]
set results [read $proof]
close $proof
foreach lemma {a_credits_conserved a_no_unaccepted_retire} {
  set pattern [format {\][ \t]+proven[^\n]*-[ \t]+%s\.%s[ \t]*$} $top $lemma]
  if {![regexp -line $pattern $results]} {
    error "Required credit lemma was not proven: $lemma"
  }
  fvassume $top.$lemma
}
check_fv -property $top.a_capacity_bounded -subtype property -block
report_fv -list > $out/capacity_compositional.txt
