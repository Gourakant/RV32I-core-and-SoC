read_liberty $::env(LIB)
read_db pnr/results/rv32_npu_core_filled.odb
add_global_connection -net VDD -pin_pattern {^VDD$} -power
add_global_connection -net VSS -pin_pattern {^VSS$} -ground
global_connect
set_voltage_domain -name CORE -power VDD -ground VSS
define_pdn_grid -name m1_grid -voltage_domains CORE -starts_with POWER
add_pdn_stripe -grid m1_grid -layer M1 -followpins
pdngen
set b [ord::get_db_block]
foreach n {VDD VSS} {
  set net [$b findNet $n]
  puts "PDN_CHECK $n iterms=[llength [$net getITerms]] swires=[llength [$net getSWires]]"
}
write_db pnr/results/rv32_npu_core_powered.odb
write_def pnr/results/rv32_npu_core_powered.def
