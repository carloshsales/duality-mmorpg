extends RefCounted
## Testes DM-3: world, movimento, conflitos, replay.

const TICKS_PER_SECOND: int = 10


func _make_world_5x5() -> SimWorld:
	var w: SimWorld = SimWorld.new()
	w.set_grid(SimGrid.new(5, 5))
	return w


func test_move_to_generates_moved_tick_by_tick() -> bool:
	var w: SimWorld = _make_world_5x5()
	if not w.add_entity(1, 0, 0, 100):
		return false
	w.submit_command({"type": "move_to", "tick": 0, "entity_id": 1, "x": 2, "y": 0})
	var e0: Array[Dictionary] = w.step() # tick 0
	var e1: Array[Dictionary] = w.step() # tick 1
	var e2: Array[Dictionary] = w.step() # tick 2
	if e0.size() != 1 or e1.size() != 1:
		print("  (sizes %d %d)" % [e0.size(), e1.size()])
		return false
	var a: Dictionary = e0[0]
	var b: Dictionary = e1[0]
	if str(a.get("type", "")) != "moved" or int(a.get("tick", -1)) != 0:
		print("  (a=%s)" % JSON.stringify(a))
		return false
	if int(a.get("entity_id", -1)) != 1 or int(a.get("x", -1)) != 1 or int(a.get("y", -1)) != 0:
		print("  (a pos=%s)" % JSON.stringify(a))
		return false
	if str(b.get("type", "")) != "moved" or int(b.get("tick", -1)) != 1:
		print("  (b=%s)" % JSON.stringify(b))
		return false
	if int(b.get("entity_id", -1)) != 1 or int(b.get("x", -1)) != 2 or int(b.get("y", -1)) != 0:
		print("  (b pos=%s)" % JSON.stringify(b))
		return false
	if not e2.is_empty():
		print("  (e2 not empty %s)" % JSON.stringify(e2))
		return false
	return true


func test_speed_ms_converted_by_helper() -> bool:
	# 200ms/tile @10tps => 2 ticks por tile. Primeiro passo ocorre no tick 0, proximo no tick 2.
	var w: SimWorld = _make_world_5x5()
	if not w.add_entity(1, 0, 0, 200):
		return false
	w.submit_command({"type": "move_to", "tick": 0, "entity_id": 1, "x": 2, "y": 0})
	var e0: Array[Dictionary] = w.step() # tick 0 -> move para (1,0)
	var e1: Array[Dictionary] = w.step() # tick 1 -> cooldown
	var e2: Array[Dictionary] = w.step() # tick 2 -> move para (2,0)
	if e0.size() != 1 or not e1.is_empty() or e2.size() != 1:
		print("  (sizes %d %d %d)" % [e0.size(), e1.size(), e2.size()])
		return false
	if int((e0[0] as Dictionary).get("x", -1)) != 1:
		return false
	if int((e2[0] as Dictionary).get("x", -1)) != 2:
		return false
	# Confere helper diretamente.
	if IMath.ms_to_ticks(200, TICKS_PER_SECOND) != 2:
		return false
	return true

func test_conflict_smallest_id_wins() -> bool:
	# Duas entidades tentam entrar no mesmo tile (2,0) no mesmo tick.
	# id=1 em (1,0) quer ir para (2,0); id=2 em (3,0) quer ir para (2,0).
	# Menor id vence, id=2 recebe move_blocked.
	var w: SimWorld = _make_world_5x5()
	if not w.add_entity(1, 1, 0, 100):
		return false
	if not w.add_entity(2, 3, 0, 100):
		return false
	w.submit_command({"type": "move_to", "tick": 0, "entity_id": 1, "x": 2, "y": 0})
	w.submit_command({"type": "move_to", "tick": 0, "entity_id": 2, "x": 2, "y": 0})
	var evs: Array[Dictionary] = w.step()
	var saw_moved_1: bool = false
	var saw_blocked_2: bool = false
	for i in range(evs.size()):
		var e: Dictionary = evs[i]
		if str(e.get("type", "")) == "moved" and int(e.get("entity_id", -1)) == 1:
			if int(e.get("x", -1)) == 2 and int(e.get("y", -1)) == 0 and int(e.get("tick", -1)) == 0:
				saw_moved_1 = true
		if str(e.get("type", "")) == "move_blocked" and int(e.get("entity_id", -1)) == 2:
			if int(e.get("blocked_x", -1)) == 2 and int(e.get("blocked_y", -1)) == 0 and str(e.get("reason", "")) == "occupied":
				saw_blocked_2 = true
	if not saw_moved_1 or not saw_blocked_2:
		print("  (evs=%s)" % JSON.stringify(evs))
		return false
	# Estado final: id=1 em (2,0), id=2 ficou em (3,0)
	var e1: Dictionary = w.get_entity(1)
	var e2: Dictionary = w.get_entity(2)
	if int(e1.get("x", -1)) != 2 or int(e1.get("y", -1)) != 0:
		return false
	if int(e2.get("x", -1)) != 3 or int(e2.get("y", -1)) != 0:
		return false
	return true


