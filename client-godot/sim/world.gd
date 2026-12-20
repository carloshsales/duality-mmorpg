class_name SimWorld
extends RefCounted
## Mundo deterministico da sim. Tick fixo, comandos por tick, eventos JSON-compativeis.

const _Spawner = preload("res://sim/spawner.gd")
const _MobAI = preload("res://sim/mob_ai.gd")

const TICKS_PER_SECOND: int = 10
const DEFAULT_RADIUS_UNITS: int = 300
const MOVE_BLOCKED_TICKS: int = 5
const PLAYER_RESPAWN_MS: int = 3000

var tick: int = 0
var grid: SimGrid = SimGrid.new(0, 0)
var rng: SimRng = SimRng.new(0)
var debug_mode: bool = false
var _entities: Array[Dictionary] = []
var _commands: Array[Dictionary] = []
var _next_cmd_seq: int = 0
var _mobs: Array[Dictionary] = []
var _mob_defs_by_type: Dictionary = {}
var _spawn_groups: Array[Dictionary] = []
var _next_entity_id: int = 1000
var _pending_events: Array[Dictionary] = []


func _init() -> void:
	tick = 0
	grid = SimGrid.new(0, 0)
	rng = SimRng.new(0)
	debug_mode = false
	_entities = []
	_commands = []
	_next_cmd_seq = 0
	_mobs = []
	_mob_defs_by_type = {}
	_spawn_groups = []
	_next_entity_id = 1000
	_pending_events = []


func set_grid(new_grid: SimGrid) -> void:
	grid = new_grid


func add_entity(entity_id: int, x: int, y: int, speed_ms_per_tile: int, radius_units: int = DEFAULT_RADIUS_UNITS, hp_max: int = 1, ataque: int = 1, defesa: int = 0, attack_interval_ms: int = 1000, attack_range: int = 0) -> bool:
	if _find_entity_index(entity_id) != -1:
		return false
	if grid == null:
		return false
	# Aceita posicao em subunidades. Rejeita se fora dos limites ou dentro de parede.
	if not _point_in_bounds(x, y):
		return false
	if not SimMovement.can_occupy(grid, x, y, radius_units):
		return false
	var ticks_per_tile: int = IMath.ms_to_ticks(speed_ms_per_tile, TICKS_PER_SECOND)
	if ticks_per_tile < 1:
		ticks_per_tile = 1
	var step_units: int = IMath.floor_div(SimMovement.UNITS_PER_TILE, ticks_per_tile)
	if step_units < 1:
		step_units = 1
	if hp_max < 1:
		hp_max = 1
	var e: Dictionary = {
		"id": entity_id,
		"x": x,
		"y": y,
		"spawn_x": x,
		"spawn_y": y,
		"speed_ms_per_tile": speed_ms_per_tile,
		"step_units": step_units,
		"radius": radius_units,
		"waypoints": [] as Array[Dictionary],
		"wp_index": 0,
		"target_x": x,
		"target_y": y,
		"no_progress_ticks": 0,
		"moving": false,
		"hp_max": hp_max,
		"hp": hp_max,
		"ataque": ataque,
		"defesa": defesa,
		"attack_interval_ms": attack_interval_ms,
		"attack_interval_ticks": SimCombat.ms_to_ticks(attack_interval_ms),
		"attack_range": attack_range,
		"attack_cooldown_ticks": 0,
		"attack_target_id": -1,
		"dead": false,
		"respawn_ticks_remaining": 0,
	}
	_entities.append(e)
	_sort_entities()
	return true


func get_entity(entity_id: int) -> Dictionary:
	var idx: int = _find_entity_index(entity_id)
	if idx == -1:
		return {}
	var src: Dictionary = _entities[idx]
	return {
		"id": int(src.get("id", 0)),
		"x": int(src.get("x", 0)),
		"y": int(src.get("y", 0)),
		"speed_ms_per_tile": int(src.get("speed_ms_per_tile", 0)),
		"hp": int(src.get("hp", 0)),
		"hp_max": int(src.get("hp_max", 0)),
		"dead": bool(src.get("dead", false)),
	}


func submit_command(cmd: Dictionary) -> void:
	# Armazena comando; validacao/consumo acontece no step do tick correspondente.
	var stored: Dictionary = {
		"type": cmd.get("type", null),
		"tick": cmd.get("tick", null),
		"entity_id": cmd.get("entity_id", null),
		"x": cmd.get("x", null),
		"y": cmd.get("y", null),
		"target_id": cmd.get("target_id", null),
		"_seq": _next_cmd_seq,
	}
	_next_cmd_seq += 1
	_commands.append(stored)


