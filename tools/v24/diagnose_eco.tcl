set root $::env(V24_ECO_ROOT)
set opdir $root/pt
set_app_var link_path [list * $::env(V24_ECO_LIB)]
set_app_var timing_remove_clock_reconvergence_pessimism true
set_app_var timing_report_unconstrained_paths true
read_verilog $::env(V24_ECO_SOURCE)/netlist/design.v
set top_file [open $::env(V24_ECO_SOURCE)/top.txt r]
current_design [string trim [read $top_file]]
close $top_file
if {![link_design]} {error "Could not link audited input map"}
if {![read_sdc $::env(V24_ECO_SDC)]} {error "Could not read project SDC"}
set_timing_derate -early 0.95
set_timing_derate -late 1.05
update_timing -full
redirect -file $opdir/constraints_precise.rpt {report_constraint -all_violators -significant_digits 9 -nosplit}
redirect -file $opdir/pin_attributes.rpt {list_attributes -application -class pin}
set results [open $opdir/net_loads.tsv w]
puts $results "type\tmeasured_pin\tnet\tdrivers\tleaf_loads\tmeasured_cell\tactual_rise_transition_max\tactual_fall_transition_max"
foreach section {max_transition max_fanout} {
  set src [open $root/${section}_pins.txt r]
  foreach name [split [string trim [read $src]] "\n"] {
    set p [get_pins -quiet $name]
    if {[sizeof_collection $p] != 1} {error "Could not resolve $name"}
    set n [get_nets -of_objects $p]
    set endpts [all_connected -leaf $n]
    set drivers [filter_collection $endpts {direction == out && object_class == pin}]
    set loads [filter_collection $endpts {direction == in && object_class == pin}]
    set cell [get_cells -of_objects $p]
    set rising [get_attribute -quiet $p actual_rise_transition_max]
    set falling [get_attribute -quiet $p actual_fall_transition_max]
    puts $results [join [list $section $name [get_object_name $n] [join [get_object_name $drivers] ,] [sizeof_collection $loads] [get_attribute -quiet $cell ref_name] $rising $falling] "\t"]
  }
  close $src
}
close $results
puts V24_PT_DIAG_COMPLETE
exit 0