func test_invalid_tick_rejected() -> bool:
	var w: SimWorld = _make_world_5x5()
	if not w.add_entity(1, 0, 0, 100):
		return false
	# tick no passado
	w.submit_command({"type": "move_to", "tick": -1, "entity_id": 1, "x": 1, "y": 0})
	var evs: Array[Dictionary] = w.step()
	if evs.size() != 1:
		print("  (evs=%s)" % JSON.stringify(evs))
		return false
	var e: Dictionary = evs[0]
	if str(e.get("type", "")) != "command_rejected":
		return false
	if str(e.get("reason", "")) != "invalid_tick":
		print("  (reason=%s)" % str(e.get("reason", "")))
		return false
	if int(e.get("tick", -1)) != 0:
		return false
	# entidade nao moveu
	var ent: Dictionary = w.get_entity(1)
	return int(ent.get("x", -1)) == 0 and int(ent.get("y", -1)) == 0

func test_same_seed_same_commands_same_events() -> bool:
	var events_a: Array[Dictionary] = _run_scripted()
	var events_b: Array[Dictionary] = _run_scripted()
	if events_a.size() != events_b.size():
		print("  (size %d vs %d)" % [events_a.size(), events_b.size()])
		return false
	for i in range(events_a.size()):
		if JSON.stringify(events_a[i]) != JSON.stringify(events_b[i]):
			print("  (diff at %d)" % i)
			return false
	return true


func _run_scripted() -> Array[Dictionary]:
	var w: SimWorld = SimWorld.new()
	w.set_grid(SimGrid.new(5, 5))
	w.add_entity(1, 0, 0, 100)
	w.add_entity(2, 4, 4, 200)
	w.submit_command({"type": "move_to", "tick": 0, "entity_id": 1, "x": 3, "y": 0})
	w.submit_command({"type": "move_to", "tick": 0, "entity_id": 2, "x": 2, "y": 4})
	var out: Array[Dictionary] = []
	for _i in range(6):
		var evs: Array[Dictionary] = w.step()
		for j in range(evs.size()):
			out.append(evs[j])
	return out


func test_replay_fixture_move_basic() -> bool:
	var runner = load("res://tests/replay_runner.gd").new()
	var result: Dictionary = runner.run_fixture("res://fixtures/move_basic.json")
	if not bool(result.get("ok", false)):
		var errs: Array = result.get("errors", []) as Array
		for i in range(errs.size()):
			print("  (%s)" % str(errs[i]))
		var evs: Array = result.get("events", []) as Array
		print("  (events=%s)" % JSON.stringify(evs))
		return false
	return true


func test_replay_detects_mismatch() -> bool:
	# Garante que o runner falha se um evento esperado for alterado.
	# Escreve uma fixture temporaria adulterada em user:// e verifica falha.
	var src_path: String = "res://fixtures/move_basic.json"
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
	# Adultera: muda o y esperado do primeiro evento.
	var exp: Array = data.get("expected_events", []) as Array
	if exp.size() < 1:
		return false
	var e0: Dictionary = (exp[0] as Dictionary).duplicate(true)
	e0["y"] = 9
	exp[0] = e0
	data["expected_events"] = exp

	var tmp_path: String = "user://move_basic_bad.json"
	var out: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if out == null:
		return false
	out.store_string(JSON.stringify(data))
	out.close()

	var runner = load("res://tests/replay_runner.gd").new()
	var result: Dictionary = runner.run_fixture(tmp_path)
	# Deve falhar
	return not bool(result.get("ok", true))


func test_events_are_json_compatible_dicts() -> bool:
	var w: SimWorld = _make_world_5x5()
	w.add_entity(1, 0, 0, 100)
	w.submit_command({"type": "move_to", "tick": 0, "entity_id": 1, "x": 1, "y": 0})
	w.submit_command({"type": "move_to", "tick": 0, "entity_id": 99, "x": 1, "y": 0}) # unknown entity -> rejected
	var evs: Array[Dictionary] = w.step()
	if evs.is_empty():
		return false
	var saw_rejected: bool = false
	for i in range(evs.size()):
		var e: Dictionary = evs[i]
		if typeof(e) != TYPE_DICTIONARY:
			return false
		if not e.has("type") or typeof(e.get("type")) != TYPE_STRING:
			return false
		if not e.has("tick") or typeof(e.get("tick")) != TYPE_INT:
			return false
		if str(e.get("type", "")) == "command_rejected":
			saw_rejected = true
		# JSON round-trip
		var s: String = JSON.stringify(e)
		var back: Variant = JSON.parse_string(s)
		if typeof(back) != TYPE_DICTIONARY:
			return false
	return saw_rejected
