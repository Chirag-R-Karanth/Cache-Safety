// Two-stage CDC synchronizer followed by consecutive-sample qualification.
module debounce #(
    parameter integer STABLE_CYCLES = 250000
) (
    input  logic clk,
    input  logic async_in,
    output logic stable = 1'b0
);
    localparam integer COUNT_BITS = STABLE_CYCLES < 2 ? 1 : $clog2(STABLE_CYCLES);
    (* ASYNC_REG = "TRUE", SHREG_EXTRACT = "NO" *) logic [1:0] sync = '0;
    logic [COUNT_BITS-1:0] count = '0;

    always_ff @(posedge clk) begin
        sync <= {sync[0], async_in};
        if (sync[1] == stable) begin
            count <= '0;
        end else if (count == COUNT_BITS'(STABLE_CYCLES - 1)) begin
            stable <= sync[1];
            count <= '0;
        end else begin
            count <= count + 1'b1;
        end
    end
endmodule
