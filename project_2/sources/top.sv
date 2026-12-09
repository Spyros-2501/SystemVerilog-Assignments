`include "interfaces/interfaces.svh"
// ╔──────────────────────────────────────────────────╗
// │                                                  │
// │                    Top module                    │
// │                                                  │
// ╚──────────────────────────────────────────────────╝

module top #(
	parameter int unsigned DATA_WIDTH			= 16,
	parameter int unsigned NUM_SYNC_ELEMENTS	= 3,	// ───── N synchronization stage flip-flops ───── //
	parameter int unsigned NUM_SHIFT_ELEMENTS	= 3,	// ───── N shift register elements ───── //
	parameter int unsigned MAX_ADDR				= 7		// ───── Max BRAM address ───── //
) (
	clk_rstn_intrf intrf,
	input  logic data_av_ai,				// ───── input ───── //
	input  logic [DATA_WIDTH-1: 0] data_i,	// ───── "     ───── //
	output logic [DATA_WIDTH-1: 0] avg_o	// ───── output ───── //
);
	logic CLK, ARESET_N;

	// ───── Interface ───── //
	assign CLK		= intrf.clk_i;
	assign ARESET_N	= intrf.rstn_i;

	// ╔────────────────────────────╗
	// │                            │
	// │    N-Stage synchronizer    │
	// │                            │
	// ╚────────────────────────────╝
	logic SYNC_O;

	sync_N #(
		.NUM_ELEMENTS(NUM_SYNC_ELEMENTS)
	) inst_sync_N (
		.CLK(CLK),
		.ARESET_N(ARESET_N),
		.ASYNC_I(data_av_ai),	// ───── input ───── //
		.SYNC_O(SYNC_O)			// ───── output ───── //
	);

	// ╔────────────────────────────────╗
	// │                                │
	// │    Median filter               │
	// │      N-Stage shift register    │
	// │        Parallel out            │
	// │      Median                    │
	// │                                │
	// ╚────────────────────────────────╝
	logic [DATA_WIDTH-1:0] MEDIAN_O;

	median_filter #(
		.NUM_ELEMENTS(NUM_SHIFT_ELEMENTS),
		.DATA_WIDTH(DATA_WIDTH)
	) inst_median_filter (
		.CLK(CLK),
		.ARESET_N(ARESET_N),	
		.EN(SYNC_O),
		.DATA_IN(data_i),		// ───── input ───── //
		.MEDIAN_O(MEDIAN_O)		// ───── output ───── //
	);

	// ╔──────────────╗
	// │              │
	// │    WR-FSM    │
	// │              │
	// ╚──────────────╝
	logic [$clog2(MAX_ADDR+1)-1: 0] ADDR_A;
	logic [DATA_WIDTH-1: 0] DATA_A;
	logic WEN_A;
	logic READY_O;

	fsm_wr #(
		.DATA_WIDTH(DATA_WIDTH),
		.MAX_ADDR(MAX_ADDR)
	) inst_fsm_wr (
		.CLK(CLK),
		.ARESET_N(ARESET_N),
		.DATA_IN(MEDIAN_O),		// ───── input ───── //
		.DATA_IN_SYNC(SYNC_O),	// ───── "     ───── //
		.ADDR_O(ADDR_A),		// ───── BRAM interface ───── //
		.DATA_O(DATA_A),		// ───── "              ───── //
		.WEN_O(WEN_A),			// ───── "              ───── //
		.READY_O(READY_O)		// ───── FSM RD interface ───── //
	);

	// ╔──────────────╗
	// │              │
	// │    RD-FSM    │
	// │              │
	// ╚──────────────╝
	logic [$clog2(MAX_ADDR+1)-1: 0] ADDR_B;
	logic [DATA_WIDTH-1: 0] DATA_B;

	fsm_rd #(
		.DATA_WIDTH(DATA_WIDTH),
		.MAX_ADDR(MAX_ADDR)
	) inst_fsm_rd (
		.CLK(CLK),
		.ARESET_N(ARESET_N),
		.ADDR_O(ADDR_B),
		.DATA_IN(DATA_B),
		.READY_IN(READY_O),
		.avg_o(avg_o)
	);

	// ╔────────────╗
	// │            │
	// │    BRAM    │
	// │            │
	// ╚────────────╝
	BRAM_sv inst_BRAM_sv (
		.BRAM_PORTA_addr(ADDR_A),
		.BRAM_PORTA_clk(CLK),
		.BRAM_PORTA_din(DATA_A),
		.BRAM_PORTA_we(WEN_A),
		.BRAM_PORTB_addr(ADDR_B),
		.BRAM_PORTB_clk(CLK),
		.BRAM_PORTB_dout(DATA_B)
	);	
endmodule
