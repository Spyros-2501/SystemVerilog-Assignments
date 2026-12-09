`ifndef INTERFACES_SVH
`define INTERFACES_SVH
	// ╔──────────────────────────────────────────────────╗
	// │                                                  │
	// │                    Interfaces                    │
	// │                                                  │
	// ╚──────────────────────────────────────────────────╝
	interface clk_rstn_intrf #(
	) (
		input logic clk_i,
		input logic rstn_i
	);
	endinterface: clk_rstn_intrf
`endif
