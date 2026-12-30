extends RefCounted
## Deterministic world of the sim: fixed tick, commands per tick, events per
## tick. Only integers decide, entities are processed in id order and the RNG
## is seeded. No Node, no float.
##
## Command: a Dictionary with `type`, the `tick` it is due on, and its fields.
##   move: entity_id, dir_x, dir_y (direction in DIRECTION_UNITS per unit,
##         such as (1000, 0) for east or (707, 707) for south-east; (0, 0) stops).
##         The direction stays in effect until the next move command.
## Event: a Dictionary with `type` and `tick`.
##   moved: entity_id, x, y, dir (0..7 for N, NE, E, SE, S, SW, W, NW; the
##         direction of the displacement, which differs from the commanded one
##         when the entity slides along an obstacle).
##   command_rejected: reason, cmd_seq, and command_type / entity_id when known.
##
## step() applies the commands whose `tick` equals the world's `tick` (a command
## for an earlier tick is rejected), moves every entity that has a direction,
## returns the events of that tick and then advances `tick` by one.

const IMath = preload("res://sim/imath.gd")
const SimGrid = preload("res://sim/grid.gd")
const SimMovement = preload("res://sim/movement.gd")
const SimRng = preload("res://sim/rng.gd")

const TICKS_PER_SECOND: int = 20
const MAP_WIDTH_TILES: int = 100
const MAP_HEIGHT_TILES: int = 100
const DEFAULT_RADIUS_UNITS: int = 300
const DIRECTION_UNITS: int = 1000
const PLAYER_ID: int = 1
const PLAYER_SPEED: int = 5000  # subunits per second

var tick: int = 0
var grid: SimGrid
var rng: SimRng
var _entities: Array[Dictionary] = []
var _commands: Array[Dictionary] = []
var _next_cmd_seq: int = 0


func _init(seed_value: int = 0) -> void:
	grid = SimGrid.new(MAP_WIDTH_TILES, MAP_HEIGHT_TILES)
	rng = SimRng.new(seed_value)
	var spawn: Dictionary = spawn_point()
	var spawned: bool = add_entity(PLAYER_ID, int(spawn["x"]), int(spawn["y"]), PLAYER_SPEED)
	assert(spawned, "the player does not fit at the spawn point")


## Center of the south edge: the middle of the last row, on the map's center line.
static func spawn_point() -> Dictionary:
	var half_tile: int = IMath.floor_div(SimMovement.UNITS_PER_TILE, 2)
	return {
		"x": IMath.floor_div(MAP_WIDTH_TILES * SimMovement.UNITS_PER_TILE, 2),
		"y": (MAP_HEIGHT_TILES - 1) * SimMovement.UNITS_PER_TILE + half_tile,
	}


## Replaces the grid. Entities already added are not revalidated.
func set_grid(new_grid: SimGrid) -> void:
	grid = new_grid


## Adds an entity that walks at `speed` subunits per second, rounded down to a
## whole number of subunits per tick. Fails when the id is taken, the speed is
## below one subunit per tick, or the circle does not fit at the position.
func add_entity(entity_id: int, x: int, y: int, speed: int, radius_units: int = DEFAULT_RADIUS_UNITS) -> bool:
	if _find_entity_index(entity_id) != -1:
		return false
	var step_units: int = IMath.floor_div(speed, TICKS_PER_SECOND)
	if step_units < 1 or radius_units < 0:
		return false
	if not SimMovement.can_occupy(grid, x, y, radius_units):
		return false
	_entities.append({
		"id": entity_id,
		"x": x,
		"y": y,
		"radius": radius_units,
		"speed": speed,
		"step_units": step_units,
		"dir_x": 0,
		"dir_y": 0,
	})
	_entities.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["id"]) < int(b["id"])
	)
	return true


## Copy of an entity, or an empty Dictionary when the id is unknown.
func get_entity(entity_id: int) -> Dictionary:
	var index: int = _find_entity_index(entity_id)
	if index == -1:
		return {}
	return _entities[index].duplicate()


## Copies of every entity, in id order.
func get_entities() -> Array[Dictionary]:
	var copies: Array[Dictionary] = []
	for i in range(_entities.size()):
		copies.append(_entities[i].duplicate())
	return copies