func setup_mobs(data: Dictionary, seed: int) -> Array[Dictionary]:
	# Recebe dados de mobs/spawn (ja carregados pelo adaptador) e faz spawn inicial deterministico.
	# Retorna eventos gerados (mob_spawned / spawn_failed).
	rng.seed(seed)
	_mobs = []
	_mob_defs_by_type = {}
	_spawn_groups = []
	_pending_events = []
	_next_entity_id = 1000

	var defs_v: Variant = data.get("mobs", [] as Array)
	if typeof(defs_v) == TYPE_ARRAY:
		var defs: Array = defs_v as Array
		for i in range(defs.size()):
			var dv: Variant = defs[i]
			if typeof(dv) != TYPE_DICTIONARY:
				continue
			var d: Dictionary = (dv as Dictionary).duplicate(true)
			var tid: String = str(d.get("id_tipo", ""))
			if tid == "":
				continue
			_mob_defs_by_type[tid] = d

	var groups_v: Variant = data.get("spawn_groups", [] as Array)
	if typeof(groups_v) == TYPE_ARRAY:
		var groups: Array = groups_v as Array
		for i in range(groups.size()):
			var gv: Variant = groups[i]
			if typeof(gv) != TYPE_DICTIONARY:
				continue
			_spawn_groups.append((gv as Dictionary).duplicate(true))

	# Ordena grupos por id para determinismo independente da ordem de entrada.
	_spawn_groups.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var aid: String = str(a.get("id", ""))
		var bid: String = str(b.get("id", ""))
		if aid == bid:
			var at: String = str(a.get("id_tipo", ""))
			var bt: String = str(b.get("id_tipo", ""))
			if at == bt:
				var ax: int = int(a.get("x", 0))
				var bx: int = int(b.get("x", 0))
				if ax == bx:
					return int(a.get("y", 0)) < int(b.get("y", 0))
				return ax < bx
			return at < bt
		return aid < bid
	)

	var occupied: Dictionary = _build_occupied_tiles()
	var events: Array[Dictionary] = []
	for i in range(_spawn_groups.size()):
		var group: Dictionary = _spawn_groups[i]
		var type_id: String = str(group.get("id_tipo", ""))
		if not _mob_defs_by_type.has(type_id):
			# Def ausente: falha deterministica por mob esperado.
			var count_missing: int = int(group.get("count", 0))
			for _k in range(count_missing):
				events.append({
					"type": "spawn_failed",
					"tick": tick,
					"group_id": str(group.get("id", "")),
					"id_tipo": type_id,
					"reason": "missing_mob_def",
				})
			continue
		var defn: Dictionary = _mob_defs_by_type[type_id] as Dictionary
		var res: Dictionary = _Spawner.spawn_group(grid, rng, defn, group, _next_entity_id, occupied, tick)
		_next_entity_id = int(res.get("next_entity_id", _next_entity_id))
		var spawned: Array = res.get("mobs", [] as Array) as Array
		for j in range(spawned.size()):
			var m: Variant = spawned[j]
			if typeof(m) == TYPE_DICTIONARY:
				_mobs.append((m as Dictionary).duplicate(true))
		var evs: Array = res.get("events", [] as Array) as Array
		for j in range(evs.size()):
			var ev: Variant = evs[j]
			if typeof(ev) == TYPE_DICTIONARY:
				events.append(ev as Dictionary)
	_sort_mobs()
	return events


func get_mob(entity_id: int) -> Dictionary:
	var idx: int = _find_mob_index(entity_id)
	if idx == -1:
		return {}
	return (_mobs[idx] as Dictionary).duplicate(true)


func get_mobs() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(_mobs.size()):
		out.append((_mobs[i] as Dictionary).duplicate(true))
	return out


func step() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	# Eventos pendentes (ex.: spawn inicial enfileirado) saem no tick atual.
	if not _pending_events.is_empty():
		for i in range(_pending_events.size()):
			events.append(_pending_events[i] as Dictionary)
		_pending_events = []
	# 0) Respawn de entidades mortas (antes de comandos e combate do tick).
	_resolve_entity_respawns(events)

	# 1) Coletar comandos do tick atual em ordem de chegada.
	var due: Array[Dictionary] = []
	var remaining: Array[Dictionary] = []
	for i in range(_commands.size()):
		var c: Dictionary = _commands[i]
		var cmd_tick_v: Variant = c.get("tick", null)
		if typeof(cmd_tick_v) != TYPE_INT:
			events.append(_reject_event(c, "invalid_tick"))
			continue
		var cmd_tick: int = int(cmd_tick_v)
		if cmd_tick == tick:
			due.append(c)
		elif cmd_tick > tick:
			remaining.append(c)
		else:
			events.append(_reject_event(c, "invalid_tick"))
	_commands = remaining

	# 2) Aplicar comandos do tick.
	for i in range(due.size()):
		_apply_command(due[i], events)

	# 3) Resolver movimento por tick (entidades em ordem de id).
	_resolve_movement(events)

	# 4) Resolver combate do jogador/entidades (persegue alvo e ataca). Ordem por id.
	_resolve_player_combat(events)

	# 5) Resolver mobs (IA + respawn) em ordem de id.
	_resolve_mobs(events)

	# 6) Avancar tick.
	tick += 1
	return events


func _apply_command(cmd: Dictionary, events: Array[Dictionary]) -> void:
	var t: Variant = cmd.get("type", null)
	if typeof(t) != TYPE_STRING:
		events.append(_reject_event(cmd, "invalid_type"))
		return
	var type_name: String = str(t)
	if type_name == "move_to":
		_apply_move_to(cmd, events)
		return
	if type_name == "attack":
		_apply_attack(cmd, events)
		return
	if type_name == "debug_kill":
		_apply_debug_kill(cmd, events)
		return
	events.append(_reject_event(cmd, "unknown_type"))


func _apply_move_to(cmd: Dictionary, events: Array[Dictionary]) -> void:
	var entity_v: Variant = cmd.get("entity_id", null)
	var tx_v: Variant = cmd.get("x", null)
	var ty_v: Variant = cmd.get("y", null)
	if typeof(entity_v) != TYPE_INT or typeof(tx_v) != TYPE_INT or typeof(ty_v) != TYPE_INT:
		events.append(_reject_event(cmd, "invalid_args"))
		return
	var entity_id: int = int(entity_v)
	var tx: int = int(tx_v)
	var ty: int = int(ty_v)
	var idx: int = _find_entity_index(entity_id)
	if idx == -1:
		events.append(_reject_event(cmd, "unknown_entity"))
		return
	var e: Dictionary = _entities[idx]
	if bool(e.get("dead", false)):
		events.append(_reject_event(cmd, "entity_dead"))
		return
	if grid == null or not _point_in_bounds(tx, ty):
		events.append(_reject_event(cmd, "out_of_bounds"))
		return
	var radius: int = int(e.get("radius", DEFAULT_RADIUS_UNITS))
	if not SimMovement.can_occupy(grid, tx, ty, radius):
		events.append(_reject_event(cmd, "blocked_target"))
		return

	# move_to cancela ataque em curso.
	e["attack_target_id"] = -1
	e["attack_cooldown_ticks"] = 0

	var sx: int = int(e.get("x", 0))
	var sy: int = int(e.get("y", 0))
	if sx == tx and sy == ty:
		e["waypoints"] = [] as Array[Dictionary]
		e["wp_index"] = 0
		e["target_x"] = tx
		e["target_y"] = ty
		e["no_progress_ticks"] = 0
		e["moving"] = false
		_entities[idx] = e
		return

	var start_tile_x: int = SimMovement.units_to_tile(sx)
	var start_tile_y: int = SimMovement.units_to_tile(sy)
	var goal_tile_x: int = SimMovement.units_to_tile(tx)
	var goal_tile_y: int = SimMovement.units_to_tile(ty)
	var waypoints: Array[Dictionary] = [] as Array[Dictionary]
	if start_tile_x != goal_tile_x or start_tile_y != goal_tile_y:
		var tile_path: Array[Dictionary] = SimAStar.find_path(grid, start_tile_x, start_tile_y, goal_tile_x, goal_tile_y)
		if tile_path.is_empty():
			events.append(_reject_event(cmd, "no_path"))
			return
		var centers: Array[Dictionary] = SimMovement.path_tiles_to_centers(tile_path)
		waypoints = SimMovement.smooth_waypoints(grid, sx, sy, centers, radius, 250)
	# Garante destino final como ultimo waypoint.
	if waypoints.is_empty():
		waypoints.append({"x": tx, "y": ty})
	else:
		var last: Dictionary = waypoints[waypoints.size() - 1]
		if int(last.get("x", 0)) != tx or int(last.get("y", 0)) != ty:
			waypoints.append({"x": tx, "y": ty})
			waypoints = SimMovement.smooth_waypoints(grid, sx, sy, waypoints, radius, 250)
			if waypoints.is_empty() or int((waypoints[waypoints.size() - 1] as Dictionary).get("x", -1)) != tx or int((waypoints[waypoints.size() - 1] as Dictionary).get("y", -1)) != ty:
				waypoints.append({"x": tx, "y": ty})

	e["waypoints"] = waypoints
	e["wp_index"] = 0
	e["target_x"] = tx
	e["target_y"] = ty
	e["no_progress_ticks"] = 0
	e["moving"] = true
	_entities[idx] = e


