set_fml_appmode FPV
set repo [file dirname [file normalize [info script]]]
# Walk up to the checkout root, so real, verification/uvm/formal and dv/ paths all work.
while {!([file isdirectory $repo/rtl] && [file isdirectory $repo/verification])} {
  if {$repo eq [file dirname $repo]} {error "repository root not found above [info script]"}
  set repo [file dirname $repo]
}
set top thermo5_v18_identity_stages
read_file -top $top -format sverilog -sva -vcs [list \
  $repo/rtl/datapath/dpd/dpd_poly.v \
  $repo/rtl/datapath/dpd/dpd_memory_poly_core.v \
  $repo/verification/formal/${top}.sv]
create_clock clk -period 10
create_reset rst_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 100s
set_fml_var fml_property_time_limit 80s
set log [open staged_results.txt w]
foreach lemma {a_stage2_coefficients a_stage3_coefficients a_stage4_coefficients a_stage5_gains
               a_stage6_identity a_stage7_products a_stage8_terms a_stage9_sums} {
  set property "${top}.$lemma"
  check_fv -property $property -subtype property -block
  report_fv -list > "${lemma}.txt"
  set stream [open "${lemma}.txt"]
  set result [read $stream]
  close $stream
  # Accept proven rows only. A missing or inconclusive row is never promoted.
  set proven 0
  foreach row [split $result "\n"] {
    if {[regexp {\]\s+proven\s+} $row] && [lindex [split [string trim $row] " "] end] eq $property} {
      set proven 1
    }
  }
  if {$proven} {
    fvassume $property
    puts $log "PROVEN_AND_REUSED $property"
  } else {
    puts $log "OPEN $property"
  }
  flush $log
}
close $log
check_fv -block
report_fv -list > properties.txt
