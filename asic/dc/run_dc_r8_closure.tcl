# =============================================================================
# Thermo5 V1.5 Round 8 Margin-Aware Incremental DC Closure Script
# Performs legal timing/DRC/hold closure from the Round 7 mapped DDC:
#   - +0.30 ns setup synthesis margin on core_clk (covers +5% late OCV at -40C)
#   - +0.03 ns hold synthesis margin (covers 0.95 early OCV at ffg0p99vm40c)
#   - Tighter 0.20 ns max_transition and 24 max_fanout during synthesis to
#     upsize/balance the high-fanout reset tree and clear all DRC & recovery viols
#   - Formal signoff SDC (asic/constraints/thermo5_asic_tx_top.sdc) is NOT relaxed.
#
# Required env:
#   DSM_ASIC_SKU            : ef1 | mash11
#   DSM_ASIC_IN_DDC         : input Round 7 .ddc path
#   DSM_ASIC_STDCELL_DB     : worst setup corner .db (ssg0p81vm40c)
#   DSM_ASIC_MIN_STDCELL_DB : best hold corner .db  (ffg0p99vm40c)
#   DSM_ASIC_RUN_DIR        : output directory
# =============================================================================

set ROOT [file normalize [file join [file dirname [info script]] .. ..]]

foreach v {DSM_ASIC_SKU DSM_ASIC_IN_DDC DSM_ASIC_STDCELL_DB DSM_ASIC_MIN_STDCELL_DB DSM_ASIC_RUN_DIR} {
  if {![info exists ::env($v)] || $::env($v) eq ""} {
    error "Missing required environment variable: $v"
  }
}

set sku    $::env(DSM_ASIC_SKU)
set in_ddc [file normalize $::env(DSM_ASIC_IN_DDC)]
set db     [file normalize $::env(DSM_ASIC_STDCELL_DB)]
set min_db [file normalize $::env(DSM_ASIC_MIN_STDCELL_DB)]
set run    [file normalize $::env(DSM_ASIC_RUN_DIR)]

set max_cores 4
if {[info exists ::env(DSM_ASIC_MAX_CORES)] && $::env(DSM_ASIC_MAX_CORES) ne ""} {
  set max_cores $::env(DSM_ASIC_MAX_CORES)
}
set_host_options -max_cores $max_cores

file mkdir $run/reports $run/netlist $run/work
define_design_lib WORK -path $run/work

set_app_var target_library [list $db]
set_app_var link_library   [list * $db $min_db]
set_app_var symbol_library {}
set_app_var verilogout_no_tri true
set_min_library $db -min_version $min_db
set_app_var enable_recovery_removal_arcs true

set_svf $run/netlist/thermo5_asic_${sku}_r8_incr.svf

read_ddc $in_ddc
current_design thermo5_asic_tx_top
if {![link]} {
  error "Link failed on $in_ddc"
}

# Re-apply official V1.5 SDC, then add synthesis-only OCV/DRC guardbands
reset_design
source $ROOT/asic/constraints/thermo5_asic_tx_top.sdc
set_dont_touch_network [all_clocks]

# Margin-aware synthesis guardbands (formal PT uses original SDC without these):
#   - core_clk setup uncertainty: 0.150 -> 0.450 ns (+0.300 ns OCV margin)
#   - hold uncertainty:           0.050 -> 0.080 ns (+0.030 ns early OCV margin)
#   - max_transition:             0.250 -> 0.200 ns (eliminates reset-tree /CDN slew)
#   - max_fanout:                 32    -> 24       (forces balanced reset buffering)
set_clock_uncertainty -setup 0.450 [get_clocks core_clk]
set_clock_uncertainty -hold  0.080 [all_clocks]
set_max_transition 0.200 [current_design]
set_max_fanout 24 [current_design]

# Prioritize setup + recovery + DRC closure via legal sizing & buffering
set_fix_multiple_port_nets -all -buffer_constants
set_cost_priority -delay
compile_ultra -incremental -no_autoungroup

# Legal hold fixing against min_library (ffg0p99vm40c) with +30 ps margin
set_fix_hold [all_clocks]
compile -incremental -only_hold_time

# Final DRC cleanup pass to ensure hold fixing introduced zero slew/fanout viols
compile -incremental -only_design_rule

# Restore official V1.5 SDC before reporting & writing outputs so DC reports
# reflect the exact formal signoff constraints
reset_design
source $ROOT/asic/constraints/thermo5_asic_tx_top.sdc
set_dont_touch_network [all_clocks]

change_names -rules verilog -hierarchy

redirect -file $run/reports/check_design_post.rpt {check_design}
redirect -file $run/reports/check_timing_post.rpt {check_timing}
redirect -file $run/reports/qor.rpt               {report_qor}
redirect -file $run/reports/area.rpt              {report_area -hierarchy}
redirect -file $run/reports/power.rpt             {report_power -hierarchy}
redirect -file $run/reports/timing_setup.rpt      {report_timing -delay_type max -max_paths 20 -input_pins -nets -transition_time -capacitance}
redirect -file $run/reports/timing_hold.rpt       {report_timing -delay_type min -max_paths 20 -input_pins -nets -transition_time -capacitance}
redirect -file $run/reports/timing_recovery.rpt   {report_timing -delay_type max -max_paths 10 -to [all_registers -async_pins]}
redirect -file $run/reports/timing_removal.rpt    {report_timing -delay_type min -max_paths 10 -to [all_registers -async_pins]}
redirect -file $run/reports/constraints.rpt       {report_constraint -all_violators}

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

if {[sizeof_collection $unmapped] != 0 || [sizeof_collection $latches] != 0} {
  error "Invalid mapped design: unmapped=[sizeof_collection $unmapped] latches=[sizeof_collection $latches]"
}

puts "THERMO5_V15_R8_CLOSURE_COMPLETE SKU=$sku"
exit 0