func _resolve_movement(events: Array[Dictionary]) -> void:
	# Ordem fixa por id. Sem colisao entre entidades (fora de escopo).
	for i in range(_entities.size()):
		var e: Dictionary = _entities[i]
		if bool(e.get("dead", false)):
			continue
		if not bool(e.get("moving", false)):
			continue
		var waypoints: Array[Dictionary] = e.get("waypoints", [] as Array[Dictionary]) as Array[Dictionary]
		var wp_index: int = int(e.get("wp_index", 0))
		if wp_index < 0 or wp_index >= waypoints.size():
			e["moving"] = false
			e["waypoints"] = [] as Array[Dictionary]
			e["wp_index"] = 0
			e["no_progress_ticks"] = 0
			_entities[i] = e
			continue

		var cur_x: int = int(e.get("x", 0))
		var cur_y: int = int(e.get("y", 0))
		var step_units: int = int(e.get("step_units", 1))
		var radius: int = int(e.get("radius", DEFAULT_RADIUS_UNITS))
		var wp: Dictionary = waypoints[wp_index]
		var wx: int = int(wp.get("x", 0))
		var wy: int = int(wp.get("y", 0))

		var move_res: Dictionary = SimMovement.move_with_slide(grid, cur_x, cur_y, wx, wy, step_units, radius)
		var nx: int = int(move_res.get("x", cur_x))
		var ny: int = int(move_res.get("y", cur_y))
		var blocked: bool = bool(move_res.get("blocked", false))
		var moved: bool = (nx != cur_x or ny != cur_y)

		if moved:
			var dir: int = SimMovement.dir8_from_delta(nx - cur_x, ny - cur_y)
			e["x"] = nx
			e["y"] = ny
			e["no_progress_ticks"] = 0
			events.append({
				"type": "moved",
				"tick": tick,
				"entity_id": int(e.get("id", 0)),
				"x": nx,
				"y": ny,
				"dir": dir,
			})
			# Avanca waypoint se chegou no waypoint atual.
			if nx == wx and ny == wy:
				wp_index += 1
				e["wp_index"] = wp_index
			# Chegou ao destino final?
			var tx: int = int(e.get("target_x", nx))
			var ty: int = int(e.get("target_y", ny))
			if nx == tx and ny == ty:
				e["moving"] = false
				e["waypoints"] = [] as Array[Dictionary]
				e["wp_index"] = 0
				e["no_progress_ticks"] = 0
				events.append({
					"type": "arrived",
					"tick": tick,
					"entity_id": int(e.get("id", 0)),
				})
			_entities[i] = e
			continue

		# Sem progresso neste tick.
		var no_prog: int = int(e.get("no_progress_ticks", 0)) + 1
		e["no_progress_ticks"] = no_prog
		# Se waypoint atual ficou inalcancavel por bloqueio/sem movimento, tenta proximo? Nao: spec pede move_blocked apos 5 ticks sem progresso.
		if no_prog >= MOVE_BLOCKED_TICKS:
			e["moving"] = false
			e["waypoints"] = [] as Array[Dictionary]
			e["wp_index"] = 0
			e["no_progress_ticks"] = 0
			_entities[i] = e
			events.append({
				"type": "move_blocked",
				"tick": tick,
				"entity_id": int(e.get("id", 0)),
				"reason": "no_progress",
			})
		else:
			_entities[i] = e
			# bloqueio pontual sem progresso acumulado suficiente nao emite evento (silencioso ate limite)
			# mas mantem estado para tentar novamente no proximo tick.
			if blocked:
				pass


