read_liberty $::env(LIB)
read_db pnr/results/rv32_npu_core_detailed_routed_viafix.odb
filler_placement -prefix FILLER_ {FILL_X16 FILL_X8 FILL_X4 FILL_X2 FILL_X1}
catch {check_placement -verbose} m
puts $m
write_db pnr/results/rv32_npu_core_filled.odb
write_def pnr/results/rv32_npu_core_filled.def
