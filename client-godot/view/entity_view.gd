class_name EntityView
extends Node2D
## View de entidade: seta em 8 direções, cor por papel e interpolação por tick.
## Não conhece a sim: apenas recebe eventos do adaptador.
## Posições recebidas em subunidades inteiras (1000 por tile).

var entity_id: int = -1
var role: String = "player"
var tile_size: float = 48.0
var units_per_tile: int = 1000
var tick_duration: float = 0.1

var _ux: int = 0
var _uy: int = 0
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _progress: float = 1.0
var _facing: int = 2
var _color: Color = Color(0.25, 0.85, 1.0)


func setup(p_id: int, p_role: String, x: int, y: int, p_tile_size: float, p_units_per_tile: int, p_tick_duration: float) -> void:
	entity_id = p_id
	role = p_role
	tile_size = p_tile_size
	units_per_tile = maxi(1, p_units_per_tile)
	tick_duration = p_tick_duration if p_tick_duration > 0.0 else 0.1
	_color = _color_for_role(role)
	_ux = x
	_uy = y
	_from = _units_to_world(x, y)
	_to = _from
	_progress = 1.0
	position = _to
	z_index = 1
	queue_redraw()


func apply_event(ev: Dictionary) -> void:
	var type_name: String = str(ev.get("type", ""))
	var event_role: String = str(ev.get("role", ""))
	if not event_role.is_empty():
		role = event_role
		_color = _color_for_role(role)

	var nx: int = int(ev.get("x", _ux))
	var ny: int = int(ev.get("y", _uy))

	if type_name == "entity_spawned":
		_ux = nx
		_uy = ny
		_from = _units_to_world(nx, ny)
		_to = _from
		_progress = 1.0
		position = _to
		queue_redraw()
		return

	if type_name == "arrived":
		# Garante alinhamento final; sem mudança de facing.
		_ux = nx
		_uy = ny
		_to = _units_to_world(nx, ny)
		_from = position
		if position.distance_squared_to(_to) > 0.0001:
			_progress = 0.0
		else:
			_progress = 1.0
			position = _to
		queue_redraw()
		return

	if type_name == "move_blocked":
		# Sem posição nova útil; mantém facing atual.
		queue_redraw()
		return

	if type_name != "moved":
		return

	var dx: int = nx - _ux
	var dy: int = ny - _uy
	if ev.has("dir"):
		_facing = _normalize_dir(int(ev.get("dir", _facing)))
	elif dx != 0 or dy != 0:
		_facing = _direction_from_delta(dx, dy)
	_ux = nx
	_uy = ny
	_from = position
	_to = _units_to_world(nx, ny)
	_progress = 0.0
	queue_redraw()


func advance(delta: float) -> void:
	if _progress >= 1.0:
		return
	_progress += delta / tick_duration
	if _progress > 1.0:
		_progress = 1.0
	var eased: float = _progress * _progress * (3.0 - 2.0 * _progress)
	position = _from.lerp(_to, eased)
	queue_redraw()


func _draw() -> void:
	var size: float = tile_size * 0.62
	var forward: Vector2 = Vector2.RIGHT.rotated(_angle_for_direction(_facing))
	var side: Vector2 = Vector2(-forward.y, forward.x)
	var tip: Vector2 = forward * (size * 0.55)
	var shoulder: Vector2 = -forward * (size * 0.10) + side * (size * 0.38)
	var shoulder_other: Vector2 = -forward * (size * 0.10) - side * (size * 0.38)
	var tail: Vector2 = -forward * (size * 0.50)
	var tail_side: Vector2 = side * (size * 0.16)
	var arrow: PackedVector2Array = PackedVector2Array([
		tip,
		shoulder,
		tail + tail_side,
		tail - tail_side,
		shoulder_other,
	])
	draw_colored_polygon(arrow, _color)


func _units_to_world(x: int, y: int) -> Vector2:
	# 1000 subunidades = 1 tile = tile_size pixels.
	return Vector2(float(x) * tile_size / float(units_per_tile), float(y) * tile_size / float(units_per_tile))


func _angle_for_direction(direction: int) -> float:
	# Ordem da spec: N, NE, L, SE, S, SO, O, NO.
	return deg_to_rad(-90.0 + float(direction) * 45.0)


func _normalize_dir(direction: int) -> int:
	var d: int = direction % 8
	if d < 0:
		d += 8
	return d


func _direction_from_delta(dx: int, dy: int) -> int:
	# Fallback quando dir não vier no evento. Usa mesma convenção da sim.
	# 0=N,1=NE,2=E,3=SE,4=S,5=SW,6=W,7=NW
	if dx == 0 and dy < 0:
		return 0
	if dx > 0 and dy < 0:
		return 1
	if dx > 0 and dy == 0:
		return 2
	if dx > 0 and dy > 0:
		return 3
	if dx == 0 and dy > 0:
		return 4
	if dx < 0 and dy > 0:
		return 5
	if dx < 0 and dy == 0:
		return 6
	return 7


func _color_for_role(p_role: String) -> Color:
	match p_role:
		"enemy":
			return Color(1.0, 0.35, 0.35)
		"npc":
			return Color(0.95, 0.85, 0.35)
		_:
			return Color(0.25, 0.85, 1.0)
