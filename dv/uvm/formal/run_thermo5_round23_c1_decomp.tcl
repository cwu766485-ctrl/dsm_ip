set_fml_appmode FPV
set repo $::env(THERMO5_FORMAL_REPO)
set out  $::env(THERMO5_FORMAL_OUT)
set top  thermo5_round23_c1_decomp_harness
file mkdir $out

read_file -top $top -format sverilog -sva -vcs [list \
  $repo/rtl/axis/dsm_reset_sync.sv \
  $repo/rtl/axis/dsm_async_fifo.sv \
  $repo/rtl/axis/dsm_axis14_to_core8_cdc.sv \
  $repo/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv \
  $repo/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv \
  $repo/dv/uvm/formal/$top.sv]

set clk_mode "20_20_10"
if {[info exists ::env(THERMO5_R23_CLK_MODE)]} {
  set clk_mode $::env(THERMO5_R23_CLK_MODE)
}

if {$clk_mode eq "prod_p0"} {
  create_clock axil_clk   -period 70 -waveform {14 49}
  create_clock source_clk -period 56 -waveform {6 34}
  create_clock core_clk   -period 32 -waveform {0 16}
} elseif {$clk_mode eq "prod_7_4"} {
  create_clock axil_clk   -period 16 -waveform {2 10}
  create_clock source_clk -period 14 -waveform {3 10}
  create_clock core_clk   -period 8  -waveform {0 4}
} else {
  create_clock axil_clk   -period 20
  create_clock source_clk -period 20
  create_clock core_clk   -period 10
}
create_reset rst_n -sense low
sim_run -stable
sim_save_reset

set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 2m
set_fml_var fml_property_time_limit 60s
set_fml_var fml_cov_gen_trace on

check_fv -block
report_fv -list > $out/properties.txt
save_trace -dir $out/traces -full
exit