func _resolve_player_combat(events: Array[Dictionary]) -> void:
	# Ordem fixa por id. Apenas entidades (jogadores/controlados) atacam mobs nesta etapa.
	for i in range(_entities.size()):
		var e: Dictionary = _entities[i]
		if bool(e.get("dead", false)):
			continue
		var target_id: int = int(e.get("attack_target_id", -1))
		if target_id < 0:
			continue
		var mob_idx: int = _find_mob_index(target_id)
		if mob_idx == -1:
			e["attack_target_id"] = -1
			e["attack_cooldown_ticks"] = 0
			_entities[i] = e
			continue
		var m: Dictionary = _mobs[mob_idx]
		if bool(m.get("dead", false)):
			e["attack_target_id"] = -1
			e["attack_cooldown_ticks"] = 0
			_entities[i] = e
			continue

		# Fora de leash do jogador encerra o ataque (se leash_range definido > 0).
		var leash_range: int = int(e.get("leash_range", 0))
		if leash_range > 0:
			var spawn_x: int = int(e.get("spawn_x", int(e.get("x", 0))))
			var spawn_y: int = int(e.get("spawn_y", int(e.get("y", 0))))
			var target_cx: int = int(m.get("ux", SimMovement.tile_center_units(int(m.get("x", 0)), int(m.get("y", 0))).get("x", 0)))
			var target_cy: int = int(m.get("uy", SimMovement.tile_center_units(int(m.get("x", 0)), int(m.get("y", 0))).get("y", 0)))
			var dist_home2: int = SimMobAI.dist2(target_cx, target_cy, spawn_x, spawn_y)
			if dist_home2 > leash_range * leash_range:
				e["attack_target_id"] = -1
				e["attack_cooldown_ticks"] = 0
				_entities[i] = e
				continue

		var ex: int = int(e.get("x", 0))
		var ey: int = int(e.get("y", 0))
		var mx: int = int(m.get("ux", SimMovement.tile_center_units(int(m.get("x", 0)), int(m.get("y", 0))).get("x", 0)))
		var my: int = int(m.get("uy", SimMovement.tile_center_units(int(m.get("x", 0)), int(m.get("y", 0))).get("y", 0)))
		var attack_range: int = int(e.get("attack_range", 0))
		if not SimCombat.in_attack_range(ex, ey, mx, my, attack_range):
			# Persegue: atualiza caminho para a posicao atual do alvo.
			_set_entity_path_to_point(e, mx, my)
			_entities[i] = e
			continue

		# Em range: para de mover para atacar.
		e["moving"] = false
		e["waypoints"] = [] as Array[Dictionary]
		e["wp_index"] = 0
		e["no_progress_ticks"] = 0

		var cd: int = int(e.get("attack_cooldown_ticks", 0))
		if cd > 0:
			e["attack_cooldown_ticks"] = cd - 1
			_entities[i] = e
			continue

		# Ataca.
		var source_id: int = int(e.get("id", 0))
		events.append({
			"type": "attacked",
			"tick": tick,
			"source_id": source_id,
			"target_id": target_id,
		})
		var amount: int = SimDamage.compute(int(e.get("ataque", 0)), int(m.get("defesa", 0)))
		var hp_before: int = int(m.get("hp", 0))
		var hp_after: int = hp_before - amount
		if hp_after < 0:
			hp_after = 0
		m["hp"] = hp_after
		events.append({
			"type": "damaged",
			"tick": tick,
			"target_id": target_id,
			"source_id": source_id,
			"amount": amount,
			"hp": hp_after,
		})

		# Intervalo apos ataque (cooldown em ticks). Se intervalo 1, pode atacar no proximo tick.
		var interval_ticks: int = int(e.get("attack_interval_ticks", SimCombat.ms_to_ticks(int(e.get("attack_interval_ms", 1000)))))
		if interval_ticks < 1:
			interval_ticks = 1
		e["attack_cooldown_ticks"] = interval_ticks - 1

		if hp_after <= 0:
			_kill_mob(mob_idx, m, source_id, events)
			e["attack_target_id"] = -1
			e["attack_cooldown_ticks"] = 0
		else:
			# mob passivo atacado retalia (vira chase) - regras de leash do 32.
			_mob_retaliate_on_hit(m, source_id, events)
			_mobs[mob_idx] = m

		_entities[i] = e


func _set_entity_path_to_point(e: Dictionary, target_x: int, target_y: int) -> void:
	var sx: int = int(e.get("x", 0))
	var sy: int = int(e.get("y", 0))
	var radius: int = int(e.get("radius", DEFAULT_RADIUS_UNITS))
	var start_tile_x: int = SimMovement.units_to_tile(sx)
	var start_tile_y: int = SimMovement.units_to_tile(sy)
	var goal_tile_x: int = SimMovement.units_to_tile(target_x)
	var goal_tile_y: int = SimMovement.units_to_tile(target_y)
	var waypoints: Array[Dictionary] = [] as Array[Dictionary]
	if start_tile_x != goal_tile_x or start_tile_y != goal_tile_y:
		var tile_path: Array[Dictionary] = SimAStar.find_path(grid, start_tile_x, start_tile_y, goal_tile_x, goal_tile_y)
		if tile_path.is_empty():
			waypoints = [{"x": target_x, "y": target_y}] as Array[Dictionary]
		else:
			var centers: Array[Dictionary] = SimMovement.path_tiles_to_centers(tile_path)
			waypoints = SimMovement.smooth_waypoints(grid, sx, sy, centers, radius, 250)
	if waypoints.is_empty():
		waypoints.append({"x": target_x, "y": target_y})
	else:
		var last: Dictionary = waypoints[waypoints.size() - 1]
		if int(last.get("x", 0)) != target_x or int(last.get("y", 0)) != target_y:
			waypoints.append({"x": target_x, "y": target_y})
			waypoints = SimMovement.smooth_waypoints(grid, sx, sy, waypoints, radius, 250)
			if waypoints.is_empty() or int((waypoints[waypoints.size() - 1] as Dictionary).get("x", -1)) != target_x or int((waypoints[waypoints.size() - 1] as Dictionary).get("y", -1)) != target_y:
				waypoints.append({"x": target_x, "y": target_y})
	e["waypoints"] = waypoints
	e["wp_index"] = 0
	e["target_x"] = target_x
	e["target_y"] = target_y
	e["moving"] = true
	e["no_progress_ticks"] = 0


func _resolve_entity_respawns(events: Array[Dictionary]) -> void:
	# Ordem por id. O timer comeca no tick da morte e chega a zero no tick do respawn.
	for i in range(_entities.size()):
		var e: Dictionary = _entities[i]
		if not bool(e.get("dead", false)):
			continue
		var remain: int = int(e.get("respawn_ticks_remaining", 0))
		if remain <= 0:
			continue
		remain -= 1
		e["respawn_ticks_remaining"] = remain
		_entities[i] = e
		if remain <= 0:
			_respawn_entity(i, e, events)


func _respawn_entity(index: int, e: Dictionary, events: Array[Dictionary]) -> void:
	var sx: int = int(e.get("spawn_x", int(e.get("x", 0))))
	var sy: int = int(e.get("spawn_y", int(e.get("y", 0))))
	e["dead"] = false
	e["hp"] = int(e.get("hp_max", 1))
	e["x"] = sx
	e["y"] = sy
	e["respawn_ticks_remaining"] = 0
	e["moving"] = false
	e["waypoints"] = [] as Array[Dictionary]
	e["wp_index"] = 0
	e["no_progress_ticks"] = 0
	e["target_x"] = sx
	e["target_y"] = sy
	e["attack_target_id"] = -1
	e["attack_cooldown_ticks"] = 0
	_entities[index] = e
	events.append({
		"type": "player_respawned",
		"tick": tick,
		"entity_id": int(e.get("id", 0)),
		"x": sx,
		"y": sy,
		"hp": int(e.get("hp", 0)),
	})


