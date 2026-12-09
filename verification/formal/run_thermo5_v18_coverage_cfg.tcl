set_fml_appmode FPV
set formal [file dirname [file normalize [info script]]]
set repo [file dirname [file normalize [info script]]]
# Walk up to the checkout root, so real, verification/uvm/formal and dv/ paths all work.
while {!([file isdirectory $repo/rtl] && [file isdirectory $repo/verification])} {
  if {$repo eq [file dirname $repo]} {error "repository root not found above [info script]"}
  set repo [file dirname $repo]
}
set top thermo5_axil_cfg_coverage_harness
read_file -top $top -format sverilog -sva -vcs [list \
  $repo/rtl/interface/axi_lite/thermo5_dpd_axi_lite_cfg.sv \
  $formal/thermo5_axil_cfg_coverage_harness.sv \
  $formal/thermo5_v18_coverage_cfg_checks.sv]
create_clock axil_clk -period 20
create_clock core_clk -period 9
create_reset axil_rst_n -sense low
create_reset core_rst_n -sense low
sim_run -stable
sim_save_reset
set_fml_var fml_coi_reduction true
set_fml_var fml_max_time 75s
set scope $top.dut.coverage_cfg_checks
set helpers [list $scope.a_request_implies_busy $scope.a_busy_holds_mailbox \
                  $scope.a_capture_tracks_held_mailbox]
check_fv -property [list $top.a_coeff_read_default_unreachable $top.c_coeff_read_transaction \
  $top.a_write_case_default_unreachable $top.a_line88_tuple_unreachable \
  {*}$helpers] -block
report_fv -list > helpers.txt
report_fml_engines -list -no_summary > helper_engines.txt
set input [open helpers.txt]
set evidence [read $input]
close $input
set promoted [open promoted.txt w]
foreach row [split $evidence "\n"] {
  if {[regexp {\]\s+proven\s+\(non_vacuous\)\s+-\s+(\S+)\s*$} $row match property] &&
      $property in $helpers} {
    fvassume $property
    puts $promoted $property
  }
}
close $promoted
check_fv -property [list $scope.a_mailbox_guard_unreachable $scope.c_mailbox_guard_sampled] -block
report_fv -list > properties.txt
report_fml_engines -list -no_summary > engines.txt
