extends RefCounted
## Runner de replay de fixtures da sim. Carrega JSON, executa World e compara eventos.

const TICKS_PER_SECOND: int = 10


func run_fixture(path: String) -> Dictionary:
	var result: Dictionary = {"ok": false, "errors": [] as Array[String], "events": [] as Array[Dictionary]}
	if not FileAccess.file_exists(path):
		_append_err(result, "fixture ausente: %s" % path)
		return result
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		_append_err(result, "nao foi possivel abrir: %s" % path)
		return result
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		_append_err(result, "json invalido (raiz deve ser objeto)")
		return result
	var data: Dictionary = parsed as Dictionary

	# ticks_per_second fixo no codigo; fixture deve bater.
	var tps_v: Variant = data.get("ticks_per_second", TICKS_PER_SECOND)
	if typeof(tps_v) != TYPE_INT or int(tps_v) != TICKS_PER_SECOND:
		_append_err(result, "ticks_per_second divergente")
		return result

	var world: SimWorld = SimWorld.new()
	var map_v: Variant = data.get("map", null)
	if typeof(map_v) != TYPE_DICTIONARY:
		_append_err(result, "map ausente/invalido")
		return result
	var map_data: Dictionary = map_v as Dictionary
	var w: int = int(map_data.get("width", 0))
	var h: int = int(map_data.get("height", 0))
	var g: SimGrid = SimGrid.new(w, h)
	var walls_v: Variant = map_data.get("walls", [] as Array)
	if typeof(walls_v) == TYPE_ARRAY:
		var walls: Array = walls_v as Array
		for i in range(walls.size()):
			var wv: Variant = walls[i]
			if typeof(wv) != TYPE_DICTIONARY:
				continue
			var wd: Dictionary = wv as Dictionary
			g.set_blocked(int(wd.get("x", -1)), int(wd.get("y", -1)), true)
	world.set_grid(g)

	var ents_v: Variant = data.get("entities", [] as Array)
	if typeof(ents_v) == TYPE_ARRAY:
		var ents: Array = ents_v as Array
		for i in range(ents.size()):
			var ev: Variant = ents[i]
			if typeof(ev) != TYPE_DICTIONARY:
				continue
			var ed: Dictionary = ev as Dictionary
			var ok_add: bool = world.add_entity(
				int(ed.get("id", 0)),
				int(ed.get("x", 0)),
				int(ed.get("y", 0)),
				int(ed.get("speed_ms_per_tile", 100))
			)
			if not ok_add:
				_append_err(result, "falha ao adicionar entidade id=%s" % str(ed.get("id", "?")))

	var cmds_v: Variant = data.get("commands", [] as Array)
	if typeof(cmds_v) == TYPE_ARRAY:
		var cmds: Array = cmds_v as Array
		for i in range(cmds.size()):
			var cv: Variant = cmds[i]
			if typeof(cv) != TYPE_DICTIONARY:
				continue
			var cd: Dictionary = _normalize_command(cv as Dictionary)
			world.submit_command(cd)

	var steps: int = int(data.get("steps", 0))
	var all_events: Array[Dictionary] = []
	for _i in range(steps):
		var evs: Array[Dictionary] = world.step()
		for j in range(evs.size()):
			all_events.append(evs[j])
	result["events"] = all_events

	var expected_v: Variant = data.get("expected_events", null)
	if typeof(expected_v) != TYPE_ARRAY:
		_append_err(result, "expected_events ausente/invalido")
		return result
	var expected: Array = expected_v as Array
	_compare_events(expected, all_events, result)

	# Checagens de forma dos eventos.
	for i in range(all_events.size()):
		var ev: Dictionary = all_events[i]
		if not ev.has("type") or typeof(ev.get("type")) != TYPE_STRING:
			_append_err(result, "evento %d sem type string" % i)
		if not ev.has("tick") or typeof(ev.get("tick")) != TYPE_INT:
			_append_err(result, "evento %d sem tick int" % i)
		if not _is_json_compatible(ev):
			_append_err(result, "evento %d nao e json-compativel" % i)

	if (result["errors"] as Array[String]).is_empty():
		result["ok"] = true
	return result

