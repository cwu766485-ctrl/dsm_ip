# Frozen generic ASIC/DV SKU, no vendor models or RTL suppressions.
set ROOT $::env(V21_ROOT)
set run $::env(V21_LINT_OUT)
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

set_option top v21_lint_top
set_option define THERMO5_V21_ALLOW_P2
set sources [read_sources $ROOT filelists/ef1_asic.f]
lappend sources $run/top.sv
read_file -type verilog $sources
current_methodology $::env(SPYGLASS_HOME)/GuideWare/2021.09/block/initial_rtl
read_file -type sgdc $run/clocks.sgdc
foreach goal {lint/lint_rtl cdc/cdc_verify_struct rdc/rdc_verify_struct} {
  current_goal $goal
  run_goal
  write_report moresimple > $run/[file tail $goal].rpt
}
puts V21_LINT_COMPLETE
exit
