class_name LocalServer
extends RefCounted
## Adaptador local: isola a view da sim e aplica latência em ticks.
## Comandos são carimbados com tick futuro; eventos só são entregues no tick de chegada.
## Posições em subunidades (inteiro), repassadas sem conversão.

signal events(batch: Array)

var ticks_per_second: int = SimWorld.TICKS_PER_SECOND
var current_tick: int = 0
var command_latency_ticks: int = 0
var event_latency_ticks: int = 0

var _world: SimWorld = SimWorld.new()
var _roles: Dictionary = {}
var _event_queue: Array[Dictionary] = []


func set_latency_ticks(ticks: int) -> void:
	## Aplica a mesma latência a comandos e eventos (padrão é 0).
	set_command_latency_ticks(ticks)
	set_event_latency_ticks(ticks)


func set_command_latency_ticks(ticks: int) -> void:
	command_latency_ticks = maxi(0, ticks)


func set_event_latency_ticks(ticks: int) -> void:
	event_latency_ticks = maxi(0, ticks)


func configure(map_lines: Array[String], entities: Array[Dictionary]) -> bool:
	## Configura grade e entidades. O estado inicial sai pela mesma signal events.
	## Posições de entidades são em subunidades (inteiro), como na sim.
	if map_lines.is_empty():
		return false
	var height: int = map_lines.size()
	var width: int = 0
	for i in range(map_lines.size()):
		var line: String = map_lines[i]
		width = maxi(width, line.length())
	if width <= 0 or height <= 0:
		return false

	var grid: SimGrid = SimGrid.new(width, height)
	var walls: Array[int] = []
	for y in range(height):
		var line: String = map_lines[y]
		for x in range(width):
			if x < line.length() and line.substr(x, 1) == "#":
				grid.set_blocked(x, y, true)
				walls.append(grid.index(x, y))
	_world.set_grid(grid)

	_roles.clear()
	var batch: Array[Dictionary] = [{
		"type": "map_ready",
		"tick": current_tick,
		"width": width,
		"height": height,
		"walls": walls,
	}]
	for i in range(entities.size()):
		var cfg: Dictionary = entities[i]
		var entity_id: int = int(cfg.get("id", -1))
		var speed_ms: int = int(cfg.get("speed_ms_per_tile", 100))
		var radius: int = int(cfg.get("radius", SimWorld.DEFAULT_RADIUS_UNITS))
		if not _world.add_entity(entity_id, int(cfg.get("x", 0)), int(cfg.get("y", 0)), speed_ms, radius):
			return false
		var role: String = str(cfg.get("role", "player"))
		_roles[entity_id] = role
		var state: Dictionary = _world.get_entity(entity_id)
		batch.append({
			"type": "entity_spawned",
			"tick": current_tick,
			"entity_id": entity_id,
			"x": int(state.get("x", 0)),
			"y": int(state.get("y", 0)),
			"role": role,
		})
	events.emit(batch)
	return true


func send_command(cmd: Dictionary) -> void:
	## A view envia apenas type/entity_id/x/y; o adaptador decide o tick.
	## x,y são subunidades inteiras (ponto livre), repassadas sem conversão.
	var stamped: Dictionary = {
		"type": cmd.get("type", ""),
		"tick": current_tick + command_latency_ticks,
	}
	if cmd.has("entity_id"):
		stamped["entity_id"] = cmd.get("entity_id")
	if cmd.has("x"):
		stamped["x"] = cmd.get("x")
	if cmd.has("y"):
		stamped["y"] = cmd.get("y")
	_world.submit_command(stamped)


func step() -> void:
	## Avança um tick da sim e entrega os eventos cuja latência já venceu.
	var produced: Array[Dictionary] = _world.step()
	for i in range(produced.size()):
		var ev: Dictionary = produced[i].duplicate(true)
		var entity_id: int = int(ev.get("entity_id", -1))
		if _roles.has(entity_id):
			ev["role"] = str(_roles[entity_id])
		_event_queue.append({
			"event": ev,
			"deliver_tick": current_tick + event_latency_ticks,
		})
	_deliver_due_events()
	current_tick += 1


func _deliver_due_events() -> void:
	var due: Array[Dictionary] = []
	var pending: Array[Dictionary] = []
	for i in range(_event_queue.size()):
		var item: Dictionary = _event_queue[i]
		if int(item.get("deliver_tick", 0)) <= current_tick:
			var ev: Variant = item.get("event", null)
			if typeof(ev) == TYPE_DICTIONARY:
				due.append(ev as Dictionary)
		else:
			pending.append(item)
	_event_queue = pending
	if not due.is_empty():
		events.emit(due)
