class_name SimRng
extends RefCounted
## RNG mulberry32 deterministico. Estado uint32.
## next_u32() retorna uint32 [0, 2^32-1]. next_range(max_exclusive) retorna [0, max).

var _state: int = 0


func _init(seed_value: int = 0) -> void:
	_state = IMath.to_uint32(seed_value)


func seed(seed_value: int) -> void:
	_state = IMath.to_uint32(seed_value)


func state() -> int:
	return _state


func next_u32() -> int:
	# mulberry32: estado uint32, mascara apos cada operacao.
	# Referencia (JS):
	#   var t = a += 0x6D2B79F5;
	#   t = Math.imul(t ^ t >>> 15, t | 1);
	#   t ^= t + Math.imul(t ^ t >>> 7, t | 61);
	#   return ((t ^ t >>> 14) >>> 0);
	_state = IMath.to_uint32(_state + 0x6D2B79F5)
	var t: int = _state
	t = IMath.to_uint32(_imul32(t ^ _urshift(t, 15), t | 1))
	t = IMath.to_uint32(t ^ IMath.to_uint32(t + _imul32(t ^ _urshift(t, 7), t | 61)))
	var result: int = IMath.to_uint32(t ^ _urshift(t, 14))
	return result


func next_range(max_exclusive: int) -> int:
	assert(max_exclusive > 0, "max_exclusive deve ser > 0")
	# Modulo inteiro deterministico sobre uint32 (nao-negativo).
	var v: int = next_u32()
	return v - _udiv_pos(v, max_exclusive) * max_exclusive


static func _urshift(value: int, bits: int) -> int:
	# Shift logico a direita sobre 32 bits (sem sinal). Sem operador /.
	var v: int = IMath.to_uint32(value)
	if bits <= 0:
		return v
	if bits >= 32:
		return 0
	# divisao por 2^bits via shift a direita em int nao-negativo
	return (v >> bits) & (0xFFFFFFFF >> bits)


static func _udiv_pos(a: int, b: int) -> int:
	# Divisao inteira para a>=0, b>0. Sem / ou %.
	assert(b > 0, "b deve ser > 0")
	if a < b:
		return 0
	var q: int = 0
	var rem: int = 0
	var bit: int = 62
	while bit >= 0:
		rem = (rem << 1) | ((a >> bit) & 1)
		if rem >= b:
			rem = rem - b
			q = q | (1 << bit)
		bit -= 1
	return q


static func _imul32(a: int, b: int) -> int:
	# Produto 32-bit: implementado por soma de produtos de 16 bits.
	var aa: int = IMath.to_uint32(a)
	var bb: int = IMath.to_uint32(b)
	var a_lo: int = aa & 0xFFFF
	var a_hi: int = (aa >> 16) & 0xFFFF
	var b_lo: int = bb & 0xFFFF
	var b_hi: int = (bb >> 16) & 0xFFFF
	var lo: int = a_lo * b_lo
	var mid: int = (a_hi * b_lo + a_lo * b_hi) & 0xFFFF
	return IMath.to_uint32(lo + mid * 0x10000)
