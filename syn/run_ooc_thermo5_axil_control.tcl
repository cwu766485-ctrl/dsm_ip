# OOC routed timing/resource check for the optional thermo5 AXI-Lite wrapper.
# This is an internal-path study with provisional clocks, not board I/O signoff.
if {[llength $argv] != 11} {
  error "usage: <part> <source_mhz> <core_mhz> <axil_mhz> <out_dir> <synth|quick|full|timing> <centered_cubic:0|1> <tid_order:1|2> <step:5120> <dpd_max_taps:1> <use_xpm_fifo:1>"
}
set part [lindex $argv 0]
set source_mhz [expr {double([lindex $argv 1])}]
set core_mhz [expr {double([lindex $argv 2])}]
set axil_mhz [expr {double([lindex $argv 3])}]
set out_dir [file normalize [lindex $argv 4]]
set implementation [lindex $argv 5]
set centered_cubic [lindex $argv 6]
set tid_order [lindex $argv 7]
set step [lindex $argv 8]
set dpd_max_taps [lindex $argv 9]
set use_xpm_fifo [lindex $argv 10]
if {$implementation ni {synth quick full timing}} { error "implementation must be synth, quick, full, or timing" }
if {$centered_cubic ni {0 1}} { error "centered_cubic must be 0 or 1" }
if {$tid_order ni {1 2}} { error "tid_order must be 1 or 2" }
if {$step ni {5120}} { error "STEP must be 5120 for matched A/B PPA" }
if {$dpd_max_taps ni {1}} { error "DPD_MAX_TAPS must be 1 for the thermo5 product configuration" }
if {$use_xpm_fifo ni {1}} { error "FPGA_USE_XPM_FIFO must be 1 for matched A/B PPA" }
if {abs($source_mhz - 125.0) > 0.001 || abs($core_mhz - 218.75) > 0.001 || abs($axil_mhz - 100.0) > 0.001} {
  error "Matched A/B clocks are fixed at Source=125 MHz, Core=218.75 MHz, AXI-Lite=100 MHz"
}
set interp_name [expr {$centered_cubic ? "centered-cubic" : "causal"}]
set script_dir [file dirname [file normalize [info script]]]
set repo [file normalize [file join $script_dir ..]]
file mkdir $out_dir
cd $out_dir
create_project -in_memory -part $part

if {![info exists ::env(XILINX_VIVADO)]} { error "XILINX_VIVADO is required" }
set ::env(HRT_TCL_PATH) [string map {\\ /} [file normalize \
  [file join $::env(XILINX_VIVADO) scripts rt fpga_tcl]]]
set ::env(XILINX_REALTIMEFPGA) 1
catch {unset ::env(BUILTIN_SYNTH)}

set sources [list \
  [file join $::env(XILINX_VIVADO) data ip xpm xpm_cdc hdl xpm_cdc.sv] \
  [file join $::env(XILINX_VIVADO) data ip xpm xpm_memory hdl xpm_memory.sv] \
  [file join $::env(XILINX_VIVADO) data ip xpm xpm_fifo hdl xpm_fifo.sv] \
  [file join $repo rtl axis dsm_reset_sync.sv] \
  [file join $repo rtl axis dsm_frame_power_ctrl.sv] \
  [file join $repo rtl axis dsm_xpm_async_fifo.sv] \
  [file join $repo rtl axis dsm_axis14_to_core8_cdc.sv] \
  [file join $repo rtl frontend dsm_frame_gain_vector.sv] \
  [file join $repo rtl gt gt_tx_user_bridge.sv] \
  [file join $repo rtl gt gt_tx_raw64_boundary.sv] \
  [file join $repo rtl dpd dpd_poly.v] \
  [file join $repo rtl dpd dpd_memory_poly.v] \
  [file join $repo rtl dpd dpd_vector16_memory_poly.sv] \
  [file join $repo rtl dpd dpd_vector_elastic_buffer.sv] \
  [file join $repo rtl interp dsm_interp_x2_centered_cubic_vector.sv] \
  [file join $repo rtl interp dsm_interp_x2_polyphase_vector.sv] \
  [file join $repo rtl tx_bandpass_if tid32_cartesian_fs4_gt_tx.sv] \
  [file join $repo rtl tx_bandpass_if tid32_cartesian_ef2_fs4_gt_tx.sv] \
  [file join $repo rtl tx_bandpass_if tid32_thermo5_fs4_multipa_tx.sv] \
  [file join $repo rtl tx_bandpass_if tid32_thermo5_frontend_tx.sv] \
  [file join $repo rtl tx_bandpass_if tid32_thermo5_axis_frontend_tx.sv] \
  [file join $repo rtl tx_bandpass_if thermo5_dpd_axi_lite_cfg.sv] \
  [file join $repo rtl tx_bandpass_if tid32_thermo5_axi_lite_axis_frontend_tx.sv]]
