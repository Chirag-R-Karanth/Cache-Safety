`timescale 1ns/1ps
module tb_standalone;
    logic clk = 0;
    always #20 clk = ~clk;
    logic clock_ready = 0, button = 0;
    logic [1:0] switches = 0;
    logic [3:0] led;
    logic [15:0] events;
    logic [31:0] retire_pc, data_addr, result, cycles, retired, load_services, load_misses;
    logic refill_seen, squash_seen;

    standalone #(.STABLE_CYCLES(8)) dut (
        .clk(clk), .clock_ready(clock_ready), .reset_button(button),
        .switches(switches), .led(led), .events(events),
        .retire_pc(retire_pc), .data_addr(data_addr), .result(result),
        .cycles(cycles), .retired(retired),
        .load_services(load_services), .load_misses(load_misses)
    );

    always @(posedge clk) begin
        if (!events[8]) begin
            refill_seen <= 0;
            squash_seen <= 0;
        end else begin
            refill_seen <= refill_seen || events[2];
            squash_seen <= squash_seen || events[4];
            if (events[7]) $fatal(1, "processor trapped");
            if (dut.d_valid && data_addr > 32'hfff) $fatal(1, "unexpected address %h", data_addr);
        end
    end

    task automatic check_run(input logic [1:0] mode);
        logic [31:0] frozen_cycles;
        wait (events[9]);
        @(negedge clk);
        if (events[11:10] !== mode) $fatal(1, "wrong mitigation mode");
        if (result !== 32'h00013be1 || dut.dmem.words[63] !== result)
            $fatal(1, "unexpected workload result %h", result);
        if (led !== 4'b0111 || !refill_seen || !squash_seen)
            $fatal(1, "missing processor/cache diagnostics: leds=%h", led);
        if (retired == 0 || cycles <= retired || load_services < 10 || load_misses != 2)
            $fatal(1, "invalid counters: cycles=%d retired=%d services=%d misses=%d",
                   cycles, retired, load_services, load_misses);
        $display("SIM mode=%0d cycles=%0d retired=%0d load_services=%0d load_misses=%0d result=%08h led=%h",
                 mode, cycles, retired, load_services, load_misses, result, led);
        frozen_cycles = cycles;
        repeat (20) @(negedge clk);
        if (cycles !== frozen_cycles) $fatal(1, "measurement did not freeze");
    endtask

    initial begin
        repeat (3) @(negedge clk);
        clock_ready = 1;
        check_run(0);
        for (int mode = 1; mode < 4; mode++) begin
            button = 1;
            repeat (3) @(negedge clk);
            button = 0;
            repeat (10) @(negedge clk);
            if (events[9] !== 1) $fatal(1, "button glitch reset the design");
            switches = 2'(mode);
            repeat (12) @(negedge clk);
            if (events[11:10] !== 2'(mode - 1)) $fatal(1, "mode changed mid-run");
            button = 1;
            repeat (12) @(negedge clk);
            if (events[8] !== 0 || events[9] !== 0 || led !== 0)
                $fatal(1, "reset did not clear state");
            button = 0;
            check_run(2'(mode));
        end
        clock_ready = 0;
        repeat (3) @(negedge clk);
        if (events[9:8] !== 2'b00 || led !== 0) $fatal(1, "clock loss did not reset");
        clock_ready = 1;
        check_run(3);
        $display("PASS tb_standalone (four mitigation modes)");
        $finish;
    end

    initial #300000 $fatal(1, "timeout");
endmodule
