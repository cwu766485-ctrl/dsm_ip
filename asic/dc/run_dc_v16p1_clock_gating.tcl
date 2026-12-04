# =============================================================================
# Thermo5 V1.6.1 Automatic Fine-Grained Clock Gating DC Synthesis Script
# Mirrors V1.5 Round 8 unified 0.9V closure margins, adding Power Compiler
# integrated clock gating (-gate_clock) with test-enable control points.
#
# Required env:
#   DSM_ASIC_SKU            : ef1 | mash11
#   DSM_ASIC_STDCELL_DB     : worst setup corner .db (ssg0p81vm40c)
#   DSM_ASIC_MIN_STDCELL_DB : best hold corner .db  (ffg0p99vm40c)
#   DSM_ASIC_RUN_DIR        : output directory
# Optional env:
#   DSM_ASIC_MAX_CORES      : parallel cores (default 4)
#   DSM_CG_MIN_BITWIDTH     : minimum register bank bitwidth (default 8)
# =============================================================================

set ROOT [file normalize [file join [file dirname [info script]] .. ..]]

foreach v {DSM_ASIC_SKU DSM_ASIC_STDCELL_DB DSM_ASIC_MIN_STDCELL_DB DSM_ASIC_RUN_DIR} {
  if {![info exists ::env($v)] || $::env($v) eq ""} {
    error "Missing required environment variable: $v"
  }
}

set sku    $::env(DSM_ASIC_SKU)
if {$sku ni {ef1 mash11}} {
  error "Unsupported DSM_ASIC_SKU '$sku' (expected ef1 or mash11)"
}

set db     [file normalize $::env(DSM_ASIC_STDCELL_DB)]
set min_db [file normalize $::env(DSM_ASIC_MIN_STDCELL_DB)]
set run    [file normalize $::env(DSM_ASIC_RUN_DIR)]

set max_cores 4
if {[info exists ::env(DSM_ASIC_MAX_CORES)] && $::env(DSM_ASIC_MAX_CORES) ne ""} {
  set max_cores $::env(DSM_ASIC_MAX_CORES)
}
set min_bw 8
if {[info exists ::env(DSM_CG_MIN_BITWIDTH)] && $::env(DSM_CG_MIN_BITWIDTH) ne ""} {
  set min_bw $::env(DSM_CG_MIN_BITWIDTH)
}

set_host_options -max_cores $max_cores

file mkdir $run/reports $run/netlist $run/work
define_design_lib WORK -path $run/work

set_app_var target_library [list $db]
set_app_var link_library   [list * $db $min_db]
set_app_var symbol_library {}
set_app_var hdlin_check_no_latch true
set_app_var verilogout_no_tri true
set_min_library $db -min_version $min_db
set_app_var enable_recovery_removal_arcs true

set_svf $run/netlist/thermo5_asic_${sku}_cg.svf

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

puts "INFO: V1.6.1 CG SKU=$sku sources=[llength $sources] defines=$defines min_bw=$min_bw"
analyze -format sverilog -define $defines $sources
elaborate thermo5_asic_tx_top
current_design thermo5_asic_tx_top

if {![link]} {
  error "Unresolved references during link for SKU=$sku"
}

source $ROOT/asic/constraints/thermo5_asic_tx_top.sdc
set_dont_touch_network [all_clocks]

# Mirror V1.5 Round 8 synthesis-only OCV/DRC guardbands
set_clock_uncertainty -setup 0.450 [get_clocks core_clk]
set_clock_uncertainty -hold  0.080 [all_clocks]
set_max_transition 0.200 [current_design]
set_max_fanout 24 [current_design]

# Automatic fine-grained clock gating (TE remains tied low in functional mode).
set_clock_gating_style \
  -sequential_cell latch \
  -positive_edge_logic {integrated} \
  -control_point before \
  -control_signal scan_enable \
  -minimum_bitwidth $min_bw \
  -max_fanout 32

