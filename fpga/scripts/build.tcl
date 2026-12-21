# Run from the checkout with vivado -mode batch -source fpga/scripts/build.tcl.
set root [file normalize [file join [file dirname [info script]] ../..]]
if {$argc > 1} { error "Usage: build.tcl ?new-output-directory?" }
set output [file join $root build pynq-z2]
if {$argc == 1} { set output [file normalize [lindex $argv 0]] }
if {[file exists $output]} { error "Build directory already exists: $output" }
file mkdir $output

set part xc7z020clg400-1
create_project standalone [file join $output project] -part $part
set_property target_language Verilog [current_project]

set listing [open [file join $root fpga scripts sources.f] r]
foreach file [split [string trim [read $listing]] "\n"] {
    add_files -norecurse [file join $root $file]
}
close $listing
add_files -norecurse [list [file join $root fpga rtl pynq_z2_top.sv] \
                          [file join $root fpga program workload.mem]]
add_files -fileset constrs_1 -norecurse [file join $root fpga constraints pynq_z2.xdc]
set_property top pynq_z2_top [current_fileset]
set_property STEPS.SYNTH_DESIGN.ARGS.FLATTEN_HIERARCHY none [get_runs synth_1]

create_ip -name ila -vendor xilinx.com -library ip -module_name standalone_ila
set ila [get_ips standalone_ila]
set params [list CONFIG.C_NUM_OF_PROBES 9 CONFIG.C_DATA_DEPTH 1024]
foreach {index width} {0 16 1 32 2 32 3 32 4 32 5 32 6 32 7 32 8 4} {
    lappend params CONFIG.C_PROBE${index}_WIDTH $width
}
set_property -dict $params $ila
generate_target all $ila
update_compile_order -fileset sources_1

proc run_stage {run args} {
    launch_runs $run {*}$args
    wait_on_run $run
    set status [get_property STATUS [get_runs $run]]
    if {![string match "*Complete*" $status]} { error "$run failed: $status" }
}

run_stage synth_1
open_run synth_1
report_utilization -hierarchical -file [file join $output synthesis-utilization.rpt]
foreach memory {imem dmem} {
    set blocks [get_cells -hierarchical -filter "REF_NAME =~ RAMB* && NAME =~ */$memory/*"]
    if {[llength $blocks] == 0} { error "No dedicated block RAM inferred for $memory" }
}
close_design

run_stage impl_1 -to_step route_design
open_run impl_1
report_utilization -hierarchical -file [file join $output utilization.rpt]
report_route_status -file [file join $output route-status.rpt]
report_timing_summary -delay_type min_max -report_unconstrained -check_timing_verbose \
    -file [file join $output timing.rpt]
report_drc -name standalone_drc -file [file join $output drc.rpt]
write_checkpoint [file join $output routed.dcp]

set failures {}
foreach violation [get_drc_violations -name standalone_drc] {
    set severity [string tolower [get_property SEVERITY $violation]]
    if {$severity in {"error" "critical warning"}} {
        lappend failures $violation
    }
}
if {[llength $failures]} { error "Post-route DRC failed: $failures" }

set summary [open [file join $output validation.txt] w]
puts $summary "Vivado [version -short]\nPart $part"
set timing_failed 0
foreach type {max min} {
    set path [get_timing_paths -delay_type $type -max_paths 1]
    if {[llength $path] == 0} {
        puts $summary "$type slack unavailable"
        set timing_failed 1
    } else {
        set slack [get_property SLACK $path]
        puts $summary "$type slack (ns) = $slack"
        if {![string is double -strict $slack] || $slack < 0} { set timing_failed 1 }
    }
}
close $summary
if {$timing_failed} { error "Timing failed. See [file join $output timing.rpt]" }

write_debug_probes [file join $output standalone.ltx]
write_bitstream [file join $output standalone.bit]
puts "Generated standalone.bit and standalone.ltx in $output"
