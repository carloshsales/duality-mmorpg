class_name SimDamage
extends RefCounted
## Formula de dano inteira (unico lugar). Spec 33.

static func compute(ataque: int, defesa: int) -> int:
	# dano = max(1, ataque * 100 / (100 + defesa)), divisao inteira (floor_div).
	var denom: int = 100 + defesa
	if denom <= 0:
		denom = 1
	var raw: int = IMath.floor_div(ataque * 100, denom)
	if raw < 1:
		return 1
	return raw
