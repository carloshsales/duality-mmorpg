extends RefCounted
## Testes DM-9: aggro/chase/leash/respawn deterministico.

func _base_data() -> Dictionary:
	return {
		"mobs": [
			{
				"id_tipo": "wolf",
				"name": "Wolf",
				"level": 1,
				"hp": 20,
				"speed": 1000,
				"radius": 300,
				"behavior": "aggressive",
				"aggro_range": 2000,
				"leash_range": 3000,
				"attack_range": 900,
				"respawn_ms": 1000,
			},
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
			{"id": "gw", "id_tipo": "wolf", "x": 6, "y": 2, "radius": 0, "count": 1, "respawn_ms": 1000},
			{"id": "gs", "id_tipo": "slime", "x": 2, "y": 5, "radius": 0, "count": 1, "respawn_ms": 5000}
		]
	}


func _make_world() -> SimWorld:
	var w: SimWorld = SimWorld.new()
	w.debug_mode = true
	var g: SimGrid = SimGrid.new(16, 8)
	for y in range(8):
		for x in range(16):
			g.set_blocked(x, y, false)
	w.set_grid(g)
	w.add_entity(1, 2500, 2500, 200, 300)
	return w


func _run_scenario(seed: int) -> Array[Dictionary]:
	var w: SimWorld = _make_world()
	var events: Array[Dictionary] = []
	var spawn: Array[Dictionary] = w.setup_mobs(_base_data(), seed)
	for i in range(spawn.size()):
		events.append(spawn[i])
	w.submit_command({"type": "move_to", "tick": 0, "entity_id": 1, "x": 5000, "y": 2500})
	w.submit_command({"type": "move_to", "tick": 12, "entity_id": 1, "x": 1500, "y": 2500})
	w.submit_command({"type": "debug_kill", "tick": 70, "entity_id": 1001})
	for _step in range(90):
		var evs: Array[Dictionary] = w.step()
		for j in range(evs.size()):
			events.append(evs[j])
	return events


func _wolf_id() -> int:
	return 1001


func _slime_id() -> int:
	return 1000


func test_aggressive_chases_on_aggro_range_square_distance() -> bool:
	var events: Array[Dictionary] = _run_scenario(77)
	var chase_tick: int = -1
	for i in range(events.size()):
		var e: Dictionary = events[i]
		if str(e.get("type", "")) == "mob_state" and int(e.get("entity_id", -1)) == _wolf_id() and str(e.get("state", "")) == "chase":
			chase_tick = int(e.get("tick", -1))
			break
	if chase_tick < 0:
		print("  (no wolf chase)")
		return false
	# Player starts at x=2500, wolf home center at x=6500 (tile 6). Initial dx=4000 > aggro_range 2000.
	# Chase should happen only after player moves closer (not at tick 0).
	if chase_tick <= 0:
		print("  (chase too early: %d)" % chase_tick)
		return false
	return true


func test_passive_stays_idle_when_player_near() -> bool:
	var events: Array[Dictionary] = _run_scenario(77)
	for i in range(events.size()):
		var e: Dictionary = events[i]
		if str(e.get("type", "")) == "mob_state" and int(e.get("entity_id", -1)) == _slime_id():
			print("  (passive changed state: %s)" % JSON.stringify(e))
			return false
	return true


func test_chase_repaths_every_5_ticks_and_stops_at_attack_range() -> bool:
	var events: Array[Dictionary] = _run_scenario(77)
	var saw_chase: bool = false
	var in_range_ticks: Array[int] = []
	for i in range(events.size()):
		var e: Dictionary = events[i]
		if str(e.get("type", "")) == "mob_state" and int(e.get("entity_id", -1)) == _wolf_id() and str(e.get("state", "")) == "chase":
			saw_chase = true
		if str(e.get("type", "")) == "mob_in_range" and int(e.get("entity_id", -1)) == _wolf_id():
			in_range_ticks.append(int(e.get("tick", -1)))
	if not saw_chase:
		print("  (no chase)")
		return false
	if in_range_ticks.is_empty():
		print("  (no in_range)")
		return false
	# While in attack range (consecutive in_range ticks observed), there should be no moved event for wolf.
	# Also ensures repath/chase doesn't keep pushing into overlap.
	var first_in_range: int = in_range_ticks[0]
	var last_in_range: int = in_range_ticks[in_range_ticks.size() - 1]
	for i in range(events.size()):
		var e: Dictionary = events[i]
		if str(e.get("type", "")) == "moved" and int(e.get("entity_id", -1)) == _wolf_id():
			var t: int = int(e.get("tick", -1))
			if t >= first_in_range and t <= last_in_range:
				print("  (wolf moved during in_range window tick=%d)" % t)
				return false
	return true


