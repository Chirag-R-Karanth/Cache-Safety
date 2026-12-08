`timescale 1ns/1ps
module tb_local_memory;
    logic clk = 0;
    always #5 clk = ~clk;
    logic reset = 1;
    logic valid = 0, ready, initialized;
    logic [31:0] addr = 0, wdata = 0, rdata;
    logic [3:0] wstrb = 0;
    logic i_valid = 0, i_ready, cancel = 0;
    logic [31:0] i_addr = 0, i_rdata;

    data_bram ram (.clk(clk), .reset(reset), .valid(valid), .addr(addr),
                   .wdata(wdata), .wstrb(wstrb), .initialized(initialized),
                   .ready(ready), .rdata(rdata));
    instruction_bram rom (.clk(clk), .rstn(!reset), .cancel(cancel),
                          .valid(i_valid), .addr(i_addr), .ready(i_ready), .rdata(i_rdata));

    task automatic access(input logic [31:0] address, value, expected,
                          input logic [3:0] lanes);
        @(negedge clk);
        addr = address;
        wdata = value;
        wstrb = lanes;
        valid = 1;
        if (ready !== 0) $fatal(1, "unsolicited data response");
        @(negedge clk);
        if (ready !== 1) $fatal(1, "missing synchronous data response");
        if (lanes == 0 && rdata !== expected)
            $fatal(1, "read at %h got %h expected %h", address, rdata, expected);
        @(negedge clk);
        valid = 0;
        if (ready !== 0) $fatal(1, "duplicate data response");
    endtask

    initial begin
        repeat (2) @(negedge clk);
        reset = 0;
        i_valid = 1;
        @(negedge clk);
        if (i_ready !== 1 || i_rdata !== 32'h10000293) $fatal(1, "first fetch");
        cancel = 1;
        #1;
        if (i_ready !== 0) $fatal(1, "cancelled response exposed");
        @(negedge clk);
        cancel = 0;
        i_addr = 4;
        @(negedge clk);
        if (i_ready !== 1 || i_rdata !== 32'h0002a303) $fatal(1, "stale fetch after redirect");
        @(negedge clk);
        i_addr = 32'h800;
        @(negedge clk);
        if (i_ready !== 1 || i_rdata !== 0) $fatal(1, "out-of-range fetch aliased");
        @(negedge clk);
        i_valid = 0;

        wait (initialized);
        access(32'hffc, 0, 0, 0);
        access(32'hffc, 32'h11223344, 0, 4'b1111);
        access(32'hffd, 32'haabbccdd, 0, 4'b0010);
        access(32'h1ffc, 32'hffffffff, 0, 4'b1111);
        access(32'h1ffc, 0, 0, 0);
        access(32'hffc, 0, 32'h1122cc44, 0);
        reset = 1;
        repeat (2) @(negedge clk);
        reset = 0;
        wait (initialized);
        access(32'hffc, 0, 0, 0);
        $display("PASS tb_local_memory");
        $finish;
    end

    initial #40000 $fatal(1, "timeout");
endmodule
