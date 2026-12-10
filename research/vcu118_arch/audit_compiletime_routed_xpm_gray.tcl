# Read-only routed-checkpoint audit for the compile-time EF1/MASH product.
# Usage: vivado -mode batch -source <this-file> -tclargs <routed.dcp> <new-out-dir>
# This script does not modify timing constraints or run implementation.
if {[llength $argv] != 2} {
  error "usage: <routed.dcp> <new-output-dir>"
}
set checkpoint [file normalize [lindex $argv 0]]
set out [file normalize [lindex $argv 1]]
if {![file isfile $checkpoint]} {error "routed checkpoint not found: $checkpoint"}
if {[file exists $out]} {error "refusing to overwrite output directory: $out"}
file mkdir $out
cd $out
open_checkpoint $checkpoint
puts "ROUND9_AUDIT_CHECKPOINT=$checkpoint"
puts "ROUND9_AUDIT_TOP=[get_property TOP [current_design]]"

set expected_tails {rd_pntr_cdc_dc_inst rd_pntr_cdc_inst wr_pntr_cdc_dc_inst wr_pntr_cdc_inst}
set expected_width [dict create rd_pntr_cdc_dc_inst 5 rd_pntr_cdc_inst 4 \
                             wr_pntr_cdc_dc_inst 5 wr_pntr_cdc_inst 4]
set groups {}
set all_src [get_cells -hier -filter {NAME =~ *src_gray_ff_reg*}]
set all_dst [get_cells -hier -filter {NAME =~ *dest_graysync_ff_reg*}]
foreach src_cell $all_src {
  set src_name [get_property NAME $src_cell]
  if {![regexp {^(.*)/src_gray_ff_reg\[[0-9]+\]$} $src_name -> inst]} {
    error "cannot derive Gray group instance from source cell: $src_name"
  }
  if {[lsearch -exact $groups $inst] < 0} {lappend groups $inst}
}
set endpoint_fd [open xpm_gray_endpoint_audit.tsv w]
puts $endpoint_fd "expected_group\tinstance\tbit\texpected_width\tactual_width\tsource_c\tfirst_stage_cell\tfirst_stage_d\tsecond_stage_cell\tasync_reg\tlaunch_clock\tlaunch_period_ns\tdestination_clock\tdestination_period_ns\tstartpoint\tendpoint\tslack_ns\tdatapath_delay_ns\tstatus"
set group_fd [open xpm_gray_group_audit.tsv w]
puts $group_fd "expected_group\tinstance\texpected_width\tsource_cells\tfirst_stage_cells\tsecond_stage_cells\tfirst_stage_d\tasync_reg\tlaunch_clock\tlaunch_period_ns\tdestination_clock\tdestination_period_ns\tmatched_paths\tstatus"

