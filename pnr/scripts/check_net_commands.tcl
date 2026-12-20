puts "===== PROPERTY COMMAND HELP ====="
help get_property

puts "\n===== NET COMMAND HELP ====="
help get_nets

puts "\n===== REPORT NET HELP ====="
help report_net

puts "\n===== NET INSPECTION ====="
set net [get_nets one_]

puts "Net: $net"

if {[llength $net] > 0} {
    foreach property {signal_type sig_type is_power is_ground} {
        if {![catch {
            puts "$property = [get_property $net $property]"
        } result]} {
            puts $result
        } else {
            puts "$property: unavailable ($result)"
        }
    }
}

exit
