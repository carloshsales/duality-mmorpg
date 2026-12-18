extends RefCounted
## Testes DM-10: combate basico do jogador (sim).

func _make_world() -> SimWorld:
	var w: SimWorld = SimWorld.new()
	var g: SimGrid = SimGrid.new(12, 8)
	for y in range(8):
		for x in range(12):
			g.set_blocked(x, y, false)
	w.set_grid(g)
	return w

func _base_mob_data() -> Dictionary:
	return {
		\"mobs\": [
			{
				\"id_tipo\": \"dummy\",
				\"name\": \"Dummy\",
				\"level\": 1,
				\"hp\": 20,
				\"speed\": 0,
				\"radius\": 300,
				\"behavior\": \"passive\",
				\"aggro_range\": 0,
				\"leash_range\": 0,
				\"attack_range\": 0,
				\"ataque\": 0,
				\"defesa\": 0,
				\"attack_interval_ms\": 1000,
				\"respawn_ms\": 1000,
			}
		],
		\"spawn_groups\": [
			{\"id\": \"g1\", \"id_tipo\": \"dummy\", \"x\": 3, \"y\": 2, \"radius\": 0, \"count\": 1, \"respawn_ms\": 1000}
		]
	}

func test_damage_formula_min_1_and_defense() -> bool:
	if SimDamage.compute(10, 0) != 10:
		print(\"  (dmg def0=%d)\" % SimDamage.compute(10, 0))
		return false
	if SimDamage.compute(10, 100) != 5:
		print(\"  (dmg def100=%d)\" % SimDamage.compute(10, 100))
		return false
	if SimDamage.compute(1, 999999) != 1:
		print(\"  (dmg highdef=%d)\" % SimDamage.compute(1, 999999))
		return false
	if SimDamage.compute(0, 0) != 1:
		print(\"  (dmg zeroatk=%d)\" % SimDamage.compute(0, 0))
		return false
	return true

func test_attack_chases_and_hits_on_interval() -> bool:
	var w: SimWorld = _make_world()
	# player at (500,2500) tile(0,2), mob at tile(3,2) => center (3500,2500), distance 3000
	var ok: bool = w.add_entity(1, 500, 2500, 200, 300, 30, 10, 0, 1000, 1000)
	if not ok:
		return false
	w.setup_mobs(_base_mob_data(), 1)
	w.submit_command({\"type\": \"attack\", \"tick\": 0, \"entity_id\": 1, \"target_id\": 1000})
	var events: Array[Dictionary] = []
	for _i in range(20):
		var evs: Array[Dictionary] = w.step()
		for j in range(evs.size()):
			events.append(evs[j])
	var attacked: Array[Dictionary] = []
	var damaged: Array[Dictionary] = []
	for i in range(events.size()):
		var e: Dictionary = events[i]
		if str(e.get(\"type\", \"\")) == \"attacked\" and int(e.get(\"source_id\", -1)) == 1:
			attacked.append(e)
		if str(e.get(\"type\", \"\")) == \"damaged\" and int(e.get(\"source_id\", -1)) == 1:
			damaged.append(e)
	if attacked.size() < 2:
		print(\"  (attacked=%d events=%s)\" % [attacked.size(), JSON.stringify(events)])
		return false
	# interval 1000ms @10tps => 10 ticks. First hit when in range, second 10 ticks later.
	var t0: int = int((attacked[0] as Dictionary).get(\"tick\", -1))
	var t1: int = int((attacked[1] as Dictionary).get(\"tick\", -1))
	if t1 - t0 != 10:
		print(\"  (interval ticks=%d t0=%d t1=%d)\" % [t1 - t0, t0, t1])
		return false
	# damage amount uses formula (ataque 10, defesa 0 => 10)
	var d0: Dictionary = damaged[0]
	if int(d0.get(\"amount\", -1)) != 10:
		print(\"  (amount=%s)\" % JSON.stringify(d0))
		return false
	if int(d0.get(\"target_id\", -1)) != 1000:
		return false
	return true

func test_attack_rejects_invalid_target_self_and_dead() -> bool:
	var w: SimWorld = _make_world()
	w.add_entity(1, 500, 2500, 200, 300, 30, 10, 0, 1000, 1000)
	w.setup_mobs(_base_mob_data(), 1)
	var events: Array[Dictionary] = []
	w.submit_command({\"type\": \"attack\", \"tick\": 0, \"entity_id\": 1, \"target_id\": 9999})
	w.submit_command({\"type\": \"attack\", \"tick\": 0, \"entity_id\": 1, \"target_id\": 1})
	# kill mob then attack dead
	w.submit_command({\"type\": \"debug_kill\", \"tick\": 0, \"entity_id\": 1000})
	w.submit_command({\"type\": \"attack\", \"tick\": 1, \"entity_id\": 1, \"target_id\": 1000})
	for _i in range(3):
		var evs: Array[Dictionary] = w.step()
		for j in range(evs.size()):
			events.append(evs[j])
	var reasons: Array[String] = []
	for i in range(events.size()):
		var e: Dictionary = events[i]
		if str(e.get(\"type\", \"\")) == \"command_rejected\" and str(e.get(\"command_type\", \"\")) == \"attack\":
			reasons.append(str(e.get(\"reason\", \"\")))
	if reasons.size() != 3:
		print(\"  (reasons=%s events=%s)\" % [str(reasons), JSON.stringify(events)])
		return false
	if reasons[0] != \"target_not_found\":
		print(\"  (r0=%s)\" % reasons[0])
		return false
	if reasons[1] != \"invalid_target\":
		print(\"  (r1=%s)\" % reasons[1])
		return false
	if reasons[2] != \"target_dead\":
		print(\"  (r2=%s)\" % reasons[2])
		return false
	return true

func test_move_to_cancels_attack() -> bool:
	var w: SimWorld = _make_world()
	w.add_entity(1, 500, 2500, 200, 300, 30, 10, 0, 1000, 1000)
	w.setup_mobs(_base_mob_data(), 1)
	w.submit_command({\"type\": \"attack\", \"tick\": 0, \"entity_id\": 1, \"target_id\": 1000})
	# let it get close/attack once then move away
	for _i in range(12):
		w.step()
	# issue move_to which must cancel attack
	w.submit_command({\"type\": \"move_to\", \"tick\": w.tick, \"entity_id\": 1, \"x\": 500, \"y\": 2500})
	var events_after: Array[Dictionary] = []
	for _i in range(15):
		var evs: Array[Dictionary] = w.step()
		for j in range(evs.size()):
			events_after.append(evs[j])
	for i in range(events_after.size()):
		var e: Dictionary = events_after[i]
		if str(e.get(\"type\", \"\")) == \"attacked\" and int(e.get(\"source_id\", -1)) == 1:
			print(\"  (attack after move_to: %s)\" % JSON.stringify(e))
			return false
	return true

func test_mob_death_emits_died_with_killer_and_respawns() -> bool:
	var w: SimWorld = _make_world()
	w.add_entity(1, 3500, 2500, 200, 300, 30, 10, 0, 500, 1200) # already in range, fast interval
	var data: Dictionary = _base_mob_data()
	# low hp so it dies quickly
	((data[\"mobs\"] as Array)[0] as Dictionary)[\"hp\"] = 15
	w.setup_mobs(data, 1)
	w.submit_command({\"type\": \"attack\", \"tick\": 0, \"entity_id\": 1, \"target_id\": 1000})
	var events: Array[Dictionary] = []
	for _i in range(40):
		var evs: Array[Dictionary] = w.step()
		for j in range(evs.size()):
			events.append(evs[j])
	var died_ev: Dictionary = {}
	var respawn_ev: Dictionary = {}
	for i in range(events.size()):
		var e: Dictionary = events[i]
		if str(e.get(\"type\", \"\")) == \"died\" and int(e.get(\"entity_id\", -1)) == 1000:
			died_ev = e
		if not died_ev.is_empty() and str(e.get(\"type\", \"\")) == \"mob_spawned\" and int(e.get(\"entity_id\", -1)) == 1000:
			respawn_ev = e
			break
	if died_ev.is_empty():
		print(\"  (no died event: %s)\" % JSON.stringify(events))
		return false
	if int(died_ev.get(\"killer_id\", -1)) != 1:
		print(\"  (killer=%s)\" % JSON.stringify(died_ev))
		return false
	if not died_ev.has(\"entity_id\") or not died_ev.has(\"killer_id\"):
		return false
	if respawn_ev.is_empty():
		print(\"  (no respawn after died)\" )
		return false
	var died_tick: int = int(died_ev.get(\"tick\", -1))
	var respawn_tick: int = int(respawn_ev.get(\"tick\", -1))
	# respawn_ms 1000 @10tps => 10 ticks
	if respawn_tick - died_tick != 10:
		print(\"  (respawn delta=%d died=%d respawn=%d)\" % [respawn_tick - died_tick, died_tick, respawn_tick])
		return false
	var mob: Dictionary = w.get_mob(1000)
	if bool(mob.get(\"dead\", true)):
		return false
	if int(mob.get(\"hp\", 0)) != 15:
		print(\"  (hp after respawn=%s)\" % str(mob.get(\"hp\")))
		return false
	return true

func test_dead_entity_does_not_act_after_killed_by_lower_id() -> bool:
	# Player (id 1) kills mob (id 1000) before mobs resolve; mob must not act after death.
	# Use aggressive mob that would chase if alive. We kill it in same tick it would act.
	var w: SimWorld = _make_world()
	# place player adjacent/in range
	w.add_entity(1, 3500, 2500, 200, 300, 30, 50, 0, 500, 1200)
	var data: Dictionary = {
		\"mobs\": [
			{
				\"id_tipo\": \"wolf\",
				\"name\": \"Wolf\",
				\"level\": 1,
				\"hp\": 10,
				\"speed\": 1000,
				\"radius\": 300,
				\"behavior\": \"aggressive\",
				\"aggro_range\": 2000,
				\"leash_range\": 3000,
				\"attack_range\": 900,
				\"ataque\": 5,
				\"defesa\": 0,
				\"attack_interval_ms\": 1000,
				\"respawn_ms\": 5000,
			}
		],
		\"spawn_groups\": [
			{\"id\": \"gw\", \"id_tipo\": \"wolf\", \"x\": 3, \"y\": 2, \"radius\": 0, \"count\": 1, \"respawn_ms\": 5000}
		]
	}
	w.setup_mobs(data, 7)
	w.submit_command({\"type\": \"attack\", \"tick\": 0, \"entity_id\": 1, \"target_id\": 1000})
	var events: Array[Dictionary] = []
	for _i in range(5):
		var evs: Array[Dictionary] = w.step()
		for j in range(evs.size()):
			events.append(evs[j])
	var died_index: int = -1
	for i in range(events.size()):
		var e: Dictionary = events[i]
		if str(e.get(\"type\", \"\")) == \"died\" and int(e.get(\"entity_id\", -1)) == 1000:
			died_index = i
			break
	if died_index < 0:
		print(\"  (mob not killed)\" )
		return false
	# After death, no mob_state/mob_in_range/moved from that mob should appear
	for i in range(died_index + 1, events.size()):
		var e: Dictionary = events[i]
		var t: String = str(e.get(\"type\", \"\"))
		var eid: int = int(e.get(\"entity_id\", -999))
		if eid == 1000 and (t == \"mob_state\" or t == \"mob_in_range\" or t == \"moved\"):
			print(\"  (mob acted after death: %s)\" % JSON.stringify(e))
			return false
		if t == \"attacked\" and int(e.get(\"source_id\", -1)) == 1000:
			print(\"  (mob attacked after death: %s)\" % JSON.stringify(e))
			return false
	return true

func test_replay_fixture_combat_player() -> bool:
	var result: Dictionary = _run_fixture(\"res://fixtures/combat_player.json\")
	if not bool(result.get(\"ok\", false)):
		var errs: Array = result.get(\"errors\", []) as Array
		for i in range(errs.size()):
			print(\"  (%s)\" % str(errs[i]))
		print(\"  (events=%s)\" % JSON.stringify(result.get(\"events\", [])))
		return false
	return true

func test_replay_fixture_combat_player_detects_mismatch() -> bool:
	var src_path: String = \"res://fixtures/combat_player.json\"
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
	var exp: Array = data.get(\"expected_events\", []) as Array
	if exp.is_empty():
		return false
	var e0: Dictionary = (exp[0] as Dictionary).duplicate(true)
	e0[\"tick\"] = int(e0.get(\"tick\", 0)) + 99
	exp[0] = e0
	data[\"expected_events\"] = exp
	var result: Dictionary = _run_fixture_dict(data)
	return not bool(result.get(\"ok\", true))

func _run_fixture(path: String) -> Dictionary:
	var result: Dictionary = {\"ok\": false, \"errors\": [] as Array[String], \"events\": [] as Array[Dictionary]}
	if not FileAccess.file_exists(path):
		(result[\"errors\"] as Array).append(\"fixture ausente: %s\" % path)
		return result
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		(result[\"errors\"] as Array).append(\"nao foi possivel abrir: %s\" % path)
		return result
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		(result[\"errors\"] as Array).append(\"json invalido\")
		return result
	return _run_fixture_dict(parsed as Dictionary)

func _run_fixture_dict(data: Dictionary) -> Dictionary:
	var result: Dictionary = {\"ok\": false, \"errors\": [] as Array[String], \"events\": [] as Array[Dictionary]}
	var world: SimWorld = SimWorld.new()
	world.debug_mode = bool(data.get(\"debug_mode\", false))
	var map_data: Dictionary = data.get(\"map\", {}) as Dictionary
	var g: SimGrid = SimGrid.new(int(map_data.get(\"width\", 0)), int(map_data.get(\"height\", 0)))
	var walls_v: Variant = data.get(\"walls\", [] as Array)
	if typeof(walls_v) == TYPE_ARRAY:
		var walls: Array = walls_v as Array
		for i in range(walls.size()):
			var wv: Variant = walls[i]
			if typeof(wv) == TYPE_DICTIONARY:
				var wd: Dictionary = wv as Dictionary
				g.set_blocked(int(wd.get(\"x\", -1)), int(wd.get(\"y\", -1)), true)
	world.set_grid(g)
	var ents_v: Variant = data.get(\"entities\", [] as Array)
	if typeof(ents_v) == TYPE_ARRAY:
		var ents: Array = ents_v as Array
		for i in range(ents.size()):
			var ev: Variant = ents[i]
			if typeof(ev) != TYPE_DICTIONARY:
				continue
			var ed: Dictionary = ev as Dictionary
			world.add_entity(
				int(ed.get(\"id\", 0)),
				int(ed.get(\"x\", 0)),
				int(ed.get(\"y\", 0)),
				int(ed.get(\"speed_ms_per_tile\", 100)),
				int(ed.get(\"radius\", 300)),
				int(ed.get(\"hp_max\", 1)),
				int(ed.get(\"ataque\", 1)),
				int(ed.get(\"defesa\", 0)),
				int(ed.get(\"attack_interval_ms\", 1000)),
				int(ed.get(\"attack_range\", 0))
			)
	var all_events: Array[Dictionary] = []
	var seed: int = int(data.get(\"seed\", 0))
	var mob_data: Dictionary = {\"mobs\": data.get(\"mobs\", [] as Array), \"spawn_groups\": data.get(\"spawn_groups\", [] as Array)}
	var spawn_events: Array[Dictionary] = world.setup_mobs(mob_data, seed)
	for i in range(spawn_events.size()):
		all_events.append(spawn_events[i])
	var commands_v: Variant = data.get(\"commands\", [] as Array)
	if typeof(commands_v) == TYPE_ARRAY:
		var commands: Array = commands_v as Array
		for i in range(commands.size()):
			var cv: Variant = commands[i]
			if typeof(cv) == TYPE_DICTIONARY:
				world.submit_command(_json_dict_to_typed((cv as Dictionary).duplicate(true)))
	var steps: int = int(data.get(\"steps\", 0))
	for _i in range(steps):
		var evs: Array[Dictionary] = world.step()
		for j in range(evs.size()):
			all_events.append(evs[j])
	result[\"events\"] = all_events
	var expected_v: Variant = data.get(\"expected_events\", null)
	if typeof(expected_v) != TYPE_ARRAY:
		(result[\"errors\"] as Array).append(\"expected_events ausente/invalido\")
		return result
	var expected: Array = expected_v as Array
	if expected.size() != all_events.size():
		(result[\"errors\"] as Array).append(\"quantidade diverge: esperado=%d obtido=%d\" % [expected.size(), all_events.size()])
	var n: int = expected.size()
	if all_events.size() < n:
		n = all_events.size()
	for i in range(n):
		var ev: Variant = expected[i]
		if typeof(ev) != TYPE_DICTIONARY:
			(result[\"errors\"] as Array).append(\"expected nao e objeto\")
			continue
		var exp: Dictionary = ev as Dictionary
		var got: Dictionary = all_events[i]
		if not _dict_eq(exp, got):
			(result[\"errors\"] as Array).append(\"evento %d diverge: esperado=%s obtido=%s\" % [i, JSON.stringify(exp), JSON.stringify(got)])
	if (result[\"errors\"] as Array).is_empty():
		result[\"ok\"] = true
	return result

func _json_dict_to_typed(src: Dictionary) -> Dictionary:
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
	var dir: DirAccess = DirAccess.open(\"res://sim\")
	if dir == null:
		return false
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != \"\":
		if not dir.current_is_dir() and file_name.ends_with(\".gd\"):
			var path: String = \"res://sim/\" + file_name
			var f: FileAccess = FileAccess.open(path, FileAccess.READ)
			if f == null:
				dir.list_dir_end()
				return false
			var text: String = f.get_as_text()
			f.close()
			if _has_float_literal(text):
				print(\"  (float literal em %s)\" % path)
				dir.list_dir_end()
				return false
		file_name = dir.get_next()
	dir.list_dir_end()
	return true

func _has_float_literal(text: String) -> bool:
	var lines: PackedStringArray = text.split(\"\\n\")
	for i in range(lines.size()):
		var line: String = lines[i]
		var stripped: String = line.strip_edges()
		if stripped.begins_with(\"#\"):
			continue
		var code_part: String = line
		var hash_pos: int = line.find(\"#\")
		if hash_pos >= 0:
			code_part = line.substr(0, hash_pos)
		var n: int = code_part.length()
		var j: int = 0
		while j < n - 2:
			var c: String = code_part.substr(j, 1)
			var c1: String = code_part.substr(j + 1, 1)
			var c2: String = code_part.substr(j + 2, 1)
			if c >= \"0\" and c <= \"9\" and c1 == \".\" and c2 >= \"0\" and c2 <= \"9\":
				return true
			j += 1
	return false
