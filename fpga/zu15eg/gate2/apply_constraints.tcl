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

# AXI DMA asserts a level interrupt in the independent PS clock domain until
# its status is cleared. The first register of the two-flop synchronizer may
# sample either value during an edge. It is the only PS IRQ endpoint; the
# second synchronizer stage and the sticky fault register remain timed.
set irq_clock [get_clocks -quiet clk_pl_0]
set irq_meta [get_cells -hier -filter {NAME == "integration/status_meta_reg[2]" && REF_NAME =~ FD*}]
if {[llength $irq_clock] != 1 || [llength $irq_meta] != 1} {
  error "DMA IRQ synchronizer constraint is missing endpoints"
}
set_max_delay -datapath_only 9.143 -from $irq_clock -to $irq_meta
puts "GATE2_DMA_IRQ_BOUND source=$irq_clock capture=$irq_meta period=9.143 ns"