foreach source $sources {
  if {![file exists $source]} { error "source not found: $source" }
  read_verilog -sv $source
}

set_param general.maxThreads 1
set_param synth.maxThreads 1
catch {set_param synth.enableParallelSynthesis false}
catch {set_param synth.parallelSynthesis false}
# Optional reset-sequenced build (Round 12/13 RDC architecture). The default
# keeps the wrapper default RESET_SEQUENCER=0 so existing runs are unchanged.
set reset_sequencer 0
if {[info exists ::env(THERMO5_AXIL_RESET_SEQUENCER)]} {
  set reset_sequencer $::env(THERMO5_AXIL_RESET_SEQUENCER)
}
if {$reset_sequencer ni {0 1}} { error "THERMO5_AXIL_RESET_SEQUENCER must be 0 or 1" }
set effective_generics [list INTERP_TAPS=2 DPD_MAX_TAPS=$dpd_max_taps \
  FPGA_USE_XPM_FIFO=$use_xpm_fifo INTERP_CENTERED_CUBIC=$centered_cubic \
  TIDSM_ORDER=$tid_order STEP=$step RESET_SEQUENCER=$reset_sequencer]
synth_design -top tid32_thermo5_axi_lite_axis_frontend_tx \
  -part $part -mode out_of_context -flatten_hierarchy none \
  -directive AreaOptimized_high -generic $effective_generics
if {[get_property PART [current_design]] ne $part} { error "Elaborated part mismatch" }
foreach required_port {s_axil_awaddr s_axis_i_vec core_clk pa_valid} {
  if {[llength [get_ports -quiet $required_port]] == 0} {
    error "Elaborated AXI-Lite product is missing required top port $required_port"
  }
}
set dpd_cells [get_cells -hier -filter {NAME =~ *u_memory_dpd*}]
set fifo_cells [get_cells -hier -filter {REF_NAME =~ *xpm_fifo_async*}]
if {[llength $dpd_cells] == 0} { error "Elaboration is missing the product DPD datapath" }
if {[llength $fifo_cells] == 0} { error "Elaboration is missing the XPM async FIFO" }
set config_file [open [file join $out_dir elaborated_configuration.txt] w]
puts $config_file "TOP=tid32_thermo5_axi_lite_axis_frontend_tx"
puts $config_file "PART=$part"
puts $config_file "SOURCE_MHZ=$source_mhz"
puts $config_file "CORE_MHZ=$core_mhz"
puts $config_file "AXIL_MHZ=$axil_mhz"
puts $config_file "GENERICS=$effective_generics"
puts $config_file "RESET_SEQUENCER=$reset_sequencer"
puts $config_file "ELABORATED_TOP=[get_property NAME [current_design]]"
puts $config_file "DPD_HIERARCHY_COUNT=[llength $dpd_cells]"
puts $config_file "XPM_FIFO_HIERARCHY_COUNT=[llength $fifo_cells]"
close $config_file
puts "THERMO5_AXIL_ELAB_CONFIG_PASS top=tid32_thermo5_axi_lite_axis_frontend_tx part=$part DPD_MAX_TAPS=$dpd_max_taps FPGA_USE_XPM_FIFO=$use_xpm_fifo INTERP_CENTERED_CUBIC=$centered_cubic TIDSM_ORDER=$tid_order STEP=$step"
puts "THERMO5_AXIL_OOC_STAGE=post_synth"

