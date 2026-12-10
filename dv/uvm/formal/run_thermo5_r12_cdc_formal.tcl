# Round 12 block-level CDC proofs (VC Formal FPV).
# Env: THERMO5_FORMAL_REPO, THERMO5_FORMAL_OUT, THERMO5_FORMAL_TOP
set_fml_appmode FPV
set repo $::env(THERMO5_FORMAL_REPO)
set out $::env(THERMO5_FORMAL_OUT)
set top $::env(THERMO5_FORMAL_TOP)
set limit [expr {[info exists ::env(THERMO5_FORMAL_MAX_TIME)] ? $::env(THERMO5_FORMAL_MAX_TIME) : "30m"}]
fv_setup_config -check reset -disable
switch -- $top {
  thermo5_r12_afifo_cdc_harness {
    set sources [list $repo/rtl/axis/dsm_async_fifo.sv \
      $repo/dv/uvm/formal/thermo5_r12_afifo_cdc_harness.sv]
    set snips {dut.wr_gray_rd_sync1_q dut.rd_gray_wr_sync1_q}
  }
  thermo5_r12_cfg_cdc_harness {
    set sources [list $repo/rtl/tx_bandpass_if/thermo5_dpd_axi_lite_cfg.sv \
      $repo/dv/uvm/formal/thermo5_r12_cfg_cdc_harness.sv]
    set snips {dut.cfg_ack_sync1 dut.cfg_req_sync1 dut.run_sync1}
  }
  thermo5_r12_drain_order_harness {
    set sources {}
    set fd [open $repo/dv/uvm/sim/thermo5_sku_filelist.f r]
    foreach line [split [read $fd] \n] {
      set line [string trim $line]
      if {[string match rtl/* $line] && $line ne "rtl/axis/dsm_xpm_async_fifo.sv"} {
        lappend sources $repo/$line
      }
    }
    close $fd
    lappend sources $repo/dv/uvm/formal/thermo5_r12_drain_order_harness.sv
    set f dut.u_cdc.g_generic_fifo.u_async_fifo
    set snips [list $f.wr_gray_rd_sync1_q $f.rd_gray_wr_sync1_q dut.drain_ack_c1 dut.drain_req_s1 \
      dut.run_s1 dut.u_cfg.run_sync1 dut.u_cdc.fifo_rd_ready]
  }
  thermo5_r13_reset_order_harness {
    set sources [list $repo/rtl/axis/dsm_reset_sync.sv \
      $repo/dv/uvm/formal/thermo5_r13_reset_order_harness.sv]
    set snips {u_hs.c1_q u_hs.a1_q}
  }
  default { error "unknown top $top" }
}
if {[info exists ::env(THERMO5_FORMAL_PVALUES)]} {
  foreach pv $::env(THERMO5_FORMAL_PVALUES) { lappend sources "-pvalue+$top.$pv" }
}
lappend sources -assert svaext
read_file -top $top -format sverilog -sva -vcs $sources
create_clock gclk -period 2
create_reset boot_n -sense low
foreach n $snips { snip_driver $n }
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time $limit
set_fml_var fml_property_time_limit 20m
check_fv_setup -block
report_fv_setup -list > $out/setup.txt
check_fv -block
# Optional second pass: user-directed orchestration with prover engines on
# the goals that are still inconclusive.
if {[info exists ::env(THERMO5_FORMAL_FVORC)] && $::env(THERMO5_FORMAL_FVORC) ne ""} {
  fvorc $::env(THERMO5_FORMAL_FVORC) -all -order par -time $::env(THERMO5_FORMAL_FVORC_TIME)
  check_fv -block
}
# Optional per-property orchestration (single-goal engines such as e15/e16).
if {[info exists ::env(THERMO5_FORMAL_FVORC_PROPS)] && $::env(THERMO5_FORMAL_FVORC_PROPS) ne ""} {
  set props {}
  foreach p $::env(THERMO5_FORMAL_FVORC_PROPS) { lappend props $top.$p }
  fvorc $::env(THERMO5_FORMAL_FVORC_ENGINES) -property $props -order par -time $::env(THERMO5_FORMAL_FVORC_TIME)
  check_fv -block
}
report_fml_engines -list > $out/engines.txt
report_fv -list > $out/properties.txt
report_fv -verbose > $out/properties_verbose.txt
save_trace -dir [file join $out traces]
# Optional readable counterexamples (FSDB, reset trace prepended).
if {[info exists ::env(THERMO5_FORMAL_FVTRACE)]} {
  foreach p $::env(THERMO5_FORMAL_FVTRACE) {
    catch {fvtrace -property $top.$p -composite -file [file join $out cex_$p.fsdb]} msg
    puts "FVTRACE $p: $msg"
  }
}
exit