## Queues a copy of a command; it is applied by the step of its tick, in
## arrival order.
func submit_command(cmd: Dictionary) -> void:
	var stored: Dictionary = cmd.duplicate(true)
	stored["_seq"] = _next_cmd_seq
	_next_cmd_seq += 1
	_commands.append(stored)


## Advances the world by one tick and returns its events.
func step() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var due: Array[Dictionary] = []
	var remaining: Array[Dictionary] = []
	for i in range(_commands.size()):
		var cmd: Dictionary = _commands[i]
		var cmd_tick: Variant = cmd.get("tick", null)
		if typeof(cmd_tick) != TYPE_INT or int(cmd_tick) < tick:
			events.append(_reject_event(cmd, "invalid_tick"))
		elif int(cmd_tick) == tick:
			due.append(cmd)
		else:
			remaining.append(cmd)
	_commands = remaining

	for i in range(due.size()):
		_apply_command(due[i], events)
	_resolve_movement(events)
	tick += 1
	return events


func _apply_command(cmd: Dictionary, events: Array[Dictionary]) -> void:
	var type: Variant = cmd.get("type", null)
	if typeof(type) != TYPE_STRING:
		events.append(_reject_event(cmd, "invalid_type"))
		return
	if str(type) == "move":
		_apply_move(cmd, events)
		return
	events.append(_reject_event(cmd, "unknown_type"))


func _apply_move(cmd: Dictionary, events: Array[Dictionary]) -> void:
	var entity_id: Variant = cmd.get("entity_id", null)
	var dir_x: Variant = cmd.get("dir_x", null)
	var dir_y: Variant = cmd.get("dir_y", null)
	if typeof(entity_id) != TYPE_INT or typeof(dir_x) != TYPE_INT or typeof(dir_y) != TYPE_INT:
		events.append(_reject_event(cmd, "invalid_args"))
		return
	if absi(int(dir_x)) > DIRECTION_UNITS or absi(int(dir_y)) > DIRECTION_UNITS:
		events.append(_reject_event(cmd, "invalid_args"))
		return
	var index: int = _find_entity_index(int(entity_id))
	if index == -1:
		events.append(_reject_event(cmd, "unknown_entity"))
		return
	var entity: Dictionary = _entities[index]
	entity["dir_x"] = int(dir_x)
	entity["dir_y"] = int(dir_y)
	_entities[index] = entity


func _resolve_movement(events: Array[Dictionary]) -> void:
	for i in range(_entities.size()):
		var entity: Dictionary = _entities[i]
		if int(entity["dir_x"]) == 0 and int(entity["dir_y"]) == 0:
			continue
		var from_x: int = int(entity["x"])
		var from_y: int = int(entity["y"])
		var step: Dictionary = SimMovement.step_from_direction(
			int(entity["dir_x"]), int(entity["dir_y"]), int(entity["step_units"])
		)
		var result: Dictionary = SimMovement.move_with_slide(
			grid, from_x, from_y, int(step["x"]), int(step["y"]), int(entity["radius"])
		)
		var to_x: int = int(result["x"])
		var to_y: int = int(result["y"])
		if to_x == from_x and to_y == from_y:
			continue
		entity["x"] = to_x
		entity["y"] = to_y
		_entities[i] = entity
		events.append({
			"type": "moved",
			"tick": tick,
			"entity_id": int(entity["id"]),
			"x": to_x,
			"y": to_y,
			"dir": SimMovement.dir8_from_delta(to_x - from_x, to_y - from_y),
		})


func _reject_event(cmd: Dictionary, reason: String) -> Dictionary:
	var event: Dictionary = {
		"type": "command_rejected",
		"tick": tick,
		"reason": reason,
		"cmd_seq": int(cmd["_seq"]),
	}
	if typeof(cmd.get("type", null)) == TYPE_STRING:
		event["command_type"] = str(cmd["type"])
	if typeof(cmd.get("entity_id", null)) == TYPE_INT:
		event["entity_id"] = int(cmd["entity_id"])
	return event


func _find_entity_index(entity_id: int) -> int:
	for i in range(_entities.size()):
		if int(_entities[i]["id"]) == entity_id:
			return i
	return -1
