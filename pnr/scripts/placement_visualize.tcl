set PDK "15nm/NanGate_15nm_OCL_v0.1_2014_06_Apache.A/NanGate_15nm_OCL_v0.1_2014_06_Apache.A"

set LIBERTY "$PDK/front_end/timing_power_noise/NLDM/NanGate_15nm_OCL_typical_conditional_nldm.lib"

read_liberty $LIBERTY
read_db pnr/results/rv32_npu_core_floorplan.odb
read_sdc constraints/rv32_npu_core.sdc

puts "\n===== I/O PIN PLACEMENT ====="
place_pins -hor_layers MINT1 -ver_layers MINT2

puts "\n===== GLOBAL PLACEMENT ====="
global_placement -density 0.40

write_db pnr/results/rv32_npu_core_global.odb
write_def pnr/results/rv32_npu_core_global.def

puts "\n===== DETAILED PLACEMENT ====="
detailed_placement

check_placement -verbose

write_db pnr/results/rv32_npu_core_detailed.odb
write_def pnr/results/rv32_npu_core_detailed.def

puts "\n===== BOTH PLACEMENT DATABASES SAVED ====="
exit
