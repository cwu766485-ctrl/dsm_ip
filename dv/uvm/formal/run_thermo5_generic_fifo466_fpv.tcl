set_fml_appmode FPV
set repo $::env(THERMO5_FORMAL_REPO)
set out $::env(THERMO5_FORMAL_OUT)
file mkdir $out
fv_setup_config -check reset -enable -severity error -verbosity verbose
fv_setup_config -check {clock comb_loop glitch multi_driver osc_loop osc_seq} -enable -severity error -verbosity verbose
read_file -top thermo5_generic_fifo466_epoch_harness -format sverilog -sva -vcs [list \
  $repo/rtl/axis/dsm_reset_sync.sv \
  $repo/rtl/axis/dsm_async_fifo.sv \
  $repo/dv/uvm/formal/thermo5_generic_fifo466_epoch_harness.sv \
  -assert svaext]
create_clock wc -period 8
create_clock rc -period 4.572
create_reset boot_n -sense low
# epoch_n is deliberately not declared as a formal reset. It remains an
# unconstrained runtime input so reset assertion/release stays in the proof.
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 3m
set_fml_var fml_property_time_limit 90s
set_fml_var fml_max_mem 8GB
set_fml_var fml_cov_gen_trace on
report_fv_setup -list > $out/setup.txt
set setup_rc [catch {
  check_fv_setup -check {reset clock comb_loop glitch multi_driver osc_loop osc_seq} -block
} setup_message]
puts "GENERIC_AFIFO466_SETUP_CHECK_RC=$setup_rc"
puts "GENERIC_AFIFO466_SETUP_CHECK_MESSAGE=$setup_message"
report_fv_setup -list > $out/setup_violations.txt
set proof_rc [catch {check_fv -block} proof_message]
puts "GENERIC_AFIFO466_CHECK_FV_RC=$proof_rc"
puts "GENERIC_AFIFO466_CHECK_FV_MESSAGE=$proof_message"
report_fv -list > $out/properties.txt
report_fml_engines -list > $out/engines.txt
