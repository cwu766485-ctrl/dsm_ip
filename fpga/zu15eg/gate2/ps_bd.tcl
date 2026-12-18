# Called in a new project. No local board collateral enters the source tree.
proc ip {name catalog config} {
  set vlnv [lindex [lsort -dictionary [get_ipdefs -all xilinx.com:ip:${catalog}:*]] end]
  if {$vlnv eq ""} { error "Missing IP $catalog" }
  set cell [create_bd_cell -type ip -vlnv $vlnv $name]
  if {[llength $config]} { set_property -dict $config $cell }
  return $cell
}
proc wire {args} {
  set nets {}
  foreach endpoint $args {
    set pin [get_bd_pins -quiet $endpoint]
    if {![llength $pin]} { set pin [get_bd_ports $endpoint] }
    if {[llength $pin] != 1} { error "Missing BD signal $endpoint" }
    lappend nets $pin
  }
  connect_bd_net {*}$nets
}
proc iface {from to} {
  connect_bd_intf_net [get_bd_intf_pins $from] [get_bd_intf_pins $to]
}

create_bd_design soc
source -notrace [file join $out board_preset.tcl]
ip ps zynq_ultra_ps_e $ps_preset
set_property -dict {
  CONFIG.PSU__USE__M_AXI_GP0 1
  CONFIG.PSU__MAXIGP0__DATA_WIDTH 32
  CONFIG.PSU__USE__S_AXI_GP2 1
  CONFIG.PSU__SAXIGP2__DATA_WIDTH 128
  CONFIG.PSU__USE__IRQ0 0
} [get_bd_cells ps]

ip control smartconnect {CONFIG.NUM_MI 3 CONFIG.NUM_SI 1}
ip memory_bus smartconnect {CONFIG.NUM_MI 1 CONFIG.NUM_SI 1}
ip dma axi_dma {
  CONFIG.c_include_sg 0 CONFIG.c_include_mm2s 1 CONFIG.c_include_s2mm 0
  CONFIG.c_addr_width 32 CONFIG.c_m_axi_mm2s_data_width 512
  CONFIG.c_m_axis_mm2s_tdata_width 512 CONFIG.c_mm2s_burst_size 16 CONFIG.c_sg_length_width 23
}
ip ingress axis_clock_converter {
  CONFIG.TDATA_NUM_BYTES 64 CONFIG.HAS_TKEEP 1 CONFIG.HAS_TLAST 1
  CONFIG.IS_ACLK_ASYNC 1
}
foreach target {dsm board} {
  ip ${target}_cdc axi_clock_converter {
    CONFIG.PROTOCOL AXI4LITE CONFIG.ADDR_WIDTH 32 CONFIG.DATA_WIDTH 32
    CONFIG.ACLK_ASYNC 1
  }
  set port [create_bd_intf_port -mode Master -vlnv xilinx.com:interface:aximm_rtl:1.0 [string toupper $target]]
  set_property -dict {CONFIG.PROTOCOL AXI4LITE CONFIG.ADDR_WIDTH 32 CONFIG.DATA_WIDTH 32} $port
  connect_bd_intf_net [get_bd_intf_pins ${target}_cdc/M_AXI] $port
}
set stream [create_bd_intf_port -mode Master -vlnv xilinx.com:interface:axis_rtl:1.0 STREAM]
connect_bd_intf_net [get_bd_intf_pins ingress/M_AXIS] $stream

foreach {name hz bus} {core_clk 109375000 DSM:BOARD src_clk 62500000 STREAM} {
  set clk [create_bd_port -dir I -type clk -freq_hz $hz $name]
  set_property CONFIG.ASSOCIATED_BUSIF $bus $clk
}
set_property CONFIG.ASSOCIATED_RESET core_resetn [get_bd_ports core_clk]
set_property CONFIG.ASSOCIATED_RESET src_data_resetn [get_bd_ports src_clk]
foreach name {core_resetn src_data_resetn ps_data_resetn} {
  set_property CONFIG.POLARITY ACTIVE_LOW [create_bd_port -dir I -type rst $name]
}
set_property CONFIG.POLARITY ACTIVE_LOW [create_bd_port -dir O -type rst ps_resetn]
create_bd_port -dir O -type clk ps_clk
create_bd_port -dir O dma_irq
ip ps_reset proc_sys_reset {}
ip stream_ps_reset proc_sys_reset {}
ip lock_hi xlconstant {CONFIG.CONST_VAL 1}

iface ps/M_AXI_HPM0_FPD control/S00_AXI
iface control/M00_AXI dma/S_AXI_LITE
iface control/M01_AXI dsm_cdc/S_AXI
iface control/M02_AXI board_cdc/S_AXI
iface dma/M_AXI_MM2S memory_bus/S00_AXI
iface memory_bus/M00_AXI ps/S_AXI_HP0_FPD
iface dma/M_AXIS_MM2S ingress/S_AXIS
wire ps/pl_clk0 ps_clk ps/maxihpm0_fpd_aclk ps/saxihp0_fpd_aclk control/aclk memory_bus/aclk \
  dma/s_axi_lite_aclk dma/m_axi_mm2s_aclk ingress/s_axis_aclk dsm_cdc/s_axi_aclk \
  board_cdc/s_axi_aclk ps_reset/slowest_sync_clk stream_ps_reset/slowest_sync_clk
wire ps/pl_resetn0 ps_resetn ps_reset/ext_reset_in
wire lock_hi/dout ps_reset/dcm_locked stream_ps_reset/dcm_locked
wire ps_reset/peripheral_aresetn control/aresetn memory_bus/aresetn dma/axi_resetn
wire ps_data_resetn stream_ps_reset/ext_reset_in
wire stream_ps_reset/peripheral_aresetn ingress/s_axis_aresetn
wire core_clk dsm_cdc/m_axi_aclk board_cdc/m_axi_aclk
wire core_resetn dsm_cdc/m_axi_aresetn board_cdc/m_axi_aresetn
wire ps_reset/peripheral_aresetn dsm_cdc/s_axi_aresetn board_cdc/s_axi_aresetn
wire src_clk ingress/m_axis_aclk
wire src_data_resetn ingress/m_axis_aresetn
wire dma/mm2s_introut dma_irq

set cpu_space [get_bd_addr_spaces ps/Data]
assign_bd_address -target_address_space $cpu_space -offset 0xA0000000 -range 4K [get_bd_addr_segs DSM/Reg]
assign_bd_address -target_address_space $cpu_space -offset 0xA0010000 -range 4K [get_bd_addr_segs BOARD/Reg]
assign_bd_address -target_address_space $cpu_space -offset 0xA0020000 -range 64K [get_bd_addr_segs dma/S_AXI_LITE/Reg]
set ddr_segment [get_bd_addr_segs ps/SAXIGP2/HP0_DDR_LOW]
if {[llength $ddr_segment] != 1} { error "Missing HP0 low DDR address segment" }
assign_bd_address -target_address_space [get_bd_addr_spaces dma/Data_MM2S] -offset 0 -range 2G $ddr_segment
validate_bd_design
save_bd_design
