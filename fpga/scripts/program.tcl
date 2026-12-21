# Usage: vivado -mode batch -source fpga/scripts/program.tcl -tclargs BUILD_DIR ?TARGET_GLOB?
if {$argc < 1 || $argc > 2} { error "Usage: program.tcl BUILD_DIR ?TARGET_GLOB?" }
set output [file normalize [lindex $argv 0]]
set bit [file join $output standalone.bit]
set ltx [file join $output standalone.ltx]
foreach artifact [list $bit $ltx] {
    if {![file isfile $artifact] || [file size $artifact] == 0} { error "Missing $artifact" }
}
set selector *
if {$argc == 2} { set selector [lindex $argv 1] }

open_hw_manager
connect_hw_server
set targets [get_hw_targets -quiet $selector]
if {[llength $targets] != 1} {
    error "Expected one JTAG target. Available: [get_hw_targets -quiet]"
}
set target [lindex $targets 0]
# The debug clock is 25 MHz. Keep JTAG TCK below one quarter of it.
set_property PARAM.FREQUENCY 6000000 $target
open_hw_target $target
set devices [get_hw_devices -quiet xc7z020*]
if {[llength $devices] != 1} { error "Expected one XC7Z020 on the selected target" }
set device [lindex $devices 0]
current_hw_device $device
set_property PROGRAM.FILE $bit $device
set_property PROBES.FILE $ltx $device
program_hw_devices $device
refresh_hw_device $device
if {[llength [get_hw_ilas -quiet -of_objects $device]] != 1} {
    error "Programmed device did not expose the expected ILA"
}
puts "Programmed $device with $bit"
close_hw_manager
