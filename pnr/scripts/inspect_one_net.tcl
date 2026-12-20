set PDK "15nm/NanGate_15nm_OCL_v0.1_2014_06_Apache.A/NanGate_15nm_OCL_v0.1_2014_06_Apache.A"

puts "===== LOAD LIBERTY ====="
read_liberty "$PDK/front_end/timing_power_noise/NLDM/NanGate_15nm_OCL_typical_conditional_nldm.lib"

puts "\n===== LOAD GLOBAL ROUTED DATABASE ====="
read_db pnr/results/rv32_npu_core_global_routed.odb

puts "\n===== INSPECT ONE_ NET ====="
set net [get_nets one_]

if {[llength $net] == 0} {
    puts "ERROR: one_ not found"
} else {
    puts "Net object: $net"

    foreach property {is_power is_ground signal_type sig_type} {
        if {[catch {
            set value [get_property -object_type net $net $property]
            puts "$property = $value"
        } err]} {
            puts "$property unavailable: $err"
        }
    }

    puts "\n===== NET CONNECTIONS ====="
    report_net one_
}

puts "\n===== INSPECTION COMPLETE ====="
exit
