set_fml_appmode FPV
set repo [file normalize [file join [file dirname [info script]] ../../..]]
set sku $::env(THERMO5_BOUNDARY_SKU)
set stream [open $repo/filelists/${sku}_asic.f]
set files {}
foreach source [split [read $stream] "\n"] {
  set source [string trim $source]
  if {[string match {-f *} $source]} {
    set nested [open $repo/[lindex $source 1]]
    foreach item [split [read $nested] "\n"] {
      if {[string trim $item] ne ""} {lappend files $repo/[string trim $item]}
    }
    close $nested
  } elseif {$source ne ""} {lappend files $repo/$source}
}
close $stream
lappend files $repo/verification/uvm/formal/thermo5_v18_boundary_reset_checks.sv
if {$sku eq "mash11"} {lappend files +define+THERMO5_ASIC_MASH11}
read_file -top thermo5_asic_tx_top -format sverilog -sva -vcs $files
create_clock s_axil_aclk -period 20
create_clock s_axis_aclk -period 16
create_clock core_clk -period 9
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 60s
check_fv -property thermo5_asic_tx_top.boundary_reset.* -block
report_fv -list > properties.txt
report_fml_engines -list -no_summary > engines.txt
