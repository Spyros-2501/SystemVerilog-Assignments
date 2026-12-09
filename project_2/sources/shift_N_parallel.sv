// ╔────────────────────────────────────────────────────────────────────────────────────╗
// │                                                                                    │
// │                    N-stage, bus, shift register w/ parallel out                    │
// │                                                                                    │
// ╚────────────────────────────────────────────────────────────────────────────────────╝
module shift_N_parallel #(
	parameter int unsigned NUM_ELEMENTS	= 3,
	parameter int unsigned DATA_WIDTH	= 16
) (
	input	logic	CLK, ARESET_N,
	input	logic	EN,

	input	logic	[DATA_WIDTH-1:0]	DATA_IN,				// ───── input ───── //
	output	logic	[DATA_WIDTH-1:0]	DATA_O	[NUM_ELEMENTS]	// ───── output ───── //
);

	// ───── Assertions ───── //
	initial begin
		assert (NUM_ELEMENTS >= 1)
			else $fatal(1, "Invalid NUM_ELEMENTS{%d}", NUM_ELEMENTS);
		assert (DATA_WIDTH >= 1)
			else $fatal(1, "Invalid DATA_WIDTH{%d}", DATA_WIDTH);
	end

	// ───── Shift register ───── //
	logic [DATA_WIDTH-1:0] data [NUM_ELEMENTS];
	assign DATA_O	= data;

	always_ff @(posedge CLK, negedge ARESET_N) begin
		if (ARESET_N == 0) begin
			data	= '{default: '0};
		end else if (EN == 1) begin
			data[0]	<= DATA_IN;
			for (int i = 0; i < NUM_ELEMENTS - 1; ++i) begin
				data[i+1]	<= data[i];
			end
		end
	end
endmodule
