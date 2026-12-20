class_name IMath
extends RefCounted
## Helpers inteiros da sim. Divisao e modulo com piso (floor), definidos para negativos.
## Toda divisao/modulo da sim deve passar por aqui.

const INT32_MASK: int = 0xFFFFFFFF
const INT32_SIGN_BIT: int = 0x80000000


static func floor_div(a: int, b: int) -> int:
	assert(b != 0, "divisao por zero")
	var sign_neg: bool = (a < 0) != (b < 0)
	var aa: int = absi(a)
	var bb: int = absi(b)
	var q: int = _udiv_pos(aa, bb)
	if not sign_neg:
		return q
	var r: int = aa - q * bb
	if r == 0:
		return -q
	return -q - 1


static func floor_mod(a: int, b: int) -> int:
	assert(b != 0, "modulo por zero")
	return a - floor_div(a, b) * b


static func div_trunc(a: int, b: int) -> int:
	# Truncamento para zero (simetrico entre direcoes). Nunca usar / direto.
	assert(b != 0, "divisao por zero")
	var sign_neg: bool = (a < 0) != (b < 0)
	var aa: int = absi(a)
	var bb: int = absi(b)
	var q: int = _udiv_pos(aa, bb)
	if sign_neg:
		return -q
	return q


static func isqrt(n: int) -> int:
	# Raiz quadrada inteira (piso), deterministica. n >= 0.
	assert(n >= 0, "isqrt de negativo")
	if n == 0:
		return 0
	if n == 1:
		return 1
	# Estimativa inicial: maior potencia-de-dois <= sqrt(n)
	var x: int = n
	var y: int = _udiv_pos(x + 1, 2)
	while y < x:
		x = y
		y = _udiv_pos(x + _udiv_pos(n, x), 2)
	# x eh floor(sqrt(n)) ou floor(sqrt(n))+1 em raros casos? garantir piso.
	while (x + 1) * (x + 1) <= n:
		x = x + 1
	while x * x > n:
		x = x - 1
	return x


static func ms_to_ticks(ms: int, ticks_per_second: int) -> int:
	# Arredonda para cima: ceil(ms * tps / 1000), inteiro.
	assert(ticks_per_second > 0, "ticks_per_second invalido")
	if ms <= 0:
		return 0
	# numer = ms * tps + (1000 - 1) para ceil inteiro.
	var numer: int = ms * ticks_per_second + 999
	return floor_div(numer, 1000)


static func to_uint32(value: int) -> int:
	# Normaliza para faixa uint32 [0, 2^32-1] usando mascara de 32 bits.
	return value & INT32_MASK


static func to_int32(value: int) -> int:
	# Interpreta os 32 bits baixos como int32 com sinal.
	var v: int = value & INT32_MASK
	if v >= INT32_SIGN_BIT:
		return v - (INT32_MASK + 1)
	return v


static func _udiv_pos(a: int, b: int) -> int:
	# Divisao inteira para a>=0, b>0. Sem operador / ou % (GDScript 4 / retorna float).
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
