set_fml_appmode FPV
set mode $::env(THERMO5_FORMAL_MODE)
set out [file normalize $::env(THERMO5_FORMAL_OUT)]
set root [file normalize [file join [file dirname [info script]] ../..]]
if {$mode ni {por runtime mutate}} {error "invalid formal mode: $mode"}
if {[file exists $out]} {error "output exists: $out"}
file mkdir $out
set sources [list \
  [file join $root rtl dpd dpd_poly.v] \
  [file join $root research vcu118_arch round10_dpd_candidates dpd_memory_poly_e4.v] \
  [file join $root research vcu118_arch formal_dpd_reset_epoch_round10.sv]]
if {$mode eq "por"} {lappend sources +define+ROUND10_POR_ONLY}
if {$mode eq "mutate"} {lappend sources +define+ROUND10_MUTATE_GHOST}
lappend sources -assert svaext
puts "ROUND10_FORMAL_MODE=$mode"
puts "ROUND10_FORMAL_ROOT=$root"
puts "ROUND10_FORMAL_OUT=$out"
puts "ROUND10_FORMAL_RTL=E4 candidate; runtime epoch_n is unconstrained unless POR-only macro is active"
read_file -top formal_dpd_reset_epoch_round10 -format sverilog -sva -vcs $sources
create_clock clk -period 10
create_reset por_n -sense low
if {$mode ne "por"} {
  # Initialize the independent runtime-reset input for the reset-state
  # checkpoint, then remove only its formal constant so the actual proof sees
  # unrestricted runtime assertions and releases of epoch_n.
  create_reset epoch_n -sense low
}
sim_run -stable
sim_save_reset
if {$mode ne "por"} {
  remove_constant epoch_n
  puts "ROUND10_RUNTIME_RESET_RELEASED_TO_FORMAL_INPUT=epoch_n"
}
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 5m
set_fml_var fml_property_time_limit 3m
set_fml_var fml_max_mem 2GB
set setup_rc [catch {
  check_fv_setup -check {reset clock comb_loop glitch multi_driver osc_loop osc_seq} -block
} setup_message]
puts "ROUND10_SETUP_CHECK_RC=$setup_rc"
puts "ROUND10_SETUP_CHECK_MESSAGE=$setup_message"
report_fv_setup -list > [file join $out setup.txt]
set check_rc [catch {check_fv -block} check_message]
puts "ROUND10_CHECK_FV_RC=$check_rc"
puts "ROUND10_CHECK_FV_MESSAGE=$check_message"
report_fv -list > [file join $out properties.txt]
exit
