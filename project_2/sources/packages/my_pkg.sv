// ╔────────────────────────────────────────────────────╗
// │                                                    │
// │    my_pkg                                          │
// │      A cumulative container of useful functions    │
// │                                                    │
// ╚────────────────────────────────────────────────────╝

package my_pkg;

	// ╔───────────╗
	// │ is_even() │
	// ╚───────────╝
	function automatic bit is_even (input int n);
		return ~is_odd(n);
	endfunction

	// ╔──────────╗
	// │ is_odd() │
	// ╚──────────╝
	function automatic bit is_odd (input int n);
		return n & 1;
	endfunction
	
	// ╔────────────────────────────────────────────╗
	// │ Rounding to closest even number, downwards │
	// ╚────────────────────────────────────────────╝
	// 9 -> 8
	// 8 -> 8
	// -
	function automatic int even_floor (input int n);
		return n & ~1;
	endfunction
	
	function automatic int max (input int A, input int B);
		return (A >= B) ? A : B;
	endfunction

	function automatic int min (input int A, input int B);
		return (A <= B) ? A : B;
	endfunction
endpackage
