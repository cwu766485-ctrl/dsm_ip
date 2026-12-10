# Standalone native RDC analysis for the product one-tap DPD block.
foreach env_name {THERMO5_DPD_ROOT THERMO5_DPD_OUT} {
  if {![info exists ::env($env_name)]} {error "missing $env_name"}
}
set root [file normalize $::env(THERMO5_DPD_ROOT)]
set out [file normalize $::env(THERMO5_DPD_OUT)]
if {[file exists $out]} {error "refusing to overwrite existing run directory: $out"}
file mkdir $out
new_project $out/dpd_memory_poly.prj
set_option enableSV yes
set_option enableSV09 yes
set_option pragma {synopsys synthesis}
set_option prohibit_waiver {VhInfo VhParse VhSynth VeInfo VeParse VeSynth}
puts "THERMO5_NO_PARSE_WAIVER_POLICY rules=VhInfo,VhParse,VhSynth,VeInfo,VeParse,VeSynth"
set_option top dpd_memory_poly
set_option param dpd_memory_poly.W=16
set_option param dpd_memory_poly.COEFF_W=16
set_option param dpd_memory_poly.COEFF_FRAC=14
set_option param dpd_memory_poly.MAX_TAPS=1
set_option param dpd_memory_poly.USE_EXTERNAL_TAPS=1
set_option mthresh 32768
read_file -type verilog [file join $root rtl dpd dpd_poly.v]
set dpd_rtl [file join $root rtl dpd dpd_memory_poly.v]
if {[info exists ::env(THERMO5_DPD_RTL)]} {set dpd_rtl [file normalize $::env(THERMO5_DPD_RTL)]}
read_file -type verilog $dpd_rtl
set sgdc [file join $root research vcu118_arch dpd_memory_poly_block.sgdc]
if {[info exists ::env(THERMO5_DPD_SGDC)]} {set sgdc [file normalize $::env(THERMO5_DPD_SGDC)]}
read_file -type sgdc $sgdc
set goal rdc/rdc_verify_struct
if {[info exists ::env(THERMO5_DPD_GOAL)]} {set goal $::env(THERMO5_DPD_GOAL)}
if {$goal ni {rdc/rdc_verify_struct cdc/cdc_verify}} {error "unsupported DPD block goal: $goal"}
current_goal $goal
run_goal
write_report moresimple > [file join $out moresimple.rpt]
exit
