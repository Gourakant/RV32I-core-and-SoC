# ==========================================================
# RV32I + INT8 NPU Core - Initial Timing Constraints
# Target clock: 100 MHz (10 ns)
# Liberty time unit: 1 ps
# ==========================================================

# Clock: 10 ns = 10000 ps
create_clock -name core_clk -period 10000.0 [get_ports clk]

# Clock characteristics
set_clock_uncertainty 200.0 [get_clocks core_clk]
set_clock_transition 100.0 [get_clocks core_clk]

# External input timing: 2 ns = 2000 ps
set_input_delay 2000.0 -clock core_clk \
    [get_ports {rst imem_rdata* dmem_rdata* npu_a_rdata* npu_b_rdata*}]

# External output timing
set_output_delay 2000.0 -clock core_clk [all_outputs]

# Input transition: 100 ps
set_input_transition 100.0 \
    [get_ports {rst imem_rdata* dmem_rdata* npu_a_rdata* npu_b_rdata*}]

# Output load: 5 fF
set_load 5.0 [all_outputs]
