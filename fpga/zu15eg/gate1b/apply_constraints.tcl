set here [file dirname [file normalize [info script]]]
source [file join $here ../gate1a/apply_gate0.tcl]

# In the Generic FWFT FIFO the payload and write Gray pointer launch together.
# The read side takes the pointer through two registers, computes registered
# empty, then can capture the new word. A one-core-period payload bound clears
# well before the earliest three-edge observation. Reuse of a slot also waits
# for the corresponding read pointer to cross back through two registers.
# Retain normal timing for pointer synchronization and all non-payload paths.
set storage [get_cells -quiet -hier -filter {
  NAME =~ "*/u_cdc/g_generic_fifo.u_async_fifo/mem_reg*"
}]
if {[llength $storage]} {
  set sinks [get_cells -hier -filter {
    NAME =~ "*/u_cdc/out_i_q_reg*" || NAME =~ "*/u_cdc/out_q_q_reg*" ||
    NAME =~ "*/u_cdc/rem_i_q_reg*" || NAME =~ "*/u_cdc/rem_q_q_reg*" ||
    NAME =~ "*/u_cdc/out_frame_start_q_reg*" || NAME =~ "*/u_cdc/out_frame_gain_q_reg*" ||
    NAME =~ "*/u_cdc/end_pending_q_reg*" || NAME =~ "*/u_cdc/core_protocol_error_reg*"
  }]
  set core_clock [get_clocks -of_objects [get_pins clocks/CLKOUT1]]
  if {[llength $core_clock] != 1 || [llength $storage] < 400 || [llength $sinks] < 400} {
    error "Generic FIFO constraint did not bind expected storage and receiver cells"
  }
  set_max_delay -datapath_only [get_property PERIOD $core_clock] -from $storage -to $sinks
  puts "GATE1B_PAYLOAD_MAX_DELAY [get_property PERIOD $core_clock] ns storage=[llength $storage] receivers=[llength $sinks]"
}
