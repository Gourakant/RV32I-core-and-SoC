read_db $::env(IN)
set tech [ord::get_db_tech]
set u [$tech getDbUnitsPerMicron]
set m1 [$tech findLayer M1]
set v1 [$tech findLayer V1]
set mi1 [$tech findLayer MINT1]
set c [expr {int(round(0.014*$u))}]
foreach {name hl} {V1_BAR_L 0.046 V1_BAR_S 0.028} {
  if {[$tech findVia $name] ne "NULL"} { continue }
  set l [expr {int(round($hl*$u))}]
  set via [odb::dbTechVia_create $tech $name]
  odb::dbBox_create $via $m1  -$c -$l $c $l
  odb::dbBox_create $via $v1  -$c -$c $c $c
  odb::dbBox_create $via $mi1 -$l -$c $l $c
  catch {$via setBottomLayer $m1}
  catch {$via setTopLayer $mi1}
  puts "added via $name"
}
write_db $::env(OUT)
set rc [catch {pin_access} msg]
puts "PA_RESULT rc=$rc"
puts "PA_MSG [string range $msg 0 120]"
