// Combinational two-way selected-set lookup; mirrors rtl/cache/l1_dcache.sv.
// Not the complete cache controller, SRAM or CPU. Registered wrapper for STA.
module cache_hit_slice(input clk, input [23:0] req_tag, tag0, tag1,
                      input valid0,valid1, output reg hit,output reg [1:0] way_hit);
  reg [23:0] req_q,t0_q,t1_q;
  reg v0_q,v1_q;
  wire h0 = v0_q & (req_q == t0_q);
  wire h1 = v1_q & (req_q == t1_q);
  always @(posedge clk) begin
    req_q <= req_tag; t0_q <= tag0; t1_q <= tag1;
    v0_q <= valid0; v1_q <= valid1;
    way_hit <= {h1,h0}; hit <= h0 | h1;
  end
endmodule