set total_matched 0
set groups_matched 0
foreach tail $expected_tails {
  set width [dict get $expected_width $tail]
  set inst "MISSING:$tail"
  set matching_insts {}
  foreach candidate $groups {
    if {[string match "*${tail}" $candidate]} {lappend matching_insts $candidate}
  }
  if {[llength $matching_insts] == 1} {set inst [lindex $matching_insts 0]}
  if {[llength $matching_insts] > 1} {set inst "AMBIGUOUS:$tail"}
  set src_cells {}
  set stage0_cells {}
  set stage1_cells {}
  if {![string match {MISSING:*} $inst] && ![string match {AMBIGUOUS:*} $inst]} {
    foreach c $all_src {
      set n [get_property NAME $c]
      if {[string match "${inst}/src_gray_ff_reg*" $n]} {lappend src_cells $c}
    }
    foreach c $all_dst {
      set n [get_property NAME $c]
      if {[string match "${inst}/dest_graysync_ff_reg*" $n]} {
        if {[regexp {dest_graysync_ff_reg\[0\]\[[0-9]+\]$} $n]} {lappend stage0_cells $c}
        if {[regexp {dest_graysync_ff_reg\[1\]\[[0-9]+\]$} $n]} {lappend stage1_cells $c}
      }
    }
  }
  set instance_status PASS
  if {[string match {MISSING:*} $inst]} {set instance_status MISSING_GROUP}
  if {![string match {MISSING:*} $inst] && ![string match {AMBIGUOUS:*} $inst] &&
      ([llength $src_cells] != $width || [llength $stage0_cells] != $width || [llength $stage1_cells] != $width)} {
    set instance_status WIDTH_OR_STAGE_MISMATCH
  }
  set stage_async_ok 1
  foreach c [concat $stage0_cells $stage1_cells] {
    set attr [string toupper [get_property ASYNC_REG $c]]
    if {$attr ni {TRUE 1}} {set stage_async_ok 0; set instance_status ASYNC_REG_MISSING}
  }
  set clocks {}
  if {[llength $src_cells] > 0} {
    set src_c_all [get_pins -of_objects $src_cells -filter {REF_PIN_NAME == C}]
    set clocks [get_clocks -of_objects $src_c_all]
  }
  set clock_name NA
  set period NA
  if {[llength $clocks] == 1} {
    set clock_name [get_property NAME [lindex $clocks 0]]
    set period [get_property PERIOD [lindex $clocks 0]]
  } elseif {![string match {MISSING:*} $inst] && ![string match {AMBIGUOUS:*} $inst]} {
    set instance_status LAUNCH_CLOCK_MISMATCH
  }
  set dest_clocks {}
  if {[llength $stage0_cells] > 0} {
    set stage0_c [get_pins -of_objects $stage0_cells -filter {REF_PIN_NAME == C}]
    set dest_clocks [get_clocks -of_objects $stage0_c]
  }
  set dest_clock_name NA
  set dest_period NA
  if {[llength $dest_clocks] == 1} {
    set dest_clock_name [get_property NAME [lindex $dest_clocks 0]]
    set dest_period [get_property PERIOD [lindex $dest_clocks 0]]
  } elseif {![string match {MISSING:*} $inst] && ![string match {AMBIGUOUS:*} $inst]} {
    set instance_status DESTINATION_CLOCK_MISMATCH
  }
  set group_matches 0
  for {set bit 0} {$bit < $width} {incr bit} {
    set src_cell NA
    set dst0 NA
    set dst1 NA
    foreach c $src_cells {
      if {[regexp {src_gray_ff_reg\[([0-9]+)\]$} [get_property NAME $c] -> idx] && $idx == $bit} {set src_cell $c}
    }
    foreach c $stage0_cells {
      if {[regexp {dest_graysync_ff_reg\[0\]\[([0-9]+)\]$} [get_property NAME $c] -> idx] && $idx == $bit} {set dst0 $c}
    }
    foreach c $stage1_cells {
      if {[regexp {dest_graysync_ff_reg\[1\]\[([0-9]+)\]$} [get_property NAME $c] -> idx] && $idx == $bit} {set dst1 $c}
    }
    set status PASS
    if {$src_cell eq "NA" || $dst0 eq "NA" || $dst1 eq "NA"} {set status ENDPOINT_OR_STAGE_MISSING}
    set async_ok 1
    if {$dst0 ne "NA" && [string toupper [get_property ASYNC_REG $dst0]] ni {TRUE 1}} {set async_ok 0}
    if {$dst1 ne "NA" && [string toupper [get_property ASYNC_REG $dst1]] ni {TRUE 1}} {set async_ok 0}
    if {!$async_ok} {set status ASYNC_REG_MISSING}
    set src_c NA
    set dst_d NA
    set start NA
    set end NA
    set slack NA
    set delay NA
    if {$src_cell ne "NA" && $dst0 ne "NA"} {
      set src_c_list [get_pins -of_objects $src_cell -filter {REF_PIN_NAME == C}]
      set dst_d_list [get_pins -of_objects $dst0 -filter {REF_PIN_NAME == D}]
      if {[llength $src_c_list] == 1 && [llength $dst_d_list] == 1} {
        set src_c [lindex $src_c_list 0]
        set dst_d [lindex $dst_d_list 0]
        set paths [get_timing_paths -quiet -from $src_c -to $dst_d -max_paths 1 -nworst 1]
        if {[llength $paths] == 1} {
          set p [lindex $paths 0]
          set start [get_property STARTPOINT_PIN $p]
          set end [get_property ENDPOINT_PIN $p]
          set slack [get_property SLACK $p]
          set delay [get_property DATAPATH_DELAY $p]
          report_timing -delay_type max -from $src_c -to $dst_d -max_paths 1 \
            -file ${tail}_bit${bit}_timing.rpt
          incr group_matches
          incr total_matched
        } else {set status TIMING_PATH_UNMATCHED}
      } else {set status PIN_UNMATCHED}
    }
    if {$status ne "PASS" && $instance_status eq "PASS"} {set instance_status $status}
    puts $endpoint_fd "$tail\t$inst\t$bit\t$width\t[llength $src_cells]\t$src_c\t$dst0\t$dst_d\t$dst1\t$async_ok\t$clock_name\t$period\t$dest_clock_name\t$dest_period\t$start\t$end\t$slack\t$delay\t$status"
  }
  if {![string match {MISSING:*} $inst] && ![string match {AMBIGUOUS:*} $inst] && [llength $stage0_cells] > 0} {
    if {$instance_status eq "PASS"} {incr groups_matched}
  }
  set stage0_d_count 0
  if {[llength $stage0_cells] > 0} {
    set stage0_d_count [llength [get_pins -of_objects $stage0_cells -filter {REF_PIN_NAME == D}]]
  }
  puts $group_fd "$tail\t$inst\t$width\t[llength $src_cells]\t[llength $stage0_cells]\t[llength $stage1_cells]\t$stage0_d_count\t$stage_async_ok\t$clock_name\t$period\t$dest_clock_name\t$dest_period\t$group_matches\t$instance_status"
  puts "ROUND9_GRAY_GROUP expected=$tail instance=$inst width_expected=$width src=[llength $src_cells] stage0=[llength $stage0_cells] stage1=[llength $stage1_cells] ASYNC_REG=$stage_async_ok clocks=$clock_name/$dest_clock_name periods_ns=$period/$dest_period matched_paths=$group_matches status=$instance_status"
}
close $endpoint_fd
close $group_fd

