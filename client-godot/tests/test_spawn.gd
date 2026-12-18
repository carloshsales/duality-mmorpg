extends RefCounted
## Testes DM-8: spawn deterministico de mobs (sim).


func _base_data() -> Dictionary:
	return {
		"mobs": [
			{
				"id_tipo": "slime",
				"name": "Slime",
				"level": 1,
				"hp": 10,
				"speed": 500,
				"radius": 300,
				"behavior": "passive",
				"aggro_range": 0,
				"leash_range": 0,
				"attack_range": 800,
				"respawn_ms": 5000,
			}
		],
		"spawn_groups": [
			{
				"id": "g1",
				"id_tipo": "slime",
				"x": 5,
				"y": 5,
				"radius": 2,
				"count": 3,
				"respawn_ms": 5000,
			}
		],
	}


func _make_world() -> SimWorld:
	var w: SimWorld = SimWorld.new()
	var g: SimGrid = SimGrid.new(10, 10)
	for y in range(10):
		for x in range(10):
			g.set_blocked(x, y, false)
	w.set_grid(g)
	return w


func test_same_seed_same_spawn_positions() -> bool:
	var w1: SimWorld = _make_world()
	var w2: SimWorld = _make_world()
	var ev1: Array[Dictionary] = w1.setup_mobs(_base_data(), 123)
	var ev2: Array[Dictionary] = w2.setup_mobs(_base_data(), 123)
	if ev1.size() != ev2.size():
		print("  (size %d vs %d)" % [ev1.size(), ev2.size()])
		return false
	for i in range(ev1.size()):
		if JSON.stringify(ev1[i]) != JSON.stringify(ev2[i]):
			print("  (diff %d a=%s b=%s)" % [i, JSON.stringify(ev1[i]), JSON.stringify(ev2[i])])
			return false
	var m1: Array[Dictionary] = w1.get_mobs()
	var m2: Array[Dictionary] = w2.get_mobs()
	if m1.size() != m2.size():
		return false
	for i in range(m1.size()):
		var a: Dictionary = m1[i]
		var b: Dictionary = m2[i]
		if int(a.get("id", -1)) != int(b.get("id", -2)):
			return false
		if int(a.get("x", -1)) != int(b.get("x", -2)):
			return false
		if int(a.get("y", -1)) != int(b.get("y", -2)):
			return false
		if int(a.get("home_x", -1)) != int(b.get("home_x", -2)):
			return false
		if int(a.get("home_y", -1)) != int(b.get("home_y", -2)):
			return false
	return true


func test_spawn_within_radius_and_on_free_tiles() -> bool:
	var w: SimWorld = _make_world()
	# Bloqueia alguns tiles para forcar escolha em livres.
	w.grid.set_blocked(5, 5, true)
	w.grid.set_blocked(4, 5, true)
	w.grid.set_blocked(6, 5, true)
	var data: Dictionary = _base_data()
	(data["spawn_groups"] as Array)[0]["count"] = 6
	var evs: Array[Dictionary] = w.setup_mobs(data, 77)
	var mobs: Array[Dictionary] = w.get_mobs()
	if mobs.is_empty():
		print("  (no mobs)")
		return false
	for i in range(mobs.size()):
		var m: Dictionary = mobs[i]
		var x: int = int(m.get("x", -999))
		var y: int = int(m.get("y", -999))
		var dx: int = x - 5
		var dy: int = y - 5
		var dist2: int = dx * dx + dy * dy
		if dist2 > 4:
			print("  (out of radius id=%s x=%d y=%d dist2=%d)" % [str(m.get("id")), x, y, dist2])
			return false
		if w.grid.is_blocked(x, y):
			print("  (on blocked tile %d,%d)" % [x, y])
			return false
	# tambem nao pode haver dois mobs no mesmo tile
	for i in range(mobs.size()):
		for j in range(i + 1, mobs.size()):
			var a: Dictionary = mobs[i]
			var b: Dictionary = mobs[j]
			if int(a.get("x", 0)) == int(b.get("x", 1)) and int(a.get("y", 0)) == int(b.get("y", 1)):
				print("  (duplicate tile)")
				return false
	# eventos de sucesso devem ter coords validas
	for i in range(evs.size()):
		var e: Dictionary = evs[i]
		if str(e.get("type", "")) == "mob_spawned":
			var ex: int = int(e.get("x", -1))
			var ey: int = int(e.get("y", -1))
			if w.grid.is_blocked(ex, ey):
				return false
	return true


