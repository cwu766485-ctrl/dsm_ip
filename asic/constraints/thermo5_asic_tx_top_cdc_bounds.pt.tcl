# Thermo5 ASIC top: CDC path bounds for PrimeTime (V1.10, review F4).
# PrimeTime Tcl, sourced after thermo5_asic_tx_top.sdc in STA only; synthesis keeps the
# asynchronous clock groups of that file.
#
# The base SDC cuts every crossing with set_clock_groups -asynchronous, so
# STA never sees the Gray pointer, held-data mailbox or FIFO memory paths.
# This file replaces the cut with an upper bound on each crossing: the
# data path from launch to the first destination flop must be shorter than
# the smaller of the two clock periods. That bounds Gray pointer bit skew
# below one source period, keeps each synchronizer input settled within
# one destination period, and keeps mailbox and FIFO memory data stable
# well before the synchronized request or pointer lets the destination
# capture it (two destination cycles). Hold is not meaningful between
# asynchronous clocks and is cut. PrimeTime has no set_bus_skew; the
# common bound plus the zero-logic check of run_v110_cdc_sta.py stand in
# for it.
remove_clock_groups -asynchronous -all
set _cdc_clocks {s_axil_aclk s_axis_aclk core_clk}
foreach _a $_cdc_clocks {
  foreach _b $_cdc_clocks {
    if {$_a eq $_b} { continue }
    set _bound [expr {min([get_attribute [get_clocks $_a] period], [get_attribute [get_clocks $_b] period])}]
    set_max_delay $_bound -ignore_clock_latency -from [get_clocks $_a] -to [get_clocks $_b]
    set_false_path -hold -from [get_clocks $_a] -to [get_clocks $_b]
  }
}
