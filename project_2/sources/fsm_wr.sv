// ╔─────────────────────────────────────────────────────────────────────────────────╗
// │                                                                                 │
// │                    FSM WR. Pass N values from Median to BRAM                    │
// │                    Inform FSM RD on completion                                  │
// │                                                                                 │
// ╚─────────────────────────────────────────────────────────────────────────────────╝

// ───── Share state variable with testbenches ───── //
package fsm_wr_pkg;
	typedef enum {IDLE, SENDING, TERMINATED} state_t;
endpackage

// ───── Module ───── //
module fsm_wr #(
	parameter int unsigned DATA_WIDTH	= 16,
	parameter int unsigned MAX_ADDR		= 7
) (
	input	logic	CLK,
	input	logic	ARESET_N,

	// ───── Median and synchronizer input ───── //
	input	logic	[DATA_WIDTH - 1: 0]	DATA_IN,
	input	logic						DATA_IN_SYNC,

	// ───── BRAM interface ───── //
	output	logic	[$clog2(MAX_ADDR + 1) - 1: 0]	ADDR_O,
	output	logic	[DATA_WIDTH - 1: 0]				DATA_O,
	output	logic									WEN_O,

	// ───── FSM RD interface ───── //
	output	logic	READY_O
);

	// ───── FSM state ───── //
	fsm_wr_pkg::state_t state;
	//import fsm_wr_pkg::*;	// TODO{import state_t::*}
	import fsm_wr_pkg::IDLE;
	import fsm_wr_pkg::SENDING;
	import fsm_wr_pkg::TERMINATED;
	
	// ───── BRAM address [out] ───── //
	logic [$clog2(MAX_ADDR + 1) - 1: 0]	addr;

	always_ff @(posedge CLK, negedge ARESET_N) begin
		if (ARESET_N == 0) begin
			state	= IDLE;
			addr	<= 0;
			WEN_O	<= 0;
			READY_O	<= 0;
			DATA_O	<= 0;
			ADDR_O	<= 0;
		end else begin
			// ───── Reset signals ───── //
			WEN_O	<= 0;
			READY_O	<= 0;

			case (state)
				// ╔─────────────────────────────────────╗
				// │ Wait for input data synchronization │
				// ╚─────────────────────────────────────╝
				IDLE : begin
					if (DATA_IN_SYNC) begin
						state	<= SENDING;
					end
				end

				// ╔────────────────────────╗
				// │ Data is available      │
				// │ Keep sending [to BRAM] │
				// ╚────────────────────────╝
				SENDING : begin
					WEN_O	<= 1;
					DATA_O	<= DATA_IN;
					ADDR_O	<= addr;
					if (addr == MAX_ADDR) begin
						state	<= TERMINATED;
						READY_O	<= 1;
					end else begin
						addr	<= addr + 1;
					end
				end

				// ╔──────────────────╗
				// │ Lock until reset │
				// ╚──────────────────╝
				TERMINATED : begin
					;
				end
			endcase
		end
	end
endmodule
