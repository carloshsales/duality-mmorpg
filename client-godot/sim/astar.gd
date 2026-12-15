class_name SimAStar
extends RefCounted
## A* em grade 8-direcoes, custos inteiros. Deterministico.
## Ordem de vizinhos: N, NE, L(E), SE, S, SO(W-ish? no: SO=SW), O(W), NO(NW).
## Spec: N, NE, L, SE, S, SO, O, NO.
## Diagonal so se as duas ortogonais adjacentes estiverem livres (sem cortar quina).
## Custo 10 ortogonal, 14 diagonal.
## Desempate: menor f, depois menor h, depois menor indice de tile (y * largura + x).
## Sem caminho: array vazio.

# Ordem fixa: N, NE, L(E), SE, S, SO(SW), O(W), NO(NW)
const DIRS_X: Array[int] = [0, 1, 1, 1, 0, -1, -1, -1]
const DIRS_Y: Array[int] = [-1, -1, 0, 1, 1, 1, 0, -1]
const DIR_COST: Array[int] = [10, 14, 10, 14, 10, 14, 10, 14]
# Para cada direcao diagonal, indices das duas ortogonais adjacentes que devem estar livres.
# N(0), NE(1), L(2), SE(3), S(4), SO(5), O(6), NO(7)
const DIAG_CHECK_A: Array[int] = [-1, 0, -1, 2, -1, 4, -1, 6]
const DIAG_CHECK_B: Array[int] = [-1, 2, -1, 4, -1, 6, -1, 0]


static func find_path(grid: SimGrid, start_x: int, start_y: int, goal_x: int, goal_y: int) -> Array[Dictionary]:
	var empty: Array[Dictionary] = []
	if grid == null:
		return empty
	if not grid.in_bounds(start_x, start_y) or not grid.in_bounds(goal_x, goal_y):
		return empty
	if grid.is_blocked(start_x, start_y) or grid.is_blocked(goal_x, goal_y):
		return empty
	if start_x == goal_x and start_y == goal_y:
		return empty

	var total: int = grid.width * grid.height
	var start_i: int = grid.index(start_x, start_y)
	var goal_i: int = grid.index(goal_x, goal_y)

	# Arrays por tile index. -1 = desconhecido.
	var g_score: PackedInt32Array = PackedInt32Array()
	var f_score: PackedInt32Array = PackedInt32Array()
	var h_score: PackedInt32Array = PackedInt32Array()
	var came_from: PackedInt32Array = PackedInt32Array()
	var closed: PackedByteArray = PackedByteArray()
	var in_open: PackedByteArray = PackedByteArray()
	g_score.resize(total)
	f_score.resize(total)
	h_score.resize(total)
	came_from.resize(total)
	closed.resize(total)
	in_open.resize(total)
	for i in range(total):
		g_score[i] = -1
		f_score[i] = -1
		h_score[i] = -1
		came_from[i] = -1
		closed[i] = 0
		in_open[i] = 0

	g_score[start_i] = 0
	h_score[start_i] = _heuristic(start_x, start_y, goal_x, goal_y)
	f_score[start_i] = h_score[start_i]
	in_open[start_i] = 1

	var open_count: int = 1
	# Limite de seguranca: no maximo todos os tiles.
	var guard: int = 0
	var guard_max: int = total * total + total + 1

	while open_count > 0:
		guard += 1
		if guard > guard_max:
			# Protecao contra loop inesperado; retorna vazio.
			return empty
		var current: int = _pick_best_open(grid, g_score, f_score, h_score, in_open)
		if current == -1:
			return empty
		if current == goal_i:
			return _reconstruct_path(came_from, current, grid.width)

		in_open[current] = 0
		open_count -= 1
		closed[current] = 1

		var cx: int = _mod_index(current, grid.width)
		var cy: int = _div_index(current, grid.width)

		for dir_i in range(8):
			var nx: int = cx + DIRS_X[dir_i]
			var ny: int = cy + DIRS_Y[dir_i]
			if not grid.in_bounds(nx, ny):
				continue
			if grid.is_blocked(nx, ny):
				continue
			var ni: int = grid.index(nx, ny)
			if closed[ni] == 1:
				continue

			# Regra anti-quina para diagonal.
			var cost: int = DIR_COST[dir_i]
			if cost == 14:
				var oa: int = DIAG_CHECK_A[dir_i]
				var ob: int = DIAG_CHECK_B[dir_i]
				var ax: int = cx + DIRS_X[oa]
				var ay: int = cy + DIRS_Y[oa]
				var bx: int = cx + DIRS_X[ob]
				var by: int = cy + DIRS_Y[ob]
				# Se qualquer ortogonal adjacente estiver bloqueada, diagonal proibida.
				if grid.is_blocked(ax, ay) or grid.is_blocked(bx, by):
					continue

			var tentative_g: int = g_score[current] + cost
			var known_g: int = g_score[ni]
			if known_g == -1 or tentative_g < known_g:
				came_from[ni] = current
				g_score[ni] = tentative_g
				var h: int = _heuristic(nx, ny, goal_x, goal_y)
				h_score[ni] = h
				f_score[ni] = tentative_g + h
				if in_open[ni] == 0:
					in_open[ni] = 1
					open_count += 1
			# Se igual, nao troca (preserva estabilidade; desempate real e no pick).

	return empty


