# Read-only XPM Gray pointer inventory across synthesis, placement and routing.
# Usage: vivado -mode batch -source <this-file> -tclargs <synth.dcp> <placed.dcp> <routed.dcp> <out.tsv>
if {[llength $argv] != 4} {error "usage: <synth.dcp> <placed.dcp> <routed.dcp> <out.tsv>"}
set output [file normalize [lindex $argv 3]]
if {[file exists $output]} {error "refusing to overwrite inventory: $output"}
set fd [open $output w]
puts $fd "checkpoint\tgray_source_instance\tsource_cell_count\tfirst_stage_cell_count\tall_gray_named_cells"
foreach checkpoint [lrange $argv 0 2] {
  set checkpoint [file normalize $checkpoint]
  if {![file isfile $checkpoint]} {error "checkpoint not found: $checkpoint"}
  open_checkpoint $checkpoint
  set srcs [get_cells -hier -filter {NAME =~ *src_gray_ff_reg*}]
  set dsts [get_cells -hier -filter {NAME =~ *dest_graysync_ff_reg*}]
  set insts {}
  foreach c $srcs {
    set n [get_property NAME $c]
    regsub {/src_gray_ff_reg.*$} $n "" inst
    if {$inst eq $n} {error "cannot identify source group from $n"}
    if {[lsearch -exact $insts $inst] < 0} {lappend insts $inst}
  }
  foreach inst [lsort $insts] {
    set source_group [get_cells -hier -filter "NAME =~ ${inst}/src_gray_ff_reg*"]
    set first_stage {}
    foreach c $dsts {
      set n [get_property NAME $c]
      if {[string match "${inst}/dest_graysync_ff_reg*" $n] &&
          [regexp {dest_graysync_ff_reg\[0\]($|\[)} $n]} {lappend first_stage $c}
    }
    set all_named [get_cells -hier -filter "NAME =~ *[file tail $inst]*"]
    set names {}
    foreach c $all_named {lappend names [get_property NAME $c]}
    puts $fd "$checkpoint\t$inst\t[llength $source_group]\t[llength $first_stage]\t[join $names ,]"
    puts "GRAY_INVENTORY checkpoint=[file tail $checkpoint] instance=$inst source_cells=[llength $source_group] first_stage_cells=[llength $first_stage]"
  }
  puts "GRAY_INVENTORY checkpoint=[file tail $checkpoint] total_source_groups=[llength $insts] total_source_cells=[llength $srcs] total_first_stage_cells=[llength $dsts]"
  close_design -quiet
}
close $fd
puts "GRAY_INVENTORY_COMPLETE output=$output"
exit
