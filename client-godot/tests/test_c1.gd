extends RefCounted
## Testes do marco C1: imath, RNG mulberry32, grid + A*.


func test_imath_floor_div_positive() -> bool:
	if IMath.floor_div(7, 3) != 2:
		return false
	if IMath.floor_div(6, 3) != 2:
		return false
	if IMath.floor_div(0, 5) != 0:
		return false
	return true


func test_imath_floor_div_negative() -> bool:
	# Piso: -7/3 = -3 (nao -2)
	if IMath.floor_div(-7, 3) != -3:
		return false
	if IMath.floor_div(7, -3) != -3:
		return false
	if IMath.floor_div(-7, -3) != 2:
		return false
	if IMath.floor_div(-1, 2) != -1:
		return false
	if IMath.floor_div(1, -2) != -1:
		return false
	if IMath.floor_div(-6, 3) != -2:
		return false
	if IMath.floor_div(6, -3) != -2:
		return false
	return true


func test_imath_floor_mod_negative() -> bool:
	# r = a - floor_div(a,b)*b, intervalo [0, |b|) quando b>0
	if IMath.floor_mod(-7, 3) != 2:
		return false
	if IMath.floor_mod(7, 3) != 1:
		return false
	if IMath.floor_mod(-1, 2) != 1:
		return false
	if IMath.floor_mod(-6, 3) != 0:
		return false
	if IMath.floor_mod(7, -3) != -2:
		return false
	# propriedade: a == floor_div(a,b)*b + floor_mod(a,b)
	var cases: Array[Array] = [
		[-7, 3], [7, -3], [-7, -3], [-1, 2], [1, -2], [5, 2], [-5, 2], [0, 5]
	]
	for i in range(cases.size()):
		var a: int = cases[i][0]
		var b: int = cases[i][1]
		var q: int = IMath.floor_div(a, b)
		var r: int = IMath.floor_mod(a, b)
		if a != q * b + r:
			return false
	return true


func test_imath_ms_to_ticks() -> bool:
	# ceil(ms * tps / 1000)
	if IMath.ms_to_ticks(0, 10) != 0:
		return false
	if IMath.ms_to_ticks(1, 10) != 1:
		return false
	if IMath.ms_to_ticks(100, 10) != 1:
		return false
	if IMath.ms_to_ticks(101, 10) != 2:
		return false
	if IMath.ms_to_ticks(1000, 10) != 10:
		return false
	if IMath.ms_to_ticks(999, 10) != 10:
		return false
	return true


func test_rng_same_seed_same_sequence() -> bool:
	var a: SimRng = SimRng.new(1)
	var b: SimRng = SimRng.new(1)
	for i in range(20):
		if a.next_u32() != b.next_u32():
			return false
	return true


func test_rng_different_seeds_diverge() -> bool:
	var a: SimRng = SimRng.new(1)
	var b: SimRng = SimRng.new(2)
	var same: bool = true
	for i in range(10):
		if a.next_u32() != b.next_u32():
			same = false
			break
	return not same


func test_rng_seed1_matches_fixture() -> bool:
	var path: String = "res://fixtures/rng_seed1.json"
	if not FileAccess.file_exists(path):
		print("  (fixture ausente: %s)" % path)
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed as Dictionary
	if int(data.get("seed", -1)) != 1:
		return false
	var expected_v: Variant = data.get("values", null)
	if typeof(expected_v) != TYPE_ARRAY:
		return false
	var expected: Array = expected_v as Array
	var rng: SimRng = SimRng.new(1)
	if expected.size() != 10:
		return false
	for i in range(expected.size()):
		var got: int = rng.next_u32()
		var want: int = int(expected[i])
		if got != want:
			print("  (rng mismatch i=%d got=%d want=%d)" % [i, got, want])
			return false
	return true


func test_astar_golden_path() -> bool:
	# Mapa 5x5 sem paredes. Inicio (0,0) destino (4,4).
	# Caminho esperado (diagonal direta, desempate por ordem de vizinhos/heuristica): (1,1),(2,2),(3,3),(4,4)
	var g: SimGrid = SimGrid.new(5, 5)
	var path: Array[Dictionary] = SimAStar.find_path(g, 0, 0, 4, 4)
	var expected: Array[Dictionary] = [
		{"x": 1, "y": 1},
		{"x": 2, "y": 2},
		{"x": 3, "y": 3},
		{"x": 4, "y": 4},
	]
	return _path_eq(path, expected)


