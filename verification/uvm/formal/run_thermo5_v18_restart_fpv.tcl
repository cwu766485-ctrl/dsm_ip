set_fml_appmode FPV
set repo [file normalize [file join [file dirname [info script]] ../../..]]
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
lappend files $repo/verification/uvm/formal/${top}.sv
if {[info exists ::env(THERMO5_RESTART_LEMMAS)] && $::env(THERMO5_RESTART_LEMMAS) eq "1"} {
  lappend files $repo/verification/uvm/formal/thermo5_v18_restart_lemmas.sv
}
read_file -top $top -format sverilog -sva -vcs [concat [lsort -unique $files] [list -pvalue+${top}.DSM_ARCH=$::env(THERMO5_RESTART_DSM_ARCH)]]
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
check_fv -property ${top}.a_closed_ingress_no_handshake -subtype property -block
check_fv -block
report_fv -list > [file join [pwd] properties.txt]

if {[info exists ::env(THERMO5_RESTART_COMPOSE)] && $::env(THERMO5_RESTART_COMPOSE) eq "1"} {
  set stream [open properties.txt]
  set rows [split [read $stream] "\n"]
  close $stream
  set promoted [open composition.txt w]
  set count 0
  foreach row $rows {
    if {[regexp {\]\s+proven\s+.*-\s+(\S+\.candidate_restart\.a_\w+)\s*$} $row match property]} {
      fvassume $property
      puts $promoted $property
      incr count
    }
  }
  close $promoted
  if {$count != 7} {
    error "Restart composition requires seven proven local lemmas from this elaboration"
  }
  check_fv -property ${top}.a_drained_restart_empty -subtype property -block
  report_fv -list > composed_properties.txt
}