func _kill_player(index: int, e: Dictionary, killer_id: int, events: Array[Dictionary]) -> void:
	e["dead"] = true
	e["hp"] = 0
	e["respawn_ticks_remaining"] = SimCombat.ms_to_ticks(PLAYER_RESPAWN_MS)
	e["moving"] = false
	e["waypoints"] = [] as Array[Dictionary]
	e["wp_index"] = 0
	e["no_progress_ticks"] = 0
	e["attack_target_id"] = -1
	e["attack_cooldown_ticks"] = 0
	_entities[index] = e
	events.append({
		"type": "player_died",
		"tick": tick,
		"entity_id": int(e.get("id", 0)),
		"killer_id": killer_id,
	})


func _kill_mob(index: int, m: Dictionary, killer_id: int, events: Array[Dictionary]) -> void:
	m["dead"] = true
	m["hp"] = 0
	# +1 porque o decremento acontece no mesmo step (fase de mobs / ou depois).
	m["respawn_ticks_remaining"] = _MobAI.ms_to_ticks(int(m.get("respawn_ms", 0))) + 1
	m["state"] = "idle"
	m["waypoints"] = [] as Array[Dictionary]
	m["wp_index"] = 0
	m["no_progress_ticks"] = 0
	m["repath_ticks_remaining"] = 0
	m["has_target"] = false
	_mobs[index] = m
	events.append({
		"type": "died",
		"tick": tick,
		"entity_id": int(m.get("id", 0)),
		"killer_id": killer_id,
	})


func _mob_retaliate_on_hit(m: Dictionary, attacker_id: int, events: Array[Dictionary]) -> void:
	# Passivo atacado: vira chase contra o atacante (retaliacao), com regras de leash do 32.
	# Nesta etapa o atacante relevante e o jogador/controlado; IA de chase usa posicao do player.
	if bool(m.get("dead", false)):
		return
	var behavior: String = str(m.get("behavior", "passive"))
	if behavior != "passive":
		return
	var state: String = str(m.get("state", "idle"))
	if state == "returning":
		return
	if state != "chase":
		_set_mob_state(m, "chase", events)
	m["has_target"] = true
	m["target_entity_id"] = attacker_id
	m["repath_ticks_remaining"] = 0
	m["no_progress_ticks"] = 0


func _apply_attack(cmd: Dictionary, events: Array[Dictionary]) -> void:
	var entity_v: Variant = cmd.get("entity_id", null)
	var target_v: Variant = cmd.get("target_id", null)
	if typeof(entity_v) != TYPE_INT or typeof(target_v) != TYPE_INT:
		events.append(_reject_event(cmd, "invalid_args"))
		return
	var entity_id: int = int(entity_v)
	var target_id: int = int(target_v)
	var idx: int = _find_entity_index(entity_id)
	if idx == -1:
		events.append(_reject_event(cmd, "unknown_entity"))
		return
	var e: Dictionary = _entities[idx]
	if bool(e.get("dead", false)):
		events.append(_reject_event(cmd, "entity_dead"))
		return
	if target_id == entity_id:
		events.append(_reject_event(cmd, "invalid_target"))
		return
	var mob_idx: int = _find_mob_index(target_id)
	if mob_idx == -1:
		events.append(_reject_event(cmd, "target_not_found"))
		return
	var m: Dictionary = _mobs[mob_idx]
	if bool(m.get("dead", false)):
		events.append(_reject_event(cmd, "target_dead"))
		return
	# Inicia/atualiza ordem de ataque. Perseguicao e acerto resolvidos no step.
	e["attack_target_id"] = target_id
	e["attack_cooldown_ticks"] = 0
	# Nao limpa movimento aqui; _resolve_player_combat decide perseguir/parar.
	_entities[idx] = e


func _apply_debug_kill(cmd: Dictionary, events: Array[Dictionary]) -> void:
	if not debug_mode:
		events.append(_reject_event(cmd, "debug_only"))
		return
	var entity_v: Variant = cmd.get("entity_id", null)
	if typeof(entity_v) != TYPE_INT:
		events.append(_reject_event(cmd, "invalid_args"))
		return
	var entity_id: int = int(entity_v)
	var idx: int = _find_mob_index(entity_id)
	if idx == -1:
		events.append(_reject_event(cmd, "unknown_entity"))
		return
	var m: Dictionary = _mobs[idx]
	if bool(m.get("dead", false)):
		return
	m["dead"] = true
	# +1 porque o decremento acontece no mesmo step do kill (fase de mobs).
	m["respawn_ticks_remaining"] = _MobAI.ms_to_ticks(int(m.get("respawn_ms", 0))) + 1
	m["state"] = "idle"
	m["waypoints"] = [] as Array[Dictionary]
	m["wp_index"] = 0
	m["no_progress_ticks"] = 0
	m["repath_ticks_remaining"] = 0
	m["has_target"] = false
	_mobs[idx] = m
	events.append({
		"type": "mob_died",
		"tick": tick,
		"entity_id": entity_id,
	})


