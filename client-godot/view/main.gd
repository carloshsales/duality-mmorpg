extends Node2D
## View mínima do MVP: lê eventos do LocalServer e envia comandos de clique.
## Não referencia SimWorld, SimGrid nem SimAStar diretamente.
## Posições em subunidades (inteiro, 1000 por tile) vindas da sim; view converte para pixels.

const TILE_SIZE: float = 48.0
const UNITS_PER_TILE: int = 1000
const LocalServerScript = preload("res://adapters/local_server.gd")
const EntityViewScript = preload("res://view/entity_view.gd")

var _server: LocalServerScript
var _entity_views: Dictionary = {}
var _map_width: int = 0
var _map_height: int = 0
var _walls: Array[int] = []
var _accumulator: float = 0.0
var _player_id: int = 1


func _ready() -> void:
	_server = LocalServerScript.new()
	_server.events.connect(_on_events)
	var map_lines: Array[String] = [
		"............",
		"..##........",
		"..##....#...",
		"........#...",
		"....##..#...",
		"....##......",
		"............",
		"............",
	]
	# Posição inicial em subunidades (centro do tile 3,3).
	var start_x: int = 3 * UNITS_PER_TILE + UNITS_PER_TILE / 2
	var start_y: int = 3 * UNITS_PER_TILE + UNITS_PER_TILE / 2
	var entities: Array[Dictionary] = [
		{"id": 1, "x": start_x, "y": start_y, "speed_ms_per_tile": 100, "role": "player"},
	]
	_server.configure(map_lines, entities)


func _process(delta: float) -> void:
	if _server == null:
		return
	var tick_duration: float = 1.0 / float(_server.ticks_per_second)
	_accumulator += delta
	if _accumulator > tick_duration * 4.0:
		_accumulator = tick_duration
	while _accumulator >= tick_duration:
		_accumulator -= tick_duration
		_server.step()
	for entity_id in _entity_views.keys():
		var view: EntityViewScript = _entity_views[entity_id] as EntityViewScript
		if view != null:
			view.advance(delta)


func _unhandled_input(event: InputEvent) -> void:
	if _server == null:
		return
	if event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT or not mouse.pressed:
			return
		var target: Dictionary = _units_from_position(mouse.position)
		_server.send_command({
			"type": "move_to",
			"entity_id": _player_id,
			"x": int(target.get("x", 0)),
			"y": int(target.get("y", 0)),
		})


func _on_events(batch: Array) -> void:
	for i in range(batch.size()):
		var ev: Dictionary = batch[i]
		var type_name: String = str(ev.get("type", ""))
		if type_name == "map_ready":
			_apply_map_ready(ev)
		elif type_name == "entity_spawned":
			_spawn_entity(ev)
		elif type_name == "moved" or type_name == "move_blocked":
			_apply_entity_event(ev)


func _apply_map_ready(ev: Dictionary) -> void:
	_map_width = int(ev.get("width", 0))
	_map_height = int(ev.get("height", 0))
	_walls.clear()
	var walls_variant: Variant = ev.get("walls", [])
	if typeof(walls_variant) == TYPE_ARRAY:
		for wall in (walls_variant as Array):
			_walls.append(int(wall))
	queue_redraw()


func _spawn_entity(ev: Dictionary) -> void:
	var entity_id: int = int(ev.get("entity_id", -1))
	if entity_id < 0:
		return
	if _entity_views.has(entity_id):
		_apply_entity_event(ev)
		return
	var view: EntityViewScript = EntityViewScript.new()
	view.setup(
		entity_id,
		str(ev.get("role", "player")),
		int(ev.get("x", 0)),
		int(ev.get("y", 0)),
		TILE_SIZE,
		UNITS_PER_TILE,
		1.0 / float(_server.ticks_per_second)
	)
	add_child(view)
	_entity_views[entity_id] = view


func _apply_entity_event(ev: Dictionary) -> void:
	var entity_id: int = int(ev.get("entity_id", -1))
	if not _entity_views.has(entity_id):
		_spawn_entity(ev)
		return
	var view: EntityViewScript = _entity_views[entity_id] as EntityViewScript
	if view != null:
		view.apply_event(ev)


func _units_from_position(p: Vector2) -> Dictionary:
	# Converte pixels para subunidades inteiras (ponto livre), clamp no mapa.
	var ux: int = int(round(p.x / TILE_SIZE * float(UNITS_PER_TILE)))
	var uy: int = int(round(p.y / TILE_SIZE * float(UNITS_PER_TILE)))
	var max_x: int = _map_width * UNITS_PER_TILE
	var max_y: int = _map_height * UNITS_PER_TILE
	if max_x > 0:
		ux = clampi(ux, 0, max_x)
	else:
		ux = maxi(0, ux)
	if max_y > 0:
		uy = clampi(uy, 0, max_y)
	else:
		uy = maxi(0, uy)
	return {"x": ux, "y": uy}


func _draw() -> void:
	if _map_width <= 0 or _map_height <= 0:
		return
	var cell: Vector2 = Vector2(TILE_SIZE, TILE_SIZE)
	for y in range(_map_height):
		for x in range(_map_width):
			var rect: Rect2 = Rect2(Vector2(float(x) * TILE_SIZE, float(y) * TILE_SIZE), cell)
			draw_rect(rect, Color(0.12, 0.15, 0.19), false, 1.0)
	for i in range(_walls.size()):
		var wall: int = _walls[i]
		var wy: int = int(floor(float(wall) / float(_map_width)))
		var wx: int = wall - wy * _map_width
		var wall_rect: Rect2 = Rect2(Vector2(float(wx) * TILE_SIZE, float(wy) * TILE_SIZE), cell)
		draw_rect(wall_rect, Color(0.32, 0.35, 0.40), true)
