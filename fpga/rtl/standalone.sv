// Board-independent portion of the PL design. Inputs are asynchronous.
module standalone #(
    parameter integer STABLE_CYCLES = 250000,
    parameter INIT_FILE = "workload.mem"
) (
    input  logic clk, clock_ready, reset_button,
    input  logic [1:0] switches,
    output logic [3:0] led,
    output logic [15:0] events,
    output logic [31:0] retire_pc, data_addr, result,
    output logic [31:0] cycles, retired, load_services, load_misses
);
    logic reset_pressed;
    logic [1:0] selected;
    logic [1:0] mode = '0;
    logic initialized, rstn, reset;
    logic i_valid, i_ready, d_valid, d_ready;
    logic [31:0] i_addr, i_rdata, d_wdata, d_rdata;
    logic [3:0] d_wstrb;
    logic retire, squash, busy, speculating, trap;
    logic [3:0] stage_valid, cache;
    logic done, publish;

    debounce #(.STABLE_CYCLES(STABLE_CYCLES)) btn_sync
        (.clk(clk), .async_in(reset_button), .stable(reset_pressed));
    for (genvar index = 0; index < 2; index++) begin : g_switch
        debounce #(.STABLE_CYCLES(STABLE_CYCLES)) sw_sync
            (.clk(clk), .async_in(switches[index]), .stable(selected[index]));
    end

    // Wait one debounce interval at startup/relock so switches can settle
    // before data initialization and mode sampling.
    localparam integer BOOT_CYCLES = STABLE_CYCLES + 2;
    localparam integer BOOT_BITS = $clog2(BOOT_CYCLES + 1);
    logic [BOOT_BITS-1:0] boot_count = '0;
    always_ff @(posedge clk) begin
        if (!clock_ready || reset_pressed)
            boot_count <= '0;
        else if (reset)
            boot_count <= boot_count + 1'b1;
    end
    assign reset = !clock_ready || reset_pressed || boot_count != BOOT_BITS'(BOOT_CYCLES);
    assign rstn = initialized && !reset;

    // Sample qualified switch values during reset/scrub and hold while running.
    always_ff @(posedge clk)
        if (!rstn)
            mode <= selected;

    instruction_bram #(.INIT_FILE(INIT_FILE)) imem (
        .clk(clk), .rstn(rstn), .cancel(squash), .valid(i_valid), .addr(i_addr),
        .ready(i_ready), .rdata(i_rdata)
    );
    data_bram dmem (
        .clk(clk), .reset(reset), .valid(d_valid), .addr(data_addr),
        .wdata(d_wdata), .wstrb(d_wstrb), .initialized(initialized),
        .ready(d_ready), .rdata(d_rdata)
    );

    core5 cpu (
        .clk(clk), .rstn(rstn),
        .i_valid(i_valid), .i_addr(i_addr), .i_ready(i_ready), .i_rdata(i_rdata),
        .d_valid(d_valid), .d_addr(data_addr), .d_wdata(d_wdata),
        .d_wstrb(d_wstrb), .d_ready(d_ready), .d_rdata(d_rdata),
        .inval_valid(1'b0), .inval_addr(32'b0),
        .disable_spec_fill(mode[0]), .serialize_branch(mode[1]), .trap(trap),
        .dbg_retire(retire), .dbg_squash(squash), .dbg_mem_busy(busy),
        .dbg_speculating(speculating), .dbg_stage_valid(stage_valid),
        .dbg_retire_pc(retire_pc), .dbg_cache(cache)
    );

    assign publish = d_valid && d_ready && data_addr == 32'hfc && (&d_wstrb);
    assign events = {stage_valid, mode, done, rstn, trap, speculating, busy, squash,
                     cache[3:2], cache[1:0]};

    always_ff @(posedge clk) begin
        if (!rstn) begin
            led <= '0;
            done <= 1'b0;
            result <= '0;
            cycles <= '0;
            retired <= '0;
            load_services <= '0;
            load_misses <= '0;
        end else begin
            led <= led | {trap, cache[1], cache[0], retire};
            if (!done) begin
                cycles <= cycles + 1'b1;
                if (retire) retired <= retired + 1'b1;
                if (cache[0]) load_services <= load_services + 1'b1;
                if (cache[1]) load_misses <= load_misses + 1'b1;
                if (publish) begin
                    result <= d_wdata;
                    done <= 1'b1;
                end
            end
        end
    end
endmodule
