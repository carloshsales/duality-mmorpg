class_name SimSpawner
extends RefCounted
## Spawn deterministico de mobs. Usa apenas SimRng (sim) e inteiros.

const MAX_ATTEMPTS: int = 20


static func spawn_group(
	grid: SimGrid,
	rng: SimRng,
	mob_def: Dictionary,
	group: Dictionary,
	next_entity_id: int,
	occupied: Dictionary,
	tick: int
) -> Dictionary:
	# Retorna {\"next_entity_id\": int, \"mobs\": Array[Dictionary], \"events\": Array[Dictionary]}
	# occupied: Dictionary chave \"x:y\" (tile coords) -> true para tiles ocupados.
	var result: Dictionary = {
		\"next_entity_id\": next_entity_id,
		\"mobs\": [] as Array[Dictionary],
		\"events\": [] as Array[Dictionary],
	}
	if grid == null or rng == null:
		return result
	if typeof(mob_def) != TYPE_DICTIONARY or typeof(group) != TYPE_DICTIONARY:
		return result

	var type_id: String = str(mob_def.get(\"id_tipo\", \"\"))
	var group_id: String = str(group.get(\"id\", \"\"))
	var center_x: int = int(group.get(\"x\", 0))
	var center_y: int = int(group.get(\"y\", 0))
	var radius: int = int(group.get(\"radius\", 0))
	var count: int = int(group.get(\"count\", 0))
	if count < 0:
		count = 0
	if radius < 0:
		radius = 0

	var mobs: Array[Dictionary] = result[\"mobs\"] as Array[Dictionary]
	var events: Array[Dictionary] = result[\"events\"] as Array[Dictionary]
	var eid: int = next_entity_id

	for _i in range(count):
		var pos: Dictionary = _pick_free_tile(grid, rng, center_x, center_y, radius, occupied)
		var ok: bool = bool(pos.get(\"ok\", false))
		if not ok:
			events.append({
				\"type\": \"spawn_failed\",
				\"tick\": tick,
				\"group_id\": group_id,
				\"id_tipo\": type_id,
				\"reason\": \"no_free_tile\",
			})
			continue
		var x: int = int(pos.get(\"x\", 0))
		var y: int = int(pos.get(\"y\", 0))
		var key: String = _tile_key(x, y)
		occupied[key] = true
		var mob: Dictionary = _build_mob(eid, mob_def, group, x, y)
		mobs.append(mob)
		events.append({
			\"type\": \"mob_spawned\",
			\"tick\": tick,
			\"entity_id\": eid,
			\"tipo\": type_id,
			\"x\": x,
			\"y\": y,
		})
		eid += 1

	result[\"next_entity_id\"] = eid
	result[\"mobs\"] = mobs
	result[\"events\"] = events
	return result


static func _pick_free_tile(grid: SimGrid, rng: SimRng, center_x: int, center_y: int, radius: int, occupied: Dictionary) -> Dictionary:
	# Sorteia offset dentro do quadrado [-radius, radius] e aceita se dentro do circulo (dist^2 <= r^2)
	# e tile livre e desocupado. Ate MAX_ATTEMPTS.
	var r2: int = radius * radius
	var diameter: int = radius * 2 + 1
	if diameter <= 0:
		diameter = 1
	for _attempt in range(MAX_ATTEMPTS):
		var ox: int = rng.next_range(diameter) - radius
		var oy: int = rng.next_range(diameter) - radius
		var dist2: int = ox * ox + oy * oy
		if dist2 > r2:
			continue
		var x: int = center_x + ox
		var y: int = center_y + oy
		if not grid.in_bounds(x, y):
			continue
		if grid.is_blocked(x, y):
			continue
		var key: String = _tile_key(x, y)
		if occupied.has(key):
			continue
		return {\"ok\": true, \"x\": x, \"y\": y}
	return {\"ok\": false}


static func _build_mob(entity_id: int, mob_def: Dictionary, group: Dictionary, x: int, y: int) -> Dictionary:
	var speed: int = int(mob_def.get(\"speed\", 0))
	if speed < 0:
		speed = 0
	var step_units: int = 0
	if speed > 0:
		# speed em milesimos de tile/s => units/s = speed. step por tick = speed / TICKS_PER_SECOND
		step_units = IMath.floor_div(speed, SimWorld.TICKS_PER_SECOND)
		if step_units < 1:
			step_units = 1
	var attack_interval_ms: int = int(mob_def.get(\"attack_interval_ms\", 1000))
	if attack_interval_ms < 1:
		attack_interval_ms = 1
	return {
		\"id\": entity_id,
		\"tipo\": str(mob_def.get(\"id_tipo\", \"\")),
		\"name\": str(mob_def.get(\"name\", \"\")),
		\"level\": int(mob_def.get(\"level\", 0)),
		\"hp\": int(mob_def.get(\"hp\", 1)),
		\"max_hp\": int(mob_def.get(\"hp\", 1)),
		\"ataque\": int(mob_def.get(\"ataque\", 0)),
		\"defesa\": int(mob_def.get(\"defesa\", 0)),
		\"attack_interval_ms\": attack_interval_ms,
		\"attack_interval_ticks\": IMath.ms_to_ticks(attack_interval_ms, SimWorld.TICKS_PER_SECOND),
		\"attack_cooldown_ticks\": 0,
		\"speed\": speed,
		\"step_units\": step_units,
		\"radius\": int(mob_def.get(\"radius\", 300)),
		\"behavior\": str(mob_def.get(\"behavior\", \"passive\")),
		\"aggro_range\": int(mob_def.get(\"aggro_range\", 0)),
		\"leash_range\": int(mob_def.get(\"leash_range\", 0)),
		\"attack_range\": int(mob_def.get(\"attack_range\", 0)),
		\"respawn_ms\": int(mob_def.get(\"respawn_ms\", int(group.get(\"respawn_ms\", 0)))),
		\"x\": x,
		\"y\": y,
		\"home_x\": x,
		\"home_y\": y,
		\"group_id\": str(group.get(\"id\", \"\")),
		\"state\": \"idle\",
		\"dead\": false,
		\"respawn_ticks_remaining\": 0,
		\"target_entity_id\": -1,
	}


static func _tile_key(x: int, y: int) -> String:
	return str(x) + \":\" + str(y)
