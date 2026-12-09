set_fml_appmode FPV
set formal [file dirname [file normalize [info script]]]
set repo [file dirname [file normalize [info script]]]
# Walk up to the checkout root, so real, verification/uvm/formal and dv/ paths all work.
while {!([file isdirectory $repo/rtl] && [file isdirectory $repo/verification])} {
  if {$repo eq [file dirname $repo]} {error "repository root not found above [info script]"}
  set repo [file dirname $repo]
}
set top thermo5_mash11_core
set files {}
set input [open $repo/filelists/mash11_backend.f]
foreach source [split [read $input] "\n"] {
  if {[string trim $source] ne ""} {lappend files $repo/[string trim $source]}
}
close $input
lappend files $formal/thermo5_v18_mash_companion_check.sv
read_file -top $top -format sverilog -sva -vcs $files
create_clock clk -period 10
create_reset rst_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 60s
check_fv -property $top.companion_check.* -block
report_fv -list > properties.txt
report_fml_engines -list -no_summary > engines.txt
