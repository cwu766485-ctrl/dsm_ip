set_fml_appmode FPV
set repo $::env(THERMO5_FORMAL_REPO)
set out  $::env(THERMO5_FORMAL_OUT)
set top  thermo5_round23_c3_ctrl_miter
file mkdir $out

set orig $repo/rtl/interp/dsm_interp_x2_centered_cubic_vector.sv
set norm $out/thermo5_r23_cubic_norm.sv
set pert $out/thermo5_r23_cubic_pert.sv

exec /home/ray/.local/bin/python3.12 $repo/dv/uvm/formal/make_thermo5_round23_c3_variants.py $orig $norm $pert

read_file -top $top -format sverilog -sva -vcs [list $orig $norm $pert $repo/dv/uvm/formal/$top.sv]
create_clock clk -period 10
create_reset rst_n -sense low
sim_run -stable
sim_save_reset

set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 2m
set_fml_var fml_property_time_limit 60s

check_fv -block
report_fv -list > $out/properties.txt
exit
