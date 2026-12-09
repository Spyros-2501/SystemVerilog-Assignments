// ╔─────────────────────────────────────────────────────────────────────────────────────────────────────────╗
// │                                                                                                         │
// │                    Median. Output the median out of N parallel inputs. Combinational                    │
// │                                                                                                         │
// ╚─────────────────────────────────────────────────────────────────────────────────────────────────────────╝

import my_pkg::is_odd;

// ───── Module ───── //
module median #(
	parameter int unsigned NUM_ELEMENTS = 9,
	parameter int unsigned DATA_WIDTH = 16
) (
	input  logic [DATA_WIDTH-1:0] pre_MEDIAN_IN [NUM_ELEMENTS],		// ───── Shift register's output ───── //
	output logic [DATA_WIDTH-1:0] MEDIAN_O	// ───── output ───── //
);

	// ───── Assertions ───── //
	initial begin
		assert (is_odd(NUM_ELEMENTS))
			else $fatal(1, "sync_Nff: Not enough shift registers! N >= 1");
	end

	// ╔─────────────────────────────────────────────────────────────────────────╗
	// │ Create an upper triangular comparison matrix of all element comparisons │
	// ╚─────────────────────────────────────────────────────────────────────────╝
	logic comp [NUM_ELEMENTS][NUM_ELEMENTS];

	// ╔─────────────────────────────────────────╗
	// │ Populate comparison matrix              │
	// │    Ignore the lower triangular elements │
	// │    Ignore the diagonal                  │
	// ╚─────────────────────────────────────────╝
	for (genvar i = 0; i < NUM_ELEMENTS - 1; ++i) begin: populate_comparison_matrix
		for (genvar j = i + 1; j < NUM_ELEMENTS; ++j) begin
			assign comp[i][j] = pre_MEDIAN_IN[i] <= pre_MEDIAN_IN[j];
		end
	end

	// ╔───────────────────────────────────────────────╗
	// │ Add the comparisons to form [elements'] ranks │
	// ╚───────────────────────────────────────────────╝
	logic [$clog2(NUM_ELEMENTS-1):0] rank[NUM_ELEMENTS];

	always_comb begin
		// ───── Clear 'X values (for simulation) ───── //
		for (int i = 0; i < NUM_ELEMENTS; ++i) begin
			rank[i] = '0;
		end

		// ╔────────────────────────────────────────────────────────────────╗
		// │ Start forming each element's rank by adding each NEXT element, │
		// │ which is less than the current                                 │
		// ╚────────────────────────────────────────────────────────────────╝
		for (int i = 0; i < NUM_ELEMENTS - 1; ++i) begin
			for (int j = i + 1; j < NUM_ELEMENTS; ++j) begin
				rank[i] += comp[i][j];
			end
		end

		// ╔────────────────────────────────────────────────────────────────────╗
		// │ Start forming each element's rank by adding each PREVIOUS element, │
		// │ which was less than the current                                    │
		// ╚────────────────────────────────────────────────────────────────────╝
		for (int j = 1; j < NUM_ELEMENTS; ++j) begin
			for (int i = j - 1; i >= 0; --i) begin
				rank[j] += !comp[i][j];
			end
		end

		// ╔────────────────────────────────────────────────────────────╗
		// │ Search for the single? element having the appropriate rank │	// Can this be optimized?
		// ╚────────────────────────────────────────────────────────────╝
		MEDIAN_O = '0;
		for (int i = 0; i < NUM_ELEMENTS; ++i) begin
			if (rank[i] == NUM_ELEMENTS / 2) begin
				MEDIAN_O = pre_MEDIAN_IN[i];
			end
		end

		// ───── Trivial case ───── //
		if (NUM_ELEMENTS == 1) begin
			MEDIAN_O = pre_MEDIAN_IN[0];
		end
	end

endmodule
