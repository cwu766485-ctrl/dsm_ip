set here [file dirname [file normalize [info script]]]
source [file join $here ../gate1b/apply_constraints.tcl]
set count_src [get_cells -hier -filter {NAME =~ "*/stage/transfers_gray_reg*" && REF_NAME =~ FD*}]
set count_dst [get_cells -hier -filter {NAME =~ "*/count_meta_reg*" && REF_NAME =~ FD*}]
if {[llength $count_src] != 32 || [llength $count_dst] != 32} {
  error "DMA count Gray CDC is missing endpoints"
}
set src_q [get_pins -of_objects $count_src -filter {REF_PIN_NAME == Q}]
set dst_d [get_pins -of_objects $count_dst -filter {REF_PIN_NAME == D}]
set_max_delay -datapath_only 9.143 -from $src_q -to $dst_d
set_bus_skew 9.143 -from $src_q -to $dst_d
puts "GATE2_GRAY_COUNT_BOUND launch=[llength $src_q] capture=[llength $dst_d] period=9.143 ns"