func test_no_free_tile_after_20_attempts_emits_spawn_failed() -> bool:
	var w: SimWorld = SimWorld.new()
	# Grid pequeno 3x3 todo bloqueado.
	var g: SimGrid = SimGrid.new(3, 3)
	for y in range(3):
		for x in range(3):
			g.set_blocked(x, y, true)
	w.set_grid(g)
	var data: Dictionary = {
		"mobs": [
			{
				"id_tipo": "slime",
				"name": "Slime",
				"level": 1,
				"hp": 10,
				"speed": 500,
				"radius": 300,
				"behavior": "passive",
				"aggro_range": 0,
				"leash_range": 0,
				"attack_range": 800,
				"respawn_ms": 5000,
			}
		],
		"spawn_groups": [
			{"id": "g_blocked", "id_tipo": "slime", "x": 1, "y": 1, "radius": 1, "count": 2, "respawn_ms": 5000}
		],
	}
	var evs: Array[Dictionary] = w.setup_mobs(data, 1)
	if evs.size() != 2:
		print("  (events=%s)" % JSON.stringify(evs))
		return false
	for i in range(evs.size()):
		var e: Dictionary = evs[i]
		if str(e.get("type", "")) != "spawn_failed":
			print("  (type=%s)" % JSON.stringify(e))
			return false
		if str(e.get("reason", "")) != "no_free_tile":
			return false
		if str(e.get("group_id", "")) != "g_blocked":
			return false
		if str(e.get("id_tipo", "")) != "slime":
			return false
		if int(e.get("tick", -1)) != 0:
			return false
	if not w.get_mobs().is_empty():
		return false
	return true


func test_mob_has_home_and_spawn_event_shape() -> bool:
	var w: SimWorld = _make_world()
	var evs: Array[Dictionary] = w.setup_mobs(_base_data(), 123)
	if evs.is_empty():
		return false
	var mobs: Array[Dictionary] = w.get_mobs()
	if mobs.size() != 3:
		print("  (mobs size=%d)" % mobs.size())
		return false
	for i in range(mobs.size()):
		var m: Dictionary = mobs[i]
		if not m.has("home_x") or not m.has("home_y"):
			return false
		if int(m.get("home_x", -999)) != int(m.get("x", -111)):
			return false
		if int(m.get("home_y", -999)) != int(m.get("y", -111)):
			return false
	# Eventos mob_spawned devem ter campos exigidos.
	var spawned: Array[Dictionary] = []
	for i in range(evs.size()):
		var e: Dictionary = evs[i]
		if str(e.get("type", "")) == "mob_spawned":
			spawned.append(e)
	if spawned.size() != 3:
		print("  (spawned=%s)" % JSON.stringify(evs))
		return false
	for i in range(spawned.size()):
		var e: Dictionary = spawned[i]
		if typeof(e.get("entity_id", null)) != TYPE_INT:
			return false
		if typeof(e.get("tipo", null)) != TYPE_STRING:
			return false
		if typeof(e.get("x", null)) != TYPE_INT:
			return false
		if typeof(e.get("y", null)) != TYPE_INT:
			return false
		if typeof(e.get("tick", null)) != TYPE_INT:
			return false
		if str(e.get("tipo", "")) != "slime":
			return false
	# entity ids unicos e presentes nos mobs
	var ids: Dictionary = {}
	for i in range(spawned.size()):
		var eid: int = int((spawned[i] as Dictionary).get("entity_id", -1))
		if ids.has(eid):
			return false
		ids[eid] = true
		var found: bool = false
		for j in range(mobs.size()):
			if int((mobs[j] as Dictionary).get("id", -2)) == eid:
				found = true
				break
		if not found:
			return false
	return true


func test_replay_fixture_spawn_field() -> bool:
	var result: Dictionary = _run_spawn_fixture("res://fixtures/spawn_field.json")
	if not bool(result.get("ok", false)):
		var errs: Array = result.get("errors", []) as Array
		for i in range(errs.size()):
			print("  (%s)" % str(errs[i]))
		var evs: Array = result.get("events", []) as Array
		print("  (events=%s)" % JSON.stringify(evs))
		return false
	return true


func test_replay_fixture_spawn_field_detects_mismatch() -> bool:
	var src_path: String = "res://fixtures/spawn_field.json"
	if not FileAccess.file_exists(src_path):
		return false
	var f: FileAccess = FileAccess.open(src_path, FileAccess.READ)
	if f == null:
		return false
	var text: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = (parsed as Dictionary).duplicate(true)
	var exp: Array = data.get("expected_events", []) as Array
	if exp.size() < 1:
		return false
	var e0: Dictionary = (exp[0] as Dictionary).duplicate(true)
	e0["x"] = int(e0.get("x", 0)) + 1
	exp[0] = e0
	data["expected_events"] = exp

	var result: Dictionary = _run_spawn_fixture_dict(data)
	return not bool(result.get("ok", true))


func _run_spawn_fixture(path: String) -> Dictionary:
	var result: Dictionary = {"ok": false, "errors": [] as Array[String], "events": [] as Array[Dictionary]}
	if not FileAccess.file_exists(path):
		(result["errors"] as Array).append("fixture ausente: %s" % path)
		return result
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		(result["errors"] as Array).append("nao foi possivel abrir: %s" % path)
		return result
	var text: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		(result["errors"] as Array).append("json invalido")
		return result
	return _run_spawn_fixture_dict(parsed as Dictionary)


