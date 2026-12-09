`timescale 1ns / 1ps

module counter_tb;

// -------------------------------------------------- //
// -                                                - //
// -     Notes/Instructions                         - //
// -         Generate INPUT signals at NEGEDGE      - //
// -         Register OUTPUT signals at POSEDGE     - //
// -     Reason:                                    - //
// -         Consistent "assertions"                - //
// -                                                - //
// -------------------------------------------------- //

// --------------------- //
// - Module parameters - //
// - Constants         - //
// --------------------- //
localparam int unsigned N = 5;
localparam int unsigned SEQ_LEN	= 2**N;
`define PERIOD 10

// --------- //
// - Ports - //
// --------- //
logic			clk_i;
logic			rstn_i;
logic	[N-1:0]	data_i;
logic			load_i;
logic			en_i;
logic	[N-1:0]	count_o;
logic			match_o;

// ----------- //
// - Modules - //
// - DUT     - //
// ----------- //
counter	#(.N(N)) counter_inst (
    .clk_i		(clk_i),
    .rstn_i		(rstn_i),

	// Input signals
	// -
    .data_i		(data_i),
    .load_i		(load_i),
    .en_i		(en_i),

	// Output signals
	// -
    .count_o	(count_o),
    .match_o	(match_o)
);

// ---------------------- //
// - Debugging messages - //
// - DUT's state        - //
// ---------------------- //
//$monitor("%10tT\tDUT\tinput %3d\tload %b\ten %b\tCount %3d%s",
//	$time, data_i, load_i, en_i, count_o, (match_o ? "\tMATCH!" : ""));

// A debugging "state" waveform
// -
typedef enum {SIM_IDLE, continuous_sequence, predet_LOAD_EN, rand_LOAD_EN, FIN} state_t;
state_t	state;

// Predefined LOAD/EN tests' variables
// -
int unsigned parts[N];
logic [1:0] part_state [0:N-1]	= '{
	2'b00, 
	2'b01, 
	2'b11, 
	2'b10, 
	2'b00};
int unsigned remaining;
int unsigned current_part;

// ----------------------------------------------------------- //
// -                                                         - //
// -     Reference model                                     - //
// -         Compare DUT against the expected values         - //
// -         Retain input signals                            - //
// -                                                         - //
// ----------------------------------------------------------- //
logic	[N-1:0]	data_i_reg;
logic			load_i_reg;
logic			en_i_reg;
// Register initial values
// -
always @(posedge clk_i) begin	
	data_i_reg	= data_i;
	load_i_reg	= load_i;
	en_i_reg	= en_i;
