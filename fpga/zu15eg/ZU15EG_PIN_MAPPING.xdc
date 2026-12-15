# V1.11 Gate 0. Source from the board build Tcl after opening the design.
# Use source so invalid port groups stop the build.
# refclk_p/n are mandatory. Optional QSFP ports must be present as a group.
# Select the QSFP reference port name for the verified hardware clock profile.
# I/O standard on hard GT reference and serial pins is owned by the GT PHY.
set pl_p [get_ports refclk_p]
set pl_n [get_ports refclk_n]
if {[llength $pl_p] != 1 || [llength $pl_n] != 1} {
  error "Gate 0 needs the 200 MHz refclk_p/refclk_n differential pair"
}
set_property -dict {PACKAGE_PIN AL6 IOSTANDARD LVDS} $pl_p
set_property -dict {PACKAGE_PIN AL5 IOSTANDARD LVDS} $pl_n
create_clock -name board_refclk -period 5.000 $pl_p

set physical_gt_ports [get_ports -quiet {qsfp_tx_p[*] qsfp_tx_n[*] qsfp_rx_p[*] qsfp_rx_n[*]
    mgtrefclk125_p mgtrefclk125_n mgtrefclk156p25_p mgtrefclk156p25_n}]
if {[llength $physical_gt_ports]} {
  set ref125 [get_ports -quiet {mgtrefclk125_p mgtrefclk125_n}]
  set ref156 [get_ports -quiet {mgtrefclk156p25_p mgtrefclk156p25_n}]
  if {[llength $physical_gt_ports] != 18} {
    error "QSFP needs all four RX/TX differential lanes and one reference pair"
  }
  if {[llength $ref125] == 2 && ![llength $ref156]} {
    set ref_name mgtrefclk125
    set ref_period 8.000
  } elseif {[llength $ref156] == 2 && ![llength $ref125]} {
    set ref_name mgtrefclk156p25
    set ref_period 6.400
  } else {
    error "Select exactly one complete QSFP reference-clock profile"
  }
  set_property PACKAGE_PIN R27 [get_ports ${ref_name}_p]
  set_property PACKAGE_PIN R28 [get_ports ${ref_name}_n]
  create_clock -name $ref_name -period $ref_period [get_ports ${ref_name}_p]

  foreach {port ball} {
    qsfp_tx_p[0] T29 qsfp_tx_n[0] T30 qsfp_rx_p[0] T33 qsfp_rx_n[0] T34
    qsfp_tx_p[1] R31 qsfp_tx_n[1] R32 qsfp_rx_p[1] P33 qsfp_rx_n[1] P34
    qsfp_tx_p[2] P29 qsfp_tx_n[2] P30 qsfp_rx_p[2] N31 qsfp_rx_n[2] N32
    qsfp_tx_p[3] M29 qsfp_tx_n[3] M30 qsfp_rx_p[3] M33 qsfp_rx_n[3] M34
  } {
    set endpoint [get_ports -quiet [list $port]]
    if {[llength $endpoint] != 1} { error "Missing QSFP port $port" }
    set_property PACKAGE_PIN $ball $endpoint
  }
}
