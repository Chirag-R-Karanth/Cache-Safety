# TUL PYNQ-Z2 rev A.0 board definition, AMD XilinxBoardStore 2022.2.
set_property -dict {PACKAGE_PIN H16 IOSTANDARD LVCMOS33} [get_ports clk_125]
create_clock -name board_125 -period 8.000 [get_ports clk_125]

set_property -dict {PACKAGE_PIN D19 IOSTANDARD LVCMOS33} [get_ports btn0]
set_property -dict {PACKAGE_PIN M20 IOSTANDARD LVCMOS33} [get_ports {sw[0]}]
set_property -dict {PACKAGE_PIN M19 IOSTANDARD LVCMOS33} [get_ports {sw[1]}]
set_property -dict {PACKAGE_PIN R14 IOSTANDARD LVCMOS33} [get_ports {led[0]}]
set_property -dict {PACKAGE_PIN P14 IOSTANDARD LVCMOS33} [get_ports {led[1]}]
set_property -dict {PACKAGE_PIN N16 IOSTANDARD LVCMOS33} [get_ports {led[2]}]
set_property -dict {PACKAGE_PIN M14 IOSTANDARD LVCMOS33} [get_ports {led[3]}]

# Each asynchronous input fans out only to its first synchronizer flop.
# The second flop and the debounce logic remain timed.
set_false_path -from [get_ports {btn0 sw[0] sw[1]}]
# LEDs are local indicators with no external sampling clock.
set_false_path -to [get_ports {led[0] led[1] led[2] led[3]}]
