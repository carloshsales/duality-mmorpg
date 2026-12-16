class_name SimWorld
extends RefCounted
## Mundo deterministico da sim. Tick fixo, comandos por tick, eventos JSON-compativeis.

const TICKS_PER_SECOND: int = 10
const DEFAULT_RADIUS_UNITS: int = 300
const MOVE_BLOCKED_TICKS: int = 5

var tick: int = 0
var grid: SimGrid = SimGrid.new(0, 0)
var _entities: Array[Dictionary] = []
var _commands: Array[Dictionary] = []
var _next_cmd_seq: int = 0


func _init() -> void:
	tick = 0
	grid = SimGrid.new(0, 0)
	_entities = []
	_commands = []
	_next_cmd_seq = 0


func set_grid(new_grid: SimGrid) -> void:
	grid = new_grid


func add_entity(entity_id: int, x: int, y: int, speed_ms_per_tile: int, radius_units: int = DEFAULT_RADIUS_UNITS) -> bool:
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
	var e: Dictionary = {
		"id": entity_id,
		"x": x,
		"y": y,
		"speed_ms_per_tile": speed_ms_per_tile,
		"step_units": step_units,
		"radius": radius_units,
		"waypoints": [] as Array[Dictionary],
		"wp_index": 0,
		"target_x": x,
		"target_y": y,
		"no_progress_ticks": 0,
		"moving": false,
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
	}


func submit_command(cmd: Dictionary) -> void:
	# Armazena comando; validacao/consumo acontece no step do tick correspondente.
	var stored: Dictionary = {
		"type": cmd.get("type", null),
		"tick": cmd.get("tick", null),
		"entity_id": cmd.get("entity_id", null),
		"x": cmd.get("x", null),
		"y": cmd.get("y", null),
		"_seq": _next_cmd_seq,
	}
	_next_cmd_seq += 1
	_commands.append(stored)


func step() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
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

	# 4) Avancar tick.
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
	if grid == null or not _point_in_bounds(tx, ty):
		events.append(_reject_event(cmd, "out_of_bounds"))
		return
	var e: Dictionary = _entities[idx]
	var radius: int = int(e.get("radius", DEFAULT_RADIUS_UNITS))
	if not SimMovement.can_occupy(grid, tx, ty, radius):
		events.append(_reject_event(cmd, "blocked_target"))
		return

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


func _sort_entities() -> void:
	_entities.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)


func _point_in_bounds(x: int, y: int) -> bool:
	# Limites em subunidades: [0, width*UNITS_PER_TILE] x [0, height*UNITS_PER_TILE]
	if grid == null:
		return false
	var max_x: int = grid.width * SimMovement.UNITS_PER_TILE
	var max_y: int = grid.height * SimMovement.UNITS_PER_TILE
	return x >= 0 and y >= 0 and x <= max_x and y <= max_y