func _resolve_mobs(events: Array[Dictionary]) -> void:
	# Ordem fixa por id. Sem colisao entre entidades.
	for i in range(_mobs.size()):
		var m: Dictionary = _mobs[i]
		var dead: bool = bool(m.get("dead", false))
		if dead:
			var remain: int = int(m.get("respawn_ticks_remaining", 0))
			if remain > 0:
				remain -= 1
				m["respawn_ticks_remaining"] = remain
			if remain <= 0:
				_respawn_mob(i, m, events)
			else:
				_mobs[i] = m
			continue

		_ensure_mob_runtime_defaults(m)
		var target: Dictionary = _mob_target_entity(m)
		var has_target: bool = not target.is_empty()
		var target_id: int = int(target.get("id", -1))
		var target_x: int = int(target.get("x", 0))
		var target_y: int = int(target.get("y", 0))
		var behavior: String = str(m.get("behavior", "passive"))
		var state: String = str(m.get("state", "idle"))
		var mx: int = int(m.get("ux", 0))
		var my: int = int(m.get("uy", 0))
		var home_tx: int = int(m.get("home_x", 0))
		var home_ty: int = int(m.get("home_y", 0))
		var home_c: Dictionary = SimMovement.tile_center_units(home_tx, home_ty)
		var home_x: int = int(home_c.get("x", 0))
		var home_y: int = int(home_c.get("y", 0))
		var radius: int = int(m.get("radius", DEFAULT_RADIUS_UNITS))
		var aggro_range: int = int(m.get("aggro_range", 0))
		var leash_range: int = int(m.get("leash_range", 0))
		var attack_range: int = int(m.get("attack_range", 0))

		# Leash: se passou de leash_range de home (ou perder alvo durante chase) -> returning e ignora aggro.
		var dist_home2: int = _MobAI.dist2(mx, my, home_x, home_y)
		var beyond_leash: bool = dist_home2 > leash_range * leash_range
		if state == "chase":
			if not has_target or beyond_leash:
				_set_mob_state(m, "returning", events)
				state = "returning"
				m["has_target"] = false
				m["target_entity_id"] = -1
				m["waypoints"] = [] as Array[Dictionary]
				m["wp_index"] = 0
				m["repath_ticks_remaining"] = 0
				m["no_progress_ticks"] = 0
		elif state == "returning":
			# ignora aggro enquanto returning
			pass
		elif state == "idle":
			if behavior == "aggressive" and has_target:
				if _MobAI.in_range_sq(mx, my, target_x, target_y, aggro_range):
					_set_mob_state(m, "chase", events)
					state = "chase"
					m["has_target"] = true
					m["target_entity_id"] = target_id
					m["repath_ticks_remaining"] = 0
					m["no_progress_ticks"] = 0
					# caminho inicial sera calculado abaixo no bloco chase

		# Executa estado atual.
		if state == "idle":
			m["waypoints"] = [] as Array[Dictionary]
			m["wp_index"] = 0
			m["repath_ticks_remaining"] = 0
			m["no_progress_ticks"] = 0
			_mobs[i] = m
			continue

		if state == "returning":
			# Se ja chegou em home, volta a idle.
			if mx == home_x and my == home_y:
				m["waypoints"] = [] as Array[Dictionary]
				m["wp_index"] = 0
				m["repath_ticks_remaining"] = 0
				m["no_progress_ticks"] = 0
				_set_mob_state(m, "idle", events)
				_mobs[i] = m
				continue
			# Repath simples: se sem caminho, calcula caminho para home.
			var wps_r: Array[Dictionary] = m.get("waypoints", [] as Array[Dictionary]) as Array[Dictionary]
			if wps_r.is_empty():
				var path_home: Array[Dictionary] = _MobAI.build_path_to_point(grid, mx, my, home_x, home_y, radius)
				if path_home.is_empty():
					# Sem caminho: tenta passo direto; se falhar, fica parado (sem evento extra).
					path_home = [{"x": home_x, "y": home_y}] as Array[Dictionary]
				m["waypoints"] = path_home
				m["wp_index"] = 0
			_step_mob_along_path(m, events, true)
			# chegada em home tratada no proximo tick ou abaixo se step chegou exatamente
			mx = int(m.get("ux", 0))
			my = int(m.get("uy", 0))
			if mx == home_x and my == home_y:
				m["waypoints"] = [] as Array[Dictionary]
				m["wp_index"] = 0
				m["no_progress_ticks"] = 0
				_set_mob_state(m, "idle", events)
			_mobs[i] = m
			continue

		if state == "chase":
			if not has_target:
				_set_mob_state(m, "returning", events)
				m["has_target"] = false
				m["target_entity_id"] = -1
				m["waypoints"] = [] as Array[Dictionary]
				m["wp_index"] = 0
				m["repath_ticks_remaining"] = 0
				_mobs[i] = m
				continue
			# Se passou de leash (checa de novo apos possivel movimento anterior? aqui antes de mover)
			dist_home2 = _MobAI.dist2(mx, my, home_x, home_y)
			if dist_home2 > leash_range * leash_range:
				_set_mob_state(m, "returning", events)
				m["has_target"] = false
				m["target_entity_id"] = -1
				m["waypoints"] = [] as Array[Dictionary]
				m["wp_index"] = 0
				m["repath_ticks_remaining"] = 0
				_mobs[i] = m
				continue
			# Cooldown de ataque avanca a cada tick de chase.
			var mob_cd: int = int(m.get("attack_cooldown_ticks", 0))
			if mob_cd > 0:
				m["attack_cooldown_ticks"] = mob_cd - 1
			# Dentro do attack_range: para e emite mob_in_range.
			if _MobAI.in_range_sq(mx, my, target_x, target_y, attack_range):
				m["waypoints"] = [] as Array[Dictionary]
				m["wp_index"] = 0
				m["repath_ticks_remaining"] = 0
				m["no_progress_ticks"] = 0
				events.append({
					"type": "mob_in_range",
					"tick": tick,
					"entity_id": int(m.get("id", 0)),
					"target_id": target_id,
				})
				_resolve_mob_attack(m, target_id, events)
				_mobs[i] = m
				continue

			# Repath a cada 5 ticks (contador 0 => recalcula agora).
			var repath_left: int = int(m.get("repath_ticks_remaining", 0))
			var need_repath: bool = repath_left <= 0 or (m.get("waypoints", [] as Array[Dictionary]) as Array).is_empty()
			if need_repath:
				var path_to_player: Array[Dictionary] = _MobAI.build_path_to_point(grid, mx, my, target_x, target_y, radius)
				if path_to_player.is_empty():
					# Sem caminho: tenta ir direto ao ponto do player (pode falhar por colisao).
					path_to_player = [{"x": target_x, "y": target_y}] as Array[Dictionary]
				m["waypoints"] = path_to_player
				m["wp_index"] = 0
				m["repath_ticks_remaining"] = _MobAI.REPATH_TICKS - 1
			else:
				m["repath_ticks_remaining"] = repath_left - 1

			_step_mob_along_path(m, events, false)
			# Apos mover, se entrou em attack_range, emite no proximo tick (estado sera reavaliado).
			_mobs[i] = m
			continue

		_mobs[i] = m


