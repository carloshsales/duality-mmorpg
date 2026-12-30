extends RefCounted
## Integer helpers of the sim. Division and modulo are defined for negative
## operands (floor, or truncated toward zero) and never use GDScript's `/`,
## which returns float. Every division or modulo of the sim goes through here.
##
## Preconditions are checked with assert, which release builds skip; callers
## must keep the divisors within 2^62 and stay clear of the smallest int64.

const UINT32_MASK: int = 0xFFFFFFFF
const MAX_DIVISOR: int = 1 << 62


## Floor division: the quotient rounds toward minus infinity.
static func floor_div(a: int, b: int) -> int:
	assert(b != 0, "division by zero")
	var magnitude: int = absi(a)
	var divisor: int = absi(b)
	var quotient: int = udiv(magnitude, divisor)
	if (a < 0) == (b < 0):
		return quotient
	if quotient * divisor == magnitude:
		return -quotient
	return -quotient - 1


## Remainder of the floor division: a == floor_div(a, b) * b + floor_mod(a, b).
static func floor_mod(a: int, b: int) -> int:
	assert(b != 0, "modulo by zero")
	return a - floor_div(a, b) * b


## Division truncated toward zero, symmetric between opposite directions.
static func div_trunc(a: int, b: int) -> int:
	assert(b != 0, "division by zero")
	var quotient: int = udiv(absi(a), absi(b))
	if (a < 0) != (b < 0):
		return -quotient
	return quotient


## Division of a >= 0 by b > 0, bit by bit, so no float is involved.
static func udiv(a: int, b: int) -> int:
	assert(a >= 0, "udiv needs a >= 0")
	assert(b > 0 and b <= MAX_DIVISOR, "udiv needs 0 < b <= 2^62")
	if a < b:
		return 0
	var quotient: int = 0
	var remainder: int = 0
	var bit: int = 62
	while bit >= 0:
		remainder = (remainder << 1) | ((a >> bit) & 1)
		if remainder >= b:
			remainder -= b
			quotient |= 1 << bit
		bit -= 1
	return quotient


## Integer square root (floor).
static func isqrt(n: int) -> int:
	assert(n >= 0, "isqrt of a negative number")
	if n < 2:
		return n
	var x: int = n
	var y: int = udiv(x + 1, 2)
	while y < x:
		x = y
		y = udiv(x + udiv(n, x), 2)
	while (x + 1) * (x + 1) <= n:
		x += 1
	while x * x > n:
		x -= 1
	return x


## Ticks that cover a duration in milliseconds, rounded up.
static func ms_to_ticks(ms: int, ticks_per_second: int) -> int:
	assert(ticks_per_second > 0, "invalid ticks_per_second")
	if ms <= 0:
		return 0
	return floor_div(ms * ticks_per_second + 999, 1000)


## Low 32 bits of a value, as an unsigned number in [0, 2^32 - 1].
static func to_uint32(value: int) -> int:
	return value & UINT32_MASK
