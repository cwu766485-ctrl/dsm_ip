# Round 11 product-top CDC/RDC experiment with DPD E4 and Generic AFIFO E4.1.
foreach env_name {THERMO5_R11_ROOT THERMO5_R11_OUT THERMO5_R11_ARCH THERMO5_R11_GOAL THERMO5_R11_DPD_RTL THERMO5_R11_AFIFO_RTL THERMO5_R11_SGDC} {
  if {![info exists ::env($env_name)]} {error "missing $env_name"}
}
set root [file normalize $::env(THERMO5_R11_ROOT)]
set out [file normalize $::env(THERMO5_R11_OUT)]
set arch $::env(THERMO5_R11_ARCH)
set goal $::env(THERMO5_R11_GOAL)
set dpd_rtl [file normalize $::env(THERMO5_R11_DPD_RTL)]
set afifo_rtl [file normalize $::env(THERMO5_R11_AFIFO_RTL)]
set sgdc [file normalize $::env(THERMO5_R11_SGDC)]
if {$arch ni {0 2}} {error "expected EF1 (0) or MASH 1-1 (2), got $arch"}
if {$goal ni {cdc/cdc_verify rdc/rdc_verify_struct}} {error "unsupported goal $goal"}
if {[file exists $out]} {error "refusing to overwrite existing run directory $out"}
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

puts "THERMO5_R11_TOP=tid32_thermo5_compiletime_tx"
puts "THERMO5_R11_ARCH=$arch FIFO=Generic_E4_1 DPD=E4 MAX_TAPS=1"
puts "THERMO5_R11_GOAL=$goal"
set dpd_substituted 0
set afifo_substituted 0
set fd [open [file join $root dv uvm sim thermo5_sku_filelist.f] r]
foreach line [split [read $fd] \n] {
  set line [string trim $line]
  if {[string match rtl/* $line]} {
    if {$line eq "rtl/dpd/dpd_memory_poly.v"} {
      read_file -type verilog $dpd_rtl
      incr dpd_substituted
    } elseif {$line eq "rtl/axis/dsm_async_fifo.sv"} {
      read_file -type verilog $afifo_rtl
      incr afifo_substituted
    } else {
      read_file -type verilog [file join $root $line]
    }
  }
}
close $fd
if {$dpd_substituted != 1} {error "expected exactly one DPD source substitution, found $dpd_substituted"}
if {$afifo_substituted != 1} {error "expected exactly one AFIFO source substitution, found $afifo_substituted"}
read_file -type sgdc $sgdc
current_goal $goal
run_goal
write_report moresimple > [file join $out moresimple.rpt]
exit
