set_fml_appmode FPV
set repo [file normalize $::env(THERMO5_FORMAL_REPO)]
set out [file normalize $::env(THERMO5_FORMAL_OUT)]
set mode $::env(THERMO5_AFIFO_FORMAL_MODE)
if {$mode ni {F1 F2 F3 F4 F5}} {error "unsupported AFIFO formal mode: $mode"}
if {[file exists $out]} {error "output exists: $out"}
file mkdir $out
set sources [list \
  [file join $repo research vcu118_arch round10_generic_afifo dsm_async_fifo_e4.sv] \
  [file join $repo rtl axis dsm_reset_sync.sv] \
  [file join $repo research vcu118_arch round10_generic_afifo thermo5_afifo_e4_formal.sv] \
  +define+AFIFO_$mode -assert svaext]
puts "ROUND10_AFIFO_FORMAL_MODE=$mode"
puts "ROUND10_AFIFO_FORMAL_PARAMS=DATA_W=466 ADDR_W=4; independent wr_clk/rd_clk; shared async assertion and local synchronous release"
read_file -top thermo5_afifo_e4_formal -format sverilog -sva -vcs $sources
create_clock wr_clk -period 8
create_clock rd_clk -period 13
create_reset por_n -sense low
create_reset runtime_n -sense low
sim_run -stable
sim_save_reset
remove_constant runtime_n
puts "ROUND10_AFIFO_RUNTIME_RESET=shared common_aresetn remains dynamic through the product dsm_reset_sync cells; no traffic assumptions"
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 5m
set_fml_var fml_property_time_limit 3m
set_fml_var fml_max_mem 4GB
set setup_rc [catch {
  check_fv_setup -check {reset clock comb_loop glitch multi_driver osc_loop osc_seq} -block
} setup_msg]
puts "ROUND10_AFIFO_SETUP_RC=$setup_rc"
puts "ROUND10_AFIFO_SETUP_MSG=$setup_msg"
report_fv_setup -list > [file join $out setup.txt]
set check_rc [catch {check_fv -block} check_msg]
puts "ROUND10_AFIFO_CHECK_RC=$check_rc"
puts "ROUND10_AFIFO_CHECK_MSG=$check_msg"
report_fv -list > [file join $out properties.txt]
report_fv -verbose > [file join $out properties_verbose.txt]
report_fml_engines -list > [file join $out engines.txt]
save_trace -dir [file join $out traces] -full
exit
