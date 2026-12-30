# Apply to the new candidate BD after the frozen Gate 2 design is constructed.
add_files -norecurse [file join $closure dma_decode_error.v]
update_compile_order -fileset sources_1
current_bd_design soc
set_property CONFIG.NUM_MI 2 [get_bd_cells memory_bus]
create_bd_cell -type module -reference dma_decode_error dma_error
iface memory_bus/M01_AXI dma_error/S_AXI
wire ps/pl_clk0 dma_error/aclk
wire ps_reset/peripheral_aresetn dma_error/aresetn
set space [get_bd_addr_spaces dma/Data_MM2S]
set segment [get_bd_addr_segs -of_objects [get_bd_intf_pins dma_error/s_axi]]
if {[llength $segment] != 1} { error "Missing DMA decode-error address segment" }
assign_bd_address -target_address_space $space -offset 0x80000000 -range 2G $segment
set mapping [get_bd_addr_segs -excluded -of_objects $space -filter {NAME == SEG_dma_error_reg0}]
if {[llength $mapping] != 1} { error "Missing mapped DMA error window" }
include_bd_addr_seg $mapping
validate_bd_design
if {[llength [get_bd_addr_segs -of_objects $space -filter {NAME == SEG_dma_error_reg0}]] != 1} {
  error "DMA error route was excluded during block design validation"
}
save_bd_design
puts "CLOSURE_DMA_HIGH_WINDOW_MAPPED"
