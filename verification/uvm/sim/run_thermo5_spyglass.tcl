# Frozen generic ASIC/DV SKU, no vendor models or RTL suppressions.
set ROOT [file normalize [file join [file dirname [info script]] .. .. ..]]
if {![info exists ::env(THERMO5_LINT_RUN)]} {error "missing THERMO5_LINT_RUN"}
set run [file normalize $::env(THERMO5_LINT_RUN)]
file mkdir $run
new_project $run/thermo5_frozen.prj
set_option enableSV yes
set_option enableSV09 yes
# TID has 1024 x 17-bit architectural state: elaborate the real memory.
set_option mthresh 32768

proc read_sources {root filelist} {
  set fd [open [file join $root $filelist] r]
  set contents [read $fd]
  close $fd
  set sources {}
  foreach line [split $contents "\n"] {
    set line [string trim $line]
    if {$line eq "" || [string match "#*" $line]} {continue}
    if {[string match "-f *" $line]} {
      lappend sources {*}[read_sources $root [lindex $line 1]]
    } elseif {[string match "+define+*" $line]} {
      set_option define [string range $line 8 end]
    } else {
      lappend sources [file join $root $line]
    }
  }
  return $sources
}

if {[info exists ::env(THERMO5_LINT_SKU)]} {
  set sku $::env(THERMO5_LINT_SKU)
  if {$sku ni {ef1 mash11}} {error "Unknown Thermo5 lint SKU: $sku"}
  set_option top thermo5_asic_tx_top
  set sources [read_sources $ROOT filelists/${sku}_asic.f]
} else {
  set_option top thermo5_frozen_asic
  set sources [read_sources $ROOT asic/legacy_frozen/thermo_frontend_dc_sources.f]
  lappend sources $ROOT/syn/rtl/thermo5_frozen_asic.sv
}
read_file -type verilog $sources
if {[info exists ::env(THERMO5_STATIC_RTL)] && $::env(THERMO5_STATIC_RTL) eq "1"} {
  if {![info exists sku]} {error "THERMO5_STATIC_RTL requires THERMO5_LINT_SKU"}
  current_methodology $::env(SPYGLASS_HOME)/GuideWare/2021.09/block/initial_rtl
  read_file -type sgdc $ROOT/asic/constraints/thermo5_asic_tx_top_struct.sgdc
  foreach goal {lint/lint_rtl cdc/cdc_verify_struct rdc/rdc_verify_struct} {
    current_goal $goal
    run_goal
    write_report moresimple > $run/[file tail $goal].rpt
  }
  exit
}
current_goal lint/lint_rtl
run_goal
write_report moresimple > $run/moresimple.rpt
exit
