class_name SimMovement
extends RefCounted
## Primitivas de movimento livre (inteiro). Sem Node/float.

const UNITS_PER_TILE: int = 1000
const DIR8_COUNT: int = 8

# Ordem 0..7: N, NE, E, SE, S, SW, W, NW (horaria a partir do norte)
# Usada por dir8_from_delta e por testes.
const DIR8_DX: Array[int] = [0, 1, 1, 1, 0, -1, -1, -1]
const DIR8_DY: Array[int] = [-1, -1, 0, 1, 1, 1, 0, -1]


static func tile_center_units(tx: int, ty: int) -> Dictionary:
	var half: int = IMath.floor_div(UNITS_PER_TILE, 2)
	return {"x": tx * UNITS_PER_TILE + half, "y": ty * UNITS_PER_TILE + half}


static func units_to_tile(u: int) -> int:
	# Tile que contem a coordenada (piso). Funciona para negativos via floor_div.
	return IMath.floor_div(u, UNITS_PER_TILE)


static func dir8_from_delta(dx: int, dy: int) -> int:
	# 8 direcoes sem atan2. 414 = 1000 * tan(22.5deg) aproximado.
	# Se |dy|*1000 < |dx|*414 => horizontal.
	# Senao se |dx|*1000 < |dy|*414 => vertical.
	# Senao diagonal.
	if dx == 0 and dy == 0:
		return 0
	var adx: int = absi(dx)
	var ady: int = absi(dy)
	var horiz: bool = ady * 1000 < adx * 414
	var vert: bool = adx * 1000 < ady * 414
	if horiz:
		if dx > 0:
			return 2 # E
		return 6 # W
	if vert:
		if dy < 0:
			return 0 # N
		return 4 # S
	# diagonal
	if dx > 0 and dy < 0:
		return 1 # NE
	if dx > 0 and dy > 0:
		return 3 # SE
	if dx < 0 and dy > 0:
		return 5 # SW
	return 7 # NW


static func step_toward(from_x: int, from_y: int, to_x: int, to_y: int, step_units: int) -> Dictionary:
	# Retorna {x, y, arrived}. Movimento simetrico (div_trunc).
	var dx: int = to_x - from_x
	var dy: int = to_y - from_y
	var dist_sq: int = dx * dx + dy * dy
	if dist_sq == 0:
		return {"x": from_x, "y": from_y, "arrived": true}
	var dist: int = IMath.isqrt(dist_sq)
	if dist <= step_units:
		return {"x": to_x, "y": to_y, "arrived": true}
	var nx: int = from_x + IMath.div_trunc(dx * step_units, dist)
	var ny: int = from_y + IMath.div_trunc(dy * step_units, dist)
	return {"x": nx, "y": ny, "arrived": false}


static func is_circle_blocked_by_grid(grid: SimGrid, cx: int, cy: int, radius: int) -> bool:
	# Testa tiles bloqueados na vizinhanca do circulo.
	# Bloqueado se distancia^2 do centro ao ponto mais proximo do quadrado do tile < R^2.
	if grid == null:
		return true
	var r2: int = radius * radius
	var min_tx: int = units_to_tile(cx - radius)
	var max_tx: int = units_to_tile(cx + radius)
	var min_ty: int = units_to_tile(cy - radius)
	var max_ty: int = units_to_tile(cy + radius)
	for ty in range(min_ty, max_ty + 1):
		for tx in range(min_tx, max_tx + 1):
			if not grid.is_blocked(tx, ty):
				# fora dos limites grid.is_blocked retorna true, entao so livres aqui
				continue
			# quadrado do tile em subunidades: [tx*U, (tx+1)*U] x [ty*U, (ty+1)*U]
			var left: int = tx * UNITS_PER_TILE
			var right: int = (tx + 1) * UNITS_PER_TILE
			var top: int = ty * UNITS_PER_TILE
			var bottom: int = (ty + 1) * UNITS_PER_TILE
			var nearest_x: int = cx
			if cx < left:
				nearest_x = left
			elif cx > right:
				nearest_x = right
			var nearest_y: int = cy
			if cy < top:
				nearest_y = top
			elif cy > bottom:
				nearest_y = bottom
			var ddx: int = cx - nearest_x
			var ddy: int = cy - nearest_y
			var d2: int = ddx * ddx + ddy * ddy
			if d2 < r2:
				return true
	return false


static func can_occupy(grid: SimGrid, cx: int, cy: int, radius: int) -> bool:
	return not is_circle_blocked_by_grid(grid, cx, cy, radius)


