// ╔───────────────────────────────────────────────────────────────────────────╗
// │                                                                           │
// │                    N-stage, single-bit, shift register                    │
// │                                                                           │
// ╚───────────────────────────────────────────────────────────────────────────╝
module sync_N #(
	parameter int unsigned NUM_ELEMENTS = 3
) (
	input  logic	CLK, ARESET_N,

	input  logic	ASYNC_I,
	output logic	SYNC_O
);

	// ───── Assertions ───── //
	initial begin
		assert (NUM_ELEMENTS >= 1)
			else $fatal(1, "sync_N: Invalid NUM_ELEMENTS{%d}", NUM_ELEMENTS);
	end

	// ───── Shift register ───── //
	logic [NUM_ELEMENTS-1:0] flip_flop;
    assign SYNC_O = flip_flop[0];

    always_ff @(posedge CLK, negedge ARESET_N) begin
        if (ARESET_N == 0) begin
			flip_flop	<= '{default: '0};	// § 5.10
        end else begin
			flip_flop[$left(flip_flop)]	<= ASYNC_I;	// § 20.7
			for (int i = 1; i < $size(flip_flop); ++i) begin
				flip_flop[i-1]	<= flip_flop[i];
			end
        end
    end


endmodule
