# =============================================================================
# Thermo5 V1.5 ASIC Top SDC Constraints (Shared Dual-SKU: EF1 & MASH11)
# Top module : thermo5_asic_tx_top
# Units      : Time = ns, Capacitance = pF (standard NLDM)
# Status     : Provisional IP boundary budgets for DC synthesis & PT STA;
#              replace RF/SoC I/O budgets with signed-off macro models at SoC
#              integration (see docs/interface/THERMO5_DIGITAL_RF_INTERFACE_SPEC.md).
# =============================================================================

# -----------------------------------------------------------------------------
# 1. Primary Clocks (independent asynchronous domains)
#    - s_axil_aclk : 100.00 MHz -> 10.000 ns
#    - s_axis_aclk : 125.00 MHz ->  8.000 ns
#    - core_clk    : 218.75 MHz ->  4.571 ns (conservative vs 4.571428571 ns)
# -----------------------------------------------------------------------------
create_clock -name s_axil_aclk -period 10.000 [get_ports s_axil_aclk]
create_clock -name s_axis_aclk -period  8.000 [get_ports s_axis_aclk]
create_clock -name core_clk    -period  4.571 [get_ports core_clk]

# Pre-CTS clock uncertainty (setup includes PLL jitter + CTS skew margin;
# hold includes OCV + skew margin)
set_clock_uncertainty -setup 0.200 [get_clocks s_axil_aclk]
set_clock_uncertainty -setup 0.200 [get_clocks s_axis_aclk]
set_clock_uncertainty -setup 0.150 [get_clocks core_clk]
set_clock_uncertainty -hold  0.050 [all_clocks]

set_clock_transition 0.080 [all_clocks]

# Independent clock domains with verified CDC structures (async FIFO, 2-FF
# synchronizers, and held-data AXI-Lite config mailbox)
set_clock_groups -asynchronous \
  -group [get_clocks s_axil_aclk] \
  -group [get_clocks s_axis_aclk] \
  -group [get_clocks core_clk]

# -----------------------------------------------------------------------------
# 2. Port Collections by Clock Domain
#    No blanket reset false paths: retain recovery/removal checks on resets.
# -----------------------------------------------------------------------------
set axil_in_ports [get_ports { \
  s_axil_aresetn \
  s_axil_awaddr* s_axil_awvalid \
  s_axil_wdata* s_axil_wstrb* s_axil_wvalid \
  s_axil_bready \
  s_axil_araddr* s_axil_arvalid \
  s_axil_rready \
}]

set axil_out_ports [get_ports { \
  s_axil_awready s_axil_wready \
  s_axil_bresp* s_axil_bvalid \
  s_axil_arready s_axil_rdata* s_axil_rresp* s_axil_rvalid \
  cfg_busy cfg_done cfg_error \
}]

set axis_in_ports [get_ports { \
  s_axis_aresetn \
  s_axis_tvalid s_axis_tlast \
  s_axis_i_vec* s_axis_q_vec* \
  s_axis_tuser_frame_start s_axis_tuser_frame_gain* \
}]

set axis_out_ports [get_ports { \
  s_axis_tready s_axis_fifo_full \
}]

set core_in_ports [get_ports { \
  core_aresetn rf_link_ready \
}]

set core_out_ports [get_ports { \
  core_underflow core_protocol_error \
  rf_parallel_data* rf_payload rf_mute_request rf_stream_fault \
}]

# -----------------------------------------------------------------------------
# 3. Provisional Boundary Input / Output Delays (~20% of respective clock period)
#    Synchronized active-low reset releases use a 0.250 ns min input delay
#    (modeling the parent reset-synchronizer flop clk->q + routing floor) while
#    retaining full recovery/removal checks.
# -----------------------------------------------------------------------------
set_input_delay  -max 2.000 -clock [get_clocks s_axil_aclk] $axil_in_ports
set_input_delay  -min 0.200 -clock [get_clocks s_axil_aclk] $axil_in_ports
set_input_delay  -min 0.250 -clock [get_clocks s_axil_aclk] [get_ports s_axil_aresetn]
set_output_delay -max 2.000 -clock [get_clocks s_axil_aclk] $axil_out_ports
set_output_delay -min 0.200 -clock [get_clocks s_axil_aclk] $axil_out_ports

set_input_delay  -max 1.600 -clock [get_clocks s_axis_aclk] $axis_in_ports
set_input_delay  -min 0.150 -clock [get_clocks s_axis_aclk] $axis_in_ports
set_input_delay  -min 0.250 -clock [get_clocks s_axis_aclk] [get_ports s_axis_aresetn]
set_output_delay -max 1.600 -clock [get_clocks s_axis_aclk] $axis_out_ports
set_output_delay -min 0.150 -clock [get_clocks s_axis_aclk] $axis_out_ports

set_input_delay  -max 0.900 -clock [get_clocks core_clk] $core_in_ports
set_input_delay  -min 0.100 -clock [get_clocks core_clk] $core_in_ports
set_input_delay  -min 0.250 -clock [get_clocks core_clk] [get_ports core_aresetn]
set_output_delay -max 0.900 -clock [get_clocks core_clk] $core_out_ports
set_output_delay -min 0.100 -clock [get_clocks core_clk] $core_out_ports

# -----------------------------------------------------------------------------
# 4. Boundary Environment & Design Rule Constraints
# -----------------------------------------------------------------------------
set_input_transition 0.100 $axil_in_ports
set_input_transition 0.100 $axis_in_ports
set_input_transition 0.100 $core_in_ports
set_load 0.015 [all_outputs]

set_max_transition 0.250 [current_design]
set_max_fanout 32 [current_design]
