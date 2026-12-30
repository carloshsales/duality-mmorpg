extends RefCounted
## Free movement primitives on the integer grid. Positions are subunits
## (1 tile = 1000 subunits), y grows to the south. No Node, no float.

const IMath = preload("res://sim/imath.gd")
const SimGrid = preload("res://sim/grid.gd")

const UNITS_PER_TILE: int = 1000


## Tile that contains a coordinate in subunits, also for negative values.
static func units_to_tile(u: int) -> int:
	return IMath.floor_div(u, UNITS_PER_TILE)


## Direction 0..7 (N, NE, E, SE, S, SW, W, NW) closest to a displacement.
## 414 is 1000 * tan(22.5 degrees), so a displacement counts as axis-aligned
## while it stays within 22.5 degrees of the axis.
static func dir8_from_delta(dx: int, dy: int) -> int:
	if dx == 0 and dy == 0:
		return 0
	var abs_dx: int = absi(dx)
	var abs_dy: int = absi(dy)
	if abs_dy * 1000 < abs_dx * 414:
		return 2 if dx > 0 else 6
	if abs_dx * 1000 < abs_dy * 414:
		return 0 if dy < 0 else 4
	if dx > 0:
		return 1 if dy < 0 else 3
	return 7 if dy < 0 else 5


## True when a circle fits at (cx, cy) without overlapping a blocked tile; the
## map border counts as blocked. Touching exactly is allowed. A circle of
## radius 0 is a point: only the tile that contains it matters.
static func can_occupy(grid: SimGrid, cx: int, cy: int, radius: int) -> bool:
	assert(radius >= 0, "negative radius")
	if radius == 0:
		return not grid.is_blocked(units_to_tile(cx), units_to_tile(cy))
	var radius_squared: int = radius * radius
	var min_tx: int = units_to_tile(cx - radius)
	var max_tx: int = units_to_tile(cx + radius)
	var min_ty: int = units_to_tile(cy - radius)
	var max_ty: int = units_to_tile(cy + radius)
	for ty in range(min_ty, max_ty + 1):
		for tx in range(min_tx, max_tx + 1):
			if not grid.is_blocked(tx, ty):
				continue
			var left: int = tx * UNITS_PER_TILE
			var top: int = ty * UNITS_PER_TILE
			var nearest_x: int = clampi(cx, left, left + UNITS_PER_TILE)
			var nearest_y: int = clampi(cy, top, top + UNITS_PER_TILE)
			var dx: int = cx - nearest_x
			var dy: int = cy - nearest_y
			if dx * dx + dy * dy < radius_squared:
				return false
	return true


## Displacement of one step along a direction, whatever the direction's length:
## the direction is normalized with the integer square root and each axis is
## truncated toward zero, so a diagonal is up to one subunit per axis shorter
## than the nominal step. (0, 0) gives (0, 0).
static func step_from_direction(dir_x: int, dir_y: int, step_units: int) -> Dictionary:
	var length: int = IMath.isqrt(dir_x * dir_x + dir_y * dir_y)
	if length <= 0:
		return {"x": 0, "y": 0}
	return {
		"x": IMath.div_trunc(dir_x * step_units, length),
		"y": IMath.div_trunc(dir_y * step_units, length),
	}


## Applies a displacement one axis at a time, x first. An axis whose full step
## fits moves in full; an axis that is blocked then advances as far as it fits,
## so the entity ends up touching the obstacle instead of one step short. Each
## axis keeps its own share of the step, so sliding along an obstacle is the
## projection of the movement on the free axis. Returns the new position and
## whether the entity could not move at all.
static func move_with_slide(grid: SimGrid, from_x: int, from_y: int, dx: int, dy: int, radius: int) -> Dictionary:
	var x: int = from_x
	var y: int = from_y
	var free_x: bool = dx == 0 or can_occupy(grid, x + dx, y, radius)
	if free_x:
		x += dx
	var free_y: bool = dy == 0 or can_occupy(grid, x, y + dy, radius)
	if free_y:
		y += dy
	if not free_x:
		x += _free_step(grid, x, y, dx, radius)
	if not free_y:
		y += _free_step(grid, x, y, dy, radius)
	return {"x": x, "y": y, "blocked": x == from_x and y == from_y}


## Largest part of a displacement that fits at (x, y), with the sign of the
## displacement. Tiles are convex and at least a tile wide, so along one axis
## the blocked positions form one interval and a bisection finds its start.
static func _free_step(grid: SimGrid, x: int, y: int, delta: int, radius: int) -> int:
	var direction: int = 1 if delta > 0 else -1
	var target: int = absi(delta)
	if can_occupy(grid, x + direction * target, y, radius):
		return delta
	var free: int = 0
	var blocked: int = target
	while blocked - free > 1:
		var middle: int = IMath.floor_div(free + blocked, 2)
		if can_occupy(grid, x + direction * middle, y, radius):
			free = middle
		else:
			blocked = middle
	return direction * free
