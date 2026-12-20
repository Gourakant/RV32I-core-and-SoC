read_liberty $::env(LIB)
read_db pnr/results/rv32_npu_core_detailed_routed_viafix.odb
read_sdc constraints/rv32_npu_core.sdc
set_propagated_clock [all_clocks]
estimate_parasitics -placement
report_checks -path_delay max -digits 3 -group_path_count 3
report_checks -path_delay min -digits 3
report_worst_slack -max
report_worst_slack -min
report_tns
report_clock_skew
report_design_area
