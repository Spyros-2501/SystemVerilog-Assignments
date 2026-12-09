// ╔───────────────────────────────────────────────────────────────────────╗
// │                                                                       │
// │                    FSM RD. Read N values from BRAM                    │
// │                                                                       │
// ╚───────────────────────────────────────────────────────────────────────╝
module fsm_rd #(
	parameter int unsigned DATA_WIDTH	= 16,
	parameter int unsigned MAX_ADDR		= 7
) (
	input	logic	CLK,
	input	logic	ARESET_N,

	// ───── BRAM interface ───── //
	output	logic	[$clog2(MAX_ADDR + 1) - 1: 0]	ADDR_O,	
	input	logic	[DATA_WIDTH-1: 0]				DATA_IN,

	// ───── FSM WR interface ───── //
	input	logic	READY_IN,

	output	logic	[DATA_WIDTH-1: 0]	avg_o
);

	// ───── FSM state ───── //
	enum {IDLE, READ, FETCHING, FINAL, FINISHED} state;
	
	// ───── Input related ───── //
	logic [$clog2(MAX_ADDR + 1) - 1: 0] addr;
	assign ADDR_O = addr;

	// ───── Output related ───── //
	logic [DATA_WIDTH + $clog2(MAX_ADDR + 1) - 1: 0] sum;	// TODO{move inside process}
	logic [DATA_WIDTH + $clog2(MAX_ADDR + 1) - 1: 0] avg;
	assign avg_o = avg[$left(avg): $clog2(MAX_ADDR + 1)];

	always_ff @(posedge CLK, negedge ARESET_N) begin
		if (ARESET_N == 0) begin
			state	<= IDLE;
			addr	<= 0;
			sum		<= 0;
			avg		<= 0;
		end else begin
			case (state)
				// ╔────────────────────────────────────────────────╗
				// │ Wait for FSM WR to finish writing data to BRAM │
				// ╚────────────────────────────────────────────────╝
				IDLE	: begin
					addr	<= 0;
					sum		<= 0;
					if (READY_IN == 1) begin
						state	<= READ;
					end
				end

				// ╔───────────────────────────────╗
				// │ Address has already been sent │
				// │ Retrieve the data             │
				// ╚───────────────────────────────╝
				READ	: begin
					sum		<= sum + DATA_IN;
					addr	<= addr + 1;
					state	<= FETCHING;
				end

				// ╔─────────────────────────────────────────────────────╗
				// │ Address is being sent.                              │
				// │ Final element will be received in specialized state │
				// ╚─────────────────────────────────────────────────────╝
				FETCHING	: begin
					if (addr == MAX_ADDR) begin
						state	<= FINAL;
					end else begin
						state	<= READ;
					end
				end

				// ╔───────────────────────────────╗
				// │ Final element                 │
				// │ Address has already been sent │
				// ╚───────────────────────────────╝
				FINAL	: begin
					avg		<= sum + DATA_IN;
					state	<= FINISHED;
				end

				// ╔──────────────────╗
				// │ Lock until reset │
				// ╚──────────────────╝
				FINISHED: begin
					;
				end
			endcase
		end
	end

endmodule
