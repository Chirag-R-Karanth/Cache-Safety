module pynq_z2_top (
    input  wire clk_125,
    input  wire btn0,
    input  wire [1:0] sw,
    output wire [3:0] led
);
    wire feedback, feedback_buf, clk_unbuffered, clk, locked;
    (* ASYNC_REG = "TRUE", SHREG_EXTRACT = "NO" *) reg [1:0] lock_sync = 2'b00;

    // 125 MHz * 8 / 40 = 25 MHz. Use a continuous global clock for core and ILA.
    MMCME2_BASE #(
        .CLKIN1_PERIOD(8.0), .CLKFBOUT_MULT_F(8.0),
        .DIVCLK_DIVIDE(1), .CLKOUT0_DIVIDE_F(40.0)
    ) clock_mmcm (
        .CLKIN1(clk_125), .CLKFBIN(feedback_buf), .CLKFBOUT(feedback),
        .CLKOUT0(clk_unbuffered), .LOCKED(locked), .RST(1'b0), .PWRDWN(1'b0)
    );
    BUFG feedback_buffer (.I(feedback), .O(feedback_buf));
    BUFG clock_buffer (.I(clk_unbuffered), .O(clk));

    // Assert reset on loss of lock even if the generated clock stops.
    always @(posedge clk or negedge locked)
        if (!locked)
            lock_sync <= 2'b00;
        else
            lock_sync <= {lock_sync[0], 1'b1};

    wire [15:0] events;
    wire [31:0] retire_pc, data_addr, result, cycles, retired, load_services, load_misses;

    standalone system (
        .clk(clk), .clock_ready(lock_sync[1]), .reset_button(btn0), .switches(sw),
        .led(led), .events(events), .retire_pc(retire_pc), .data_addr(data_addr),
        .result(result), .cycles(cycles), .retired(retired),
        .load_services(load_services), .load_misses(load_misses)
    );

    standalone_ila diagnostics (
        .clk(clk), .probe0(events), .probe1(retire_pc), .probe2(data_addr),
        .probe3(result), .probe4(cycles), .probe5(retired),
        .probe6(load_services), .probe7(load_misses), .probe8(led)
    );
endmodule
