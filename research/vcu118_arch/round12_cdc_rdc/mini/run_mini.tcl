set top $::env(MTOP); set out $::env(MOUT); set sg $::env(MSGDC)
new_project $out/m.prj
set_option enableSV yes
set_option top $top
read_file -type verilog [file join [file dirname [info script]] mini.sv]
read_file -type sgdc $sg
current_goal rdc/rdc_verify_struct
run_goal
write_report moresimple > $out/moresimple.rpt
exit
