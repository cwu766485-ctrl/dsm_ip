set_fml_appmode FPV
set repo [file normalize [file join [file dirname [info script]] ../../..]]
set formal $repo/verification/uvm/formal
set arch $::env(THERMO5_RESTART_DSM_ARCH)
set mode $::env(THERMO5_FINAL_FORMAL_MODE)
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
lappend files $formal/${top}.sv $formal/thermo5_v18_restart_invariants.sv
if {$mode eq "fifo_unit"} {set top thermo5_v18_fifo_epoch_harness}
if {$mode in {free_feedback restart_bridge}} {
  exec python3 $formal/prepare_v18_restart_feedback_cut.py [pwd]
  set files [lsearch -all -inline -not -exact $files $formal/${top}.sv]
  set files [lsearch -all -inline -not -exact $files $repo/rtl/core/tid32_thermo5_axi_lite_axis_frontend_tx.sv]
  lappend files [pwd]/cut_wrapper.sv [pwd]/cut_harness.sv
}
if {$mode eq "restart_bridge"} {lappend files $formal/thermo5_v18_restart_bridge.sv}
set directed [expr {$mode eq "witness"}]
if {$mode eq "fifo_unit"} {
  read_file -top $top -format sverilog -sva -vcs [list $repo/rtl/common/reset/dsm_reset_sync.sv \
    $repo/rtl/common/fifo/dsm_async_fifo.sv $formal/thermo5_v18_restart_invariants.sv]
} else {
  read_file -top $top -format sverilog -sva -vcs [concat [lsort -unique $files] [list \
    -pvalue+${top}.DSM_ARCH=$arch -pvalue+${top}.NONEMPTY_WITNESS=$directed]]
  create_clock axil_clk -period 20
}
create_clock source_clk -period 16
create_clock core_clk -period 9
create_reset rst_n -sense low
if {$mode eq "arithmetic"} {
  # Removed multiplier outputs are free in the proof model. The original
  # frontend sequencing and all of its ready/valid feedback remain connected.
  set_abstractions -construct {mult=16} $top.dut.u_frontend
  report_abstractions > abstractions.txt
}
if {$mode eq "frontend_cut"} {
  # Keep real downstream feedback pins as arbitrary cut outputs.
  set_abstractions -construct instance $top.dut.u_frontend
  report_abstractions > abstractions.txt
}
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 100s
set_fml_var fml_property_time_limit 80s
set_fml_var fml_max_mem 4GB
if {$mode eq "witness"} {
  set target $top.c_actual_nonempty_stop_status_restart
  check_fv -property $target -subtype property -block
  fvtrace -property $target -file nonempty_restart.fsdb
} elseif {$mode eq "invariants"} {
  check_fv -property [list $top.final_control.a_* $top.dut.u_cdc.g_generic_fifo.u_async_fifo.fifo_invariants.*] -block
} elseif {$mode eq "fifo_unit"} {
  check_fv -property $top.dut.fifo_invariants.* -block
} elseif {$mode eq "restart_bridge"} {
  set scope $top.restart_bridge
  set names {a_closed_ingress_stops_fifo_write a_idle_status_capture
             a_writer_snapshot_catches_up a_no_read_keeps_read_pointer}
  set targets [lmap name $names {set property $scope.$name}]
  check_fv -property $targets -block
  report_fv -list > bridge_helpers.txt
  report_fml_engines -list -no_summary > bridge_helper_engines.txt
  set input [open bridge_helpers.txt]
  set observed [read $input]
  close $input
  set output [open promoted.txt w]
  foreach row [split $observed "\n"] {
    if {[regexp {\]\s+proven\s+\(non_vacuous\)\s+-\s+(\S+)\s*$} $row match property] &&
        $property in $targets} {
      fvassume $property
      puts $output $property
    }
  }
  close $output
  check_fv -property [list $scope.a_drain_sees_latest_write_pointer $scope.a_idle_response_has_empty_fifo \
    $scope.c_drained_status_to_run $top.final_control.a_restart_empty] -block
} elseif {$mode in {arithmetic frontend_cut free_feedback}} {
  set scope $top.final_control
  set guards {a_restart_consumes_idle_response a_restart_decodes_real_control_run
              a_ingress_closure_persists_while_run_pipe_low a_drain_consumes_all_inventory}
  set targets [lmap guard $guards {set property $scope.$guard}]
  check_fv -property $targets -block
  report_fv -list > independent_properties.txt
  set input [open independent_properties.txt]
  set observed [read $input]
  close $input
  set output [open promoted.txt w]
  foreach row [split $observed "\n"] {
    if {[regexp {\]\s+proven\s+\(non_vacuous\)\s+-\s+(\S+)\s*$} $row match property] &&
        $property in $targets} {
      fvassume $property
      puts $output $property
    }
  }
  close $output
  check_fv -property [list $scope.a_restart_empty $scope.c_restart_empty] -block
  compare_coi -prop1 $scope.a_restart_empty -list > cone.txt
} else {
  error "Unknown final formal job $mode"
}
report_fv -list > properties.txt
report_fml_engines -list -no_summary > engines.txt
set input [open properties.txt]
foreach row [split [read $input] "\n"] {
  if {[regexp {\]\s+falsified\s+.*-\s+(\S+)\s*$} $row match property]} {
    fvtrace -property $property -file [regsub -all {[^a-zA-Z0-9_]} $property _].fsdb
  }
}
close $input
