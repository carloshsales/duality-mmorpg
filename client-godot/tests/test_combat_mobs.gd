extends RefCounted
## Testes DM-11: retaliacao, ataque dos mobs e morte/respawn do jogador (sim).

const RESPAWN_TICKS: int = 30
const ATTACK_INTERVAL_TICKS: int = 10


func _make_world(width: int = 16, height: int = 8) -> SimWorld:
	var w: SimWorld = SimWorld.new()
	var g: SimGrid = SimGrid.new(width, height)
	for y in range(height):
		for x in range(width):
			g.set_blocked(x, y, false)
	w.set_grid(g)
	return w


func _add_player(w: SimWorld, hp_max: int, ataque: int, attack_range: int, speed_ms: int) -> void:
	w.add_entity(1, 5500, 2500, speed_ms, 300, hp_max, ataque, 0, 1000, attack_range)


func _mob_data() -> Dictionary:
	return {
		"mobs": [
			{
				"id_tipo": "slime",
				"hp": 20,
				"speed": 1000,
				"radius": 300,
				"behavior": "passive",
				"aggro_range": 0,
				"leash_range": 1500,
				"attack_range": 0,
				"ataque": 0,
				"defesa": 0,
				"attack_interval_ms": 1000,
				"respawn_ms": 1000,
			},
			{
				"id_tipo": "wolf",
				"hp": 20,
				"speed": 1000,
				"radius": 300,
				"behavior": "aggressive",
				"aggro_range": 5000,
				"leash_range": 5000,
				"attack_range": 1500,
				"ataque": 10,
				"defesa": 0,
				"attack_interval_ms": 1000,
				"respawn_ms": 1000,
			},
		],
		"spawn_groups": [
			{"id": "gs", "id_tipo": "slime", "x": 6, "y": 2, "radius": 0, "count": 1, "respawn_ms": 1000},
			{"id": "gw", "id_tipo": "wolf", "x": 7, "y": 2, "radius": 0, "count": 1, "respawn_ms": 1000},
		],
	}


func _run(w: SimWorld, steps: int) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for _i in range(steps):
		var evs: Array[Dictionary] = w.step()
		for j in range(evs.size()):
			events.append(evs[j])
	return events


func _run_scenario(seed: int) -> Array[Dictionary]:
	var w: SimWorld = _make_world(16, 8)
	_add_player(w, 20, 10, 1200, 200)
	w.setup_mobs(_mob_data(), seed)
	w.submit_command({"type": "attack", "tick": 0, "entity_id": 1, "target_id": 1000})
	w.submit_command({"type": "move_to", "tick": 6, "entity_id": 1, "x": 1500, "y": 2500})
	return _run(w, 45)


