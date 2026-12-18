if {[llength $argv] != 3} { error "usage: project.tcl ef1|mash11 sim|socsim|bd|build output_directory" }
lassign $argv sku action out
if {![string match 2026.1* [version -short]]} { error "Gate 2 needs Vivado 2026.1" }
set here [file dirname [file normalize [info script]]]
set repo [file normalize [file join $here ../../..]]
set out [file normalize $out]
switch -- $sku {
  ef1 { set generics {ARCH=1 ORDER=1 STEP=7168} }
  mash11 { set generics {ARCH=3 ORDER=2 STEP=5120} }
  default { error "Unknown SKU $sku" }
}
proc add_filelist {repo relative} {
  set input [open [file join $repo $relative] r]
  set entries [split [read $input] "\n"]
  close $input
  foreach entry $entries {
    set entry [string trim $entry]
    if {$entry eq "" || [string match "#*" $entry]} { continue }
    if {[regexp {^-f\s+(.+)$} $entry -> child]} {
      add_filelist $repo $child
    } else {
      add_files -norecurse [file join $repo $entry]
    }
  }
}
set_param general.maxThreads 4
create_project gate2 [file join $out project] -part xczu15eg-ffvb1156-2-i
if {[info exists ::env(GATE2_IP_CACHE)]} {
  set cache [file normalize $::env(GATE2_IP_CACHE)]
  file mkdir $cache
  config_ip_cache -use_cache_location $cache
  set_property IP_CACHE_PERMISSIONS read [current_project]
}
set_property XPM_LIBRARIES {XPM_CDC XPM_MEMORY XPM_FIFO} [current_project]
add_filelist $repo filelists/${sku}_fpga.f
add_files -norecurse [list [file join $here ../gate1b/thermo5_gate1b_harness.sv] \
  [file join $here ../gate1b/thermo5_gate1b_reset.sv] [file join $out stimulus.mem]]
foreach module {logic epoch stage status} {
  add_files -norecurse [file join $here thermo5_gate2_${module}.sv]
}
if {$action eq "sim"} {
  add_files -fileset sim_1 -norecurse [file join $here tb_gate2.sv]
  set_property top tb_gate2 [get_filesets sim_1]
  set_property generic $generics [get_filesets sim_1]
  set_property xsim.simulate.runtime 0ns [get_filesets sim_1]
  launch_simulation
  run all
  close_sim
  exit
}
if {$action ni {bd build socsim}} { error "Unknown action $action" }
source [file join $here ps_bd.tcl]
generate_target all [get_files soc.bd]
if {$action eq "bd"} {
  add_files -norecurse [make_wrapper -files [get_files soc.bd] -top]
  set_property top soc_wrapper [current_fileset]
  write_hw_platform -fixed -force -file [file join $out preimplementation.xsa]
  exit
}

add_files -norecurse [file join $here thermo5_gate2_top.sv]
set_property top thermo5_gate2_top [current_fileset]
set_property generic $generics [current_fileset]
foreach {name num config} {
  gate2_ila 3 {CONFIG.C_PROBE0_WIDTH 4 CONFIG.C_PROBE1_WIDTH 256 CONFIG.C_PROBE2_WIDTH 3}
  gate2_src_ila 1 {CONFIG.C_PROBE0_WIDTH 5}
} {
  create_ip -name ila -vendor xilinx.com -library ip -module_name $name
  set_property -dict [concat [list CONFIG.C_NUM_OF_PROBES $num CONFIG.C_DATA_DEPTH 1024 \
    CONFIG.C_INPUT_PIPE_STAGES 1] $config] [get_ips $name]
}
generate_target all [get_ips gate2*ila]
if {$action eq "socsim"} {
  add_files -fileset sim_1 -norecurse [file join $here tb_gate2_soc.sv]
  set_property top tb_gate2_soc [get_filesets sim_1]
  set_property generic $generics [get_filesets sim_1]
  set_property xsim.simulate.runtime 0ns [get_filesets sim_1]
  launch_simulation
  run all
  close_sim
  exit
}
write_hw_platform -fixed -force -file [file join $out preimplementation.xsa]
set_property STEPS.SYNTH_DESIGN.TCL.PRE [file join $here ../gate1a/synth_pre.tcl] [get_runs synth_1]
set_property STEPS.INIT_DESIGN.TCL.POST [file join $here apply_constraints.tcl] [get_runs impl_1]
launch_runs synth_1 -jobs 1
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] ne "100%"} { error "Gate 2 synthesis failed" }
launch_runs impl_1 -to_step route_design -jobs 1
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} { error "Gate 2 implementation failed" }
open_run impl_1
source [file join $here ../gate1a/report.tcl]
report_bus_skew -file [file join $out bus_skew.rpt]
