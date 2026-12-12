# SpyGlass lint/CDC/RDC disposition run for V18-SYS-06 and V18-SYS-07.
#
# Run from a fresh directory under runs/:
#   THERMO5_SG_SKU=ef1|mash11 THERMO5_SG_TOP=ip|parent \
#     sg_shell -tcl <absolute path to this script>
#
# ip:     thermo5_asic_tx_top with the block SGDC (three independent resets),
#         the same setup as the V1.8 product refresh, plus the reviewed
#         waivers in thermo5_asic_tx_top_signoff_<sku>.awl.
# parent: thermo5_soc_reset_ref, the reference parent reset (one por_n,
#         common asynchronous assertion, per-domain synchronized release),
#         with its own SGDC and the same waivers.
# Reports: lint_rtl.rpt, cdc_verify_struct.rpt, rdc_verify_struct.rpt.
set ROOT [file normalize [file join [file dirname [info script]] .. ..]]
foreach var {THERMO5_SG_SKU THERMO5_SG_TOP} {
  if {![info exists ::env($var)]} {error "missing $var"}
}
set sku $::env(THERMO5_SG_SKU)
set top $::env(THERMO5_SG_TOP)
if {$sku ni {ef1 mash11}} {error "unknown SKU $sku"}
if {$top ni {ip parent}} {error "unknown top $top"}

new_project thermo5_signoff_${sku}_${top}
set_option enableSV yes
set_option enableSV09 yes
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

set sources [read_sources $ROOT filelists/${sku}_asic.f]
if {$top eq "parent"} {
  lappend sources $ROOT/asic/integration/thermo5_soc_reset_ref.sv
  set_option top thermo5_soc_reset_ref
  set sgdc $ROOT/asic/integration/thermo5_soc_reset_ref.sgdc
} else {
  set_option top thermo5_asic_tx_top
  set sgdc $ROOT/asic/constraints/thermo5_asic_tx_top_struct.sgdc
}
read_file -type verilog $sources
read_file -type awl $ROOT/asic/integration/thermo5_asic_tx_top_signoff_${sku}.awl
if {$top eq "parent"} {
  read_file -type awl $ROOT/asic/integration/thermo5_soc_reset_ref_rdc.awl
  if {$sku eq "mash11"} {
    read_file -type awl $ROOT/asic/integration/thermo5_soc_reset_ref_rdc_mash11.awl
  }
}
current_methodology $::env(SPYGLASS_HOME)/GuideWare/2021.09/block/initial_rtl
read_file -type sgdc $sgdc
if {$top eq "ip"} {
  # V1.10 (review F4): port clock domains, so crossings from primary
  # inputs and to primary outputs are analyzed too.
  read_file -type sgdc $ROOT/asic/constraints/thermo5_asic_tx_top_ports.sgdc
}
foreach goal {lint/lint_rtl cdc/cdc_verify_struct rdc/rdc_verify_struct} {
  current_goal $goal
  run_goal
  write_report moresimple > [file tail $goal].rpt
  puts "THERMO5_SIGNOFF_REPORT_WRITTEN $goal"
}
exit