func test_astar_no_corner_cutting() -> bool:
	# Mapa:
	# S . .
	# # . .
	# . . G
	# S=(0,0) G=(2,2). Parede em (0,1) bloqueia cortar quina para ir diagonal direto (0,0)->(1,1)?
	# Vizinho NE de (0,0) e (1,-1) fora. Diagonal SE de (0,0) e (1,1) custo 14, mas precisa ortogonais (1,0)=L livre e (0,1)=S bloqueado.
	# Logo diagonal (0,0)->(1,1) eh proibida. Caminho deve contornar.
	var lines: Array[String] = [
		"...",
		"#..",
		"..G",
	]
	var g: SimGrid = SimGrid.from_ascii(lines, "#")
	# marca G como livre (from_ascii so marca '#'); 'G' e 'S' nao sao parede
	# destino (2,2)
	var path: Array[Dictionary] = SimAStar.find_path(g, 0, 0, 2, 2)
	# nao deve conter passo (1,1) como primeiro movimento vindo de (0,0) se isso cortar quina.
	# Mas (1,1) pode aparecer mais tarde? aqui (1,1) so e alcancavel por diagonal a partir de (0,0) que eh proibida,
	# ou por (1,0)->(1,1) etc. Vamos validar a propriedade: nenhum passo diagonal e feito quando uma ortogonal adjacente esta bloqueada.
	if path.is_empty():
		return false
	# Verifica passo a passo que nao corta quina.
	var prev_x: int = 0
	var prev_y: int = 0
	for i in range(path.size()):
		var px: int = int(path[i].get("x", -999))
		var py: int = int(path[i].get("y", -999))
		var dx: int = px - prev_x
		var dy: int = py - prev_y
		if absi(dx) == 1 and absi(dy) == 1:
			# diagonal: checar as duas ortogonais adjacentes
			var ox1x: int = prev_x + dx
			var ox1y: int = prev_y
			var ox2x: int = prev_x
			var ox2y: int = prev_y + dy
			if g.is_blocked(ox1x, ox1y) or g.is_blocked(ox2x, ox2y):
				print("  (cortou quina em (%d,%d)->(%d,%d))" % [prev_x, prev_y, px, py])
				return false
		prev_x = px
		prev_y = py
	# Tambem garante que o primeiro passo NAO eh (1,1) neste mapa (seria corte de quina)
	if path.size() > 0:
		var first: Dictionary = path[0]
		if int(first.get("x", -1)) == 1 and int(first.get("y", -1)) == 1:
			print("  (primeiro passo cortou quina)")
			return false
	# destino alcancado
	var last: Dictionary = path[path.size() - 1]
	return int(last.get("x", -1)) == 2 and int(last.get("y", -1)) == 2


func test_astar_tie_breaker() -> bool:
	# Caso 1: mesmo custo total, vence menor f no momento da escolha.
	# 3x2, start (0,0), goal (2,1)
	# Candidatos iniciais: E=(1,0) g=10 h=24 f=34; SE=(1,1) g=14 h=10 f=24; S=(0,1) g=10 h=20 f=30.
	# Menor f => SE (1,1), depois E para goal.
	var g: SimGrid = SimGrid.new(3, 2)
	var path: Array[Dictionary] = SimAStar.find_path(g, 0, 0, 2, 1)
	var expected: Array[Dictionary] = [
		{"x": 1, "y": 1},
		{"x": 2, "y": 1},
	]
	if not _path_eq(path, expected):
		print("  (got=%s)" % str(path))
		return false

	# Caso 2: empate em f e h, resolvido por menor indice de tile (y*width+x).
	# 3x3, start (0,0), goal (2,2), centro (1,1) bloqueado.
	# De (0,0): E=(1,0) g=10 h=34 f=44 indice=1; S=(0,1) g=10 h=34 f=44 indice=3.
	# Empate f/h => menor indice => (1,0).
	# Nota: diagonal (1,0)->(2,1) eh proibida porque (1,1) esta bloqueado (corta quina).
	# Caminho resultante deterministico: (1,0),(2,0),(2,1),(2,2).
	var g2: SimGrid = SimGrid.new(3, 3)
	g2.set_blocked(1, 1, true)
	var path2: Array[Dictionary] = SimAStar.find_path(g2, 0, 0, 2, 2)
	var expected2: Array[Dictionary] = [
		{"x": 1, "y": 0},
		{"x": 2, "y": 0},
		{"x": 2, "y": 1},
		{"x": 2, "y": 2},
	]
	if not _path_eq(path2, expected2):
		print("  (got2=%s)" % str(path2))
		return false
	return true


func test_astar_no_path() -> bool:
	var lines: Array[String] = [
		"S#G",
	]
	# S at (0,0), wall (1,0), G at (2,0)
	var g: SimGrid = SimGrid.from_ascii(lines, "#")
	var path: Array[Dictionary] = SimAStar.find_path(g, 0, 0, 2, 0)
	return path.is_empty()


func test_astar_goal_blocked() -> bool:
	var g: SimGrid = SimGrid.new(3, 1)
	g.set_blocked(2, 0, true)
	var path: Array[Dictionary] = SimAStar.find_path(g, 0, 0, 2, 0)
	return path.is_empty()


func test_astar_start_blocked() -> bool:
	var g: SimGrid = SimGrid.new(3, 1)
	g.set_blocked(0, 0, true)
	var path: Array[Dictionary] = SimAStar.find_path(g, 0, 0, 2, 0)
	return path.is_empty()


func _path_eq(a: Array[Dictionary], b: Array[Dictionary]) -> bool:
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		var ax: int = int(a[i].get("x", -99999))
		var ay: int = int(a[i].get("y", -99999))
		var bx: int = int(b[i].get("x", -99999))
		var by: int = int(b[i].get("y", -99999))
		if ax != bx or ay != by:
			return false
	return true
