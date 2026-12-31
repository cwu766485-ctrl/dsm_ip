# Quantify switching on the exact pins whose slews are outside the power table.
proc v21_audit_ramps {folder} {
 set fd [open $folder/check_power.rpt r]
 set cells {};set pins {}
 foreach line [split [read $fd] "\n"] {
  if {[regexp {at pin '([^']+)' of cell '([^']+)'} $line _ pin cell]} {
   lappend cells $cell
   lappend pins $cell/$pin
  }
 }
 close $fd
 if {![llength $pins]} {return}
 set affected [get_cells -quiet [lsort -unique $cells]]
 set affected_pins [get_pins -quiet [lsort -unique $pins]]
 redirect -file $folder/ramp_affected_activity.rpt {
  puts "Listed pins: [llength $pins]; resolved pins: [sizeof_collection $affected_pins]"
  foreach item [get_switching_activity -toggle_rate $affected_pins] {puts $item}
 }
 redirect -file $folder/ramp_affected_cell_power.rpt {report_power -cell_power -nosplit -significant_digits 6 $affected}
}
