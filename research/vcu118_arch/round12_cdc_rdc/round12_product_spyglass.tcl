# Round 12 Product Top native CDC/RDC run.
# Same design read as Round 11 (DPD E4 substituted, canonical Generic AFIFO),
# plus an explicit, logged list of SpyGlass analysis parameters.
# No waiver, reset_filter_path, quasi_static, black box, or rule disable is
# allowed here; the goal default report_all_reset_cross=yes is kept.
foreach env_name {R12_ROOT R12_OUT R12_ARCH R12_GOAL R12_DPD_RTL R12_SGDC R12_PARAMS} {
  if {![info exists ::env($env_name)]} {error "missing $env_name"}
}
set root [file normalize $::env(R12_ROOT)]
set out [file normalize $::env(R12_OUT)]
set arch $::env(R12_ARCH)
set goal $::env(R12_GOAL)
set dpd_rtl $::env(R12_DPD_RTL)
set sgdc [file normalize $::env(R12_SGDC)]
set params $::env(R12_PARAMS)
if {$arch ni {0 2}} {error "expected EF1 (0) or MASH 1-1 (2), got $arch"}
if {$goal ni {cdc/cdc_verify cdc/cdc_verify_struct rdc/rdc_verify_struct}} {error "unsupported goal $goal"}
if {[file exists $out]} {error "refusing to overwrite existing run directory $out"}
foreach forbidden {report_all_reset_cross waive reset_filter_path quasi_static} {
  if {[string first $forbidden $params] >= 0} {error "forbidden parameter $forbidden"}
}
file mkdir $out

new_project $out/thermo5_compiletime.prj
set_option enableSV yes
set_option enableSV09 yes
set_option pragma {synopsys synthesis}
set_option prohibit_waiver {VhInfo VhParse VhSynth VeInfo VeParse VeSynth}
set_option top tid32_thermo5_compiletime_tx
set_option param tid32_thermo5_compiletime_tx.DSM_ARCH=$arch
set_option param tid32_thermo5_compiletime_tx.W=16
set_option param tid32_thermo5_compiletime_tx.GAIN_W=16
set_option param tid32_thermo5_compiletime_tx.DPD_MAX_TAPS=1
set_option param tid32_thermo5_compiletime_tx.INTERP_TAPS=2
set_option param tid32_thermo5_compiletime_tx.FPGA_USE_XPM_FIFO=0
set_option mthresh 32768

puts "R12_ARCH=$arch GOAL=$goal DPD=$dpd_rtl SGDC=$sgdc"
set substituted 0
set fd [open [file join $root dv uvm sim thermo5_sku_filelist.f] r]
foreach line [split [read $fd] \n] {
  set line [string trim $line]
  if {[string match rtl/* $line]} {
    if {$line eq "rtl/dpd/dpd_memory_poly.v" && $dpd_rtl ne "canonical"} {
      read_file -type verilog [file normalize $dpd_rtl]
      incr substituted
    } else {
      read_file -type verilog [file join $root $line]
    }
  }
}
close $fd
if {$dpd_rtl ne "canonical" && $substituted != 1} {error "expected one DPD substitution, found $substituted"}
read_file -type sgdc $sgdc
# Optional waiver file (Round 14 dispositioned CDC waivers). Waived messages
# stay in the waiver report; moresimple.rpt lists only unwaived messages.
if {[info exists ::env(R12_WAIVER)] && $::env(R12_WAIVER) ne ""} {
  puts "R12_WAIVER $::env(R12_WAIVER)"
  read_file -type awl [file normalize $::env(R12_WAIVER)]
}
current_goal $goal
# Optional extra rules (for example Ac_fifo01, which the GuideWare goal omits).
if {[info exists ::env(R12_ADDRULES)] && $::env(R12_ADDRULES) ne ""} {
  puts "R12_ADDRULES $::env(R12_ADDRULES)"
  set_goal_option addrules $::env(R12_ADDRULES)
}
foreach {name value} $params {
  puts "R12_PARAM $name=$value"
  set_parameter $name $value
}
run_goal
write_report moresimple > [file join $out moresimple.rpt]
exit
