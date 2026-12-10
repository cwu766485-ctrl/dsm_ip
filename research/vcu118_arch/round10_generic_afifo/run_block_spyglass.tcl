foreach env_name {THERMO5_AFIFO_ROOT THERMO5_AFIFO_OUT THERMO5_AFIFO_GOAL} {
  if {![info exists ::env($env_name)]} {error "missing $env_name"}
}
set root [file normalize $::env(THERMO5_AFIFO_ROOT)]
set out [file normalize $::env(THERMO5_AFIFO_OUT)]
set goal $::env(THERMO5_AFIFO_GOAL)
if {$goal ni {cdc/cdc_verify rdc/rdc_verify_struct}} {error "unsupported goal: $goal"}
if {[file exists $out]} {error "refusing to overwrite output directory $out"}
file mkdir $out
new_project $out/dsm_async_fifo.prj
set_option enableSV yes
set_option enableSV09 yes
set_option pragma {synopsys synthesis}
set_option prohibit_waiver {VhInfo VhParse VhSynth VeInfo VeParse VeSynth}
puts "THERMO5_NO_PARSE_WAIVER_POLICY=ON"
set_option top dsm_async_fifo
set_option param dsm_async_fifo.DATA_W=466
set_option param dsm_async_fifo.ADDR_W=4
set_option mthresh 32768
if {[info exists ::env(THERMO5_AFIFO_RTL)]} {
  set rtl [file normalize $::env(THERMO5_AFIFO_RTL)]
} else {
  set rtl [file join $root rtl axis dsm_async_fifo.sv]
}
read_file -type verilog $rtl
set sgdc [file join $root research vcu118_arch round10_generic_afifo dsm_async_fifo_base.sgdc]
if {[info exists ::env(THERMO5_AFIFO_SGDC)]} {set sgdc [file normalize $::env(THERMO5_AFIFO_SGDC)]}
read_file -type sgdc $sgdc
current_goal $goal
run_goal
write_report moresimple > [file join $out moresimple.rpt]
exit