func _resolve_mob_attack(m: Dictionary, target_id: int, events: Array[Dictionary]) -> void:
	# Mobs so atacam se a definicao tiver ataque e alcance. Webs sem ataque nao causam dano.
	var ataque: int = int(m.get("ataque", 0))
	if ataque <= 0 or int(m.get("attack_range", 0)) <= 0:
		return
	if int(m.get("attack_cooldown_ticks", 0)) > 0:
		return
	var target_idx: int = _find_entity_index(target_id)
	if target_idx == -1:
		return
	var target_entity: Dictionary = _entities[target_idx]
	if bool(target_entity.get("dead", false)):
		return
	var mob_id: int = int(m.get("id", 0))
	events.append({
		"type": "attacked",
		"tick": tick,
		"source_id": mob_id,
		"target_id": target_id,
	})
	var amount: int = SimDamage.compute(ataque, int(target_entity.get("defesa", 0)))
	var hp_after: int = int(target_entity.get("hp", 0)) - amount
	if hp_after < 0:
		hp_after = 0
	target_entity["hp"] = hp_after
	events.append({
		"type": "damaged",
		"tick": tick,
		"target_id": target_id,
		"source_id": mob_id,
		"amount": amount,
		"hp": hp_after,
	})
	var interval_ticks: int = int(m.get("attack_interval_ticks", SimCombat.ms_to_ticks(int(m.get("attack_interval_ms", 1000)))))
	if interval_ticks < 1:
		interval_ticks = 1
	m["attack_cooldown_ticks"] = interval_ticks
	if hp_after <= 0:
		_kill_player(target_idx, target_entity, mob_id, events)
	else:
		_entities[target_idx] = target_entity


func _step_mob_along_path(m: Dictionary, events: Array[Dictionary], going_home: bool) -> void:
	var waypoints: Array[Dictionary] = m.get("waypoints", [] as Array[Dictionary]) as Array[Dictionary]
	var wp_index: int = int(m.get("wp_index", 0))
	if wp_index < 0 or wp_index >= waypoints.size():
		return
	var cur_x: int = int(m.get("ux", 0))
	var cur_y: int = int(m.get("uy", 0))
	var step_units: int = int(m.get("step_units", 0))
	var radius: int = int(m.get("radius", DEFAULT_RADIUS_UNITS))
	var wp: Dictionary = waypoints[wp_index]
	var wx: int = int(wp.get("x", 0))
	var wy: int = int(wp.get("y", 0))
	if step_units <= 0:
		return
	var move_res: Dictionary = SimMovement.move_with_slide(grid, cur_x, cur_y, wx, wy, step_units, radius)
	var nx: int = int(move_res.get("x", cur_x))
	var ny: int = int(move_res.get("y", cur_y))
	var moved: bool = (nx != cur_x or ny != cur_y)
	if moved:
		m["ux"] = nx
		m["uy"] = ny
		m["no_progress_ticks"] = 0
		if nx == wx and ny == wy:
			m["wp_index"] = wp_index + 1
	else:
		var no_prog: int = int(m.get("no_progress_ticks", 0)) + 1
		m["no_progress_ticks"] = no_prog
		# Se travou indo pra home, tenta recomputar no proximo tick limpando caminho.
		if no_prog >= MOVE_BLOCKED_TICKS:
			m["waypoints"] = [] as Array[Dictionary]
			m["wp_index"] = 0
			m["no_progress_ticks"] = 0
			if going_home:
				# fallback: se preso tentando voltar, teleporte logico nao; apenas solta caminho para nova tentativa.
				pass


func _set_mob_state(m: Dictionary, new_state: String, events: Array[Dictionary]) -> void:
	var old_state: String = str(m.get("state", "idle"))
	if old_state == new_state:
		return
	m["state"] = new_state
	events.append({
		"type": "mob_state",
		"tick": tick,
		"entity_id": int(m.get("id", 0)),
		"state": new_state,
	})


func _ensure_mob_runtime_defaults(m: Dictionary) -> void:
	if not m.has("ux"):
		var hx: int = int(m.get("home_x", int(m.get("x", 0))))
		var hy: int = int(m.get("home_y", int(m.get("y", 0))))
		var home_c: Dictionary = SimMovement.tile_center_units(hx, hy)
		m["ux"] = int(home_c.get("x", hx * SimMovement.UNITS_PER_TILE))
		m["uy"] = int(home_c.get("y", hy * SimMovement.UNITS_PER_TILE))
	if not m.has("uy"):
		m["uy"] = int(m.get("ux", 0))
	if not m.has("waypoints"):
		m["waypoints"] = [] as Array[Dictionary]
	if not m.has("wp_index"):
		m["wp_index"] = 0
	if not m.has("no_progress_ticks"):
		m["no_progress_ticks"] = 0
	if not m.has("repath_ticks_remaining"):
		m["repath_ticks_remaining"] = 0
	if not m.has("has_target"):
		m["has_target"] = false
	if not m.has("ataque"):
		m["ataque"] = 0
	if not m.has("defesa"):
		m["defesa"] = 0
	if not m.has("attack_interval_ms"):
		m["attack_interval_ms"] = 1000
	if not m.has("attack_interval_ticks"):
		m["attack_interval_ticks"] = SimCombat.ms_to_ticks(int(m.get("attack_interval_ms", 1000)))
	if not m.has("attack_cooldown_ticks"):
		m["attack_cooldown_ticks"] = 0
	if not m.has("target_entity_id"):
		m["target_entity_id"] = -1


func _get_primary_player() -> Dictionary:
	# Entidade viva de menor id e o jogador/controlado (ordem ja garantida).
	for i in range(_entities.size()):
		var e: Dictionary = _entities[i]
		if not bool(e.get("dead", false)):
			return e
	return {}


func _mob_target_entity(m: Dictionary) -> Dictionary:
	# Retaliacao persegue o atacante especifico; aggro usa a entidade controlada viva.
	var tid: int = int(m.get("target_entity_id", -1))
	if tid >= 0:
		var idx: int = _find_entity_index(tid)
		if idx != -1 and not bool(_entities[idx].get("dead", false)):
			return _entities[idx]
	return _get_primary_player()


