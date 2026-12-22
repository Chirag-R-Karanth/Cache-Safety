if {$argc != 1} {error "Supply completed Vivado build directory"}
set out [file normalize [lindex $argv 0]]
open_checkpoint [file join $out routed.dcp]
report_power -file [file join $out estimated-power.rpt]
report_clock_utilization -file [file join $out clocks.rpt]
write_verilog -force -mode timesim -sdf_anno true [file join $out timing_netlist.v]
write_sdf -force [file join $out timing.sdf]
# Export only; this does not execute timing simulation.