static func move_with_slide(grid: SimGrid, from_x: int, from_y: int, to_x: int, to_y: int, step_units: int, radius: int) -> Dictionary:
	# Calcula passo em direcao a to (ou chegada) e aplica com deslizamento por eixo.
	# Ordem: tenta X depois Y (cada eixo testado separado). Retorna {x,y,arrived,blocked}.
	var step: Dictionary = step_toward(from_x, from_y, to_x, to_y, step_units)
	var target_x: int = int(step.get("x", from_x))
	var target_y: int = int(step.get("y", from_y))
	var want_arrived: bool = bool(step.get("arrived", false))
	var dx: int = target_x - from_x
	var dy: int = target_y - from_y
	if dx == 0 and dy == 0:
		return {"x": from_x, "y": from_y, "arrived": want_arrived, "blocked": false}

	var cur_x: int = from_x
	var cur_y: int = from_y
	var moved_x: bool = false
	var moved_y: bool = false

	# Tenta eixo X
	if dx != 0:
		var nx: int = cur_x + dx
		if can_occupy(grid, nx, cur_y, radius):
			cur_x = nx
			moved_x = true
	# Tenta eixo Y (a partir da pos apos X)
	if dy != 0:
		var ny: int = cur_y + dy
		if can_occupy(grid, cur_x, ny, radius):
			cur_y = ny
			moved_y = true

	var blocked: bool = (not moved_x and not moved_y)
	# arrived so se chegou exatamente ao destino final pretendido
	var arrived: bool = (cur_x == to_x and cur_y == to_y and want_arrived)
	return {"x": cur_x, "y": cur_y, "arrived": arrived, "blocked": blocked, "moved_x": moved_x, "moved_y": moved_y}


static func line_of_sight_clear(grid: SimGrid, ax: int, ay: int, bx: int, by: int, radius: int, sample_step: int = 250) -> bool:
	# Amostra o segmento de A a B a cada sample_step subunidades; inclui B.
	# A e B sao pontos em subunidades.
	if not can_occupy(grid, ax, ay, radius):
		return false
	if not can_occupy(grid, bx, by, radius):
		return false
	var dx: int = bx - ax
	var dy: int = by - ay
	var dist_sq: int = dx * dx + dy * dy
	if dist_sq == 0:
		return true
	var dist: int = IMath.isqrt(dist_sq)
	if dist == 0:
		return true
	var t: int = sample_step
	var guard: int = 0
	var guard_max: int = IMath.floor_div(dist, sample_step) + 4
	while t < dist:
		guard += 1
		if guard > guard_max:
			return false
		# ponto = A + (B-A) * t / dist (trunc para zero, deterministico)
		var px: int = ax + IMath.div_trunc(dx * t, dist)
		var py: int = ay + IMath.div_trunc(dy * t, dist)
		if not can_occupy(grid, px, py, radius):
			return false
		t += sample_step
	# Checa o destino explicitamente (ja checado, mas mantem semantica clara)
	if not can_occupy(grid, bx, by, radius):
		return false
	return true


static func smooth_waypoints(grid: SimGrid, from_x: int, from_y: int, waypoints: Array[Dictionary], radius: int, sample_step: int = 250) -> Array[Dictionary]:
	# Suavizacao gulosa: a partir do ponto atual, escolhe o waypoint mais distante com linha livre.
	# Waypoints sao pontos {x,y} em subunidades (centros de tiles ou destino final).
	var out: Array[Dictionary] = []
	if waypoints.is_empty():
		return out
	var cur_x: int = from_x
	var cur_y: int = from_y
	var i: int = 0
	var guard: int = 0
	var guard_max: int = waypoints.size() * (waypoints.size() + 2) + 4
	while i < waypoints.size():
		guard += 1
		if guard > guard_max:
			# fallback: retorna restante
			while i < waypoints.size():
				out.append(_copy_point(waypoints[i]))
				i += 1
			return out
		# procura o mais distante (maior indice) a partir de i que tem LOS livre
		var best: int = i
		var j: int = waypoints.size() - 1
		while j >= i:
			var wp: Dictionary = waypoints[j]
			var wx: int = int(wp.get("x", 0))
			var wy: int = int(wp.get("y", 0))
			if line_of_sight_clear(grid, cur_x, cur_y, wx, wy, radius, sample_step):
				best = j
				break
			j -= 1
		var chosen: Dictionary = waypoints[best]
		var cx: int = int(chosen.get("x", 0))
		var cy: int = int(chosen.get("y", 0))
		out.append({"x": cx, "y": cy})
		cur_x = cx
		cur_y = cy
		i = best + 1
	return out


static func path_tiles_to_centers(path_tiles: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(path_tiles.size()):
		var p: Dictionary = path_tiles[i]
		var tx: int = int(p.get("x", 0))
		var ty: int = int(p.get("y", 0))
		out.append(tile_center_units(tx, ty))
	return out


static func _copy_point(p: Dictionary) -> Dictionary:
	return {"x": int(p.get("x", 0)), "y": int(p.get("y", 0))}