func _respawn_mob(index: int, m: Dictionary, events: Array[Dictionary]) -> void:
	var group_id: String = str(m.get("group_id", ""))
	var group: Dictionary = _find_spawn_group(group_id)
	if group.is_empty():
		# Sem grupo: revive em home.
		m["dead"] = false
		m["respawn_ticks_remaining"] = 0
		m["x"] = int(m.get("home_x", int(m.get("x", 0))))
		m["y"] = int(m.get("home_y", int(m.get("y", 0))))
		_reset_mob_runtime_after_spawn(m)
		_mobs[index] = m
		events.append(_mob_spawned_event(m))
		_set_mob_state(m, "idle", events)
		return

	# Ocupacao atual (ignora o proprio mob morto).
	var occupied: Dictionary = _build_occupied_tiles()
	var center_x: int = int(group.get("x", int(m.get("home_x", 0))))
	var center_y: int = int(group.get("y", int(m.get("home_y", 0))))
	var radius: int = int(group.get("radius", 0))
	var pos: Dictionary = _pick_free_tile_for_respawn(center_x, center_y, radius, occupied)
	var ok: bool = bool(pos.get("ok", false))
	if not ok:
		# Nao conseguiu nascer agora: tenta novamente no proximo tick (mantem dead).
		m["respawn_ticks_remaining"] = 1
		_mobs[index] = m
		events.append({
			"type": "spawn_failed",
			"tick": tick,
			"group_id": group_id,
			"id_tipo": str(m.get("tipo", "")),
			"reason": "no_free_tile",
		})
		return
	var x: int = int(pos.get("x", 0))
	var y: int = int(pos.get("y", 0))
	m["dead"] = false
	m["respawn_ticks_remaining"] = 0
	m["x"] = x
	m["y"] = y
	m["home_x"] = x
	m["home_y"] = y
	_reset_mob_runtime_after_spawn(m)
	_mobs[index] = m
	events.append(_mob_spawned_event(m))
	# estado ja e idle por reset; nao emite transicao redundante.


func _mob_spawned_event(m: Dictionary) -> Dictionary:
	return {
		"type": "mob_spawned",
		"tick": tick,
		"entity_id": int(m.get("id", 0)),
		"tipo": str(m.get("tipo", "")),
		"x": int(m.get("x", 0)),
		"y": int(m.get("y", 0)),
	}


func _reset_mob_runtime_after_spawn(m: Dictionary) -> void:
	var home_c: Dictionary = SimMovement.tile_center_units(int(m.get("x", 0)), int(m.get("y", 0)))
	m["ux"] = int(home_c.get("x", 0))
	m["uy"] = int(home_c.get("y", 0))
	m["state"] = "idle"
	m["waypoints"] = [] as Array[Dictionary]
	m["wp_index"] = 0
	m["no_progress_ticks"] = 0
	m["repath_ticks_remaining"] = 0
	m["has_target"] = false
	m["target_entity_id"] = -1
	m["attack_cooldown_ticks"] = 0
	m["hp"] = int(m.get("max_hp", int(m.get("hp", 1))))


func _pick_free_tile_for_respawn(center_x: int, center_y: int, radius: int, occupied: Dictionary) -> Dictionary:
	# Mesma logica do spawner (deterministica via RNG da sim), local para evitar dependencia estatica circular.
	var r2: int = radius * radius
	var diameter: int = radius * 2 + 1
	if diameter <= 0:
		diameter = 1
	for _attempt in range(20):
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
		var key: String = str(x) + ":" + str(y)
		if occupied.has(key):
			continue
		return {"ok": true, "x": x, "y": y}
	return {"ok": false}


func _find_spawn_group(group_id: String) -> Dictionary:
	for i in range(_spawn_groups.size()):
		var g: Dictionary = _spawn_groups[i]
		if str(g.get("id", "")) == group_id:
			return g
	return {}


func _reject_event(cmd: Dictionary, reason: String) -> Dictionary:
	var ev: Dictionary = {
		"type": "command_rejected",
		"tick": tick,
		"reason": reason,
	}
	if cmd.has("type") and typeof(cmd.get("type")) == TYPE_STRING:
		ev["command_type"] = str(cmd.get("type"))
	if cmd.has("entity_id") and typeof(cmd.get("entity_id")) == TYPE_INT:
		ev["entity_id"] = int(cmd.get("entity_id"))
	if cmd.has("_seq") and typeof(cmd.get("_seq")) == TYPE_INT:
		ev["cmd_seq"] = int(cmd.get("_seq"))
	return ev


func _find_entity_index(entity_id: int) -> int:
	for i in range(_entities.size()):
		var e: Dictionary = _entities[i]
		if int(e.get("id", -1)) == entity_id:
			return i
	return -1


func _find_mob_index(entity_id: int) -> int:
	for i in range(_mobs.size()):
		var m: Dictionary = _mobs[i]
		if int(m.get("id", -1)) == entity_id:
			return i
	return -1


func _sort_entities() -> void:
	_entities.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)


func _sort_mobs() -> void:
	_mobs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)


func _build_occupied_tiles() -> Dictionary:
	var occupied: Dictionary = {}
	# Player/entidades de movimento ocupam tile (convertido de subunidades).
	for i in range(_entities.size()):
		var e: Dictionary = _entities[i]
		var tx: int = SimMovement.units_to_tile(int(e.get("x", 0)))
		var ty: int = SimMovement.units_to_tile(int(e.get("y", 0)))
		occupied[str(tx) + ":" + str(ty)] = true
	for i in range(_mobs.size()):
		var m: Dictionary = _mobs[i]
		if bool(m.get("dead", false)):
			continue
		var mx: int = int(m.get("x", 0))
		var my: int = int(m.get("y", 0))
		occupied[str(mx) + ":" + str(my)] = true
	return occupied


func _point_in_bounds(x: int, y: int) -> bool:
	# Limites em subunidades: [0, width*UNITS_PER_TILE] x [0, height*UNITS_PER_TILE]
	if grid == null:
		return false
	var max_x: int = grid.width * SimMovement.UNITS_PER_TILE
	var max_y: int = grid.height * SimMovement.UNITS_PER_TILE
	return x >= 0 and y >= 0 and x <= max_x and y <= max_y
