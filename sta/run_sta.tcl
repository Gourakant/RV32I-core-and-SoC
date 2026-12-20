# ==========================================================
# RV32I + INT8 NPU Core - Initial STA
# ==========================================================

read_liberty $::env(LIBERTY)
read_verilog synthesis/netlist/rv32_npu_core_mapped_checked.v
link_design rv32_npu_core
read_sdc constraints/rv32_npu_core.sdc

puts "\n===== WORST REGISTER-TO-REGISTER PATH ====="

report_checks \
    -from [all_registers -clock_pins] \
    -to [all_registers -data_pins] \
    -path_delay max \
    -format full_clock_expanded \
    -fields {slew cap input_pin net fanout} \
    -group_path_count 5 \
    -digits 4

puts "\n===== WORST INPUT-TO-REGISTER PATH ====="

report_checks \
    -from [all_inputs] \
    -to [all_registers -data_pins] \
    -path_delay max \
    -format full_clock_expanded \
    -group_path_count 3 \
    -digits 4

puts "\n===== TIMING SUMMARY ====="

report_worst_slack -max
report_tns

exit
