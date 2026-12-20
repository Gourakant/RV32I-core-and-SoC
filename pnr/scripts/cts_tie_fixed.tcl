
# ============================================================
# RV32I + INT8 NPU Core
# Clock Tree Synthesis using OpenROAD
# NanGate 15nm OCL
# ============================================================

set PDK "15nm/NanGate_15nm_OCL_v0.1_2014_06_Apache.A/NanGate_15nm_OCL_v0.1_2014_06_Apache.A"

set LIBERTY "$PDK/front_end/timing_power_noise/NLDM/NanGate_15nm_OCL_typical_conditional_nldm.lib"

set INPUT_DB "pnr/results/rv32_npu_core_placed_tie_fixed.odb"

file mkdir pnr/results
file mkdir pnr/logs

puts "\n===== 1. READ LIBERTY ====="
read_liberty $LIBERTY

puts "\n===== 2. LOAD DETAILED PLACEMENT DATABASE ====="
read_db $INPUT_DB

puts "\n===== 3. READ TIMING CONSTRAINTS ====="
read_sdc constraints/rv32_npu_core.sdc

puts "\n===== 4. SET CLOCK WIRE RC ====="
set_wire_rc -clock -layer MINT2

puts "\n===== 5. PERFORM CLOCK TREE SYNTHESIS ====="
clock_tree_synthesis \
    -buf_list {CLKBUF_X1 CLKBUF_X2 CLKBUF_X4 CLKBUF_X8 CLKBUF_X12 CLKBUF_X16}

puts "\n===== 6. REPAIR CLOCK NETS ====="
repair_clock_nets

puts "\n===== 7. LEGALIZE CTS BUFFERS ====="
detailed_placement

puts "\n===== 8. CHECK PLACEMENT ====="
check_placement -verbose

puts "\n===== 9. ENABLE PROPAGATED CLOCKS ====="
set_propagated_clock [all_clocks]

puts "\n===== 10. ESTIMATE PARASITICS ====="
estimate_parasitics -placement

puts "\n===== 11. REPORT POST-CTS TIMING ====="
report_checks -path_delay max

puts "\n===== 12. SAVE POST-CTS DATABASE ====="
write_db pnr/results/rv32_npu_core_cts_tie_fixed.odb

puts "\n===== 13. EXPORT POST-CTS DEF ====="
write_def pnr/results/rv32_npu_core_cts_tie_fixed.def

puts "\n===== CTS COMPLETED ====="
exit