func _run_spawn_fixture_dict(data: Dictionary) -> Dictionary:
	var result: Dictionary = {"ok": false, "errors": [] as Array[String], "events": [] as Array[Dictionary]}
	var world: SimWorld = SimWorld.new()
	var map_data: Dictionary = data.get("map", {}) as Dictionary
	var g: SimGrid = SimGrid.new(int(map_data.get("width", 0)), int(map_data.get("height", 0)))
	var walls_v: Variant = data.get("walls", [] as Array)
	if typeof(walls_v) == TYPE_ARRAY:
		var walls: Array = walls_v as Array
		for i in range(walls.size()):
			var wv: Variant = walls[i]
			if typeof(wv) == TYPE_DICTIONARY:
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
			var radius_v: Variant = ed.get("radius", 300)
			var radius: int = 300
			if typeof(radius_v) == TYPE_INT:
				radius = int(radius_v)
			world.add_entity(int(ed.get("id", 0)), int(ed.get("x", 0)), int(ed.get("y", 0)), int(ed.get("speed_ms_per_tile", 100)), radius)

	var all_events: Array[Dictionary] = []
	var seed_v: Variant = data.get("seed", 0)
	var seed: int = 0
	if typeof(seed_v) == TYPE_INT:
		seed = int(seed_v)
	var mob_data: Dictionary = {
		"mobs": data.get("mobs", [] as Array),
		"spawn_groups": data.get("spawn_groups", [] as Array),
	}
	var spawn_events: Array[Dictionary] = world.setup_mobs(mob_data, seed)
	for i in range(spawn_events.size()):
		all_events.append(spawn_events[i])

	var steps: int = int(data.get("steps", 0))
	for _i in range(steps):
		var evs: Array[Dictionary] = world.step()
		for j in range(evs.size()):
			all_events.append(evs[j])
	result["events"] = all_events

	var expected_v: Variant = data.get("expected_events", null)
	if typeof(expected_v) != TYPE_ARRAY:
		(result["errors"] as Array).append("expected_events ausente/invalido")
		return result
	var expected: Array = expected_v as Array
	if expected.size() != all_events.size():
		(result["errors"] as Array).append("quantidade diverge: esperado=%d obtido=%d" % [expected.size(), all_events.size()])
	var n: int = expected.size()
	if all_events.size() < n:
		n = all_events.size()
	for i in range(n):
		var ev: Variant = expected[i]
		if typeof(ev) != TYPE_DICTIONARY:
			(result["errors"] as Array).append("expected nao e objeto")
			continue
		var exp: Dictionary = ev as Dictionary
		var got: Dictionary = all_events[i]
		if not _dict_eq(exp, got):
			(result["errors"] as Array).append("evento %d diverge: esperado=%s obtido=%s" % [i, JSON.stringify(exp), JSON.stringify(got)])
	if (result["errors"] as Array).is_empty():
		result["ok"] = true
	return result


func _dict_eq(a: Dictionary, b: Dictionary) -> bool:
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
	if (ta == TYPE_INT or ta == TYPE_FLOAT) and (tb == TYPE_INT or tb == TYPE_FLOAT):
		var ai: int = int(a)
		var bi: int = int(b)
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


func test_no_float_in_sim() -> bool:
	var dir: DirAccess = DirAccess.open("res://sim")
	if dir == null:
		return false
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".gd"):
			var path: String = "res://sim/" + file_name
			var f: FileAccess = FileAccess.open(path, FileAccess.READ)
			if f == null:
				dir.list_dir_end()
				return false
			var text: String = f.get_as_text()
			f.close()
			if _has_float_literal(text):
				print("  (float literal em %s)" % path)
				dir.list_dir_end()
				return false
		file_name = dir.get_next()
	dir.list_dir_end()
	return true


func _has_float_literal(text: String) -> bool:
	var lines: PackedStringArray = text.split("\n")
	for i in range(lines.size()):
		var line: String = lines[i]
		var stripped: String = line.strip_edges()
		if stripped.begins_with("#"):
			continue
		var code_part: String = line
		var hash_pos: int = line.find("#")
		if hash_pos >= 0:
			code_part = line.substr(0, hash_pos)
		var n: int = code_part.length()
		var j: int = 0
		while j < n - 2:
			var c: String = code_part.substr(j, 1)
			var c1: String = code_part.substr(j + 1, 1)
			var c2: String = code_part.substr(j + 2, 1)
			if _is_digit(c) and c1 == "." and _is_digit(c2):
				return true
			j += 1
	return false


func _is_digit(c: String) -> bool:
	return c >= "0" and c <= "9"
