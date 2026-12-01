// Read-only instruction memory. The fetch master cancels its outstanding
// request on redirect, so a redirect also discards any buffered response here.
module instruction_bram #(
    parameter INIT_FILE = "workload.mem"
) (
    input  logic clk, rstn, cancel, valid,
    input  logic [31:0] addr,
    output logic ready,
    output logic [31:0] rdata
);
    (* ram_style = "block" *) logic [31:0] words [0:511];
    logic [31:0] read_word;
    logic pending, in_range;
    wire launch = rstn && !cancel && valid && !pending;

    initial $readmemh(INIT_FILE, words);

    always_ff @(posedge clk)
        if (launch)
            read_word <= words[addr[10:2]];

    always_ff @(posedge clk) begin
        if (!rstn || cancel) begin
            pending <= 1'b0;
            in_range <= 1'b0;
        end else begin
            pending <= launch;
            if (launch)
                in_range <= addr[31:11] == 0 && addr[1:0] == 0;
        end
    end

    assign ready = pending && !cancel;
    assign rdata = in_range ? read_word : 32'h00000000; // illegal instruction
endmodule

// Byte-write synchronous BRAM. Scrub all words before releasing the core.
// Reads outside the local address range return zero and writes are discarded.
module data_bram (
    input  logic clk, reset, valid,
    input  logic [31:0] addr, wdata,
    input  logic [3:0] wstrb,
    output logic initialized = 1'b0,
    output logic ready,
    output logic [31:0] rdata
);
    (* ram_style = "block" *) logic [31:0] words [0:1023];
    logic [9:0] scrub_word = '0;
    logic pending = 1'b0;
    logic in_range = 1'b0;
    logic [31:0] read_word;
    wire launch = initialized && !reset && valid && !pending;
    wire addr_local = addr[31:12] == 0;
    wire scrub = !initialized && !reset;
    wire [9:0] word_index = scrub ? scrub_word : addr[11:2];
    wire [3:0] byte_en = scrub ? 4'b1111 : wstrb;
    wire [31:0] write_data = scrub ? 32'b0 : wdata;

    always_ff @(posedge clk) begin
        if (scrub || (launch && addr_local)) begin
            for (int lane = 0; lane < 4; lane++)
                if (byte_en[lane])
                    words[word_index][8*lane +: 8] <= write_data[8*lane +: 8];
            read_word <= words[word_index];
        end
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            scrub_word <= '0;
            initialized <= 1'b0;
        end else if (scrub) begin
            scrub_word <= scrub_word + 1'b1;
            initialized <= &scrub_word;
        end

        pending <= launch;
        if (launch)
            in_range <= addr_local;
    end

    assign ready = pending && !reset;
    assign rdata = in_range ? read_word : 32'b0;
endmodule