create_clock -name s_axis_aclk -period [expr {1000.0/$source_mhz}] [get_ports s_axis_aclk]
create_clock -name core_clk -period [expr {1000.0/$core_mhz}] [get_ports core_clk]
create_clock -name s_axil_aclk -period [expr {1000.0/$axil_mhz}] [get_ports s_axil_aclk]
# Clock-domain crossings are constrained per path; no asynchronous clock
# groups are used, so every crossing keeps an explicit delay bound and any
# crossing without one is caught by the check at the end of this block.

set_false_path -from [get_ports {s_axis_aresetn core_aresetn s_axil_aresetn}]
set cfg_src [get_cells -hier -filter {NAME =~ *u_cfg/cfg_mailbox_q_reg*}]
set cfg_dst [get_cells -hier -filter {NAME =~ *u_cfg/cfg_pending_core_reg*}]
set req_src [get_cells -hier -filter {NAME =~ *u_cfg/cfg_req_q_reg*}]
set req_dst [get_cells -hier -filter {NAME =~ *u_cfg/cfg_req_sync1_reg*}]
set ack_src [get_cells -hier -filter {NAME =~ *u_cfg/cfg_ack_core_reg*}]
set ack_dst [get_cells -hier -filter {NAME =~ *u_cfg/cfg_ack_sync1_reg*}]
set run_src [get_cells -hier -filter {NAME =~ *u_cfg/run_request_q_reg*}]
set run_dst [get_cells -hier -filter {NAME =~ *u_cfg/run_sync1_reg*}]
set tx_active_src [get_cells -hier -filter {NAME =~ *tx_active_status_c_reg*}]
set tx_active_dst [get_cells -hier -filter {NAME =~ *u_cfg/tx_active_sync1_reg*}]
set draining_src [get_cells -hier -filter {NAME =~ *draining_status_c_reg*}]
set draining_dst [get_cells -hier -filter {NAME =~ *u_cfg/draining_sync1_reg*}]
foreach {label collection} [list \
  cfg_mailbox_source $cfg_src cfg_pending_capture $cfg_dst \
  cfg_request_source $req_src cfg_request_sync1 $req_dst \
  cfg_ack_source $ack_src cfg_ack_sync1 $ack_dst \
  run_request_source $run_src run_request_sync1 $run_dst \
  tx_active_source $tx_active_src tx_active_sync1 $tx_active_dst \
  draining_source $draining_src draining_sync1 $draining_dst] {
  if {[llength $collection] == 0} { error "Could not resolve synthesized CDC collection: $label" }
}
set_max_delay -datapath_only 10.000 -from $cfg_src -to $cfg_dst
# RESET_SEQUENCER=1: AXI-Lite <-> core freeze handshake (dsm_freeze_handshake).
# Both directions carry a 2-bit Gray state into a two-flop synchronizer; bound
# the source-to-first-stage delay (and so the bit skew) to one core period.
set hs_r_src [get_cells -quiet -hier -filter {NAME =~ *u_axil_core_freeze_hs/r_q_reg*}]
set hs_r_dst [get_cells -quiet -hier -filter {NAME =~ *u_axil_core_freeze_hs/c1_q_reg*}]
set hs_p_src [get_cells -quiet -hier -filter {NAME =~ *u_axil_core_freeze_hs/p_q_reg*}]
set hs_p_dst [get_cells -quiet -hier -filter {NAME =~ *u_axil_core_freeze_hs/a1_q_reg*}]
if {$reset_sequencer} {
  foreach {label collection} [list hs_request_source $hs_r_src hs_request_sync1 $hs_r_dst \
      hs_echo_source $hs_p_src hs_echo_sync1 $hs_p_dst] {
    if {[llength $collection] == 0} { error "Could not resolve freeze handshake collection: $label" }
  }
  set hs_bound [format %.3f [expr {1000.0/$core_mhz}]]
  set_max_delay -datapath_only $hs_bound -from $hs_r_src -to $hs_r_dst
  set_max_delay -datapath_only $hs_bound -from $hs_p_src -to $hs_p_dst
}

