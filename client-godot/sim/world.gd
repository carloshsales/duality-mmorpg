class_name SimWorld
extends RefCounted
## Mundo deterministico da sim. Tick fixo, comandos por tick, eventos JSON-compativeis.

const TICKS_PER_SECOND: int = 10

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


func add_entity(entity_id: int, x: int, y: int, speed_ms_per_tile: int) -> bool:
	if _find_entity_index(entity_id) != -1:
		return false
	if grid == null or not grid.in_bounds(x, y) or grid.is_blocked(x, y):
		return false
	if _entity_at(x, y) != -1:
		return false
	var e: Dictionary = {
		"id": entity_id,
		"x": x,
		"y": y,
		"speed_ms_per_tile": speed_ms_per_tile,
		"move_ticks_per_tile": IMath.ms_to_ticks(speed_ms_per_tile, TICKS_PER_SECOND),
		"path": [] as Array[Dictionary],
		"cooldown": 0,
	}
	_entities.append(e)
	_sort_entities()
	return true


func get_entity(entity_id: int) -> Dictionary:
	var idx: int = _find_entity_index(entity_id)
	if idx == -1:
		return {}
	# Retorna copia rasa para nao expor estado interno.
	var src: Dictionary = _entities[idx]
	return {
		"id": int(src.get("id", 0)),
		"x": int(src.get("x", 0)),
		"y": int(src.get("y", 0)),
		"speed_ms_per_tile": int(src.get("speed_ms_per_tile", 0)),
	}

func submit_command(cmd: Dictionary) -> void:
	# Armazena comando; validacao/consumo acontece no step do tick correspondente.
	# Copia campos conhecidos (sem iterar Dictionary).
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
	if grid == null or not grid.in_bounds(tx, ty):
		events.append(_reject_event(cmd, "out_of_bounds"))
		return
	if grid.is_blocked(tx, ty):
		events.append(_reject_event(cmd, "blocked_target"))
		return
	var e: Dictionary = _entities[idx]
	var sx: int = int(e.get("x", 0))
	var sy: int = int(e.get("y", 0))
	var path: Array[Dictionary] = SimAStar.find_path(grid, sx, sy, tx, ty)
	if path.is_empty():
		# Ja esta no destino: aceita sem erro e sem movimento.
		if sx == tx and sy == ty:
			# limpa caminho pendente
			e["path"] = [] as Array[Dictionary]
			e["cooldown"] = 0
			_entities[idx] = e
			return
		events.append(_reject_event(cmd, "no_path"))
		return
	e["path"] = path
	e["cooldown"] = 0
	_entities[idx] = e


func _resolve_movement(events: Array[Dictionary]) -> void:
	# Ocupacao atual por tile_key -> entity_id. Construida em ordem de id (entidades ordenadas).
	var reserved: Dictionary = {} # tile_key -> entity_id
	for i in range(_entities.size()):
		var e: Dictionary = _entities[i]
		var k: int = _tile_key(int(e.get("x", 0)), int(e.get("y", 0)))
		reserved[k] = int(e.get("id", 0))

	# Primeiro passe: entidades prontas para tentar mover neste tick.
	var wants: Array[Dictionary] = []
	for i in range(_entities.size()):
		var e: Dictionary = _entities[i]
		var path_v: Variant = e.get("path", [] as Array[Dictionary])
		var path: Array[Dictionary] = path_v as Array[Dictionary]
		if path.is_empty():
			continue
		var cooldown: int = int(e.get("cooldown", 0))
		if cooldown > 0:
			cooldown -= 1
			e["cooldown"] = cooldown
			_entities[i] = e
			if cooldown > 0:
				continue
			# cooldown chegou a 0 neste tick: tenta mover
		# cooldown == 0: tenta mover
		var next: Dictionary = path[0]
		var nx: int = int(next.get("x", 0))
		var ny: int = int(next.get("y", 0))
		wants.append({
			"idx": i,
			"entity_id": int(e.get("id", 0)),
			"from_x": int(e.get("x", 0)),
			"from_y": int(e.get("y", 0)),
			"to_x": nx,
			"to_y": ny,
			"to_key": _tile_key(nx, ny),
		})

	# Ordenar intents por entity_id (menor vence). _entities ja esta em ordem de id,
	# mas ordenar por id explicita a regra.
	wants.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("entity_id", 0)) < int(b.get("entity_id", 0))
	)

	for w_i in range(wants.size()):
		var w: Dictionary = wants[w_i]
		var eidx: int = int(w.get("idx", -1))
		if eidx < 0 or eidx >= _entities.size():
			continue
		var e: Dictionary = _entities[eidx]
		var entity_id: int = int(w.get("entity_id", 0))
		var from_x: int = int(w.get("from_x", 0))
		var from_y: int = int(w.get("from_y", 0))
		var to_x: int = int(w.get("to_x", 0))
		var to_y: int = int(w.get("to_y", 0))
		var to_key: int = int(w.get("to_key", 0))
		var from_key: int = _tile_key(from_x, from_y)

		# Se o destino virou bloqueado por parede (nao deveria mudar), ou reservado por outro.
		var blocked: bool = false
		var reason: String = "occupied"
		if grid == null or not grid.in_bounds(to_x, to_y) or grid.is_blocked(to_x, to_y):
			blocked = true
			reason = "blocked"
		elif reserved.has(to_key) and int(reserved[to_key]) != entity_id:
			blocked = true
			reason = "occupied"

		if blocked:
			# Bloqueia movimento: limpa caminho e emite evento.
			e["path"] = [] as Array[Dictionary]
			e["cooldown"] = 0
			_entities[eidx] = e
			events.append({
				"type": "move_blocked",
				"tick": tick,
				"entity_id": entity_id,
				"x": from_x,
				"y": from_y,
				"blocked_x": to_x,
				"blocked_y": to_y,
				"reason": reason,
			})
			continue

		# Move: libera tile antigo, ocupa novo.
		if reserved.has(from_key) and int(reserved[from_key]) == entity_id:
			reserved.erase(from_key)
		reserved[to_key] = entity_id
		e["x"] = to_x
		e["y"] = to_y
		var path: Array[Dictionary] = e.get("path", [] as Array[Dictionary]) as Array[Dictionary]
		var new_path: Array[Dictionary] = []
		for pi in range(path.size()):
			if pi == 0:
				continue
			new_path.append(path[pi])
		e["path"] = new_path
		# Define cooldown para o proximo passo (se houver).
		if new_path.is_empty():
			e["cooldown"] = 0
		else:
			var per_tile: int = int(e.get("move_ticks_per_tile", 1))
			if per_tile < 1:
				per_tile = 1
			# cooldown conta ticks ate o proximo passo; gastamos este tick para mover.
			e["cooldown"] = per_tile - 1
		_entities[eidx] = e
		events.append({
			"type": "moved",
			"tick": tick,
			"entity_id": entity_id,
			"x": to_x,
			"y": to_y,
		})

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


func _entity_at(x: int, y: int) -> int:
	for i in range(_entities.size()):
		var e: Dictionary = _entities[i]
		if int(e.get("x", -999999)) == x and int(e.get("y", -999999)) == y:
			return int(e.get("id", -1))
	return -1


func _sort_entities() -> void:
	_entities.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)


func _tile_key(x: int, y: int) -> int:
	# Chave inteira deterministica. Assume coords dentro da grade.
	return y * grid.width + x

