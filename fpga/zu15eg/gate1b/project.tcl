if {[llength $argv] != 5} {
  error "usage: project.tcl ef1|mash11 low|half|full generic|xpm sim|fifo|build|synth output_dir"
}
lassign $argv sku rate fifo action out
if {![string match 2026.1* [version -short]]} {
  error "Gate 1B requires Vivado 2026.1"
}
set here [file dirname [file normalize [info script]]]
set repo [file normalize [file join $here ../../..]]
set out [file normalize $out]
switch -- $sku {
  ef1 { set sku_generics {ARCH=1 ORDER=1 STEP=7168}; set low_div 2 }
  mash11 { set sku_generics {ARCH=3 ORDER=2 STEP=5120}; set low_div 4 }
  default { error "Unknown SKU $sku" }
}
switch -- $rate {
  low { set div $low_div }
  half { set div 2 }
  full { set div 1 }
  default { error "Unknown rate $rate" }
}
if {$fifo ni {generic xpm}} { error "Unknown FIFO $fifo" }
if {$action ni {sim fifo build synth}} { error "Unknown action $action" }
set generics [concat $sku_generics RATE_DIV=$div USE_XPM=[expr {$fifo eq "xpm"}]]

proc load_sources {repo relpath} {
  set fd [open [file join $repo $relpath]]
  set entries [split [read $fd] "\n"]
  close $fd
  foreach entry $entries {
    set entry [string trim $entry]
    if {$entry eq "" || [string match "#*" $entry]} { continue }
    if {[regexp {^-f\s+(.+)$} $entry -> nested]} {
      load_sources $repo $nested
    } else {
      set path [file join $repo $entry]
      if {![file isfile $path]} { error "Missing source $path" }
      if {![llength [get_files -quiet $path]]} { add_files -norecurse $path }
    }
  }
}

set_param general.maxThreads 4
create_project gate1b [file join $out project] -part xczu15eg-ffvb1156-2-i
set_property XPM_LIBRARIES {XPM_CDC XPM_MEMORY XPM_FIFO} [current_project]
load_sources $repo filelists/${sku}_fpga.f
add_files -norecurse [list [file join $here thermo5_gate1b_harness.sv] [file join $here thermo5_gate1b_reset.sv] [file join $out stimulus.mem]]
if {$action eq "fifo"} {
  add_files -fileset sim_1 -norecurse [file join $here tb_gate1b_fifo.sv]
  set_property top tb_gate1b_fifo [get_filesets sim_1]
  set_property generic USE_XPM=[expr {$fifo eq "xpm"}] [get_filesets sim_1]
  set_property xsim.simulate.runtime 0ns [get_filesets sim_1]
  launch_simulation
  run all
  close_sim
  exit
}
if {$action eq "sim"} {
  add_files -fileset sim_1 -norecurse [file join $here tb_gate1b.sv]
  set_property top tb_gate1b [get_filesets sim_1]
  set_property generic $generics [get_filesets sim_1]
  set_property xsim.simulate.runtime 0ns [get_filesets sim_1]
  launch_simulation
  run all
  close_sim
  exit
}

if {[info exists ::env(GATE1B_IP_CACHE)]} {
  set cache [file normalize $::env(GATE1B_IP_CACHE)]
  file mkdir $cache
  config_ip_cache -use_cache_location $cache
  set_property IP_CACHE_PERMISSIONS read [current_project]
}
add_files -norecurse [file join $here thermo5_gate1b_top.sv]
set_property top thermo5_gate1b_top [current_fileset]
set_property generic $generics [current_fileset]
proc create_ila {name widths} {
  create_ip -name ila -vendor xilinx.com -library ip -module_name $name
  set config [list CONFIG.C_NUM_OF_PROBES [llength $widths] CONFIG.C_DATA_DEPTH 1024 CONFIG.C_INPUT_PIPE_STAGES 1]
  set i 0
  foreach width $widths {
    lappend config CONFIG.C_PROBE${i}_WIDTH $width
    incr i
  }
  set_property -dict $config [get_ips $name]
}
create_ila gate1a_core_ila {4 256 8 5}
create_ila gate1a_source_ila {1 2 8}
create_ip -name vio -vendor xilinx.com -library ip -module_name gate1a_vio
set_property -dict {
  CONFIG.C_NUM_PROBE_IN 3 CONFIG.C_NUM_PROBE_OUT 5 CONFIG.C_PROBE_IN0_WIDTH 256
  CONFIG.C_PROBE_IN1_WIDTH 8 CONFIG.C_PROBE_IN2_WIDTH 5 CONFIG.C_PROBE_OUT4_WIDTH 7
  CONFIG.C_PROBE_OUT0_INIT_VAL 0x0 CONFIG.C_PROBE_OUT1_INIT_VAL 0x0
  CONFIG.C_PROBE_OUT2_INIT_VAL 0x0 CONFIG.C_PROBE_OUT3_INIT_VAL 0x0
  CONFIG.C_PROBE_OUT4_INIT_VAL 0x0
} [get_ips gate1a_vio]
create_ip -name jtag_axi -vendor xilinx.com -library ip -module_name gate1a_jtag_axi
set_property CONFIG.PROTOCOL 2 [get_ips gate1a_jtag_axi]
generate_target all [get_ips]
# Apply the canonical primary clock during synthesis. The full Gate 0 Tcl
# also sets board pins when the implementation netlist has been linked.
set gate0 [open [file join $here ../ZU15EG_PIN_MAPPING.xdc] r]
set gate0_text [read $gate0]
close $gate0
if {![regexp -line {^create_clock -name board_refclk .+$} $gate0_text primary_clock]} {
  error "Missing Gate 0 primary clock"
}
set synth_xdc [file join $out primary_synthesis.xdc]
set output_file [open $synth_xdc w]
puts $output_file [string map [list {$pl_p} {[get_ports refclk_p]}] $primary_clock]
close $output_file
add_files -fileset constrs_1 -norecurse $synth_xdc
set_property USED_IN_IMPLEMENTATION false [get_files $synth_xdc]
set_property STEPS.SYNTH_DESIGN.TCL.PRE [file join $here ../gate1a/synth_pre.tcl] [get_runs synth_1]
set_property STEPS.INIT_DESIGN.TCL.POST [file join $here apply_constraints.tcl] [get_runs impl_1]
launch_runs synth_1 -jobs 2
wait_on_run synth_1
if {![string match "*Complete*" [get_property STATUS [get_runs synth_1]]]} {
  error "Synthesis failed"
}
if {$action eq "synth"} {
  open_run synth_1
  source [file join $here synth_report.tcl]
  exit
}
launch_runs impl_1 -to_step route_design -jobs 1
wait_on_run impl_1
if {![string match "*Complete*" [get_property STATUS [get_runs impl_1]]]} {
  error "Implementation failed"
}
open_run impl_1
source [file join $here ../gate1a/report.tcl]
