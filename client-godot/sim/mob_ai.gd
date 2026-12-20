class_name SimMobAI
extends RefCounted
## Logica pura de IA de mobs (inteiros). Sem Node/SceneTree/float.

const STATE_IDLE: String = "idle"
const STATE_CHASE: String = "chase"
const STATE_RETURNING: String = "returning"

const REPATH_TICKS: int = 5


static func dist2(ax: int, ay: int, bx: int, by: int) -> int:
	var dx: int = ax - bx
	var dy: int = ay - by
	return dx * dx + dy * dy


static func in_range_sq(ax: int, ay: int, bx: int, by: int, range_units: int) -> bool:
	var r: int = range_units
	return dist2(ax, ay, bx, by) <= r * r


static func tile_center_units(tx: int, ty: int) -> Dictionary:
	return SimMovement.tile_center_units(tx, ty)


static func units_to_tile(u: int) -> int:
	return SimMovement.units_to_tile(u)


static func can_step_to(grid: SimGrid, x: int, y: int, radius: int) -> bool:
	return SimMovement.can_occupy(grid, x, y, radius)


static func build_path_to_point(grid: SimGrid, from_x: int, from_y: int, to_x: int, to_y: int, radius: int) -> Array[Dictionary]:
	# Caminho em tiles (A*) + suavizacao por LOS, em subunidades.
	var start_tx: int = units_to_tile(from_x)
	var start_ty: int = units_to_tile(from_y)
	var goal_tx: int = units_to_tile(to_x)
	var goal_ty: int = units_to_tile(to_y)
	var waypoints: Array[Dictionary] = [] as Array[Dictionary]
	if start_tx != goal_tx or start_ty != goal_ty:
		var tile_path: Array[Dictionary] = SimAStar.find_path(grid, start_tx, start_ty, goal_tx, goal_ty)
		if tile_path.is_empty():
			return [] as Array[Dictionary]
		var centers: Array[Dictionary] = SimMovement.path_tiles_to_centers(tile_path)
		waypoints = SimMovement.smooth_waypoints(grid, from_x, from_y, centers, radius, 250)
	if waypoints.is_empty():
		waypoints.append({"x": to_x, "y": to_y})
	else:
		var last: Dictionary = waypoints[waypoints.size() - 1]
		if int(last.get("x", 0)) != to_x or int(last.get("y", 0)) != to_y:
			waypoints.append({"x": to_x, "y": to_y})
			waypoints = SimMovement.smooth_waypoints(grid, from_x, from_y, waypoints, radius, 250)
			if waypoints.is_empty() or int((waypoints[waypoints.size() - 1] as Dictionary).get("x", -1)) != to_x or int((waypoints[waypoints.size() - 1] as Dictionary).get("y", -1)) != to_y:
				waypoints.append({"x": to_x, "y": to_y})
	return waypoints


static func build_path_to_tile(grid: SimGrid, from_x: int, from_y: int, goal_tx: int, goal_ty: int, radius: int) -> Array[Dictionary]:
	var goal: Dictionary = tile_center_units(goal_tx, goal_ty)
	return build_path_to_point(grid, from_x, from_y, int(goal.get("x", 0)), int(goal.get("y", 0)), radius)


static func step_along_path(grid: SimGrid, mob: Dictionary) -> Dictionary:
	# Avanca um tick ao longo do caminho. Retorna {moved:bool, arrived:bool, blocked:bool, x:int, y:int, dir:int}.
	var result: Dictionary = {"moved": false, "arrived": false, "blocked": false, "x": int(mob.get("ux", 0)), "y": int(mob.get("uy", 0)), "dir": -1}
	var waypoints: Array[Dictionary] = mob.get("waypoints", [] as Array[Dictionary]) as Array[Dictionary]
	var wp_index: int = int(mob.get("wp_index", 0))
	if wp_index < 0 or wp_index >= waypoints.size():
		result["arrived"] = true
		return result
	var cur_x: int = int(mob.get("ux", 0))
	var cur_y: int = int(mob.get("uy", 0))
	var step_units: int = int(mob.get("step_units", 0))
	var radius: int = int(mob.get("radius", SimWorld.DEFAULT_RADIUS_UNITS))
	if step_units <= 0:
		result["arrived"] = false
		result["blocked"] = true
		return result
	var wp: Dictionary = waypoints[wp_index]
	var wx: int = int(wp.get("x", 0))
	var wy: int = int(wp.get("y", 0))
	var move_res: Dictionary = SimMovement.move_with_slide(grid, cur_x, cur_y, wx, wy, step_units, radius)
	var nx: int = int(move_res.get("x", cur_x))
	var ny: int = int(move_res.get("y", cur_y))
	var blocked: bool = bool(move_res.get("blocked", false))
	var moved: bool = (nx != cur_x or ny != cur_y)
	result["x"] = nx
	result["y"] = ny
	result["blocked"] = blocked and not moved
	if moved:
		result["moved"] = true
		result["dir"] = SimMovement.dir8_from_delta(nx - cur_x, ny - cur_y)
		if nx == wx and ny == wy:
			wp_index += 1
			mob["wp_index"] = wp_index
		if wp_index >= waypoints.size():
			result["arrived"] = true
	else:
		# Sem progresso: considera bloqueado; chamador decide no_progress.
		if blocked:
			result["blocked"] = true
	return result


static func ms_to_ticks(ms: int) -> int:
	return IMath.ms_to_ticks(ms, SimWorld.TICKS_PER_SECOND)
