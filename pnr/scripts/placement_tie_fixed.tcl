# ============================================================
# RV32I + INT8 NPU Core
# OpenROAD Standard-Cell Placement
# ============================================================

set PDK "15nm/NanGate_15nm_OCL_v0.1_2014_06_Apache.A/NanGate_15nm_OCL_v0.1_2014_06_Apache.A"

set LIBERTY "$PDK/front_end/timing_power_noise/NLDM/NanGate_15nm_OCL_typical_conditional_nldm.lib"

set INPUT_DB "pnr/results/rv32_npu_core_floorplan_tie_fixed.odb"

file mkdir pnr/results
file mkdir pnr/logs

puts "\n===== 1. READ LIBERTY ====="
read_liberty $LIBERTY

puts "\n===== 2. LOAD FLOORPLAN DATABASE ====="
read_db $INPUT_DB

puts "\n===== 3. READ TIMING CONSTRAINTS ====="
read_sdc constraints/rv32_npu_core.sdc

puts "\n===== 4. PLACE I/O PINS ====="
place_pins -hor_layers MINT1 -ver_layers MINT2

puts "\n===== 5. GLOBAL PLACEMENT ====="
global_placement -density 0.40

puts "\n===== 6. DETAILED PLACEMENT ====="
detailed_placement

puts "\n===== 7. CHECK PLACEMENT ====="
check_placement -verbose

puts "\n===== 8. REPORT DESIGN AREA ====="
report_design_area

puts "\n===== 9. SAVE PLACED DATABASE ====="
write_db pnr/results/rv32_npu_core_placed_tie_fixed.odb

puts "\n===== 10. EXPORT PLACED DEF ====="
write_def pnr/results/rv32_npu_core_placed_tie_fixed.def

puts "\n===== PLACEMENT SCRIPT COMPLETED ====="
exit
