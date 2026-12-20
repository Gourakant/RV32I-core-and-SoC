set PDK "15nm/NanGate_15nm_OCL_v0.1_2014_06_Apache.A/NanGate_15nm_OCL_v0.1_2014_06_Apache.A"
set LIBERTY "$PDK/front_end/timing_power_noise/NLDM/NanGate_15nm_OCL_typical_conditional_nldm.lib"

set INPUT_DB "pnr/results/rv32_npu_core_global_routed_tie_fixed_clean.odb"

file mkdir pnr/results
file mkdir pnr/logs
file mkdir pnr/reports

puts "\n===== LOAD LIBRARY ====="
read_liberty $LIBERTY

puts "\n===== LOAD GLOBAL-ROUTED DATABASE ====="
read_db $INPUT_DB

puts "\n===== LOAD SDC ====="
read_sdc constraints/rv32_npu_core.sdc

puts "\n===== SET ROUTING LAYERS ====="
set_routing_layers -signal {MINT1-MINT5} -clock {MINT1-MINT5}

puts "\n===== START DETAILED ROUTING ====="
detailed_route \
    -output_drc pnr/reports/detailed_route_drc_tie_fixed.rpt \
    -output_guide_coverage pnr/reports/guide_coverage_tie_fixed.rpt \
    -drc_report_iter_step 5 \
    -verbose 1

puts "\n===== SAVE DETAILED-ROUTED DATABASE ====="
write_db pnr/results/rv32_npu_core_detailed_routed_tie_fixed.odb
write_def pnr/results/rv32_npu_core_detailed_routed_tie_fixed.def

puts "\n===== DETAILED ROUTING COMPLETED ====="
exit