# Synchronizer first stages: every ASYNC_REG register driven from another
# clock gets a datapath-only bound of one destination-clock period (the
# second stages see same-clock sources only and are unaffected). This covers
# the single-bit level synchronizers, the XPM FIFO Gray pointers and reset
# handshakes, and the cross-domain reset synchronizers.
set cdc_clocks [list s_axis_aclk core_clk s_axil_aclk]
set async_regs [get_cells -quiet -hier -filter {ASYNC_REG == TRUE && IS_SEQUENTIAL}]
if {[llength $async_regs] == 0} { error "No ASYNC_REG synchronizer registers found" }
foreach dst_clk $cdc_clocks {
  set dst_cells [get_cells -quiet [all_registers -clock [get_clocks $dst_clk] -cells] -filter {ASYNC_REG == TRUE}]
  set other_clks [get_clocks -quiet [lsearch -all -inline -not -exact $cdc_clocks $dst_clk]]
  if {[llength $dst_cells] && [llength $other_clks]} {
    set bound [format %.3f [get_property PERIOD [get_clocks $dst_clk]]]
    set_max_delay -datapath_only $bound -from $other_clks -to $dst_cells
  }
}
# Multi-bit crossings: the drain snapshot is bundled data sampled at least two
# core edges after the acknowledge changes; bound it to one core period and
# its skew likewise. Gray pointers additionally get a bus-skew bound.
set core_period [format %.3f [get_property PERIOD [get_clocks core_clk]]]
set snap_src [get_cells -quiet -hier -filter {NAME =~ *drain_snap_s_reg*}]
set snap_dst [get_cells -quiet -hier -filter {NAME =~ *drain_snap_c_reg*}]
if {[llength $snap_src] == 0 || [llength $snap_dst] == 0} { error "Could not resolve drain snapshot bundle" }
set_max_delay -datapath_only $core_period -from $snap_src -to $snap_dst
set_bus_skew -from $snap_src -to $snap_dst $core_period
foreach {gsrc gdst} {
  *gen_cdc_pntr.wr_pntr_cdc_inst/src_gray_ff_reg* *gen_cdc_pntr.wr_pntr_cdc_inst/dest_graysync_ff_reg[0]*
  *gen_cdc_pntr.wr_pntr_cdc_dc_inst/src_gray_ff_reg* *gen_cdc_pntr.wr_pntr_cdc_dc_inst/dest_graysync_ff_reg[0]*
  *gen_cdc_pntr.rd_pntr_cdc_inst/src_gray_ff_reg* *gen_cdc_pntr.rd_pntr_cdc_inst/dest_graysync_ff_reg[0]*
  *gen_cdc_pntr.rd_pntr_cdc_dc_inst/src_gray_ff_reg* *gen_cdc_pntr.rd_pntr_cdc_dc_inst/dest_graysync_ff_reg[0]*} {
  set s_cells [get_cells -quiet -hier -filter "NAME =~ $gsrc"]
  set d_cells [get_cells -quiet -hier -filter "NAME =~ $gdst"]
  if {[llength $s_cells] && [llength $d_cells]} {
    set_bus_skew -from $s_cells -to $d_cells [expr {min(1000.0/$source_mhz, 1000.0/$core_mhz)}]
  }
}
# Fail closed: no inter-clock path may remain timed as a synchronous path.
set unconstrained_cdc 0
foreach a $cdc_clocks {
  foreach b $cdc_clocks {
    if {$a eq $b} continue
    foreach p [get_timing_paths -quiet -from [get_clocks $a] -to [get_clocks $b] -max_paths 5000 -nworst 1 -unique_pins] {
      if {[get_property EXCEPTION $p] eq ""} {
        incr unconstrained_cdc
        puts "THERMO5_UNCONSTRAINED_CDC $a->$b [get_property STARTPOINT_PIN $p] -> [get_property ENDPOINT_PIN $p]"
      }
    }
  }
}
if {$unconstrained_cdc != 0} { error "$unconstrained_cdc inter-clock paths have no CDC exception" }
puts "THERMO5_CDC_CONSTRAINTS_PASS per-path max_delay, no asynchronous clock groups"

