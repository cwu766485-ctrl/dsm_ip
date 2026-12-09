set_fml_appmode FPV
set repo [file dirname [file normalize [info script]]]
# Walk up to the checkout root, so real, verification/uvm/formal and dv/ paths all work.
while {!([file isdirectory $repo/rtl] && [file isdirectory $repo/verification])} {
  if {$repo eq [file dirname $repo]} {error "repository root not found above [info script]"}
  set repo [file dirname $repo]
}
set top thermo5_v18_restart_harness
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
lappend files $repo/verification/formal/${top}.sv
if {[info exists ::env(THERMO5_RESTART_LEMMAS)] && $::env(THERMO5_RESTART_LEMMAS) eq "1"} {
  lappend files $repo/verification/formal/thermo5_v18_restart_lemmas.sv
}
set witness 0
if {[info exists ::env(THERMO5_RESTART_WITNESS)]} {set witness $::env(THERMO5_RESTART_WITNESS)}
if {[info exists ::env(THERMO5_RESTART_COHERENCE)]} {
  lappend files $repo/verification/formal/thermo5_v18_restart_coherence.sv
}
set coverage_endpoint [info exists ::env(THERMO5_RESTART_OCCUPANCY)]
if {$coverage_endpoint} {
  lappend files $repo/verification/formal/thermo5_v18_restart_bin_checks.sv
}
read_file -top $top -format sverilog -sva -vcs [concat [lsort -unique $files] [list \
  -pvalue+${top}.DSM_ARCH=$::env(THERMO5_RESTART_DSM_ARCH) -pvalue+${top}.NONEMPTY_WITNESS=$witness]]
# Use a short periodic grid to exercise interleaved edges in FPV. The
# product simulation uses 10 ns, 8 ns, and 4.572 ns independently.
create_clock axil_clk -period 20
create_clock source_clk -period 16
create_clock core_clk -period 9
create_reset rst_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 180s
set_fml_var fml_property_time_limit 150s
set_fml_var fml_max_mem 4GB
check_fv_setup -check {clock reset comb_loop glitch multi_driver osc_loop osc_seq} -block
report_fv_setup -list > [file join [pwd] setup.txt]
if {$coverage_endpoint} {
  foreach property {a_restart_write_samples_empty_fifo c_restart_write_samples_empty_fifo} {
    check_fv -property $top.occupancy_bins.$property -subtype property -block
  }
  report_fv -list > occupancy_properties.txt
  return
}
if {$witness} {
  check_fv -property ${top}.c_actual_nonempty_stop_status_restart -subtype property -block
  report_fv -list > properties.txt
  set cover ${top}.c_actual_nonempty_stop_status_restart
  if {[catch {fvtrace -property $cover -file nonempty_restart.fsdb} message]} {
    puts "RESTART_COVER_WAVEFORM: $message"
  }
  return
}
if {[info exists ::env(THERMO5_RESTART_WRITE_STAGE)]} {
  set scope "${top}.dut.restart_coherence"
  set proven [open write_composition.txt w]
  foreach lemma {a_closed_ingress_disables_fifo_push a_write_gray_matches_binary a_no_push_holds_binary} {
    set property "$scope.$lemma"
    check_fv -property $property -subtype property -block
    report_fv -list > ${lemma}.txt
    set stream [open ${lemma}.txt]
    set found 0
    foreach row [split [read $stream] "\n"] {
      if {[regexp {\]\s+proven\s+.*-\s+(\S+)\s*$} $row value matched] && $matched eq $property} {
        set found 1
      }
    }
    close $stream
    if {$found} {
      fvassume $property
      puts $proven $property
    }
  }
  close $proven
  check_fv -property $scope.a_closed_ingress_holds_write_pointer -subtype property -block
  report_fv -list > properties.txt
  return
}
check_fv -property ${top}.a_closed_ingress_no_handshake -subtype property -block
check_fv -block
report_fv -list > [file join [pwd] properties.txt]

if {[info exists ::env(THERMO5_RESTART_COMPOSE)] && $::env(THERMO5_RESTART_COMPOSE) eq "1"} {
  set stream [open properties.txt]
  set rows [split [read $stream] "\n"]
  close $stream
  set promoted [open composition.txt w]
  set legacy_count 0
  foreach row $rows {
    if {[regexp {\]\s+proven\s+.*-\s+(\S+\.(?:candidate_restart|restart_coherence)\.a_\w+)\s*$} $row match property]} {
      fvassume $property
      puts $promoted $property
      if {[string match *.candidate_restart.* $property]} {incr legacy_count}
    }
  }
  close $promoted
  if {$legacy_count != 7} {
    error "Restart composition requires seven proven local lemmas from this elaboration"
  }
  check_fv -property ${top}.a_drained_restart_empty -subtype property -block
  report_fv -list > composed_properties.txt
}
