set here [file dirname [file normalize [info script]]]
source [file join $here ../gate1b/apply_constraints.tcl]
set count_src [get_cells -hier -filter {NAME =~ "*/stage/transfers_gray_reg*" && REF_NAME =~ FD*}]
set count_dst [get_cells -hier -filter {NAME =~ "*/count_meta_reg*" && REF_NAME =~ FD*}]
if {[llength $count_src] != 32 || [llength $count_dst] != 32} {
  error "DMA count Gray CDC is missing endpoints"
}
# Use sequential instances so Vivado includes clock-to-Q and setup in the path
# bound without segmenting the launch timing arc at the Q pin.
set_max_delay -datapath_only 9.143 -from $count_src -to $count_dst
set_bus_skew 9.143 -from $count_src -to $count_dst
puts "GATE2_GRAY_COUNT_BOUND launch=[llength $count_src] capture=[llength $count_dst] period=9.143 ns"
