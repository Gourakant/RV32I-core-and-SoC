set PDK "15nm/NanGate_15nm_OCL_v0.1_2014_06_Apache.A/NanGate_15nm_OCL_v0.1_2014_06_Apache.A"
set LIBERTY "$PDK/front_end/timing_power_noise/NLDM/NanGate_15nm_OCL_typical_conditional_nldm.lib"

set INPUT_DB "pnr/results/rv32_npu_core_cts_tie_fixed.odb"

file mkdir pnr/results
file mkdir pnr/logs
file mkdir pnr/reports

puts "\n===== LOAD LIBRARY ====="
read_liberty $LIBERTY

puts "\n===== LOAD CTS DATABASE ====="
read_db $INPUT_DB

puts "\n===== LOAD SDC ====="
read_sdc constraints/rv32_npu_core.sdc

puts "\n===== SET ROUTING LAYERS ====="
set_routing_layers \
    -signal {MINT1-MINT5} \
    -clock {MINT1-MINT5}

puts "\n===== CHECK PLACEMENT ====="
check_placement -verbose

puts "\n===== START GLOBAL ROUTING ====="
global_route \
    -guide_file pnr/results/rv32_npu_core_global_route_tie_fixed.guide \
    -congestion_report_file pnr/reports/global_route_congestion_tie_fixed.rpt \
    -congestion_iterations 50

puts "\n===== SAVE GLOBAL ROUTING DATABASE ====="
write_db pnr/results/rv32_npu_core_global_routed_tie_fixed.odb

write_def pnr/results/rv32_npu_core_global_routed_tie_fixed.def

puts "\n===== GLOBAL ROUTING COMPLETED ====="
exit
