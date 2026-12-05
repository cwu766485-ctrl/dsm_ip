set top thermo5_asic_tx_top
set_app_var target_library [list $::env(DSM_DFT_DB)]
set_app_var link_library [list * $::env(DSM_DFT_DB) $::env(DSM_DFT_MIN_DB)]
set_min_library $::env(DSM_DFT_DB) -min_version $::env(DSM_DFT_MIN_DB)
set_app_var verilogout_no_tri true
set_host_options -max_cores 4
read_ddc $::env(DSM_DFT_SCAN_DDC)
current_design $top
if {![link]} {exit 2}
set cell [get_cells g_product_u_core/u_frontend/g_memory_dpd_u_memory_dpd/g_lane_11__u_dpd/U11634]
if {[sizeof_collection $cell] != 1 || [get_attribute $cell ref_name] ne "INVD0BWP7T40P140"} {exit 3}
set lib [get_lib_cells [get_attribute [get_libs *ssg0p81vm40c] name]/INVD1BWP7T40P140]
if {[sizeof_collection $lib] != 1} {exit 5}
if {![change_link $cell [get_object_name $lib]]} {exit 6}
if {[get_attribute $cell ref_name] ne "INVD1BWP7T40P140"} {exit 4}
dft_drc -verbose > post_dft.rpt
report_scan_path -view existing_dft -chain all > scan_chains.rpt
report_scan_path -view existing_dft -cell all > scan_cells.rpt
report_dft_signal -view existing_dft > dft_signals.rpt
report_area > scan_area.rpt
check_design > scan_check_design.rpt
write -format verilog -hierarchy -output scan.v
write -format ddc -hierarchy -output scan.ddc
write_sdc scan_functional.sdc
write_test_protocol -output scan.spf
puts "THERMO5_SCAN_SIZE_EXPORT_COMPLETE"
exit
