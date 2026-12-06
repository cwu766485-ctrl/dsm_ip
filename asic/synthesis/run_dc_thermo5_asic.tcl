# =============================================================================
# Thermo5 V1.5 Design Compiler Synthesis Script (Dual SKU: ef1 | mash11)
# Required env:
#   DSM_ASIC_SKU        : ef1 | mash11
#   DSM_ASIC_STDCELL_DB : path to worst-case setup .db target library
#   DSM_ASIC_RUN_DIR    : output directory for netlist, ddc, sdc, svf, reports
# Optional env:
#   DSM_ASIC_MAX_CORES  : parallel cores (default 4)
#   DSM_ASIC_CHECK_ONLY : 1 to stop after elaborate + SDC + check_timing (Round 2)
# =============================================================================

set ROOT [file normalize [file join [file dirname [info script]] .. ..]]

foreach v {DSM_ASIC_SKU DSM_ASIC_STDCELL_DB DSM_ASIC_RUN_DIR} {
  if {![info exists ::env($v)] || $::env($v) eq ""} {
    error "Missing required environment variable: $v"
  }
}

set sku $::env(DSM_ASIC_SKU)
if {$sku ni {ef1 mash11}} {
  error "Unsupported DSM_ASIC_SKU '$sku' (expected ef1 or mash11)"
}

set max_cores 4
if {[info exists ::env(DSM_ASIC_MAX_CORES)] && $::env(DSM_ASIC_MAX_CORES) ne ""} {
  set max_cores $::env(DSM_ASIC_MAX_CORES)
}
set_host_options -max_cores $max_cores

set check_only 0
if {[info exists ::env(DSM_ASIC_CHECK_ONLY)] && $::env(DSM_ASIC_CHECK_ONLY) eq "1"} {
  set check_only 1
}

set run [file normalize $::env(DSM_ASIC_RUN_DIR)]
file mkdir $run/reports $run/netlist $run/work
define_design_lib WORK -path $run/work

set db [file normalize $::env(DSM_ASIC_STDCELL_DB)]
if {![file exists $db]} {
  error "Target library .db not found: $db"
}

set min_db ""
if {[info exists ::env(DSM_ASIC_MIN_STDCELL_DB)] && $::env(DSM_ASIC_MIN_STDCELL_DB) ne ""} {
  set min_db [file normalize $::env(DSM_ASIC_MIN_STDCELL_DB)]
  if {![file exists $min_db]} {
    error "Min library .db not found: $min_db"
  }
}

set_app_var target_library [list $db]
if {$min_db ne ""} {
  set_app_var link_library [list * $db $min_db]
  set_min_library $db -min_version $min_db
} else {
  set_app_var link_library [list * $db]
}
set_app_var symbol_library {}
set_app_var hdlin_check_no_latch true
set_app_var verilogout_no_tri true

if {!$check_only} {
  set_svf $run/netlist/thermo5_asic_${sku}.svf
}

# Recursive filelist reader supporting -f and +define+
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

puts "INFO: SKU=$sku sources=[llength $sources] defines=$defines"
analyze -format sverilog -define $defines $sources
elaborate thermo5_asic_tx_top
current_design thermo5_asic_tx_top

if {![link]} {
  error "Unresolved references during link for SKU=$sku"
}

redirect -file $run/reports/check_design_pre.rpt {check_design}
source $ROOT/asic/constraints/thermo5_asic_tx_top.sdc
set_dont_touch_network [all_clocks]
redirect -file $run/reports/check_timing_pre.rpt {check_timing}
redirect -file $run/reports/clocks.rpt {report_clock}
redirect -file $run/reports/ports.rpt {report_port -verbose}
redirect -file $run/reports/units.rpt {report_units}

if {$check_only} {
  puts "THERMO5_V15_DC_SDC_CHECK_COMPLETE SKU=$sku"
  exit 0
}

set_fix_multiple_port_nets -all -buffer_constants

set compile_mode "ultra"
if {[info exists ::env(DSM_ASIC_COMPILE_MODE)] && $::env(DSM_ASIC_COMPILE_MODE) ne ""} {
  set compile_mode $::env(DSM_ASIC_COMPILE_MODE)
}

# Preserve clock-gating / synchronizer flop naming while allowing compile_ultra
# full datapath and retiming optimization within each clock domain.
if {$compile_mode eq "medium"} {
  compile -map_effort medium
} else {
  compile_ultra -no_autoungroup
  compile_ultra -incremental
}

# Fix hold violations on the worst-case library as a baseline; multi-corner
# hold closure is verified in PrimeTime.
set_fix_hold [all_clocks]
compile -incremental -only_hold_time

# Naming rules for clean Verilog/PT/Formality handoff
change_names -rules verilog -hierarchy

redirect -file $run/reports/check_design_post.rpt {check_design}
redirect -file $run/reports/check_timing_post.rpt {check_timing}
redirect -file $run/reports/qor.rpt {report_qor}
redirect -file $run/reports/area.rpt {report_area -hierarchy}
redirect -file $run/reports/power.rpt {report_power -hierarchy}
redirect -file $run/reports/timing_setup.rpt {report_timing -delay_type max -max_paths 20 -input_pins -nets -transition_time -capacitance}
redirect -file $run/reports/timing_hold.rpt {report_timing -delay_type min -max_paths 20 -input_pins -nets -transition_time -capacitance}
redirect -file $run/reports/constraints.rpt {report_constraint -all_violators}
redirect -file $run/reports/reference.rpt {report_reference -hierarchy}

write_file -format verilog -hierarchy -output $run/netlist/thermo5_asic_${sku}_syn.v
write_file -format ddc     -hierarchy -output $run/netlist/thermo5_asic_${sku}.ddc
write_sdc -nosplit $run/netlist/thermo5_asic_${sku}.sdc
set_svf -off

set unmapped [get_cells -quiet -hierarchical -filter "is_unmapped == true"]
set latches  [all_registers -level_sensitive]
set f [open $run/reports/mapping_status.txt w]
puts $f "sku=$sku"
puts $f "unmapped_cells=[sizeof_collection $unmapped]"
puts $f "latches=[sizeof_collection $latches]"
close $f

if {[sizeof_collection $unmapped] != 0} {
  error "Synthesis left [sizeof_collection $unmapped] unmapped cells!"
}
if {[sizeof_collection $latches] != 0} {
  error "Synthesis inferred [sizeof_collection $latches] unintended latches!"
}

puts "THERMO5_V15_DC_SYN_COMPLETE SKU=$sku"
exit 0