static func _heuristic(x: int, y: int, gx: int, gy: int) -> int:
	# Octile distance para grade 8-dir com custos 10/14.
	var dx: int = absi(x - gx)
	var dy: int = absi(y - gy)
	var diag: int = dx
	if dy < diag:
		diag = dy
	var straight: int = dx + dy
	# h = 10*(straight - 2*diag) + 14*diag = 10*straight + 4*diag
	return 10 * straight + 4 * diag


static func _pick_best_open(grid: SimGrid, g_score: PackedInt32Array, f_score: PackedInt32Array, h_score: PackedInt32Array, in_open: PackedByteArray) -> int:
	# Desempate: menor f, depois menor h, depois menor indice de tile (y*largura+x).
	var best: int = -1
	var best_f: int = 0
	var best_h: int = 0
	var total: int = in_open.size()
	for i in range(total):
		if in_open[i] == 0:
			continue
		if best == -1:
			best = i
			best_f = f_score[i]
			best_h = h_score[i]
			continue
		var f: int = f_score[i]
		var h: int = h_score[i]
		if f < best_f:
			best = i
			best_f = f
			best_h = h
			continue
		if f > best_f:
			continue
		# f igual
		if h < best_h:
			best = i
			best_f = f
			best_h = h
			continue
		if h > best_h:
			continue
		# f e h iguais -> menor indice de tile
		if i < best:
			best = i
			best_f = f
			best_h = h
	return best


static func _reconstruct_path(came_from: PackedInt32Array, goal_i: int, width: int) -> Array[Dictionary]:
	var rev: Array[int] = []
	var cur: int = goal_i
	var guard: int = 0
	var guard_max: int = came_from.size() + 2
	while cur != -1:
		guard += 1
		if guard > guard_max:
			var broken: Array[Dictionary] = []
			return broken
		rev.append(cur)
		cur = came_from[cur]
	# rev contem goal .. start. Precisamos start->goal excluindo start.
	rev.reverse()
	var out: Array[Dictionary] = []
	for i in range(rev.size()):
		if i == 0:
			# pula start
			continue
		var idx: int = rev[i]
		var x: int = _mod_index(idx, width)
		var y: int = _div_index(idx, width)
		out.append({"x": x, "y": y})
	return out


static func _div_index(a: int, b: int) -> int:
	# a>=0,b>0. Divisao via imath (piso; para positivos equivale a truncamento).
	return IMath.floor_div(a, b)


static func _mod_index(a: int, b: int) -> int:
	return IMath.floor_mod(a, b)
