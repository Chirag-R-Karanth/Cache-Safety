# Launch from repository root using vsim -do simulink/cosim/compile_questa.do
set root [pwd]
set f [open [file join $root fpga scripts sources.f] r]
set sources [split [string trim [read $f]] "\n"]
close $f
set out [file join $root build questa_cosim]
file mkdir $out
cd $out
file copy -force [file join $root fpga program workload.mem] .
if {![file exists work]} {vlib work}
foreach src $sources {vlog -sv [file join $root [string trim $src]]}
vlog -sv [file join $root simulink cosim standalone_cosim.sv]
# Load via HDL Verifier's vsimulink command, not ordinary vsim.
