extends RefCounted
## Seeded mulberry32 generator with a uint32 state: the same seed always gives
## the same sequence. next_u32() returns [0, 2^32 - 1] and next_range(n)
## returns [0, n). No float, no global RNG.

const IMath = preload("res://sim/imath.gd")

const INCREMENT: int = 0x6D2B79F5

var _state: int = 0


func _init(seed_value: int = 0) -> void:
	reseed(seed_value)


func reseed(seed_value: int) -> void:
	_state = IMath.to_uint32(seed_value)


func state() -> int:
	return _state


func next_u32() -> int:
	_state = IMath.to_uint32(_state + INCREMENT)
	var t: int = _state
	t = IMath.to_uint32(_mul32(t ^ _shift_right(t, 15), t | 1))
	t = IMath.to_uint32(t ^ IMath.to_uint32(t + _mul32(t ^ _shift_right(t, 7), t | 61)))
	return IMath.to_uint32(t ^ _shift_right(t, 14))


func next_range(max_exclusive: int) -> int:
	assert(max_exclusive > 0, "max_exclusive must be positive")
	return IMath.floor_mod(next_u32(), max_exclusive)


## Logical shift over 32 bits; the value is unsigned, so >> is already logical.
static func _shift_right(value: int, bits: int) -> int:
	return IMath.to_uint32(value) >> bits


## Low 32 bits of a product, from the sums of 16-bit products.
static func _mul32(a: int, b: int) -> int:
	var aa: int = IMath.to_uint32(a)
	var bb: int = IMath.to_uint32(b)
	var a_low: int = aa & 0xFFFF
	var a_high: int = (aa >> 16) & 0xFFFF
	var b_low: int = bb & 0xFFFF
	var b_high: int = (bb >> 16) & 0xFFFF
	var low: int = a_low * b_low
	var middle: int = (a_high * b_low + a_low * b_high) & 0xFFFF
	return IMath.to_uint32(low + middle * 0x10000)
