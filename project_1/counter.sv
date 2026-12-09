`timescale 1ns / 1ps

module counter #(
	parameter int unsigned N = 5
) (
	// ----------------------------------------- //
	// -                                       - //
	// -                 Ports                 - //
	// -                                       - //
	// ----------------------------------------- //
	input			clk_i,
	input			rstn_i,	// ASYNC

	// Input signals
	// -
	input			[N-1:0]	data_i,
	input					load_i,	// SYNC
	input					en_i,	// SYNC

	// Output signals
	// -
	output			[N-1:0]	count_o,
	output	logic			match_o	// "logic" > override default "wire"
);

	// ----------------------------------------- //
	// -                                       - //
	// -                 Logic                 - //
	// -                                       - //
	// ----------------------------------------- //

	// --------------------- //
	// - Registers/Aliases - //
	// --------------------- //
	logic	[N-1:0]	data;	
	assign count_o	= data;

	// ---------------------------------------------- //
	// -                                            - //
	// -                 Sequential                 - //
	// -                                            - //
	// ---------------------------------------------- //

	// ---------------------------- //
	// - "Counter" implementation - //
	// ---------------------------- //

	// Counter(ARSTN_N)
	// -
	always_ff @(posedge clk_i or negedge rstn_i)
	begin
		// Asynchronous. Reset.
		// -
		if (!rstn_i)
			data	<= '0;
		else
		// LOAD new data
		// ENable increment
		// -
		begin
			case({load_i, en_i})
				2'b10	: data	<= data_i;
				2'b01	: data	<= data + 1;
				default	: ;
			endcase
		end
	end

	// ------------------------------------------------- //
	// -                                               - //
	// -                 Combinational                 - //
	// -                                               - //
	// ------------------------------------------------- //
	
	// ---------------------------------- //
	// - "Value checker" implementation - //
	// ---------------------------------- //
	
	always_comb
	begin
		// Case, for clarity
		// -
		case(data)
			3, 10:		match_o	= 1;
			default:	match_o	= 0;
		endcase
	end
	
	// --------------------------------------------- //
	// -                                           - //
	// -                 Debugging                 - //
	// -                                           - //
	// --------------------------------------------- //
	initial begin
//		$monitor("load/en %b/%b\tCount %3d%s",
//			load_i, en_i, count_o, (match_o ? "\tMATCH!" : ""));
		$monitor("%10tT\tDUT\tinput %3d\tload %b\ten %b\tCount %3d%s",
			$time, data_i, load_i, en_i, count_o, (match_o ? "\tMATCH!" : ""));
	end	
endmodule
	