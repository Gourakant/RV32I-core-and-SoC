# ============================================================
# RV32I + INT8 NPU Core
# OpenROAD Initial Floorplanning
# Technology: NanGate 15nm OCL
# ============================================================

set PDK "15nm/NanGate_15nm_OCL_v0.1_2014_06_Apache.A/NanGate_15nm_OCL_v0.1_2014_06_Apache.A"

set LIBERTY "$PDK/front_end/timing_power_noise/NLDM/NanGate_15nm_OCL_typical_conditional_nldm.lib"
set TECH_LEF "pnr/tech/NanGate_15nm_OCL.tech.experimental.lef"
set MACRO_LEF "pnr/tech/NanGate_15nm_OCL.macro.lef"

set NETLIST "synthesis/tie_fix/rv32_npu_core_tie_fixed.v"
set SDC "constraints/rv32_npu_core.sdc"

# Output directories
file mkdir pnr/results
file mkdir pnr/logs

puts "\n===== 1. READ LIBERTY ====="
read_liberty $LIBERTY

puts "\n===== 2. READ TECHNOLOGY LEF ====="
read_lef $TECH_LEF

puts "\n===== 3. READ STANDARD-CELL LEF ====="
read_lef $MACRO_LEF

puts "\n===== 4. READ MAPPED NETLIST ====="
read_verilog $NETLIST

puts "\n===== 5. LINK DESIGN ====="
link_design rv32_npu_core

puts "\n===== 6. READ TIMING CONSTRAINTS ====="
read_sdc $SDC

puts "\n===== 7. INITIALIZE FLOORPLAN ====="
initialize_floorplan \
    -utilization 40 \
    -aspect_ratio 1 \
    -core_space 2 \
    -site NanGate_15nm_OCL

puts "\n===== 8. GENERATE ROUTING TRACKS ====="
make_tracks

puts "\n===== 9. REPORT DESIGN AREA ====="
report_design_area

puts "\n===== 10. SAVE FLOORPLAN DATABASE ====="
write_db pnr/results/rv32_npu_core_floorplan_tie_fixed.odb

puts "\n===== 11. EXPORT FLOORPLAN DEF ====="
write_def pnr/results/rv32_npu_core_floorplan_tie_fixed.def

puts "\n===== FLOORPLAN SCRIPT COMPLETED ====="
exit
