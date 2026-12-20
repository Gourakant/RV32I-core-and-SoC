read_db pnr/results/rv32_npu_core_cts_legal.odb
set pad $::env(PAD)
if {$pad > 0} {
  set_placement_padding -global -left $pad -right $pad
  detailed_placement
}
set rc [catch {pin_access {*}$::env(PAOPTS)} msg]
puts "PA_RESULT rc=$rc"
puts "PA_MSG [string range $msg 0 120]"
if {$rc == 0 && $pad > 0} { write_db pnr/results/rv32_npu_core_cts_pad$pad.odb }
