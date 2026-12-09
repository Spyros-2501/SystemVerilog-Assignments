`include "../sources/interfaces/interfaces.svh"
// ╔─────────────────────────────────────────────────╗
// │                                                 │
// │                    Testbench                    │
// │                                                 │
// ╚─────────────────────────────────────────────────╝

module filter_daq_tb #(
	parameter int unsigned DATA_WIDTH			= 16,
	parameter int unsigned NUM_SYNC_ELEMENTS	= 2,	// ───── N synchronization stage flip-flops ───── //
	parameter int unsigned NUM_SHIFT_ELEMENTS	= 3,	// ───── N shift register elements ───── //
	parameter int unsigned MAX_ADDR				= 7,	// ───── Max BRAM address ───── //
	parameter time CLK_PERIOD	= 10ns
);

	logic CLK, ARESET_N;

	// ───── Interface ───── //
	clk_rstn_intrf intrf (
		.clk_i(CLK),
		.rstn_i(ARESET_N)
	);
	
	// ╔───────────╗
	// │           │
	// │    DUT    │
	// │           │
	// ╚───────────╝

	logic data_av_ai;
	logic [DATA_WIDTH-1: 0] data_i;
	logic [DATA_WIDTH-1: 0] avg_o;

	top #(
		.DATA_WIDTH(DATA_WIDTH),
		.NUM_SYNC_ELEMENTS(NUM_SYNC_ELEMENTS),		// ───── N synchronization stage flip-flops ───── //
		.NUM_SHIFT_ELEMENTS(NUM_SHIFT_ELEMENTS),	// ───── N shift register elements ───── //
		.MAX_ADDR(MAX_ADDR)							// ───── Max BRAM address ───── //
	) dut (
		.intrf(intrf),
		.data_av_ai(data_av_ai),
		.data_i(data_i),			// ───── input ───── //
		.avg_o(avg_o)				// ───── output ───── //
	);

	// ╔────────────────────────────────────────────────────────╗
	// │                                                        │
	// │                    Clock generation                    │
	// │                                                        │
	// ╚────────────────────────────────────────────────────────╝
	always begin
		CLK	= 0;	#(CLK_PERIOD/2);
		CLK	= 1;	#(CLK_PERIOD/2);
	end

	// ───── Add sampling delay ───── //
	localparam time CLK_DELAY	= CLK_PERIOD / 3;
	logic SAMPLE_CLK;
	assign #(CLK_DELAY) SAMPLE_CLK	= CLK;

	// ╔────────────────────────────────────────────────────╗
	// │                                                    │
	// │                    Test vectors                    │	// NOTE_SELF{2x8 + 3 + 1}
	// │                                                    │
	// ╚────────────────────────────────────────────────────╝
	localparam NUM_TEST_VECTORS = 8;
	int unsigned test_vector_pos = 0;
	
	// ╔────────────╗
	// │ Input data │
	// ╚────────────╝
	localparam [DATA_WIDTH-1: 0] test_vectors[NUM_TEST_VECTORS] = '{
		1500, 100, 10, 40e3, 300, 1100, 35e3, 2000};

	// ╔───────────────────────╗
	// │ Shift register output │
	// ╚───────────────────────╝
	localparam [DATA_WIDTH-1: 0] expected_shift_reg_out[NUM_TEST_VECTORS][NUM_SHIFT_ELEMENTS] = '{
		'{1500, 0, 0},
		'{100, 1500, 0},
		'{10, 100, 1500},
		'{40e3, 10, 100},
		'{300, 40e3, 10},
		'{1100, 300, 40e3},
		'{35e3, 1100, 300},
		'{2000, 35e3, 1100}};

	// ╔──────────────╗
	// │ Median value │
	// ╚──────────────╝
	localparam [DATA_WIDTH-1: 0] expected_median[NUM_TEST_VECTORS] = '{
		0, 100, 100, 100, 300, 1100, 1100, 2000};

	// ╔─────────────────╗
	// │ Expecter result │
	// ╚─────────────────╝
	localparam expected_avg_o = 600;

	// ╔─────────────────────────────────────────────────────────────────────╗
	// │                                                                     │
	// │                    Reference models & Properties                    │
	// │                       FSM{WR}                                       │
	// │                                                                     │
	// ╚─────────────────────────────────────────────────────────────────────╝
	
	// ╔─────────────────╗
	// │ "RESET" => IDLE │
	// ╚─────────────────╝
	property property_FSM_WR_ARESET_N_posedge;
		// ───── SAMPLE_CLK using |-> ───── //
		// ─────        CLK using |=> ───── //
		@(posedge SAMPLE_CLK)
			$rose(ARESET_N) |->
				(dut.inst_fsm_wr.state == fsm_wr_pkg::IDLE);
	endproperty

	// ───── Messages ───── //
	assert property (property_FSM_WR_ARESET_N_posedge)
			$display("[PASS] FSM{WR} recovered successfully from reset");
		else
			$fatal(1,"[FAIL] FSM{WR} failed to start");

	// ╔──────────────╗
	// │ * => "RESET" │
	// ╚──────────────╝
	property property_FSM_WR_ARESET_N_negedge;
		// ───── SAMPLE_CLK using |-> ───── //
		// ─────        CLK using |=> ───── //
		@(posedge SAMPLE_CLK)
			$fell(ARESET_N) |->
			(dut.inst_fsm_wr.state == fsm_wr_pkg::IDLE);
	endproperty

	// ───── Messages ───── //
	assert property (property_FSM_WR_ARESET_N_negedge)
			$display("[PASS] FSM{WR} was successfully reset");
		else
			$fatal(1,"[FAIL] FSM{WR} failed to reset");
	
	// ╔─────────────────╗
	// │ IDLE => SENDING │
	// ╚─────────────────╝
	property property_FSM_WR_SENDING;
		@(posedge SAMPLE_CLK) disable iff (!ARESET_N)
			$rose(dut.inst_sync_N.SYNC_O) |->
				(dut.inst_fsm_wr.state == fsm_wr_pkg::IDLE) ##1
				(dut.inst_fsm_wr.state == fsm_wr_pkg::SENDING);
	endproperty

	// ───── Messages ───── //
	assert property (property_FSM_WR_SENDING)
			$display("[PASS] FSM{WR} started writing");
		else
			$fatal(1, "[FAIL] FSM{WR} failed to write data");

	// ╔───────────────────────╗
	// │ SENDING => TERMINATED │
	// ╚───────────────────────╝
	property property_FSM_WR_TERMINATED;
		@(posedge SAMPLE_CLK) disable iff (!ARESET_N)
			(dut.inst_fsm_wr.state == fsm_wr_pkg::SENDING) and
			(dut.inst_fsm_wr.ADDR_O == MAX_ADDR) |=>
				(dut.inst_fsm_wr.state == fsm_wr_pkg::TERMINATED);
	endproperty

	// ───── Messages ───── //
	assert property (property_FSM_WR_TERMINATED)
			$display("[PASS] FSM{WR} finished writing");
		else
			$fatal(1, "[FAIL] FSM{WR} failed to stop [sending]");

	// ╔─────────────────────────────────────────────────────────────────────╗
	// │                                                                     │
	// │                    Reference models & Properties                    │
	// │                       Shift register                                │
	// │                                                                     │
	// ╚─────────────────────────────────────────────────────────────────────╝

	// ╔─────────────────────────────────╗
	// │ Reference model: Shift register │
	// ╚─────────────────────────────────╝
	logic [DATA_WIDTH-1: 0] ref_pre_median_DATA_O [NUM_SHIFT_ELEMENTS];

	always_ff @(posedge CLK, negedge ARESET_N) begin	: shift_reg_ref
		if (ARESET_N == 0) begin
			ref_pre_median_DATA_O	<= '{default: '0};
		end else begin
			ref_pre_median_DATA_O[0]	<= dut.data_i;
			for (int i = 1; i < NUM_SHIFT_ELEMENTS; ++i) begin
				ref_pre_median_DATA_O[i]	<= ref_pre_median_DATA_O[i-1];
			end
		end
	end: shift_reg_ref

	// ╔──────────────────────────╗
	// │ Property: Shift register │
	// ╚──────────────────────────╝
	property property_Shift_reg;
		@(posedge SAMPLE_CLK) disable iff (!ARESET_N)
			dut.SYNC_O |=>
				(dut.inst_median_filter.pre_median_DATA_O == ref_pre_median_DATA_O) and
				(ref_pre_median_DATA_O == expected_shift_reg_out[test_vector_pos]);
	endproperty

	// ───── Messages ───── //
	assert property (property_Shift_reg) begin	// TODO{If it's worth it |=> class}
			$display("Valid Shift");
			$display("Next data in       : %p", dut.data_i);
			$display("Shift register out : %p", dut.inst_median_filter.pre_median_DATA_O);
			$display("Reference          : %p", ref_pre_median_DATA_O);
			$display("Reference vector   : %p", expected_shift_reg_out[test_vector_pos]);
			$display("");
		end else begin
			$error("Invalid Shift!");
			$error("Next data in       : %p", dut.data_i);
			$error("Shift register out : %p", dut.inst_median_filter.pre_median_DATA_O);
			$error("Reference vector   : %p", expected_shift_reg_out[test_vector_pos]);
			$fatal(1,"[FAIL] property_Shift_reg");
		end

	// ╔─────────────────────────────────────────────────────────────────────╗
	// │                                                                     │
	// │                    Reference models & Properties                    │
	// │                       Median                                        │
	// │                                                                     │
	// ╚─────────────────────────────────────────────────────────────────────╝

	// ╔─────────────────────────╗
	// │ Reference model: Median │
	// ╚─────────────────────────╝

	logic [DATA_WIDTH-1: 0] ref_MEDIAN_O;

	always_comb begin: median_ref
		logic [DATA_WIDTH-1: 0] data [NUM_SHIFT_ELEMENTS];
		// ───── Median input ───── //
		data = dut.inst_median_filter.pre_median_DATA_O;
		data.sort();
		ref_MEDIAN_O = data[$size(data)/2];
	end: median_ref
	
	// ╔──────────────────╗
	// │ Property: Median │
	// ╚──────────────────╝
	property property_Median;
		@(posedge SAMPLE_CLK) disable iff (!ARESET_N)
			dut.SYNC_O |=>
				(dut.MEDIAN_O == ref_MEDIAN_O) and
				(ref_MEDIAN_O == expected_median[test_vector_pos]);
	endproperty

	// ───── Messages ───── //
	assert property (property_Median) begin
			$display("Valid Median");
			$display("Shift out        : %p", dut.inst_median_filter.pre_median_DATA_O);
			$display("Median           : %p", dut.MEDIAN_O);
			$display("Reference        : %p", ref_MEDIAN_O);
			$display("Reference vector : %p", expected_median[test_vector_pos]);
			$display("");
		end else begin
			$error("Invalid Median!");
			$error("Shift out        : %p", dut.inst_median_filter.pre_median_DATA_O);
			$error("Median           : %p", dut.MEDIAN_O);
			$error("Reference        : %p", ref_MEDIAN_O);
			$error("Reference vector : %p", expected_median[test_vector_pos]);
			$fatal(1,"[FAIL] property_Median");
		end

	// ╔──────────────╗
	// │ Testing area │
	// ╚──────────────╝

	initial begin
		ARESET_N	= 0;
		data_av_ai	= 0;
		data_i		= '{default: '0};

		// ───── Wait for Zedboard and allow spare waveforms for clarity ───── //
		#((100 > 5 * CLK_PERIOD) ? 100 : (5 * CLK_PERIOD));
		@(negedge CLK);
		ARESET_N	= 1;

		// ╔────────────────────────╗
		// │ Input all test vectors │
		// ╚────────────────────────╝
		// ───── Account for synchronizer delay ───── //
		data_av_ai	= 1;
		for (int i = 0; i < NUM_SYNC_ELEMENTS; ++i) begin
			@(negedge CLK);
		end
		
		// ───── Share vector's position among the rest (properties, etc) ───── //
		for (; test_vector_pos < NUM_TEST_VECTORS - NUM_SYNC_ELEMENTS; ++test_vector_pos) begin
			data_i	= test_vectors[test_vector_pos];
			@(negedge CLK);
		end

		// ───── Account for synchronizer delay ───── //
		data_av_ai	= 0;
		for (; test_vector_pos < NUM_TEST_VECTORS; ++test_vector_pos) begin
			data_i	= test_vectors[test_vector_pos];
			@(negedge CLK);
		end

		// ───── Wait for FSM WR ───── //
		wait (dut.inst_fsm_wr.READY_O == 1);

		// ───── Wait for FSM RD ───── //
		#((2 * (MAX_ADDR + 1) + 1) * CLK_PERIOD);
		assert (avg_o == expected_avg_o) begin
				$display("[PASS] avg_o == %d", avg_o);
			end else begin
				$fatal(1, "[FAIL] avg_o{%d} different from expected{%d}!", avg_o, expected_avg_o);
			end;
		
		// ───── Allow spare waveforms for clarity ───── //
		@(negedge CLK);
		#(13 * CLK_PERIOD);
		ARESET_N	= 0;
		#(5 * CLK_PERIOD);

		// ╔─────────────╗
		// │ End of test │
		// ╚─────────────╝
		assert(test_vector_pos == NUM_TEST_VECTORS) begin
				$display("[PASS] Transmitted all vectors successfully");
			end else begin
				$fatal(1, "[FAIL] Test incomplete. Vector position: %d", test_vector_pos);
			end
		//$fatal("[PASS] Le Fin");
		$fatal("[PASS] End of simulation");
	end
endmodule:	filter_daq_tb
