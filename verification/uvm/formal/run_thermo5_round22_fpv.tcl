set_fml_appmode FPV
set repo $::env(THERMO5_FORMAL_REPO)
set out $::env(THERMO5_FORMAL_OUT)
set scope $::env(THERMO5_ROUND22_SCOPE)
file mkdir $out
set rtl [file join $repo rtl]
set formal [file join $repo dv uvm formal]

if {$scope eq "cubic"} {
  set top thermo5_round22_cubic_harness
  set sources [list $rtl/datapath/interpolation/dsm_interp_x2_centered_cubic_vector.sv $formal/$top.sv]
} elseif {$scope eq "miter"} {
  set top thermo5_round22_cubic_miter
  set original $rtl/datapath/interpolation/dsm_interp_x2_centered_cubic_vector.sv
  set variant $out/thermo5_round22_cubic_variant.sv
  exec python3.12 $formal/make_thermo5_round22_cubic_variant.py $original $variant
  set sources [list $original $variant $formal/$top.sv]
} elseif {$scope in {product cdc chain}} {
  set top thermo5_round22_product_harness
  if {$scope eq "chain"} {set top thermo5_round22_chain_harness}
  set sources {}
  set f [open $repo/verification/uvm/sim/thermo5_sku_filelist.f r]
  foreach line [split [read $f] "\n"] {
    if {[string match "rtl/*" $line]} {
      lappend sources [file join $repo $line]
    }
  }
  close $f
  lappend sources $formal/$top.sv
} else {
  error "Unknown Round 22 scope: $scope"
}

read_file -top $top -format sverilog -sva -vcs $sources
if {$scope in {cubic chain miter}} {
  create_clock clk -period 10
} else {
  set phases {14 6 0}
  if {[info exists ::env(THERMO5_ROUND22_PHASES)]} {
    set phases $::env(THERMO5_ROUND22_PHASES)
  }
  foreach clock {axil_clk source_clk core_clk} period {70 56 32} phase $phases {
    create_clock $clock -period $period -waveform [list $phase [expr {$phase + $period / 2}]]
  }
}
create_reset rst_n -sense low
sim_run -stable
if {$scope in {product cdc}} {
  # Let the real local reset synchronizers release. The harness input
  # drivers remain idle during this legal startup prefix.
  sim_force {rst_n} -apply 1
  sim_force {source_offer start_axil_write} -apply 0
  sim_run -clk axil_clk 4
  sim_release {rst_n source_offer start_axil_write}
}
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 3m
set_fml_var fml_property_time_limit 90s
set_fml_var fml_cov_gen_trace on

set setup_checks {reset clock comb_loop glitch multi_driver osc_loop osc_seq}
fv_setup_config -check $setup_checks -enable -severity error -verbosity verbose
set setup_failed [catch {check_fv_setup -check $setup_checks -block} setup_error]
report_fv_setup -list > $out/setup.txt
if {$setup_failed} {error $setup_error}

if {$scope eq "miter"} {
  set lemmas [list $top.a_arithmetic_selectors_equal $top.a_history_equal]
  for {set lane 0} {$lane < 16} {incr lane} {
    lappend lemmas [format {%s.g_slot[%d].a_samples_equal} $top $lane]
  }
  check_fv -property [concat $lemmas [list $top.a_count_and_valid_marker \
    $top.a_all_handshake_and_markers $top.c_*]] -block
  report_fv -list > $out/independent_lemmas.txt
  save_trace -dir $out/lemma_traces -full
  set f [open $out/independent_lemmas.txt r]
  set report [split [read $f] "\n"]
  close $f
  foreach lemma $lemmas {
    set proved 0
    foreach line $report {
      if {[regexp {\] proven } $line] && [lindex $line end] eq $lemma} {
        set proved 1
        break
      }
    }
    if {!$proved} {error "Miter lemma did not prove independently: $lemma"}
    fvassume $lemma
  }
  check_fv -property $top.a_all_output_bits -block
} elseif {$scope eq "cdc"} {
  check_fv -property [list $top.a_c2* $top.c_c2*] -block
} elseif {$scope eq "product"} {
  check_fv -property [list $top.a_c1* $top.c_c1* $top.a_c3* $top.c_c3* \
    $top.c_run $top.c_restart $top.c_pa_transfer] -block
} else {
  check_fv -block
}
report_fv -list > $out/properties.txt
report_fml_engines -list > $out/engines.txt
if {$scope eq "miter"} {
  set f [open $out/properties.txt r]
  set final_report [read $f]
  close $f
  if {[regexp {\] falsified .*a_all_output_bits} $final_report]} {
    save_trace -dir $out/traces
  }
} else {
  save_trace -dir $out/traces -full
}