func _normalize_command(cmd: Dictionary) -> Dictionary:
	# Copia apenas campos conhecidos (fixture/command format do MVP).
	var out: Dictionary = {}
	var keys: Array[String] = ["type", "tick", "entity_id", "x", "y"]
	for i in range(keys.size()):
		var k: String = keys[i]
		if cmd.has(k):
			out[k] = cmd[k]
	return out


func _compare_events(expected: Array, got: Array[Dictionary], result: Dictionary) -> void:
	if expected.size() != got.size():
		_append_err(result, "quantidade de eventos diverge: esperado=%d obtido=%d" % [expected.size(), got.size()])
	var n: int = expected.size()
	if got.size() < n:
		n = got.size()
	for i in range(n):
		var ev_v: Variant = expected[i]
		if typeof(ev_v) != TYPE_DICTIONARY:
			_append_err(result, "expected_events[%d] nao e objeto" % i)
			continue
		var exp: Dictionary = ev_v as Dictionary
		var g: Dictionary = got[i]
		if not _dict_eq(exp, g):
			_append_err(result, "evento %d diverge: esperado=%s obtido=%s" % [i, JSON.stringify(exp), JSON.stringify(g)])
	# se got tem mais, ja reportamos tamanho; listar extras ajuda debug
	if got.size() > expected.size():
		for i in range(expected.size(), got.size()):
			_append_err(result, "evento extra %d: %s" % [i, JSON.stringify(got[i])])


func _dict_eq(a: Dictionary, b: Dictionary) -> bool:
	# Comparacao estrita por chaves/valores (int/string/bool/arrays/dicts simples).
	if a.size() != b.size():
		return false
	for k in a.keys():
		if not b.has(k):
			return false
		if not _val_eq(a[k], b[k]):
			return false
	return true


func _val_eq(a: Variant, b: Variant) -> bool:
	var ta: int = typeof(a)
	var tb: int = typeof(b)
	# JSON.parse_string pode representar numeros como float; aceitar equivalencia inteira.
	if (ta == TYPE_INT or ta == TYPE_FLOAT) and (tb == TYPE_INT or tb == TYPE_FLOAT):
		# Comparar como int64 quando for valor inteiro.
		var ai: int = int(a)
		var bi: int = int(b)
		# Rejeita se float nao e inteiro exato.
		if ta == TYPE_FLOAT and float(ai) != float(a):
			return false
		if tb == TYPE_FLOAT and float(bi) != float(b):
			return false
		return ai == bi
	if ta != tb:
		return false
	match ta:
		TYPE_STRING:
			return str(a) == str(b)
		TYPE_BOOL:
			return bool(a) == bool(b)
		TYPE_DICTIONARY:
			return _dict_eq(a as Dictionary, b as Dictionary)
		TYPE_ARRAY:
			var aa: Array = a as Array
			var bb: Array = b as Array
			if aa.size() != bb.size():
				return false
			for i in range(aa.size()):
				if not _val_eq(aa[i], bb[i]):
					return false
			return true
		_:
			return false


func _is_json_compatible(v: Variant) -> bool:
	var t: int = typeof(v)
	match t:
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING:
			# float nao deveria aparecer, mas JSON permite numero; aceitamos.
			return true
		TYPE_ARRAY:
			var arr: Array = v as Array
			for i in range(arr.size()):
				if not _is_json_compatible(arr[i]):
					return false
			return true
		TYPE_DICTIONARY:
			var d: Dictionary = v as Dictionary
			for k in d.keys():
				if typeof(k) != TYPE_STRING:
					return false
				if not _is_json_compatible(d[k]):
					return false
			return true
		_:
			return false


func _append_err(result: Dictionary, msg: String) -> void:
	var errs: Array[String] = result.get("errors", [] as Array[String]) as Array[String]
	errs.append(msg)
	result["errors"] = errs