func _events_of_type(events: Array[Dictionary], type_name: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(events.size()):
		var e: Dictionary = events[i]
		if str(e.get("type", "")) == type_name:
			out.append(e)
	return out


func test_passive_retaliation_chases_attacker_and_respects_leash() -> bool:
	var w: SimWorld = _make_world(20, 8)
	_add_player(w, 30, 10, 1200, 200)
	var data: Dictionary = _mob_data()
	(data["spawn_groups"] as Array).remove_at(1)
	(data["mobs"] as Array).remove_at(1)
	w.setup_mobs(data, 3)
	w.submit_command({"type": "attack", "tick": 0, "entity_id": 1, "target_id": 1000})
	w.submit_command({"type": "move_to", "tick": 1, "entity_id": 1, "x": 1500, "y": 2500})

	var events: Array[Dictionary] = []
	var chased_toward_attacker: bool = false
	for _i in range(40):
		var evs: Array[Dictionary] = w.step()
		for j in range(evs.size()):
			events.append(evs[j])
		var mob: Dictionary = w.get_mob(1000)
		if w.tick == 4 and int(mob.get("ux", 0)) < 6500:
			chased_toward_attacker = true

	var chase_tick: int = -1
	var returning_tick: int = -1
	var idle_tick: int = -1
	var states: Array[Dictionary] = _events_of_type(events, "mob_state")
	for i in range(states.size()):
		var e: Dictionary = states[i]
		if int(e.get("entity_id", -1)) != 1000:
			continue
		var st: String = str(e.get("state", ""))
		if st == "chase" and chase_tick < 0:
			chase_tick = int(e.get("tick", -1))
		elif st == "returning" and chase_tick >= 0 and returning_tick < 0:
			returning_tick = int(e.get("tick", -1))
		elif st == "idle" and returning_tick >= 0:
			idle_tick = int(e.get("tick", -1))
			break
	if not chased_toward_attacker:
		print("  (passivo nao perseguiu o atacante)")
		return false
	if chase_tick < 0 or returning_tick < 0 or idle_tick < 0:
		print("  (chase=%d returning=%d idle=%d eventos=%s)" % [chase_tick, returning_tick, idle_tick, JSON.stringify(events)])
		return false
	if chase_tick > returning_tick or returning_tick > idle_tick:
		return false
	var final_mob: Dictionary = w.get_mob(1000)
	if int(final_mob.get("ux", -1)) != 6500 or int(final_mob.get("uy", -1)) != 2500:
		print("  (mob nao voltou ao home: %s)" % JSON.stringify(final_mob))
		return false
	return true


func test_aggressive_mob_attacks_on_interval_and_emits_damaged() -> bool:
	var w: SimWorld = _make_world(12, 8)
	_add_player(w, 30, 1, 0, 200)
	var data: Dictionary = _mob_data()
	(data["spawn_groups"] as Array).remove_at(0)
	(data["mobs"] as Array).remove_at(0)
	w.setup_mobs(data, 1)
	var events: Array[Dictionary] = _run(w, 35)

	var attacked_ticks: Array[int] = []
	var damaged: Array[Dictionary] = []
	for i in range(events.size()):
		var e: Dictionary = events[i]
		if str(e.get("type", "")) == "attacked" and int(e.get("source_id", -1)) == 1000:
			attacked_ticks.append(int(e.get("tick", -1)))
		elif str(e.get("type", "")) == "damaged" and int(e.get("source_id", -1)) == 1000:
			damaged.append(e)
	if attacked_ticks.size() < 2:
		print("  (ataques=%d eventos=%s)" % [attacked_ticks.size(), JSON.stringify(events)])
		return false
	if attacked_ticks[1] - attacked_ticks[0] != ATTACK_INTERVAL_TICKS:
		print("  (intervalo=%d)" % (attacked_ticks[1] - attacked_ticks[0]))
		return false
	if damaged.size() != attacked_ticks.size():
		return false
	var first: Dictionary = damaged[0]
	if int(first.get("target_id", -1)) != 1 or int(first.get("amount", -1)) != 10 or int(first.get("hp", -1)) != 20:
		print("  (damaged=%s)" % JSON.stringify(first))
		return false
	return true


func test_player_death_emits_player_died_and_respawns_after_3000ms() -> bool:
	var w: SimWorld = _make_world(12, 8)
	_add_player(w, 10, 1, 0, 200)
	var data: Dictionary = _mob_data()
	(data["spawn_groups"] as Array).remove_at(0)
	(data["mobs"] as Array).remove_at(0)
	((data["mobs"] as Array)[0] as Dictionary)["ataque"] = 100
	w.setup_mobs(data, 1)
	var events: Array[Dictionary] = _run(w, 40)

	var died: Dictionary = {}
	var respawned: Dictionary = {}
	for i in range(events.size()):
		var e: Dictionary = events[i]
		if str(e.get("type", "")) == "player_died":
			died = e
		elif str(e.get("type", "")) == "player_respawned":
			respawned = e
	if died.is_empty() or respawned.is_empty():
		print("  (died=%s respawned=%s eventos=%s)" % [JSON.stringify(died), JSON.stringify(respawned), JSON.stringify(events)])
		return false
	if int(died.get("entity_id", -1)) != 1 or int(died.get("killer_id", -1)) != 1000:
		return false
	if int(respawned.get("tick", -1)) - int(died.get("tick", -1)) != RESPAWN_TICKS:
		print("  (delta=%d)" % (int(respawned.get("tick", -1)) - int(died.get("tick", -1))))
		return false
	if int(respawned.get("hp", -1)) != 10 or int(respawned.get("x", -1)) != 5500 or int(respawned.get("y", -1)) != 2500:
		print("  (respawn=%s)" % JSON.stringify(respawned))
		return false
	var p: Dictionary = w.get_entity(1)
	if bool(p.get("dead", true)) or int(p.get("hp", 0)) != 10 or int(p.get("x", -1)) != 5500 or int(p.get("y", -1)) != 2500:
		print("  (player=%s)" % JSON.stringify(p))
		return false
	return true


func test_dead_player_rejects_attack_and_is_immune() -> bool:
	var w: SimWorld = _make_world(12, 8)
	_add_player(w, 10, 1, 0, 200)
	var data: Dictionary = _mob_data()
	(data["spawn_groups"] as Array).remove_at(0)
	(data["mobs"] as Array).remove_at(0)
	((data["mobs"] as Array)[0] as Dictionary)["ataque"] = 100
	w.setup_mobs(data, 1)
	w.submit_command({"type": "attack", "tick": 6, "entity_id": 1, "target_id": 1000})
	var events: Array[Dictionary] = _run(w, 40)

	var died_tick: int = -1
	for i in range(events.size()):
		var e: Dictionary = events[i]
		if str(e.get("type", "")) == "player_died":
			died_tick = int(e.get("tick", -1))
			break
	if died_tick < 0:
		return false

	var rejected: bool = false
	for i in range(events.size()):
		var e: Dictionary = events[i]
		if str(e.get("type", "")) != "command_rejected":
			continue
		if str(e.get("command_type", "")) == "attack" and str(e.get("reason", "")) == "entity_dead":
			rejected = true
	if not rejected:
		print("  (attack nao rejeitado: %s)" % JSON.stringify(events))
		return false

	for i in range(events.size()):
		var e: Dictionary = events[i]
		var t: String = str(e.get("type", ""))
		var et: int = int(e.get("tick", -1))
		if t == "attacked" and int(e.get("source_id", -1)) == 1 and et >= died_tick:
			print("  (jogador atacou morto: %s)" % JSON.stringify(e))
			return false
		if t == "damaged" and int(e.get("target_id", -1)) == 1 and et > died_tick:
			print("  (jogador recebeu dano morto: %s)" % JSON.stringify(e))
			return false
		if t == "moved" and int(e.get("entity_id", -1)) == 1 and et > died_tick and et < died_tick + RESPAWN_TICKS:
			print("  (jogador moveu morto: %s)" % JSON.stringify(e))
			return false
	return true


func test_same_seed_same_events() -> bool:
	var a: Array[Dictionary] = _run_scenario(77)
	var b: Array[Dictionary] = _run_scenario(77)
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		if JSON.stringify(a[i]) != JSON.stringify(b[i]):
			print("  (divergencia %d: %s vs %s)" % [i, JSON.stringify(a[i]), JSON.stringify(b[i])])
			return false
	return true


func test_replay_fixture_combat_mobs() -> bool:
	var result: Dictionary = _run_fixture("res://fixtures/combat_mobs.json")
	if not bool(result.get("ok", false)):
		var errs: Array = result.get("errors", []) as Array
		for i in range(errs.size()):
			print("  (%s)" % str(errs[i]))
		print("  (eventos=%s)" % JSON.stringify(result.get("events", [])))
		return false
	return true


func test_replay_fixture_combat_mobs_detects_mismatch() -> bool:
	var src_path: String = "res://fixtures/combat_mobs.json"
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
	var expected: Array = data.get("expected_events", []) as Array
	if expected.is_empty():
		return false
	var changed: Dictionary = (expected[0] as Dictionary).duplicate(true)
	changed["tick"] = int(changed.get("tick", 0)) + 99
	expected[0] = changed
	data["expected_events"] = expected
	var result: Dictionary = _run_fixture_dict(data)
	return not bool(result.get("ok", true))


func _run_fixture(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		var errs0: Array[String] = ["fixture ausente: " + path]
		return {"ok": false, "errors": errs0, "events": [] as Array[Dictionary]}
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		var errs1: Array[String] = ["nao foi possivel abrir: " + path]
		return {"ok": false, "errors": errs1, "events": [] as Array[Dictionary]}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		var errs2: Array[String] = ["json invalido"]
		return {"ok": false, "errors": errs2, "events": [] as Array[Dictionary]}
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
			world.add_entity(
				int(ed.get("id", 0)),
				int(ed.get("x", 0)),
				int(ed.get("y", 0)),
				int(ed.get("speed_ms_per_tile", 100)),
				int(ed.get("radius", 300)),
				int(ed.get("hp_max", 1)),
				int(ed.get("ataque", 1)),
				int(ed.get("defesa", 0)),
				int(ed.get("attack_interval_ms", 1000)),
				int(ed.get("attack_range", 0))
			)

	var all_events: Array[Dictionary] = []
	var mob_data: Dictionary = {"mobs": data.get("mobs", [] as Array), "spawn_groups": data.get("spawn_groups", [] as Array)}
	var spawn_events: Array[Dictionary] = world.setup_mobs(mob_data, int(data.get("seed", 0)))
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
