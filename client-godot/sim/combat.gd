class_name SimCombat
extends RefCounted
## Helpers de combate da sim (inteiro).

static func ms_to_ticks(ms: int) -> int:
	return IMath.ms_to_ticks(ms, SimWorld.TICKS_PER_SECOND)

static func in_attack_range(ax: int, ay: int, bx: int, by: int, attack_range: int) -> bool:
	return SimMobAI.in_range_sq(ax, ay, bx, by, attack_range)
