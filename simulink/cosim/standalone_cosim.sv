// Production RTL wrapper; debounce shortened exactly as in existing testbench.
module standalone_cosim(
 input wire clk, clock_ready, reset_button,
 input wire [1:0] switches,
 output wire [3:0] led,
 output wire [15:0] events,
 output wire [31:0] retire_pc,data_addr,result,cycles,retired,load_services,load_misses
);
 standalone #(.STABLE_CYCLES(8)) dut(.*);
endmodule
