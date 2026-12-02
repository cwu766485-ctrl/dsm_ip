set_fml_appmode FPV
set repo $::env(THERMO5_FORMAL_REPO)
set out  $::env(THERMO5_FORMAL_OUT)
set top  thermo5_round23_c2_fifo_vis_harness
file mkdir $out

read_file -top $top -format sverilog -sva -vcs [list \
  $repo/rtl/axis/dsm_reset_sync.sv \
  $repo/rtl/axis/dsm_async_fifo.sv \
  $repo/rtl/axis/dsm_axis14_to_core8_cdc.sv \
  $repo/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv \
  $repo/rtl/tx_bandpass_if/tid32_thermo5_axi_lite_axis_frontend_tx.sv \
  $repo/dv/uvm/formal/$top.sv]

set clk_mode "prod_p0"
if {[info exists ::env(THERMO5_R23_CLK_MODE)]} {
  set clk_mode $::env(THERMO5_R23_CLK_MODE)
}

if {$clk_mode eq "20_20_10"} {
  create_clock axil_clk   -period 20
  create_clock source_clk -period 20
  create_clock core_clk   -period 10
} elseif {$clk_mode eq "prod_7_4"} {
  # Exact 125 MHz : 218.75 MHz = 7 : 4 (14 : 8) with non-aligned initial phases
  create_clock axil_clk   -period 16 -waveform {2 10}
  create_clock source_clk -period 14 -waveform {3 10}
  create_clock core_clk   -period 8  -waveform {0 4}
} elseif {$clk_mode eq "prod_p1"} {
  create_clock axil_clk   -period 70 -waveform {0 35}
  create_clock source_clk -period 56 -waveform {19 47}
  create_clock core_clk   -period 32 -waveform {5 21}
} else {
  # Exact product clocks 100 / 125 / 218.75 MHz = 70 : 56 : 32
  create_clock axil_clk   -period 70 -waveform {14 49}
  create_clock source_clk -period 56 -waveform {6 34}
  create_clock core_clk   -period 32 -waveform {0 16}
}
create_reset rst_n -sense low
sim_run -stable
sim_save_reset

set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 2m
set_fml_var fml_property_time_limit 60s
set_fml_var fml_cov_gen_trace on

# Stage 1: Prove L0..L2c sequentially, promoting only if PROVEN
foreach p {a_l0_first_out_has_start a_l1_first_pop_state a_l1b_src_wg_s1_nonzero a_l2a_s_to_wg1 a_l2b_c1_to_wg2 a_l2c_c2_to_rd_valid} {
  set full "$top.$p"
  check_fv -property $full -subtype property -block
  report_fv -list > $out/tmp_stage.txt
  set fd [open $out/tmp_stage.txt r]
  set s [read $fd]
  close $fd
  if {[regexp [format {\][[:space:]]*proven.*-[[:space:]]+%s($|[[:space:]])} $full] $s]} {
    puts "PROMOTING_PROVEN_LEMMA=$full"
    fvassume $full
  } else {
    puts "WARN_LEMMA_NOT_PROVEN=$full"
  }
}

check_fv -block
report_fv -list > $out/properties.txt
save_trace -dir $out/traces -full
exit
