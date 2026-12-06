// Educational abstraction, not extracted from production RTL.
module cache_hit(input valid, input tag_match, output hit);
assign hit = valid & tag_match;
endmodule
