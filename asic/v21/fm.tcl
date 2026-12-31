set root $::env(V21_ROOT);set out $::env(V21_FM_OUT)
set_app_var synopsys_auto_setup true
set_host_options -max_cores 4
set_svf $::env(V21_FM_SVF)
read_db $::env(V21_FM_DB)
set fd [open $::env(V21_FILELIST) r];set src {}
foreach line [split [read $fd] "\n"] {if {$line ne ""} {lappend src [file normalize [file join $root $line]]}};close $fd
read_sverilog -r -define {SYNTHESIS THERMO5_V21_ALLOW_P2} $src
set ref_top thermo5_asic_tx_top
if {[info exists ::env(V21_FM_REF_TOP)]} {set ref_top $::env(V21_FM_REF_TOP)}
set_top r:/WORK/$ref_top -parameter $::env(V21_FM_PARAMS)
read_verilog -i $::env(V21_FM_NETLIST)
set impl_top thermo5_asic_tx_top
if {[info exists ::env(V21_FM_IMPL_TOP)]} {set impl_top $::env(V21_FM_IMPL_TOP)}
set_top i:/WORK/$impl_top
match
redirect -file $out/guidance.rpt {report_guidance -summary}
redirect -file $out/unmatched.rpt {report_unmatched_points}
set pass [verify]
redirect -file $out/status.rpt {report_status}
redirect -file $out/failing.rpt {report_failing_points}
redirect -file $out/aborted.rpt {report_aborted_points}
if {$pass} {write_register_mapping -prime_power -rtlname -cg_latch -replace $out/saif_map.tcl;puts V21_FM_PASS} else {puts V21_FM_FAIL;exit 2}
exit 0