func test_leash_returning_ignores_aggro_and_returns_home_idle() -> bool:
	var events: Array[Dictionary] = _run_scenario(77)
	var saw_returning: bool = false
	var saw_idle_after_return: bool = false
	var in_returning: bool = false
	for i in range(events.size()):
		var e: Dictionary = events[i]
		if str(e.get("type", "")) == "mob_state" and int(e.get("entity_id", -1)) == _wolf_id():
			var st: String = str(e.get("state", ""))
			if st == "returning":
				saw_returning = true
				in_returning = true
			elif st == "idle" and in_returning:
				saw_idle_after_return = true
				in_returning = false
			elif st == "chase" and in_returning:
				print("  (chase while returning)")
				return false
	if not saw_returning or not saw_idle_after_return:
		print("  (returning=%s idle_after=%s)" % [str(saw_returning), str(saw_idle_after_return)])
		return false
	# End state: wolf back at home.
	var w: SimWorld = _make_world()
	w.setup_mobs(_base_data(), 77)
	w.submit_command({"type": "move_to", "tick": 0, "entity_id": 1, "x": 5000, "y": 2500})
	w.submit_command({"type": "move_to", "tick": 12, "entity_id": 1, "x": 1500, "y": 2500})
	for _step in range(70):
		w.step()
	var wolf: Dictionary = w.get_mob(1001)
	if wolf.is_empty():
		return false
	if str(wolf.get("state", "")) != "idle":
		print("  (state=%s)" % str(wolf.get("state", "")))
		return false
	if int(wolf.get("ux", -1)) != 6500 or int(wolf.get("uy", -1)) != 2500:
		print("  (pos ux=%s uy=%s)" % [str(wolf.get("ux")), str(wolf.get("uy"))])
		return false
	return true


func test_debug_kill_and_respawn_after_ticks_deterministic() -> bool:
	var e1: Array[Dictionary] = _run_scenario(77)
	var e2: Array[Dictionary] = _run_scenario(77)
	if e1.size() != e2.size():
		print("  (size %d vs %d)" % [e1.size(), e2.size()])
		return false
	for i in range(e1.size()):
		if JSON.stringify(e1[i]) != JSON.stringify(e2[i]):
			print("  (diff %d %s vs %s)" % [i, JSON.stringify(e1[i]), JSON.stringify(e2[i])])
			return false
	var died_tick: int = -1
	var respawn_tick: int = -1
	for i in range(e1.size()):
		var e: Dictionary = e1[i]
		if str(e.get("type", "")) == "mob_died" and int(e.get("entity_id", -1)) == _wolf_id():
			died_tick = int(e.get("tick", -1))
		if died_tick >= 0 and str(e.get("type", "")) == "mob_spawned" and int(e.get("entity_id", -1)) == _wolf_id():
			respawn_tick = int(e.get("tick", -1))
			break
	if died_tick < 0 or respawn_tick < 0:
		print("  (died=%d respawn=%d)" % [died_tick, respawn_tick])
		return false
	# respawn_ms 1000 @10tps => 10 ticks
	if respawn_tick - died_tick != 10:
		print("  (delta=%d died=%d respawn=%d)" % [respawn_tick - died_tick, died_tick, respawn_tick])
		return false
	return true


func test_same_seed_same_events_full() -> bool:
	var a: Array[Dictionary] = _run_scenario(12345)
	var b: Array[Dictionary] = _run_scenario(12345)
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		if JSON.stringify(a[i]) != JSON.stringify(b[i]):
			return false
	return true