# Exclude reset synchronizers and CDC gray-pointer synchronizers from gating
set cg_exclude_cells [get_cells -quiet -hierarchical -filter \
  "full_name =~ *u_s_reset* || full_name =~ *u_c_reset* || full_name =~ *sync_q* || full_name =~ *sync1* || full_name =~ *sync2* || full_name =~ *u_async_fifo*gray* || full_name =~ *u_async_fifo*rptr_s* || full_name =~ *u_async_fifo*wptr_s*"]
if {[sizeof_collection $cg_exclude_cells] > 0} {
  puts "INFO: Excluding [sizeof_collection $cg_exclude_cells] reset/CDC sync cells from clock gating"
  set_clock_gating_objects -exclude $cg_exclude_cells
}

set_fix_multiple_port_nets -all -buffer_constants

compile_ultra -no_autoungroup -gate_clock
compile_ultra -incremental

set_fix_hold [all_clocks]
compile -incremental -only_hold_time
compile -incremental -only_design_rule

# Restore official V1.5 SDC before reporting & writing outputs
reset_design
source $ROOT/asic/constraints/thermo5_asic_tx_top.sdc
set_dont_touch_network [all_clocks]

change_names -rules verilog -hierarchy

redirect -file $run/reports/check_design_post.rpt       {check_design}
redirect -file $run/reports/check_timing_post.rpt       {check_timing}
redirect -file $run/reports/clock_gating.rpt            {report_clock_gating -verbose}
redirect -file $run/reports/clock_gating_gated.rpt      {report_clock_gating -gated}
redirect -file $run/reports/clock_gating_ungated.rpt    {report_clock_gating -ungated}
redirect -file $run/reports/qor.rpt                     {report_qor}
redirect -file $run/reports/area.rpt                    {report_area -hierarchy}
redirect -file $run/reports/power.rpt                   {report_power -hierarchy}
redirect -file $run/reports/timing_setup.rpt            {report_timing -delay_type max -max_paths 20 -input_pins -nets -transition_time -capacitance}
redirect -file $run/reports/timing_hold.rpt             {report_timing -delay_type min -max_paths 20 -input_pins -nets -transition_time -capacitance}
# Dedicated recovery/removal reports are generated by PrimeTime.
redirect -file $run/reports/constraints.rpt             {report_constraint -all_violators}
redirect -file $run/reports/reference.rpt               {report_reference -hierarchy}

write_file -format verilog -hierarchy -output $run/netlist/thermo5_asic_${sku}_cg_syn.v
write_file -format ddc     -hierarchy -output $run/netlist/thermo5_asic_${sku}_cg.ddc
write_sdc -nosplit $run/netlist/thermo5_asic_${sku}_cg.sdc
set_svf -off

set unmapped [get_cells -quiet -hierarchical -filter "is_unmapped == true"]
set icg_cells [get_cells -quiet -hierarchical -filter "ref_name =~ CKLNQ* || ref_name =~ CKLHQ*"]
set non_icg_latches [get_cells -quiet [all_registers -level_sensitive] -filter "ref_name !~ CKLNQ* && ref_name !~ CKLHQ*"]

set f [open $run/reports/mapping_status.txt w]
puts $f "sku=$sku"
puts $f "min_bitwidth=$min_bw"
puts $f "unmapped_cells=[sizeof_collection $unmapped]"
puts $f "icg_cells=[sizeof_collection $icg_cells]"
puts $f "non_icg_latches=[sizeof_collection $non_icg_latches]"
close $f

if {[sizeof_collection $unmapped] != 0 || [sizeof_collection $non_icg_latches] != 0} {
  error "Invalid mapped design: unmapped=[sizeof_collection $unmapped] non_icg_latches=[sizeof_collection $non_icg_latches]"
}

puts "THERMO5_V16P1_DC_CG_COMPLETE SKU=$sku ICG_CELLS=[sizeof_collection $icg_cells]"
exit 0
