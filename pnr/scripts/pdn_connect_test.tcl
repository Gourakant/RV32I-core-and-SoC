set PDK "15nm/NanGate_15nm_OCL_v0.1_2014_06_Apache.A/NanGate_15nm_OCL_v0.1_2014_06_Apache.A"
set LIBERTY "$PDK/front_end/timing_power_noise/NLDM/NanGate_15nm_OCL_typical_conditional_nldm.lib"

puts "\n===== READ LIBRARY AND CTS DATABASE ====="
read_liberty $LIBERTY
read_db pnr/results/rv32_npu_core_cts.odb

puts "\n===== ADD VDD CONNECTION ====="
add_global_connection -net VDD -pin_pattern {^VDD$} -power

puts "\n===== ADD VSS CONNECTION ====="
add_global_connection -net VSS -pin_pattern {^VSS$} -ground

puts "\n===== APPLY GLOBAL CONNECTIONS ====="
global_connect

puts "\n===== DEFINE CORE VOLTAGE DOMAIN ====="
set_voltage_domain -name CORE -power VDD -ground VSS

puts "\n===== VERIFY POWER NETS ====="
puts "VDD: [get_full_name [get_nets VDD]]"
puts "VSS: [get_full_name [get_nets VSS]]"

puts "\n===== CONNECTION TEST COMPLETED ====="
exit
