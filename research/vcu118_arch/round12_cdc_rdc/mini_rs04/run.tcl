set top $::env(MTOP); set out $::env(MOUT)
new_project $out/m.prj
set_option enableSV yes
set_option top $top
read_file -type verilog [file join [file dirname [info script]] rs.sv]
read_file -type sgdc $::env(MSGDC)
current_goal cdc/cdc_verify
run_goal
write_report moresimple > $out/moresimple.rpt
exit
