# The core and AXI-Lite clocks are independent. Cut only the registered
# status crossings into the first ASYNC_REG stage.
foreach {launch capture} {
  core_tx_active_cdc_q_reg u_cfg/tx_active_sync1_reg
  core_draining_cdc_q_reg  u_cfg/draining_sync1_reg
} {
  set src [get_cells -quiet $launch]
  set dst [get_cells -quiet $capture]
  if {[llength $src] != 1 || [llength $dst] != 1} {
    error "Expected one Thermo5 status CDC crossing: $launch -> $capture"
  }
  set_false_path -from $src -to $dst
}
