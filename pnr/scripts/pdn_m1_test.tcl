set PDK "15nm/NanGate_15nm_OCL_v0.1_2014_06_Apache.A/NanGate_15nm_OCL_v0.1_2014_06_Apache.A"

set LIBERTY "$PDK/front_end/timing_power_noise/NLDM/NanGate_15nm_OCL_typical_conditional_nldm.lib"

puts "\n===== LOAD CTS DATABASE ====="
read_liberty $LIBERTY
read_db pnr/results/rv32_npu_core_cts.odb

puts "\n===== CONNECT POWER PINS ====="
add_global_connection -net VDD -pin_pattern {^VDD$} -power
add_global_connection -net VSS -pin_pattern {^VSS$} -ground
global_connect

puts "\n===== DEFINE VOLTAGE DOMAIN ====="
set_voltage_domain -name CORE -power VDD -ground VSS

puts "\n===== DEFINE M1-ONLY GRID ====="
define_pdn_grid -name m1_test_grid \
    -voltage_domains CORE \
    -starts_with POWER

puts "\n===== ADD M1 FOLLOWPIN RAILS ====="
add_pdn_stripe -grid m1_test_grid -layer M1 -followpins

puts "\n===== GENERATE M1-ONLY GRID ====="
pdngen

puts "\n===== M1 TEST COMPLETED ====="
exit
