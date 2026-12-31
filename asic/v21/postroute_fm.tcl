# Gate-to-gate check of placement/CTS/routing transformations.
set out $::env(V21_POST_FM_OUT)
set_app_var synopsys_auto_setup true
# CTS clones latch-based integrated gates; use the tool clock-gate algorithm.
set_app_var verification_clock_gate_hold_mode low
set_host_options -max_cores 4
# The interrupted ICC2 process did not close its original SVF. The saved
# block and continuation SVF are independently bound by the resume manifest.
if {[info exists ::env(V21_APR_RESUME_SVF)] && [file exists $::env(V21_APR_RESUME_SVF)]} {
 set_svf $::env(V21_APR_RESUME_SVF)
} elseif {[info exists ::env(V21_APR_SVF)] && [file exists $::env(V21_APR_SVF)]} {
 set_svf $::env(V21_APR_SVF)
}
if {[info exists ::env(V21_APR_REPAIR_SVF)] && [file exists $::env(V21_APR_REPAIR_SVF)]} {set_svf -append $::env(V21_APR_REPAIR_SVF)}
read_db $::env(V21_POST_DB)
read_verilog -r $::env(V21_POST_REF)
set_top r:/WORK/$::env(V21_POST_TOP)
read_verilog -i $::env(V21_POST_NETLIST)
set_top i:/WORK/$::env(V21_POST_TOP)
match
redirect -file $out/unmatched.rpt {report_unmatched_points}
set pass [verify]
redirect -file $out/status.rpt {report_status}
redirect -file $out/guidance.rpt {report_guidance -summary}
redirect -file $out/failing.rpt {report_failing_points}
redirect -file $out/aborted.rpt {report_aborted_points}
if {!$pass} {puts V21_POSTROUTE_FM_FAIL;exit 2}
puts V21_POSTROUTE_FM_PASS
exit 0
