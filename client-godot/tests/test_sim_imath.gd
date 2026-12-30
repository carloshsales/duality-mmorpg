# imath: integer division and modulo (floor and truncated), square root,
# milliseconds to ticks and 32-bit conversion.
extends RefCounted

const IMath = preload("res://sim/imath.gd")


func test_floor_div_and_floor_mod() -> Variant:
	# [a, b, floor_div, floor_mod]
	var cases := [
		[7, 3, 2, 1], [-7, 3, -3, 2], [7, -3, -3, -2], [-7, -3, 2, -1],
		[0, 5, 0, 0], [-1, 2, -1, 1], [1, -2, -1, -1], [-6, 3, -2, 0], [6, -3, -2, 0],
	]
	for case in cases:
		var a: int = case[0]
		var b: int = case[1]
		var quotient: int = IMath.floor_div(a, b)
		var remainder: int = IMath.floor_mod(a, b)
		if quotient != int(case[2]) or remainder != int(case[3]) or a != quotient * b + remainder:
			return "floor_div/floor_mod(%d, %d) veio (%d, %d), esperado (%d, %d)" % [
				a, b, quotient, remainder, case[2], case[3]
			]
	return true


func test_div_trunc() -> Variant:
	# [a, b, div_trunc]
	var cases := [[7, 3, 2], [-7, 3, -2], [7, -3, -2], [-7, -3, 2], [0, 5, 0], [-1, 2, 0], [1, -2, 0], [-5, 2, -2]]
	for case in cases:
		var a: int = case[0]
		var b: int = case[1]
		var quotient: int = IMath.div_trunc(a, b)
		if quotient != int(case[2]) or absi(quotient) != IMath.udiv(absi(a), absi(b)):
			return "div_trunc(%d, %d) veio %d, esperado %d" % [a, b, quotient, case[2]]
	return true


func test_udiv_handles_large_values() -> Variant:
	# [a, b, quotient, remainder]
	var cases := [
		[0, 7, 0, 0],
		[6, 7, 0, 6],
		[1000000000000, 1000, 1000000000, 0],
		[4611686018427387904, 2, 2305843009213693952, 0],
		[9223372036854775807, 3, 3074457345618258602, 1],
	]
	for case in cases:
		var a: int = case[0]
		var b: int = case[1]
		var quotient: int = IMath.udiv(a, b)
		var remainder: int = a - quotient * b
		if quotient != int(case[2]) or remainder != int(case[3]):
			return "udiv(%d, %d) veio %d (resto %d), esperado %d (resto %d)" % [
				a, b, quotient, remainder, case[2], case[3]
			]
	return true


func test_isqrt() -> Variant:
	# [n, isqrt]
	var cases := [
		[0, 0], [1, 1], [2, 1], [3, 1], [4, 2], [15, 3], [16, 4], [17, 4],
		[1000000, 1000], [1000000000000, 1000000], [999999999999, 999999],
	]
	for case in cases:
		var n: int = case[0]
		var root: int = IMath.isqrt(n)
		if root != int(case[1]):
			return "isqrt(%d) veio %d, esperado %d" % [n, root, case[1]]
	for n in range(0, 5000):
		var root: int = IMath.isqrt(n)
		if root * root > n or (root + 1) * (root + 1) <= n:
			return "isqrt(%d) veio %d, fora do piso" % [n, root]
	return true


func test_ms_to_ticks_rounds_up() -> Variant:
	# [ms, ticks_per_second, ticks]
	var cases := [
		[0, 20, 0], [-5, 20, 0], [1, 20, 1], [49, 20, 1], [50, 20, 1], [51, 20, 2],
		[999, 20, 20], [1000, 20, 20], [3000, 20, 60], [10000, 20, 200],
		[1000, 10, 10], [101, 10, 2],
	]
	for case in cases:
		var ms: int = case[0]
		var ticks_per_second: int = case[1]
		var ticks: int = IMath.ms_to_ticks(ms, ticks_per_second)
		if ticks != int(case[2]):
			return "ms_to_ticks(%d, %d) veio %d, esperado %d" % [ms, ticks_per_second, ticks, case[2]]
	return true


func test_to_uint32() -> Variant:
	# [value, to_uint32]
	var cases := [
		[0, 0],
		[-1, 4294967295],
		[4294967296 + 5, 5],
		[2147483647, 2147483647],
		[2147483648, 2147483648],
		[4294967295, 4294967295],
	]
	for case in cases:
		var value: int = case[0]
		var unsigned: int = IMath.to_uint32(value)
		if unsigned != int(case[1]):
			return "%d veio uint32 %d, esperado %d" % [value, unsigned, case[1]]
	return true
