set_fml_appmode FPV
set repo [file dirname [file normalize [info script]]]
# Walk up to the checkout root, so real, verification/uvm/formal and dv/ paths all work.
while {!([file isdirectory $repo/rtl] && [file isdirectory $repo/verification])} {
  if {$repo eq [file dirname $repo]} {error "repository root not found above [info script]"}
  set repo [file dirname $repo]
}
set formal $repo/verification/formal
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
set epoch_modes {restart_epoch restart_epoch_fresh restart_epoch_stop restart_epoch_step
                 restart_epoch_ingress restart_epoch_fifo restart_epoch_base restart_epoch_reset
                 restart_epoch_domains restart_epoch_inductive restart_epoch_ctrl restart_epoch_ctrl_cut}
if {$mode in {free_feedback restart_bridge} || $mode in $epoch_modes} {
  set options {}
  if {$mode in {restart_epoch_fresh restart_epoch_stop}} {lappend options --free-drain}
  if {$mode in {restart_epoch_ingress restart_epoch_ctrl restart_epoch_ctrl_cut}} {lappend options --guarded-drain --free-source-ready}
  if {$mode eq "restart_epoch_fifo"} {lappend options --fifo-drain}
  if {$mode in {restart_epoch restart_epoch_step restart_epoch_base restart_epoch_reset restart_epoch_domains restart_epoch_inductive}} {lappend options --free-source}
  exec python3 $formal/prepare_v18_restart_feedback_cut.py [pwd] {*}$options
  set files [lsearch -all -inline -not -exact $files $formal/${top}.sv]
  set files [lsearch -all -inline -not -exact $files $repo/rtl/core/tid32_thermo5_axi_lite_axis_frontend_tx.sv]
  lappend files [pwd]/cut_wrapper.sv [pwd]/cut_harness.sv
}
if {$mode eq "restart_bridge"} {lappend files $formal/thermo5_v18_restart_bridge.sv}
if {$mode eq "restart_epoch_concrete" || $mode in $epoch_modes} {
  lappend files $formal/thermo5_v18_restart_epoch.sv
}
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
if {$mode in {frontend_cut restart_epoch_ctrl_cut}} {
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
} elseif {$mode eq "restart_epoch_fresh"} {
  set scope $top.restart_epoch
  check_fv -property [list $scope.a_idle_status_is_current_drain $scope.c_current_stamp_at_idle] -block
} elseif {$mode eq "restart_epoch_stop"} {
  set scope $top.restart_epoch
  check_fv -property [list $scope.a_waiting_keeps_run_low $scope.c_current_stamp_at_idle] -block
} elseif {$mode eq "restart_epoch_ingress"} {
  set scope $top.restart_epoch
  check_fv -property [list $scope.a_idle_has_stopped_ingress $scope.c_current_stamp_at_idle] -block
} elseif {$mode eq "restart_epoch_fifo"} {
  set scope $top.restart_epoch
  check_fv -property [list $scope.a_idle_has_aligned_fifo $scope.c_current_stamp_at_idle] -block
} elseif {$mode eq "restart_epoch_base"} {
  set scope $top.restart_epoch
  check_fv -property [list $scope.a_idle_reaches_quiescence $scope.c_tagged_wait_and_restart] -block
} elseif {$mode eq "restart_epoch_reset"} {
  set scope $top.restart_epoch
  check_fv_setup -check reset -block
  report_fv_setup -list > reset_setup.txt
  check_fv -property [list $scope.a_fifo_write_reset_releases $scope.a_fifo_read_reset_releases \
    $scope.a_fifo_resets_released_at_idle $scope.c_tagged_wait_and_restart] -block
} elseif {$mode eq "restart_epoch_step"} {
  set scope $top.restart_epoch
  check_fv -property [list $scope.a_quiescent_step_without_run $scope.c_quiescent_step_then_run] -block
} elseif {$mode eq "restart_epoch_domains"} {
  set scope $top.restart_epoch
  check_fv -property [list $scope.a_quiescent_core_step_without_run \
    $scope.a_quiescent_source_step_without_run $scope.c_quiescent_step_then_run] -block
} elseif {$mode eq "restart_epoch_ctrl"} {
  set scope $top.restart_epoch
  set_fml_var fml_max_time 120s
  set_fml_var fml_property_time_limit 60s
  set helpers {
    a_h_axil_fsm_inv
    a_waiting_keeps_run_low
    a_h_run_clears_source
    a_h_run_clears_core_close
    a_h_run_clears_core_stamp
    a_h_stop_pipe_monotonic
    a_h_stamp_implies_stopped
    a_idle_status_is_current_drain
  }
  set out_promoted [open promoted.txt w]
  foreach h $helpers {
    set prop $scope.$h
    check_fv -property $prop -subtype property -block
    report_fv -list > tmp_helpers.txt
    set fd [open tmp_helpers.txt r]
    set txt [read $fd]
    close $fd
    if {[regexp [format {\][[:space:]]*proven.*-[[:space:]]+%s($|[[:space:]])} $prop] $txt]} {
      fvassume $prop
      puts $out_promoted $prop
    } else {
      puts "HELPER_NOT_PROVEN=$prop"
    }
  }
  close $out_promoted
  check_fv -property [list $scope.a_idle_has_stopped_ingress $scope.a_idle_status_is_current_drain \
    $scope.c_current_stamp_at_idle $scope.c_tagged_wait_and_restart] -block
} elseif {$mode eq "restart_epoch_ctrl_cut"} {
  set scope $top.restart_epoch
  set_fml_var fml_max_time 120s
  set_fml_var fml_property_time_limit 90s
  set helpers {
    a_h_axil_fsm_inv
    a_waiting_keeps_run_low
  }
  set out_promoted [open promoted.txt w]
  foreach h $helpers {
    set prop $scope.$h
    check_fv -property $prop -subtype property -block
    report_fv -list > tmp_helpers.txt
    set fd [open tmp_helpers.txt r]
    set txt [read $fd]
    close $fd
    if {[regexp [format {\][[:space:]]*proven.*-[[:space:]]+%s($|[[:space:]])} $prop] $txt]} {
      fvassume $prop
      puts $out_promoted $prop
    } else {
      puts "HELPER_NOT_PROVEN=$prop"
    }
  }
  close $out_promoted
  check_fv -property [list $scope.a_idle_has_stopped_ingress $scope.a_idle_status_is_current_drain \
    $scope.c_current_stamp_at_idle $scope.c_tagged_wait_and_restart] -block
} elseif {$mode eq "restart_epoch_inductive"} {
  set scope $top.restart_epoch
  set helpers {
    a_fifo_write_reset_releases
    a_fifo_read_reset_releases
    a_inactive_fall_follows_drain
    a_closed_ingress_preserves_write
    a_run_low_holds_closed
    a_waiting_keeps_run_low
    a_quiescent_core_stays_empty
    a_idle_status_is_current_drain
    a_quiescent_step_without_run
    a_quiescent_core_step_without_run
    a_quiescent_source_step_without_run
    a_h_running_run_high
    a_h_poll_or_restart_run_low
    a_h_close_sq_stopped
    a_h_close_c1_stopped
    a_h_close_c2_stopped
    a_h_close_c3_stopped
    a_h_core_drain_stamp_quiescent
    a_h_reg_stamp_quiescent
    a_h_sync1_stamp_quiescent
    a_h_sync2_stamp_quiescent
    a_h_resp_stamp_quiescent
  }
  set out_promoted [open promoted.txt w]
  foreach h $helpers {
    set prop $scope.$h
    check_fv -property $prop -subtype property -block
    report_fv -list > tmp_helpers.txt
    set fd [open tmp_helpers.txt r]
    set txt [read $fd]
    close $fd
    if {[regexp [format {\][[:space:]]*proven.*-[[:space:]]+%s($|[[:space:]])} $prop] $txt]} {
      fvassume $prop
      puts $out_promoted $prop
    } else {
      puts "HELPER_NOT_PROVEN=$prop"
    }
  }
  close $out_promoted
  report_fv -list > inductive_helpers.txt
  check_fv -property [list $scope.a_idle_has_stopped_ingress $scope.a_idle_has_aligned_fifo \
    $scope.a_idle_reaches_quiescence $scope.a_empty_through_run_accept \
    $scope.a_restart_has_current_empty $scope.c_tagged_wait_and_restart \
    $scope.c_second_tagged_drain] -block
} elseif {$mode in {restart_epoch restart_epoch_concrete}} {
  set scope $top.restart_epoch
  set names {a_inactive_fall_follows_drain a_closed_ingress_preserves_write
             a_run_low_holds_closed a_waiting_keeps_run_low a_quiescent_core_stays_empty}
  set targets [lmap name $names {set property $scope.$name}]
  check_fv -property $targets -block
  report_fv -list > epoch_helpers.txt
  report_fml_engines -list -no_summary > epoch_helper_engines.txt
  set input [open epoch_helpers.txt]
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
  check_fv -property [list $scope.a_idle_status_is_current_drain $scope.a_idle_response_storage_empty \
    $scope.a_empty_through_run_accept $scope.a_restart_has_current_empty \
    $scope.c_tagged_wait_and_restart $scope.c_second_tagged_drain] -block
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
