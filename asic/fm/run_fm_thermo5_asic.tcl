# =============================================================================
# Thermo5 V1.6 Formality RTL-to-Netlist LEC Script (Dual SKU: ef1 | mash11)
# Required env:
#   DSM_FM_SKU        : ef1 | mash11
#   DSM_FM_STDCELL_DB : path to standard-cell .db library
#   DSM_FM_SVF_R7     : Round 7 baseline SVF or the single-pass CG SVF
#   DSM_FM_NETLIST    : path to gate-level Verilog netlist
#   DSM_FM_RUN_DIR    : output directory for reports and session
# Optional env:
#   DSM_FM_MODE       : baseline (default) or cg
#   DSM_FM_SVF_R8     : Round 8 incremental SVF, required for the baseline chain
#   DSM_FM_MAX_CORES  : parallel cores (default 4)
# =============================================================================

set ROOT [file normalize [file join [file dirname [info script]] .. ..]]

foreach v {DSM_FM_SKU DSM_FM_STDCELL_DB DSM_FM_SVF_R7 DSM_FM_NETLIST DSM_FM_RUN_DIR} {
  if {![info exists ::env($v)] || $::env($v) eq ""} {
    error "Missing required environment variable: $v"
  }
}

set sku     $::env(DSM_FM_SKU)
if {$sku ni {ef1 mash11}} {
  error "Unsupported DSM_FM_SKU '$sku' (expected ef1 or mash11)"
}

set db      [file normalize $::env(DSM_FM_STDCELL_DB)]
set svf_r7  [file normalize $::env(DSM_FM_SVF_R7)]
set mode baseline
if {[info exists ::env(DSM_FM_MODE)]} { set mode $::env(DSM_FM_MODE) }
if {$mode ni {baseline cg}} { error "Unsupported Formality mode: $mode" }

set svf_r8  ""
if {$mode eq "baseline"} {
  if {![info exists ::env(DSM_FM_SVF_R8)] || $::env(DSM_FM_SVF_R8) eq ""} {
    error "Baseline Formality requires the Round 8 incremental SVF"
  }
  set svf_r8 [file normalize $::env(DSM_FM_SVF_R8)]
}
set netlist [file normalize $::env(DSM_FM_NETLIST)]
set run     [file normalize $::env(DSM_FM_RUN_DIR)]

set req_files [list $db $svf_r7 $netlist]
if {$svf_r8 ne ""} {lappend req_files $svf_r8}
foreach f $req_files {
  if {![file exists $f]} {
    error "Required Formality input not found: $f"
  }
}

set max_cores 4
if {[info exists ::env(DSM_FM_MAX_CORES)] && $::env(DSM_FM_MAX_CORES) ne ""} {
  set max_cores $::env(DSM_FM_MAX_CORES)
}

file mkdir $run/reports
set_host_options -max_cores $max_cores

# Enable Synopsys auto-setup and load ordered SVF chain before reading designs.
set_app_var synopsys_auto_setup true
if {$svf_r8 ne ""} {
  set_svf [list $svf_r7 $svf_r8]
} else {
  set_svf $svf_r7
}

read_db $db

set defines {}
proc read_filelist {root filelist} {
  global defines
  set fd [open [file join $root $filelist] r]
  set contents [read $fd]
  close $fd
  set sources {}
  foreach line [split $contents "\n"] {
    set line [string trim $line]
    if {$line eq "" || [string match "#*" $line]} {continue}
    if {[string match "-f *" $line]} {
      lappend sources {*}[read_filelist $root [lindex $line 1]]
    } elseif {[string match "+define+*" $line]} {
      lappend defines [string range $line 8 end]
    } else {
      lappend sources [file join $root $line]
    }
  }
  return $sources
}

set sources [read_filelist $ROOT filelists/${sku}_asic.f]
lappend defines SYNTHESIS

puts "INFO: Formality SKU=$sku sources=[llength $sources] defines=$defines"
read_sverilog -r -define $defines $sources
set_top r:/WORK/thermo5_asic_tx_top

read_verilog -i $netlist
set_top i:/WORK/thermo5_asic_tx_top

match
redirect -file $run/reports/fm_guidance.rpt    {report_guidance -summary}
redirect -file $run/reports/fm_black_boxes.rpt {report_black_boxes -all}
redirect -file $run/reports/fm_unmatched.rpt   {report_unmatched_points}

set passed [verify]
redirect -file $run/reports/fm_status.rpt  {report_status}
redirect -file $run/reports/fm_failing.rpt {report_failing_points}
redirect -file $run/reports/fm_aborted.rpt {report_aborted_points}
if {[catch {redirect -file $run/reports/fm_passing_points.rpt {report_passing_points -summary}}]} {
  redirect -file $run/reports/fm_passing_points.rpt {report_status}
}

save_session -replace $run/formality_session.fss
if {$passed} {
  set map_options {-prime_power -rtlname}
  if {$mode eq "cg"} {lappend map_options -cg_latch}
  write_register_mapping {*}$map_options -replace $run/reports/fm_primepower_saif_map.tcl
}

set status_str [expr {$passed ? "PASS" : "FAIL"}]
set f [open $run/summary.txt w]
puts $f "sku=$sku"
puts $f "status=$status_str"
puts $f "verify_rc=$passed"
close $f

if {!$passed} {
  puts "THERMO5_V16_FM_LEC_FAIL SKU=$sku"
  exit 1
}

puts "THERMO5_V16_FM_LEC_PASS SKU=$sku"
exit 0
