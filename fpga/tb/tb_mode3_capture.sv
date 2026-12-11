`timescale 1ns/1ps
// Independent Mode 3 (disable speculative fill + serialize branch) diagnostic.
// This testbench does not emulate a physical PYNQ-Z2 ILA.
module tb_mode3_capture;
    logic clk = 1'b0;
    always #20 clk = ~clk; // 25 MHz
    logic clock_ready = 1'b0;
    logic reset_button = 1'b0;
    logic [1:0] switches = 2'b11;
    wire [3:0] led;
    wire [15:0] events;
    wire [31:0] retire_pc, data_addr, result;
    wire [31:0] cycles, retired, load_services, load_misses;
    integer csv_fd, sample_no = 0, post_done = 0;
    reg [1023:0] csv_path, vcd_path;
    reg seen_completion = 0;
    reg seen_squash = 0, seen_refill = 0;

    standalone #(.STABLE_CYCLES(8)) dut (
        .clk(clk), .clock_ready(clock_ready), .reset_button(reset_button),
        .switches(switches), .led(led), .events(events),
        .retire_pc(retire_pc), .data_addr(data_addr), .result(result),
        .cycles(cycles), .retired(retired),
        .load_services(load_services), .load_misses(load_misses)
    );

    initial begin
        if (!$value$plusargs("csv=%s", csv_path)) csv_path = "mode3.csv";
        if (!$value$plusargs("vcd=%s", vcd_path)) vcd_path = "mode3.vcd";
        csv_fd = $fopen(csv_path, "w");
        if (!csv_fd) $fatal(1, "Cannot write Mode 3 CSV");
        $fdisplay(csv_fd, "sample,time_ns,events_hex,retire_pc_hex,data_addr_hex,result_hex,cycles,retired,load_services,load_misses,led_hex");
        $dumpfile(vcd_path);
        $dumpvars(0, tb_mode3_capture);
        repeat (3) @(negedge clk);
        clock_ready = 1'b1;
    end

    // Sample after posedge nonblocking updates; time_ns uses testbench timescale.
    always @(negedge clk) begin
        if (clock_ready) begin
            $fdisplay(csv_fd, "%0d,%0t,%04h,%08h,%08h,%08h,%0d,%0d,%0d,%0d,%01h",
                sample_no, $time, events, retire_pc, data_addr, result,
                cycles, retired, load_services, load_misses, led);
            sample_no = sample_no + 1;
            if (events[8]) begin
                if (events[7]) $fatal(1, "Mode 3 trapped");
                seen_squash = seen_squash || events[4];
                seen_refill = seen_refill || events[2];
            end
            if (events[9]) begin
                if (!seen_completion) begin
                    seen_completion = 1;
                    if (events[11:10] !== 2'b11) $fatal(1, "Wrong mode");
                    if (result !== 32'h00013be1 || led !== 4'h7)
                        $fatal(1, "Bad result/LED: %h, %h", result, led);
                    if (load_misses !== 2 || load_services < 10 ||
                        cycles <= retired || retired == 0)
                        $fatal(1, "Unexpected performance counters");
                    if (!seen_squash || !seen_refill)
                        $fatal(1, "Expected squash/refill not observed");
                    $display("MODE3_PASS cycles=%0d retired=%0d services=%0d misses=%0d result=%08h led=%h",
                        cycles, retired, load_services, load_misses, result, led);
                end
                post_done = post_done + 1;
                if (post_done == 20) begin
                    $fclose(csv_fd);
                    $display("PASS tb_mode3_capture");
                    $finish;
                end
            end
        end
    end
    initial #300000 $fatal(1, "Mode 3 timeout");
endmodule
