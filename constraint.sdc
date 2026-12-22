create_clock -name clk -period 10.0 [get_ports clk]
set_input_delay 1.0 -clock clk [get_ports {req_tag* tag0* tag1* valid0 valid1}]
set_output_delay 1.0 -clock clk [get_ports {hit way_hit*}]