report_utilization -file [file join $out_dir synth_utilization.rpt]
report_clocks -file [file join $out_dir clocks.rpt]
write_checkpoint -force [file join $out_dir synthesized.dcp]
if {$implementation eq "synth"} {
  puts "THERMO5_AXIL_SYNTH_STATUS=PASS"
  exit 0
} elseif {$implementation eq "full"} {
  opt_design
  place_design
  phys_opt_design
  route_design
} elseif {$implementation eq "timing"} {
  # Separate timing-driven candidate for designs where the area-oriented
  # baseline routes close to the 218.75-MHz limit.  Keep this as a distinct
  # run mode so baseline evidence remains reproducible.
  opt_design -directive Explore
  place_design -directive Explore
  phys_opt_design -directive AggressiveExplore
  route_design -directive Explore
  phys_opt_design -directive AggressiveExplore
  route_design -directive Explore
} else {
  place_design -directive Quick
  route_design -directive Quick
}
puts "THERMO5_AXIL_STAGE=route_complete"
report_timing_summary -file [file join $out_dir timing_summary.rpt]
report_timing -max_paths 30 -file [file join $out_dir timing_max_paths.rpt]
report_clock_interaction -file [file join $out_dir clock_interaction.rpt]
check_timing -verbose -file [file join $out_dir check_timing.rpt]
report_utilization -file [file join $out_dir utilization.rpt]
report_power -file [file join $out_dir vectorless_power.rpt]
puts "THERMO5_POWER_ACTIVITY=VIVADO_VECTORLESS_NO_SAIF"
write_checkpoint -force [file join $out_dir routed.dcp]

set setup [get_timing_paths -max_paths 1 -quiet]
set hold [get_timing_paths -delay_type min -max_paths 1 -quiet]
if {[llength $setup] == 0 || [llength $hold] == 0} { error "No setup/hold timing path reported" }
set wns [get_property SLACK [lindex $setup 0]]
set whs [get_property SLACK [lindex $hold 0]]
if {$wns < 0.0} { set status FAIL_SETUP
} elseif {$whs < 0.0} { set status FAIL_HOLD
} else { set status PASS }
set f [open [file join $out_dir summary.csv] w]
puts $f "Part,Top,Axis_MHz,Core_MHz,Axil_MHz,Interp_Taps,Dpd_Max_Taps,Fifo,Implementation,Status,WNS_ns,WHS_ns,Interpolation,TIDSM_Order,STEP"
puts $f "$part,tid32_thermo5_axi_lite_axis_frontend_tx,[format %.2f $source_mhz],[format %.2f $core_mhz],[format %.2f $axil_mhz],2,$dpd_max_taps,XPM,$implementation,$status,[format %.3f $wns],[format %.3f $whs],$interp_name,$tid_order,$step"
close $f
puts "THERMO5_AXIL_OOC_STATUS=$status WNS=$wns WHS=$whs"
# CDC is a separate signoff report.  Keep it out of the timing-driven route
# candidate so the timing result/checkpoint has a bounded completion point;
# full/quick runs retain the detailed CDC report, after route artifacts exist.
if {$implementation ne "timing"} {
  report_cdc -details -file [file join $out_dir cdc.rpt]
}
