read_liberty $::env(LIB)
read_db pnr/results/rv32_npu_core_detailed_routed_viafix.odb
read_sdc constraints/rv32_npu_core.sdc
set_propagated_clock [all_clocks]
estimate_parasitics -placement
puts "--- as constrained"
report_worst_slack -min
report_tns -min
set_clock_uncertainty -hold 0 [get_clocks core_clk]
puts "--- hold uncertainty = 0"
report_worst_slack -min
report_tns -min