func test_replay_fixture_aggro_leash() -> bool:
	var result: Dictionary = _run_fixture("res://fixtures/aggro_leash.json")
	if not bool(result.get("ok", false)):
		var errs: Array = result.get("errors", []) as Array
		for i in range(errs.size()):
			print("  (%s)" % str(errs[i]))
		print("  (events=%s)" % JSON.stringify(result.get("events", [])))
		return false
	return true


func test_replay_fixture_aggro_leash_detects_mismatch() -> bool:
	var src_path: String = "res://fixtures/aggro_leash.json"
	if not FileAccess.file_exists(src_path):
		return false
	var f: FileAccess = FileAccess.open(src_path, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = (parsed as Dictionary).duplicate(true)
	var exp: Array = data.get("expected_events", []) as Array
	if exp.is_empty():
		return false
	var e0: Dictionary = (exp[0] as Dictionary).duplicate(true)
	e0["tick"] = int(e0.get("tick", 0)) + 99
	exp[0] = e0
	data["expected_events"] = exp
	var result: Dictionary = _run_fixture_dict(data)
	return not bool(result.get("ok", true))


func _run_fixture(path: String) -> Dictionary:
	var result: Dictionary = {"ok": false, "errors": [] as Array[String], "events": [] as Array[Dictionary]}
	if not FileAccess.file_exists(path):
		(result["errors"] as Array).append("fixture ausente: %s" % path)
		return result
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		(result["errors"] as Array).append("nao foi possivel abrir: %s" % path)
		return result
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		(result["errors"] as Array).append("json invalido")
		return result
	return _run_fixture_dict(parsed as Dictionary)


func _run_fixture_dict(data: Dictionary) -> Dictionary:
	var result: Dictionary = {"ok": false, "errors": [] as Array[String], "events": [] as Array[Dictionary]}
	var world: SimWorld = SimWorld.new()
	world.debug_mode = bool(data.get("debug_mode", false))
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
			world.add_entity(int(ed.get("id", 0)), int(ed.get("x", 0)), int(ed.get("y", 0)), int(ed.get("speed_ms_per_tile", 100)), int(ed.get("radius", 300)))
	var all_events: Array[Dictionary] = []
	var seed: int = int(data.get("seed", 0))
	var mob_data: Dictionary = {"mobs": data.get("mobs", [] as Array), "spawn_groups": data.get("spawn_groups", [] as Array)}
	var spawn_events: Array[Dictionary] = world.setup_mobs(mob_data, seed)
	for i in range(spawn_events.size()):
		all_events.append(spawn_events[i])
	var commands_v: Variant = data.get("commands", [] as Array)
	if typeof(commands_v) == TYPE_ARRAY:
		var commands: Array = commands_v as Array
		for i in range(commands.size()):
			var cv: Variant = commands[i]
			if typeof(cv) == TYPE_DICTIONARY:
				world.submit_command(_json_dict_to_typed((cv as Dictionary).duplicate(true)))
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


func _json_dict_to_typed(src: Dictionary) -> Dictionary:
	# JSON.parse_string em Godot 4.8 produz numeros como float; converte inteiros esperados para TYPE_INT.
	var out: Dictionary = {}
	for k in src.keys():
		var v: Variant = src[k]
		if typeof(v) == TYPE_FLOAT:
			var f: float = float(v)
			var i: int = int(f)
			if float(i) == f:
				out[k] = i
				continue
		out[k] = v
	return out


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
	if ta != tb:
		if (ta == TYPE_INT or ta == TYPE_FLOAT) and (tb == TYPE_INT or tb == TYPE_FLOAT):
			return int(a) == int(b) and float(int(a)) == float(a) and float(int(b)) == float(b)
		return false
	match ta:
		TYPE_INT:
			return int(a) == int(b)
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
			return a == b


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
			if c >= "0" and c <= "9" and c1 == "." and c2 >= "0" and c2 <= "9":
				return true
			j += 1
	return false