end
// Compare based on the registered values
// -
logic [N-1:0] previous;
always @(negedge clk_i) begin
	if (!rstn_i) begin
		#(`PERIOD / 1e3);
		assert (count_o === '0)
			else begin
				$display("Error during RESET.\tOutput %d\texpected %d", count_o, 0);
				$display("Time %t", $time);
				$fatal("TEST FAILED");
				$finish;
			end
		previous	= '0;
	end
	else begin
		case({load_i_reg, en_i_reg})
			// Verify data was "loaded"
			// -
			2'b10	: assert(count_o === data_i_reg)
				else begin
					$display("Error while loading data.\tOutput %d\texpected %d", count_o, data_i_reg);
					$display("Current test %p", state);
					$display("Time %t", $time);
					$fatal("TEST FAILED");
					$finish;
				end
			// Verify data was "incremented"
			// -
			2'b01	: assert(count_o === (previous == 2**N - 1 ? 0 : previous + 1))
				else begin
					$display("Error while incrementing.\tOutput %d\tprevious %d", count_o, previous);
					$display("Current test %p", state);
					$display("Time %t", $time);
					$fatal("TEST FAILED");
					$finish;
				end
			// Verify data was retained
			// -
			default	: assert(count_o == previous)
				else begin
					$display("Error while retaining old value.\tOutput %d\tprevious %d", count_o, previous);
					$display("Current test %p", state);
					$display("Time %t", $time);
					$fatal("TEST FAILED");
					$finish;
				end
		endcase
		
		previous	= count_o;

		// Check the `value_check` block
		// -
		case (count_o)
			3, 10:		assert(match_o === 1)
				else begin
					$display("Error inside the value_check block.\tOutput %d\tmatch %d", count_o, match_o);
					$display("Current test %p", state);
					$display("Time %t", $time);
					$fatal("TEST FAILED");
					$finish;
				end
			default:	assert(match_o === 0)
				else begin
					$display("Error inside the value_check block.\tOutput %d\tmatch %d", count_o, match_o);
					$display("Current test %p", state);
					$display("Time %t", $time);
					$fatal("TEST FAILED");
					$finish;
				end
		endcase
	end
end

// ---------------------- //
// -                    - //
// -     Simulation     - //
// -                    - //
// ---------------------- //
always
begin
	clk_i	= 0;
	#(`PERIOD/2);
	clk_i	= 1;
	#(`PERIOD/2);
end

// -
initial
begin
	$monitoroff();
	// Prevent module from starting
	// -
	rstn_i	= 0;
	en_i	= 0;
	load_i	= 0;
	data_i	= 0;
	state	= SIM_IDLE;	// a "debugging" waveform
	#(40 * `PERIOD)	// Delay the "state" message for readability
	#100;	// Allow zedboard to _
	// Start simulation
	// -
	rstn_i	= 1;
	$monitoron();

	// ------------------------------------ //
	// -                                  - //
	// -     Continuous sequence test     - //
	// -                                  - //
	// ------------------------------------ //
	en_i	= 1;	// Resume
	state	= continuous_sequence;	// a "debugging" waveform
	repeat (4)	// (arbitrary number of sequences)
	begin
		repeat (SEQ_LEN)	// for the whole sequence..
		begin
		 	@(posedge clk_i);
			// ------------------------------------------------ //
			// - Verification done within the reference model - //
			// ------------------------------------------------ //
		end
	end
	$display("Continuous sequence test passed");

	// ------------------------------------------------- //
	// -                                               - //
	// -     Predefined LOAD/EN tests                  - //
	// -                                               - //
	// -     Procedure:                                - //
	// -		 Start with			LOAD, EN	00     - //
	// -		 Proceed with		LOAD, EN	01     - //
	// -		 Next with			LOAD, EN	11     - //
	// -		 Then with			LOAD, EN	10     - //
	// -		 And close using	LOAD, EN	00     - //
	// -                                               - //
	// ------------------------------------------------- //
	state	= predet_LOAD_EN;	// a "debugging" waveform
	// ---------------------------------- //
	// - (Randomize each part's length) - //
	// ---------------------------------- //
	remaining = SEQ_LEN;
	for (int i = 0; i < 4; ++i) begin
		// Retain 5 periods for each part
		// -
		parts[i]	= $urandom_range(remaining - 5 * (4 - i), 5);
		remaining	-= parts[i];
	end
	parts[4]	= remaining;
	$display("Predefined LOAD/EN tests' lengths: %p", parts);
	// Convert to endpoints.
	// -
//	for (int i = 1; i < 5; ++i) begin
//		parts[i]	+= parts[i - 1];
//	end
//	$display("Controlled test's parts: %p", parts);

	// -------------------------------- //
	// - The actual testing procedure - //
	// -------------------------------- //
	@(negedge clk_i);
	for (int part_id = 0; part_id < 5; ++part_id) begin
//		@(negedge clk_i);
		{load_i, en_i}	= part_state[part_id];
		for (int i = 0; i < parts[part_id]; ++i) begin
		 	@(negedge clk_i);
			if ({load_i, en_i} == 2'b10) begin
				data_i	= $urandom_range(SEQ_LEN - 1, 0);	// Randomize the [module's] input
			end
			// ------------------------------------------------ //
			// - Verification done within the reference model - //
			// ------------------------------------------------ //
		end
	end
	$display("Predefined LOAD/EN tests passed");

	// ------------------------------------ //
	// -                                  - //
	// -     Randomized LOAD/EN tests     - //
	// -                                  - //
	// ------------------------------------ //
	state	= rand_LOAD_EN;	// a "debugging" waveform
	repeat (4)	// (arbitrary number of sequences)
	begin
		repeat (SEQ_LEN)	// for the whole sequence..
		begin
		 	@(negedge clk_i);
			// Randomization
			// -
			{load_i, en_i}	= $urandom_range(3, 0);
			// ------------------------------- //
			// - Prepare an "expected" value - //
			// ------------------------------- //
			if ({load_i, en_i} == 2'b10) begin
				data_i	= $urandom_range(SEQ_LEN - 1, 0);	// Randomize the [module's] input
			end
			// ------------------------------------------------ //
			// - Verification done within the reference model - //
			// ------------------------------------------------ //
		end
	end
	$display("Randomized LOAD/EN tests passed");
	$monitoroff();

	state	= FIN;	// a "debugging" waveform
	$display("ALL TESTS PASSED");
	#(100 * `PERIOD)	// Delay the "state" message for readability
	$finish;
end


endmodule