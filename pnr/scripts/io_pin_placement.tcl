# RV32I + INT8 NPU Core
# I/O Pin Placement Visualization

set PDK "15nm/NanGate_15nm_OCL_v0.1_2014_06_Apache.A/NanGate_15nm_OCL_v0.1_2014_06_Apache.A"

set LIBERTY "$PDK/front_end/timing_power_noise/NLDM/NanGate_15nm_OCL_typical_conditional_nldm.lib"

puts "\n===== READ LIBERTY ====="
read_liberty $LIBERTY

puts "\n===== LOAD FLOORPLAN DATABASE ====="
read_db pnr/results/rv32_npu_core_floorplan.odb

puts "\n===== READ SDC ====="
read_sdc constraints/rv32_npu_core.sdc

puts "\n===== PLACE I/O PINS ====="
place_pins -hor_layers MINT1 -ver_layers MINT2

puts "\n===== SAVE I/O PIN PLACEMENT ====="
write_db pnr/results/rv32_npu_core_io_placed.odb
write_def pnr/results/rv32_npu_core_io_placed.def

puts "\n===== I/O PIN PLACEMENT COMPLETED ====="
exit
