read_db pnr/results/rv32_npu_core_cts_tie_fixed.odb
set block [ord::get_db_block]

set z [$block findNet zero_]
if {$z ne "NULL" && $z ne "" && [llength [$z getITerms]] == 0 && [llength [$z getBTerms]] == 0} {
  odb::dbNet_destroy $z
  puts "removed empty net zero_"
}

puts "=== failing instances ==="
set fh [open pnr/reports/pin_access_fail.txt r]
while {[gets $fh line] >= 0} {
  lassign $line iname pname mname
  set inst [$block findInst $iname]
  if {$inst eq "NULL" || $inst eq ""} { puts "$iname not in CTS db"; continue }
  set bb [$inst getBBox]
  puts "$iname $mname/$pname ([$bb xMin],[$bb yMin]) [$inst getOrient] [$inst getPlacementStatus]"
}
close $fh

puts "=== check_placement BEFORE ==="
catch {check_placement -verbose} m1
puts $m1
detailed_placement
puts "=== check_placement AFTER ==="
catch {check_placement -verbose} m2
puts $m2

write_db pnr/results/rv32_npu_core_cts_legal.odb
