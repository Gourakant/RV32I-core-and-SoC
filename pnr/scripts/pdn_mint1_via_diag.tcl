set PDK "15nm/NanGate_15nm_OCL_v0.1_2014_06_Apache.A/NanGate_15nm_OCL_v0.1_2014_06_Apache.A"
set LIBERTY "$PDK/front_end/timing_power_noise/NLDM/NanGate_15nm_OCL_typical_conditional_nldm.lib"

read_liberty $LIBERTY
read_db pnr/results/rv32_npu_core_cts.odb

add_global_connection -net VDD -pin_pattern {^VDD$} -power
add_global_connection -net VSS -pin_pattern {^VSS$} -ground
global_connect

set_voltage_domain -name CORE -power VDD -ground VSS

define_pdn_grid -name mint1_test_grid \
    -voltage_domains CORE \
    -starts_with POWER

add_pdn_stripe -grid mint1_test_grid -layer M1 -followpins

add_pdn_stripe -grid mint1_test_grid \
    -layer MINT1 \
    -width 0.20 \
    -pitch 20.0 \
    -spacing 0.20

add_pdn_connect -grid mint1_test_grid \
    -layers {M1 MINT1}

puts "\n===== GENERATE M1 + MINT1 GRID ====="
pdngen -failed_via_report pnr/reports/mint1_failed_vias.rpt

puts "\n===== MINT1 TEST COMPLETED ====="
exit
