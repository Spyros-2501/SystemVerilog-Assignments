// ╔─────────────────────────────────────────────────────────────────────────────────────────────────╗
// │                                                                                                 │
// │                    Median filter. 2 structures. Inputs the synchronized data                    │
// │                       Inputs the synchronized data                                              │
// │                       Outputs the median (at next cycle)                                        │
// │                                                                                                 │
// ╚─────────────────────────────────────────────────────────────────────────────────────────────────╝

module median_filter #(
	parameter int unsigned NUM_ELEMENTS	= 3,	// ───── N shift register elements ───── //
	parameter int unsigned DATA_WIDTH	= 16
) (
	input	logic	CLK, ARESET_N,

	input	logic	EN,

	input	logic	[DATA_WIDTH-1:0]	DATA_IN,	// ───── Input from shift register ───── //
	output	logic	[DATA_WIDTH-1:0]	MEDIAN_O	// ───── Output to FSM WR ───── //
);
	// ╔────────────────────────╗
	// │ N-Stage shift register │
	// │    Parallel out        │
	// ╚────────────────────────╝
	logic [DATA_WIDTH-1:0] pre_median_DATA_O [NUM_ELEMENTS];

	shift_N_parallel #(
		.NUM_ELEMENTS(NUM_ELEMENTS),
		.DATA_WIDTH(DATA_WIDTH)
	) inst_shift_N_parallel (
		.CLK(CLK),
		.ARESET_N(ARESET_N),
		.EN(EN),
		.DATA_IN(DATA_IN),			// ───── input ───── //
		.DATA_O(pre_median_DATA_O)	// ───── output ───── //
	);

	// ╔────────╗
	// │ Median │
	// ╚────────╝
	median #(
		.NUM_ELEMENTS(NUM_ELEMENTS),
		.DATA_WIDTH(DATA_WIDTH)
	) inst_median (
		.pre_MEDIAN_IN(pre_median_DATA_O),	// ───── input ───── //
		.MEDIAN_O(MEDIAN_O)					// ───── output ───── //
	);
endmodule
