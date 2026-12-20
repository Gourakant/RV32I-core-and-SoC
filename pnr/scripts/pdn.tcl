# ==========================================
# RV32_NPU_CORE - Preliminary PDN Generation
# NanGate 15nm OCL
# ==========================================

set PDK "15nm/NanGate_15nm_OCL_v0.1_2014_06_Apache.A/NanGate_15nm_OCL_v0.1_2014_06_Apache.A"

set LIBERTY "$PDK/front_end/timing_power_noise/NLDM/NanGate_15nm_OCL_typical_conditional_nldm.lib"

set INPUT_DB "pnr/results/rv32_npu_core_cts.odb"

file mkdir pnr/results
file mkdir pnr/logs

puts "\n===== 1. READ LIBRARY AND CTS DATABASE ====="

read_liberty $LIBERTY
read_db $INPUT_DB

puts "\n===== 2. CONNECT STANDARD CELL POWER PINS ====="

add_global_connection \
    -net VDD \
    -pin_pattern {^VDD$} \
    -power

add_global_connection \
    -net VSS \
    -pin_pattern {^VSS$} \
    -ground

global_connect

puts "\n===== 3. DEFINE VOLTAGE DOMAIN ====="

set_voltage_domain \
    -name CORE \
    -power VDD \
    -ground VSS

puts "\n===== 4. DEFINE PDN GRID ====="

define_pdn_grid \
    -name core_grid \
    -voltage_domains CORE

puts "\n===== 5. CREATE M1 FOLLOWPIN RAILS ====="

add_pdn_stripe \
    -grid core_grid \
    -layer M1 \
    -followpins \
    -starts_with POWER

puts "\n===== 6. CREATE MINT1 POWER STRAPS ====="

add_pdn_stripe \
    -grid core_grid \
    -layer MINT1 \
    -width 0.20 \
    -pitch 20.0 \
    -spacing 0.20 \
    -starts_with POWER

puts "\n===== 7. CREATE MINT2 POWER STRAPS ====="

add_pdn_stripe \
    -grid core_grid \
    -layer MINT2 \
    -width 0.20 \
    -pitch 20.0 \
    -spacing 0.20 \
    -starts_with POWER

puts "\n===== 8. CONNECT M1 TO MINT1 ====="

add_pdn_connect \
    -grid core_grid \
    -layers {M1 MINT1}

puts "\n===== 9. CONNECT MINT1 TO MINT2 ====="

add_pdn_connect \
    -grid core_grid \
    -layers {MINT1 MINT2}

puts "\n===== 10. GENERATE POWER GRID ====="

pdngen -verbose

puts "\n===== 11. CHECK VDD POWER GRID ====="

check_power_grid -net VDD -dont_require_terminals

puts "\n===== 12. CHECK VSS POWER GRID ====="

check_power_grid -net VSS -dont_require_terminals

puts "\n===== 13. SAVE PDN DATABASE ====="

write_db pnr/results/rv32_npu_core_pdn.odb
write_def pnr/results/rv32_npu_core_pdn.def

puts "\n===== PDN SCRIPT COMPLETED ====="

exit