# Preserve full timing and exception coverage, plus all signoff report families.
report_exceptions -file routed_exceptions.rpt
report_bus_skew -file routed_bus_skew.rpt
report_cdc -file routed_cdc.rpt
report_cdc -details -file routed_cdc_details.rpt
report_timing -delay_type max -max_paths 200000 -nworst 1 -file routed_all_setup_endpoints.rpt
report_timing -delay_type min -max_paths 200000 -nworst 1 -file routed_all_hold_endpoints.rpt
report_timing_summary -delay_type min_max -report_unconstrained -file routed_timing_summary.rpt
report_methodology -file routed_methodology.rpt
report_clock_interaction -delay_type min_max -file routed_clock_interaction.rpt
check_timing -verbose -file check_timing.rpt
set reset_cells [get_cells -hier -filter {NAME =~ *sync_q_reg*}]
set reset_clr [get_pins -of_objects $reset_cells -filter {REF_PIN_NAME == CLR}]
report_timing -delay_type max -to $reset_clr -max_paths 100 -file recovery_timing.rpt
report_timing -delay_type min -to $reset_clr -max_paths 100 -file removal_timing.rpt
puts "ROUND9_READ_ONLY_ROUTED_AUDIT_COMPLETE endpoint_count=$total_matched groups=$groups_matched"
if {$total_matched != 18 || $groups_matched != 4} {
  puts "ROUND9_GRAY_ENDPOINT_AUDIT_FAIL expected_groups=4 actual_closed_groups=$groups_matched expected_endpoints=18 actual_matched=$total_matched"
  exit 1
}
exit
